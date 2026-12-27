import 'dart:math';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/chat_model.dart';
import '../../models/inquiry_model.dart';
import '../../models/listing_draft.dart';
import '../../models/property_model.dart';
import '../../models/purchase_request_model.dart';
import '../../models/user_model.dart';
import 'app_database.dart';

/// The app's data in Cloud Firestore.
///
/// Firestore layout (security rules are in firestore.rules):
///   properties/{propertyId}              listings (read-only for users)
///   users/{uid}                          name, email, phone, settings
///   users/{uid}/favorites/{propertyId}   one document per saved property
///   enquiries/{autoId}                   Contact Owner messages
///   purchaseRequests/{autoId}            Buy / Rent requests (no payment)
///   chats/{propertyId}_{buyerId}         buyer <-> seller conversations
///   chats/{id}/messages/{autoId}         the messages of one conversation
///   photos/{autoId}                      seller photos (small JPEGs stored as
///                                        bytes; Firebase Storage needs a paid
///                                        plan, so photos live in Firestore)
class FirestoreDatabase implements AppDatabase {
  final FirebaseFirestore _db;

  FirestoreDatabase([FirebaseFirestore? db])
    : _db = db ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _properties =>
      _db.collection('properties');

  DocumentReference<Map<String, dynamic>> _user(String uid) =>
      _db.collection('users').doc(uid);

  CollectionReference<Map<String, dynamic>> _favorites(String uid) =>
      _user(uid).collection('favorites');

  @override
  Future<List<Property>> fetchProperties() async {
    final snapshot = await _properties
        .orderBy('listedAt', descending: true)
        .get();
    return snapshot.docs.map((doc) {
      final data = Map<String, dynamic>.from(doc.data());
      // Firestore returns a Timestamp; the model expects a DateTime.
      final listedAt = data['listedAt'];
      if (listedAt is Timestamp) data['listedAt'] = listedAt.toDate();
      return Property.fromMap(doc.id, data);
    }).toList();
  }

  @override
  Future<UserRecord?> loadUser(String uid) async {
    final doc = await _user(uid).get();
    final data = doc.data();
    if (data == null) return null;
    return UserRecord(
      profile: UserProfile.fromMap(data),
      notificationsEnabled: data['notificationsEnabled'] as bool? ?? true,
    );
  }

