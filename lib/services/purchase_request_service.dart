import 'package:flutter/foundation.dart';

import '../models/purchase_request_model.dart';
import 'backend/app_database.dart';
import 'property_service.dart' show LoadStatus;

/// The user's Buy / Rent requests (Profile → My Requests).
///
/// A request records an offer; no payment is taken. Requests are saved in
/// the user's Firebase data so they survive restarts and other devices.
class PurchaseRequestService extends ChangeNotifier {
  final AppDatabase _db;

  PurchaseRequestService(this._db);

  String? _uid;
  List<PurchaseRequest> _requests = [];
  LoadStatus _status = LoadStatus.idle;

  List<PurchaseRequest> get requests => List.unmodifiable(_requests);
  LoadStatus get status => _status;

  /// The pending request for this property, if there is one.
  PurchaseRequest? activeFor(String propertyId) {
    for (final request in _requests) {
      if (request.propertyId == propertyId && request.isActive) return request;
    }
    return null;
  }

  /// Loads the requests of user [uid], or clears them on sign-out.
  Future<void> loadFor(String? uid) async {
    _uid = uid;
    _requests = [];
    _status = uid == null ? LoadStatus.idle : LoadStatus.loading;
    notifyListeners();
    if (uid == null) return;
    try {
      final list = await _db.loadPurchaseRequests(uid);
      if (_uid != uid) return;
      _requests = list;
      _status = LoadStatus.ready;
    } catch (e) {
      debugPrint('Could not load requests: $e');
      if (_uid != uid) return;
      _status = LoadStatus.error;
    }
    notifyListeners();
  }

  Future<void> reload() => loadFor(_uid);

  /// Saves a new request; throws if it could not be saved or if a pending
  /// request for the same property already exists.
  Future<PurchaseRequest> submit(PurchaseRequest request) async {
    final uid = _uid;
    if (uid == null) throw StateError('Not signed in');
    if (activeFor(request.propertyId) != null) {
      throw StateError('You already have a pending request for this property.');
    }
    final saved = await _db.submitPurchaseRequest(uid, request);
    _requests = [saved, ..._requests];
    notifyListeners();
    return saved;
  }

  Future<void> cancel(String requestId) async {
    final uid = _uid;
    if (uid == null) return;
    await _db.cancelPurchaseRequest(uid, requestId);
    _requests = [
      for (final r in _requests)
        r.id == requestId ? r.copyWith(status: PurchaseRequest.cancelled) : r,
    ];
    notifyListeners();
  }
}
