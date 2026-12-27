import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/chat_model.dart';
import '../models/property_model.dart';
import 'backend/app_database.dart';
import 'property_service.dart';

/// Buyer <-> seller chat.
///
/// Follows the signed-in user's conversations live (Firestore sends every
/// change straight away), so new messages and the unread badge on the
/// Messages tab appear without refreshing.
///
/// One account can be a buyer in some conversations and the seller in
/// others; each panel shows only its own side ([threadsAs]).
class ChatService extends ChangeNotifier {
  final AppDatabase _db;

  ChatService(this._db);

  String? _uid;
  StreamSubscription<List<ChatThread>>? _subscription;
  List<ChatThread> _threads = const [];
  LoadStatus _status = LoadStatus.idle;
  final Set<String> _marking = {};

  String? get uid => _uid;
  LoadStatus get status => _status;

  /// Called on sign-in / sign-out (see session.dart).
  void loadFor(String? uid) {
    if (uid == _uid && _subscription != null) return;
    _subscription?.cancel();
    _subscription = null;
    _uid = uid;
    _threads = const [];
    _marking.clear();
    if (uid == null) {
      _status = LoadStatus.idle;
      notifyListeners();
      return;
    }
    _status = LoadStatus.loading;
    notifyListeners();
    _subscription = _db
        .watchChats(uid)
        .listen(
          (threads) {
            _threads = [...threads]
              ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
            _status = LoadStatus.ready;
            notifyListeners();
          },
          onError: (Object e) {
            debugPrint('Could not load chats: $e');
            _status = LoadStatus.error;
            notifyListeners();
          },
        );
  }

  /// Starts following the conversations again (after an error).
  void retry() {
    final uid = _uid;
    _subscription?.cancel();
    _subscription = null;
    _uid = null;
    loadFor(uid);
  }

  /// Conversations in which the user is the seller ([seller] true) or the
  /// buyer, most recent first.
  List<ChatThread> threadsAs({required bool seller}) => _threads
      .where((t) => t.isSeller(_uid ?? '') == seller)
      .toList(growable: false);

  /// Conversations with a message the user has not opened yet.
  int unreadCount({required bool seller}) =>
      threadsAs(seller: seller).where((t) => t.isUnreadFor(_uid ?? '')).length;

  ChatThread? thread(String id) {
    for (final t in _threads) {
      if (t.id == id) return t;
    }
    return null;
  }

  Stream<List<ChatMessage>> messages(String chatId) =>
      _db.watchMessages(chatId);

  /// A buyer can chat about listings that belong to a seller account (the
  /// starter listings have none) and that are not their own.
  bool canChatAbout(Property property) =>
      _uid != null &&
      property.ownerId != null &&
      property.ownerId!.isNotEmpty &&
      property.ownerId != _uid;

  /// Buyer side: opens (or starts) the conversation with the listing's
  /// seller.
  Future<ChatThread> openWithSeller(Property property, String buyerName) {
    final uid = _uid;
    if (uid == null || !canChatAbout(property)) {
      throw StateError('Chat is not available for this listing.');
    }
    return _open(property, uid, buyerName);
  }

  /// Seller side: opens (or starts) the conversation with a buyer who sent
  /// an inquiry or a Buy/Rent request about [property].
  Future<ChatThread> openWithBuyer(
    Property property, {
    required String buyerId,
    required String buyerName,
  }) {
    if (_uid == null || property.ownerId != _uid || buyerId == _uid) {
      throw StateError('Chat is not available for this listing.');
    }
    return _open(property, buyerId, buyerName);
  }

  Future<ChatThread> _open(
    Property property,
    String buyerId,
    String buyerName,
  ) async {
    final thread = await _db.openChat(
      property: property,
      buyerId: buyerId,
      buyerName: buyerName.trim().isEmpty ? 'Buyer' : buyerName.trim(),
    );
    // Show it at once; the live list catches up a moment later.
    if (this.thread(thread.id) == null) {
      _threads = [thread, ..._threads];
      notifyListeners();
    }
    return thread;
  }

  /// Sends [text] (trimmed). Throws [ArgumentError] when it is empty or
  /// longer than [ChatMessage.maxLength].
  Future<void> send(ChatThread thread, String text) {
    final uid = _uid;
    final message = text.trim();
    if (uid == null) throw StateError('Not signed in.');
    if (message.isEmpty || message.length > ChatMessage.maxLength) {
      throw ArgumentError(
        'Message must be 1–${ChatMessage.maxLength} '
        'characters.',
      );
    }
    return _db.sendMessage(thread: thread, senderId: uid, text: message);
  }

  /// Clears the unread badge for [thread] (no-op when already read).
  Future<void> markRead(ChatThread thread) async {
    final uid = _uid;
    if (uid == null || !thread.isUnreadFor(uid)) return;
    if (!_marking.add(thread.id)) return; // already on its way
    try {
      await _db.markChatRead(thread, uid);
    } catch (e) {
      debugPrint('Could not mark chat read: $e');
    } finally {
      _marking.remove(thread.id);
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