  @override
  Future<void> saveUser(String uid, UserRecord record) {
    return _user(uid).set({
      ...record.profile.toMap(),
      'notificationsEnabled': record.notificationsEnabled,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  @override
  Future<Set<String>> loadFavoriteIds(String uid) async {
    final snapshot = await _favorites(uid).get();
    return snapshot.docs.map((doc) => doc.id).toSet();
  }

  @override
  Future<void> addFavorite(String uid, String propertyId) {
    return _favorites(uid).doc(propertyId).set({
      'propertyId': propertyId,
      'savedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> removeFavorite(String uid, String propertyId) {
    return _favorites(uid).doc(propertyId).delete();
  }

  CollectionReference<Map<String, dynamic>> get _enquiries =>
      _db.collection('enquiries');

  CollectionReference<Map<String, dynamic>> get _requests =>
      _db.collection('purchaseRequests');

  /// Firestore returns dates as Timestamp; the models expect DateTime.
  static Map<String, dynamic> _withDates(Map<String, dynamic> data) {
    final copy = Map<String, dynamic>.from(data);
    copy.updateAll((key, value) => value is Timestamp ? value.toDate() : value);
    return copy;
  }

  @override
  Future<Inquiry> sendEnquiry({
    required String uid,
    required UserProfile sender,
    required Property property,
    required String message,
  }) async {
    final doc = await _enquiries.add({
      'userId': uid,
      'senderName': sender.fullName,
      'senderEmail': sender.email,
      'senderPhone': sender.phone,
      'propertyId': property.id,
      'propertyTitle': property.title,
      'ownerName': property.ownerName,
      'sellerId': property.ownerId, // lets the seller see it (null = sample)
      'message': message.trim(),
      'status': Inquiry.submitted,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return Inquiry(
      id: doc.id,
      propertyId: property.id,
      propertyTitle: property.title,
      senderName: sender.fullName,
      senderEmail: sender.email,
      senderPhone: sender.phone,
      message: message.trim(),
      createdAt: DateTime.now(),
      sellerId: property.ownerId,
      buyerId: uid,
    );
  }

  // The lists below are filtered by userId only and sorted on the phone,
  // so Firestore needs no extra index.

  @override
  Future<List<Inquiry>> loadInquiries(String uid) async {
    final snapshot = await _enquiries.where('userId', isEqualTo: uid).get();
    final list = snapshot.docs
        .map((doc) => Inquiry.fromMap(doc.id, _withDates(doc.data())))
        .toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  @override
  Future<PurchaseRequest> submitPurchaseRequest(
    String uid,
    PurchaseRequest request,
  ) async {
    final doc = await _requests.add({
      ...request.toMap(),
      'userId': uid,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return request.copyWith(id: doc.id, buyerId: uid);
  }

  @override
  Future<List<PurchaseRequest>> loadPurchaseRequests(String uid) async {
    final snapshot = await _requests.where('userId', isEqualTo: uid).get();
    final list = snapshot.docs
        .map((doc) => PurchaseRequest.fromMap(doc.id, _withDates(doc.data())))
        .toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  @override
  Future<void> cancelPurchaseRequest(String uid, String requestId) {
    return _requests.doc(requestId).update({
      'status': PurchaseRequest.cancelled,
    });
  }

  // ----- Seller panel -----

  CollectionReference<Map<String, dynamic>> get _photos =>
      _db.collection('photos');

  /// Uploads [bytes] as new photo documents and returns `photo:<id>` refs.
  Future<List<String>> _upload(String uid, List<Uint8List> bytes) async {
    final refs = <String>[];
    for (final photo in bytes) {
      final doc = await _photos.add({
        'ownerId': uid,
        'data': Blob(photo),
        'createdAt': FieldValue.serverTimestamp(),
      });
      refs.add('photo:${doc.id}');
    }
    return refs;
  }

  @override
  Future<Property> publishProperty({
    required String uid,
    required UserProfile seller,
    required ListingDraft draft,
  }) async {
    final images = await _upload(uid, draft.newPhotos);
    final code = 'PM-${1000 + Random().nextInt(9000)}';
    final doc = await _properties.add({
      ...draft.fields(),
      'images': images,
      'ownerId': uid,
      'ownerName': seller.fullName,
      'ownerPhone': seller.phone,
      'status': PropertyStatus.active.name,
      'code': code,
      'listedAt': FieldValue.serverTimestamp(),
    });
    return draft.toProperty(
      id: doc.id,
      images: images,
      ownerId: uid,
      ownerName: seller.fullName,
      ownerPhone: seller.phone,
      code: code,
    );
  }

  @override
  Future<Property> updateProperty({
    required Property original,
    required ListingDraft draft,
  }) async {
    final uid = original.ownerId!;
    final added = await _upload(uid, draft.newPhotos);
    final images = [...draft.keptPhotos, ...added];
    await _properties.doc(original.id).update({
      ...draft.fields(),
      'images': images,
    });
    // Delete photos the seller removed from the listing.
    for (final ref in original.images) {
      if (ref.startsWith('photo:') && !images.contains(ref)) {
        await _photos.doc(ref.substring(6)).delete();
      }
    }
    return draft.toProperty(
      id: original.id,
      images: images,
      ownerId: uid,
      ownerName: original.ownerName,
      ownerPhone: original.ownerPhone,
      code: original.code,
      status: original.status,
      listedDaysAgo: original.listedDaysAgo,
    );
  }

  @override
  Future<void> setPropertyStatus(String propertyId, PropertyStatus status) {
    return _properties.doc(propertyId).update({'status': status.name});
  }

  @override
  Future<void> deleteProperty(Property property) async {
    await _properties.doc(property.id).delete();
    for (final ref in property.images) {
      if (ref.startsWith('photo:')) {
        await _photos.doc(ref.substring(6)).delete();
      }
    }
  }

  @override
  Future<Uint8List?> loadPhoto(String photoId) async {
    final doc = await _photos.doc(photoId).get();
    final data = doc.data()?['data'];
    return data is Blob ? data.bytes : null;
  }

  @override
  Future<void> savePhoto(String photoId, String ownerId, Uint8List bytes) {
    return _photos.doc(photoId).set({
      'ownerId': ownerId,
      'data': Blob(bytes),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<List<Inquiry>> loadSellerInquiries(String uid) async {
    final snapshot = await _enquiries.where('sellerId', isEqualTo: uid).get();
    final list = snapshot.docs
        .map((doc) => Inquiry.fromMap(doc.id, _withDates(doc.data())))
        .toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  @override
  Future<void> setInquiryStatus(String inquiryId, String status) {
    return _enquiries.doc(inquiryId).update({'status': status});
  }

  @override
  Future<List<PurchaseRequest>> loadSellerRequests(String uid) async {
    final snapshot = await _requests.where('sellerId', isEqualTo: uid).get();
    final list = snapshot.docs
        .map((doc) => PurchaseRequest.fromMap(doc.id, _withDates(doc.data())))
        .toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  @override
  Future<void> setRequestStatus(String requestId, String status) {
    return _requests.doc(requestId).update({'status': status});
  }

  // ----- Buyer <-> seller chat -----

  CollectionReference<Map<String, dynamic>> get _chats =>
      _db.collection('chats');

  CollectionReference<Map<String, dynamic>> _messages(String chatId) =>
      _chats.doc(chatId).collection('messages');

  static DateTime? _date(Object? value) =>
      value is Timestamp ? value.toDate() : null;

  ChatThread _thread(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = Map<String, dynamic>.from(doc.data() ?? const {});
    for (final key in ['updatedAt', 'buyerReadAt', 'sellerReadAt']) {
      // A serverTimestamp() still on its way to the server reads as null
      // for a moment; treat it as "now" so the unread badge does not flash.
      data[key] = data.containsKey(key)
          ? (_date(data[key]) ?? DateTime.now())
          : null;
    }
    return ChatThread.fromMap(doc.id, data);
  }

  @override
  Stream<List<ChatThread>> watchChats(String uid) {
    return _chats
        .where('participants', arrayContains: uid)
        .snapshots()
        .map((snapshot) => snapshot.docs.map(_thread).toList());
  }

  @override
  Stream<List<ChatMessage>> watchMessages(String chatId) {
    return _messages(chatId)
        .orderBy('sentAt')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs.map((doc) {
            final data = doc.data();
            return ChatMessage(
              id: doc.id,
              senderId: data['senderId'] as String? ?? '',
              text: data['text'] as String? ?? '',
              sentAt: _date(data['sentAt']) ?? DateTime.now(),
            );
          }).toList(),
        );
  }

  @override
  Future<ChatThread> openChat({
    required Property property,
    required String buyerId,
    required String buyerName,
  }) async {
    final ref = _chats.doc(ChatThread.idFor(property.id, buyerId));
    final existing = await ref.get();
    if (existing.exists) return _thread(existing);
    await ref.set({
      'propertyId': property.id,
      'propertyTitle': property.title,
      'propertyImage': property.image,
      'buyerId': buyerId,
      'buyerName': buyerName,
      'sellerId': property.ownerId,
      'sellerName': property.ownerName,
      'participants': [buyerId, property.ownerId],
      'lastMessage': '',
      'lastSenderId': '',
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return _thread(await ref.get());
  }

  @override
  Future<void> sendMessage({
    required ChatThread thread,
    required String senderId,
    required String text,
  }) {
    final batch = _db.batch();
    batch.set(_messages(thread.id).doc(), {
      'senderId': senderId,
      'text': text,
      'sentAt': FieldValue.serverTimestamp(),
    });
    // Sending also counts as reading everything before it.
    batch.update(_chats.doc(thread.id), {
      'lastMessage': text,
      'lastSenderId': senderId,
      'updatedAt': FieldValue.serverTimestamp(),
      thread.isSeller(senderId) ? 'sellerReadAt' : 'buyerReadAt':
          FieldValue.serverTimestamp(),
    });
    return batch.commit();
  }

  @override
  Future<void> markChatRead(ChatThread thread, String uid) {
    return _chats.doc(thread.id).update({
      thread.isSeller(uid) ? 'sellerReadAt' : 'buyerReadAt':
          FieldValue.serverTimestamp(),
    });
  }
}
