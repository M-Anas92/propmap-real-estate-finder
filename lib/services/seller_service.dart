import 'package:flutter/foundation.dart';

import '../models/inquiry_model.dart';
import '../models/listing_draft.dart';
import '../models/property_model.dart';
import '../models/purchase_request_model.dart';
import '../models/user_model.dart';
import '../widgets/property_image.dart';
import 'backend/app_database.dart';
import 'property_service.dart';

/// Filter chips on My properties.
enum ListingFilter { all, active, underOffer, sold, rented }

/// Everything the Seller panel shows and changes: the seller's own listings,
/// the inquiries and Buy/Rent requests buyers sent about them, and the
/// seller's profile photo.
///
/// Listings come from [PropertyService] (the same list buyers browse), so a
/// published, edited or sold listing shows up in buyer Home and Search too.
/// Firebase security rules make sure only the owner can change a listing.
class SellerService extends ChangeNotifier {
  final AppDatabase _db;
  final PropertyService _properties;

  SellerService(this._db, this._properties) {
    _properties.addListener(notifyListeners);
  }

  String? _uid;
  LoadStatus _status = LoadStatus.idle;
  List<Inquiry> _inquiries = const [];
  List<PurchaseRequest> _requests = const [];

  String? get uid => _uid;
  LoadStatus get status => _status;
  List<Inquiry> get inquiries => _inquiries;
  List<PurchaseRequest> get requests => _requests;

  /// "SLR-001": a short seller reference made from the account ID.
  String get sellerCode {
    final id = _uid;
    if (id == null) return 'SLR-000';
    return 'SLR-${shortCode(id).substring(1)}';
  }

  String get avatarId => 'avatar_${_uid ?? ''}';

  // ----- Loading -----

  /// Called on sign-in / sign-out (see session.dart).
  Future<void> loadFor(String? uid) async {
    _uid = uid;
    _inquiries = const [];
    _requests = const [];
    if (uid == null) {
      _status = LoadStatus.idle;
      notifyListeners();
      return;
    }
    await reload();
  }

  /// Downloads inquiries and requests again (pull to refresh).
  Future<void> reload() async {
    final uid = _uid;
    if (uid == null) return;
    _status = LoadStatus.loading;
    notifyListeners();
    try {
      final results = await Future.wait([
        _db.loadSellerInquiries(uid),
        _db.loadSellerRequests(uid),
      ]);
      if (uid != _uid) return; // signed out meanwhile
      _inquiries = results[0] as List<Inquiry>;
      _requests = results[1] as List<PurchaseRequest>;
      _status = LoadStatus.ready;
    } catch (e) {
      debugPrint('Could not load seller data: $e');
      _status = LoadStatus.error;
    }
    notifyListeners();
  }

  // ----- Listings -----

  /// The seller's own listings, newest first.
  List<Property> get listings => _properties.properties
      .where((p) => p.isOwnedBy(_uid))
      .toList(growable: false);

  Property? listing(String id) {
    for (final p in listings) {
      if (p.id == id) return p;
    }
    return null;
  }

  List<PurchaseRequest> pendingRequestsFor(String propertyId) => _requests
      .where((r) => r.propertyId == propertyId && r.isActive)
      .toList(growable: false);

  /// An Active listing that has at least one pending offer.
  bool isUnderOffer(Property p) =>
      p.status == PropertyStatus.active && pendingRequestsFor(p.id).isNotEmpty;

  /// The label sellers see: Active, Under Offer, Sold or Rented.
  String statusLabel(Property p) =>
      isUnderOffer(p) ? 'Under Offer' : p.status.label;

  List<Property> filtered(ListingFilter filter) {
    switch (filter) {
      case ListingFilter.all:
        return listings;
      case ListingFilter.active:
        return listings
            .where((p) => p.status == PropertyStatus.active && !isUnderOffer(p))
            .toList();
      case ListingFilter.underOffer:
        return listings.where(isUnderOffer).toList();
      case ListingFilter.sold:
        return listings.where((p) => p.status == PropertyStatus.sold).toList();
      case ListingFilter.rented:
        return listings
            .where((p) => p.status == PropertyStatus.rented)
            .toList();
    }
  }

