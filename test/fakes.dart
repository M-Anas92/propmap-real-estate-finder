import 'dart:async';
import 'dart:typed_data';

import 'package:propmap/data/sample_properties.dart';
import 'package:propmap/models/chat_model.dart';
import 'package:propmap/models/inquiry_model.dart';
import 'package:propmap/models/listing_draft.dart';
import 'package:propmap/models/property_model.dart';
import 'package:propmap/models/purchase_request_model.dart';
import 'package:propmap/models/user_model.dart';
import 'package:propmap/services/backend/app_database.dart';
import 'package:propmap/services/backend/auth_backend.dart';

/// In-memory stand-in for Firebase Authentication, used only by tests.
/// It behaves like the real thing for the cases the app handles:
/// duplicate emails, wrong passwords, unknown accounts, sign-out.
class FakeAuthBackend implements AuthBackend {
  /// email -> password
  final Map<String, String> accounts = {};
  final Map<String, String> _names = {};
  final _changes = StreamController<AppUser?>.broadcast();
  final List<String> resetEmailsSent = [];

  /// Set to make social sign-in succeed with this account.
  AppUser? socialAccount;

  AppUser? _current;

  FakeAuthBackend({AppUser? signedIn}) : _current = signedIn {
    if (signedIn != null) accounts[signedIn.email] = 'Password123';
  }

  @override
  AppUser? get currentUser => _current;

  @override
  Stream<AppUser?> userChanges() async* {
    yield _current;
    yield* _changes.stream;
  }

  void _set(AppUser? user) {
    _current = user;
    _changes.add(user);
  }

  @override
  Future<AppUser> signUp({
    required String email,
    required String password,
    required String fullName,
  }) async {
    final key = email.trim().toLowerCase();
    if (accounts.containsKey(key)) {
      throw const AuthFailure(
        'An account already exists with this email. Please sign in.',
      );
    }
    accounts[key] = password;
    _names[key] = fullName.trim();
    final user = AppUser(
      uid: 'uid-$key',
      email: key,
      displayName: fullName.trim(),
    );
    _set(user);
    return user;
  }

  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    final key = email.trim().toLowerCase();
    if (accounts[key] != password) {
      throw const AuthFailure('Incorrect email or password.');
    }
    final user = AppUser(uid: 'uid-$key', email: key, displayName: _names[key]);
    _set(user);
    return user;
  }

  @override
  Future<AppUser> signInWithProvider(SocialProvider provider) async {
    final account = socialAccount;
    if (account == null) {
      throw const AuthFailure(
        'This sign-in method is not turned on for PropMap yet.',
      );
    }
    _set(account);
    return account;
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    resetEmailsSent.add(email.trim());
  }

  @override
  Future<void> signOut() async => _set(null);
}

/// In-memory stand-in for Cloud Firestore, pre-filled with the 12 sample
/// listings.
class FakeDatabase implements AppDatabase {
  List<Property> properties = [...sampleProperties];
  final Map<String, UserRecord> users = {};
  final Map<String, Set<String>> favorites = {};
  final List<Map<String, String>> enquiries = [];
  final Map<String, List<Inquiry>> inquiries = {};
  final Map<String, List<PurchaseRequest>> requests = {};

  /// Set to true to simulate having no internet.
  bool offline = false;

  void _check() {
    if (offline) throw Exception('offline');
  }

  @override
  Future<List<Property>> fetchProperties() async {
    _check();
    return [...properties]; // a copy, like a fresh download
  }

  @override
  Future<UserRecord?> loadUser(String uid) async => users[uid];

  @override
  Future<void> saveUser(String uid, UserRecord record) async {
    _check();
    users[uid] = record;
  }

  @override
  Future<Set<String>> loadFavoriteIds(String uid) async => {...?favorites[uid]};

  @override
  Future<void> addFavorite(String uid, String propertyId) async {
    _check();
    favorites.putIfAbsent(uid, () => {}).add(propertyId);
  }