  int count(ListingFilter filter) => filtered(filter).length;

  Future<Property> publish(ListingDraft draft, UserProfile seller) async {
    final property = await _db.publishProperty(
      uid: _uid!,
      seller: seller,
      draft: draft,
    );
    _cacheNewPhotos(property.images, draft);
    _properties.upsert(property);
    return property;
  }

  Future<Property> update(Property original, ListingDraft draft) async {
    final property = await _db.updateProperty(original: original, draft: draft);
    _cacheNewPhotos(property.images, draft);
    _properties.upsert(property);
    return property;
  }

  /// New photos are already on the phone, so show them without downloading.
  void _cacheNewPhotos(List<String> images, ListingDraft draft) {
    final added = images.skip(draft.keptPhotos.length).toList();
    for (var i = 0; i < added.length && i < draft.newPhotos.length; i++) {
      if (PhotoCache.isUploaded(added[i])) {
        PhotoCache.put(PhotoCache.idOf(added[i]), draft.newPhotos[i]);
      }
    }
  }

  /// Marks a listing Sold or Rented. Pending offers on it can no longer be
  /// accepted, so they become "Unavailable" (buyers see this in My Requests).
  Future<void> setAvailability(Property property, PropertyStatus status) async {
    await _db.setPropertyStatus(property.id, status);
    _properties.upsert(property.copyWith(status: status));
    if (status != PropertyStatus.active) await _closePendingRequests(property);
  }

  /// Deletes the listing; its pending offers become "Unavailable" first, so
  /// buyers are not left waiting for an answer.
  Future<void> delete(Property property) async {
    await _closePendingRequests(property);
    await _db.deleteProperty(property);
    _properties.remove(property.id);
  }

  Future<void> _closePendingRequests(Property property) async {
    for (final request in pendingRequestsFor(property.id)) {
      await _db.setRequestStatus(request.id, PurchaseRequest.unavailable);
      _replaceRequest(request.copyWith(status: PurchaseRequest.unavailable));
    }
  }

  // ----- Requests and inquiries -----

  PurchaseRequest? request(String id) {
    for (final r in _requests) {
      if (r.id == id) return r;
    }
    return null;
  }

  /// Accepted or Rejected. Only pending requests can be decided.
  Future<void> decide(PurchaseRequest request, {required bool accept}) async {
    if (!request.isActive) {
      throw StateError('Only pending requests can be decided.');
    }
    final status = accept ? PurchaseRequest.accepted : PurchaseRequest.rejected;
    await _db.setRequestStatus(request.id, status);
    _replaceRequest(request.copyWith(status: status));
  }

  void _replaceRequest(PurchaseRequest updated) {
    _requests = [for (final r in _requests) r.id == updated.id ? updated : r];
    notifyListeners();
  }

  Inquiry? inquiry(String id) {
    for (final q in _inquiries) {
      if (q.id == id) return q;
    }
    return null;
  }

  int get newInquiryCount =>
      _inquiries.where((q) => q.status == Inquiry.submitted).length;

  /// Reviewed or Responded – a status change only, nothing is sent.
  Future<void> setInquiryStatus(Inquiry inquiry, String status) async {
    await _db.setInquiryStatus(inquiry.id, status);
    _inquiries = [
      for (final q in _inquiries)
        q.id == inquiry.id ? q.copyWith(status: status) : q,
    ];
    notifyListeners();
  }

  // ----- Profile photo -----

  Future<void> saveAvatar(Uint8List bytes) async {
    final uid = _uid;
    if (uid == null) return;
    await _db.savePhoto(avatarId, uid, bytes);
    PhotoCache.put(avatarId, bytes);
    notifyListeners();
  }

  @override
  void dispose() {
    _properties.removeListener(notifyListeners);
    super.dispose();
  }
}