  @override
  Future<void> removeFavorite(String uid, String propertyId) async {
    _check();
    favorites[uid]?.remove(propertyId);
  }

  @override
  Future<Inquiry> sendEnquiry({
    required String uid,
    required UserProfile sender,
    required Property property,
    required String message,
  }) async {
    _check();
    enquiries.add({
      'userId': uid,
      'senderName': sender.fullName,
      'senderEmail': sender.email,
      'senderPhone': sender.phone,
      'propertyId': property.id,
      'message': message.trim(),
      if (property.ownerId != null) 'sellerId': property.ownerId!,
    });
    final inquiry = Inquiry(
      id: 'inq-${enquiries.length}',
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
    inquiries.putIfAbsent(uid, () => []).insert(0, inquiry);
    return inquiry;
  }

  @override
  Future<List<Inquiry>> loadInquiries(String uid) async {
    _check();
    return [...?inquiries[uid]];
  }

  @override
  Future<PurchaseRequest> submitPurchaseRequest(
    String uid,
    PurchaseRequest request,
  ) async {
    _check();
    final list = requests.putIfAbsent(uid, () => []);
    final saved = request.copyWith(
      id: 'req-$uid-${list.length + 1}',
      buyerId: uid,
    );
    list.insert(0, saved);
    return saved;
  }

  @override
  Future<List<PurchaseRequest>> loadPurchaseRequests(String uid) async {
    _check();
    return [...?requests[uid]];
  }

  @override
  Future<void> cancelPurchaseRequest(String uid, String requestId) async {
    _check();
    final list = requests[uid] ?? [];
    final i = list.indexWhere((r) => r.id == requestId);
    if (i >= 0) list[i] = list[i].copyWith(status: PurchaseRequest.cancelled);
  }

  // ----- Seller panel -----

  final Map<String, Uint8List> photos = {};
  int _nextId = 0;

  List<String> _store(String uid, List<Uint8List> bytes) => [
    for (final photo in bytes) 'photo:${_putPhoto(photo)}',
  ];

  String _putPhoto(Uint8List bytes) {
    final id = 'ph-${++_nextId}';
    photos[id] = bytes;
    return id;
  }

  @override
  Future<Property> publishProperty({
    required String uid,
    required UserProfile seller,
    required ListingDraft draft,
  }) async {
    _check();
    final property = draft.toProperty(
      id: 'listing-${++_nextId}',
      images: _store(uid, draft.newPhotos),
      ownerId: uid,
      ownerName: seller.fullName,
      ownerPhone: seller.phone,
      code: 'PM-${1000 + _nextId}',
    );
    properties.insert(0, property);
    return property;
  }

  @override
  Future<Property> updateProperty({
    required Property original,
    required ListingDraft draft,
  }) async {
    _check();
    final updated = draft.toProperty(
      id: original.id,
      images: [...draft.keptPhotos, ..._store('', draft.newPhotos)],
      ownerId: original.ownerId!,
      ownerName: original.ownerName,
      ownerPhone: original.ownerPhone,
      code: original.code,
      status: original.status,
    );
    final i = properties.indexWhere((p) => p.id == original.id);
    properties[i] = updated;
    return updated;
  }

  @override
  Future<void> setPropertyStatus(String propertyId, PropertyStatus status) async {
    _check();
    final i = properties.indexWhere((p) => p.id == propertyId);
    properties[i] = properties[i].copyWith(status: status);
  }

  @override
  Future<void> deleteProperty(Property property) async {
    _check();
    properties.removeWhere((p) => p.id == property.id);
  }

  @override
  Future<Uint8List?> loadPhoto(String photoId) async => photos[photoId];

  @override
  Future<void> savePhoto(String photoId, String ownerId, Uint8List bytes) async {
    _check();
    photos[photoId] = bytes;
  }

  Iterable<Inquiry> get _allInquiries => inquiries.values.expand((l) => l);
  Iterable<PurchaseRequest> get _allRequests => requests.values.expand((l) => l);

  @override
  Future<List<Inquiry>> loadSellerInquiries(String uid) async {
    _check();
    return _allInquiries.where((i) => i.sellerId == uid).toList();
  }

  @override
  Future<void> setInquiryStatus(String inquiryId, String status) async {
    _check();
    for (final list in inquiries.values) {
      final i = list.indexWhere((q) => q.id == inquiryId);
      if (i >= 0) list[i] = list[i].copyWith(status: status);
    }
  }

  @override
  Future<List<PurchaseRequest>> loadSellerRequests(String uid) async {
    _check();
    return _allRequests.where((r) => r.sellerId == uid).toList();
  }

  @override
  Future<void> setRequestStatus(String requestId, String status) async {
    _check();
    for (final list in requests.values) {
      final i = list.indexWhere((r) => r.id == requestId);
      if (i >= 0) list[i] = list[i].copyWith(status: status);
    }
  }

  // ----- Chat -----

  final Map<String, ChatThread> chats = {};
  final Map<String, List<ChatMessage>> messages = {};
  final _chatEvents = StreamController<void>.broadcast();
  int _tick = 0;

  /// A fixed, always-increasing clock so message order is predictable.
  DateTime _now() => DateTime(2026, 12, 20, 10).add(Duration(minutes: _tick++));

  List<ChatThread> _chatsOf(String uid) => chats.values
      .where((t) => t.buyerId == uid || t.sellerId == uid)
      .toList();

  @override
  Stream<List<ChatThread>> watchChats(String uid) async* {
    yield _chatsOf(uid);
    await for (final _ in _chatEvents.stream) {
      yield _chatsOf(uid);
    }
  }

  @override
  Stream<List<ChatMessage>> watchMessages(String chatId) async* {
    yield [...?messages[chatId]];
    await for (final _ in _chatEvents.stream) {
      yield [...?messages[chatId]];
    }
  }

  @override
  Future<ChatThread> openChat({
    required Property property,
    required String buyerId,
    required String buyerName,
  }) async {
    _check();
    final id = ChatThread.idFor(property.id, buyerId);
    final existing = chats[id];
    if (existing != null) return existing;
    final thread = ChatThread(
      id: id,
      propertyId: property.id,
      propertyTitle: property.title,
      propertyImage: property.image,
      buyerId: buyerId,
      buyerName: buyerName,
      sellerId: property.ownerId!,
      sellerName: property.ownerName,
      updatedAt: _now(),
    );
    chats[id] = thread;
    _chatEvents.add(null);
    return thread;
  }

  @override
  Future<void> sendMessage({
    required ChatThread thread,
    required String senderId,
    required String text,
  }) async {
    _check();
    final now = _now();
    final list = messages.putIfAbsent(thread.id, () => []);
    list.add(ChatMessage(
      id: 'msg-${list.length + 1}',
      senderId: senderId,
      text: text,
      sentAt: now,
    ));
    final current = chats[thread.id] ?? thread;
    chats[thread.id] = current.copyWith(
      lastMessage: text,
      lastSenderId: senderId,
      updatedAt: now,
      buyerReadAt: current.isSeller(senderId) ? null : now,
      sellerReadAt: current.isSeller(senderId) ? now : null,
    );
    _chatEvents.add(null);
  }

  @override
  Future<void> markChatRead(ChatThread thread, String uid) async {
    _check();
    final current = chats[thread.id];
    if (current == null) return;
    final now = _now();
    chats[thread.id] = current.isSeller(uid)
        ? current.copyWith(sellerReadAt: now)
        : current.copyWith(buyerReadAt: now);
    _chatEvents.add(null);
  }
}

/// The signed-in user most widget tests start with.
const testUser = AppUser(
  uid: 'uid-ali',
  email: 'ali.khan@mail.com',
  displayName: 'Ali Khan',
);

/// Ali's saved profile document.
const testUserRecord = UserRecord(
  profile: UserProfile(
    fullName: 'Ali Khan',
    email: 'ali.khan@mail.com',
    phone: '0300 1234567',
  ),
  notificationsEnabled: true,
);
