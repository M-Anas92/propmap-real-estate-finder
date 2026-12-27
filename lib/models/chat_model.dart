/// One conversation between a buyer and the seller of one listing.
///
/// Stored in Firestore at `chats/{propertyId}_{buyerId}`, so a buyer has at
/// most one conversation per listing. Names and the listing title are copied
/// into the conversation so the Messages list needs no extra downloads.
class ChatThread {
  final String id;
  final String propertyId;
  final String propertyTitle;
  final String propertyImage;
  final String buyerId;
  final String buyerName;
  final String sellerId;
  final String sellerName;
  final String lastMessage;
  final String lastSenderId;
  final DateTime updatedAt;
  final DateTime? buyerReadAt;
  final DateTime? sellerReadAt;

  const ChatThread({
    required this.id,
    required this.propertyId,
    required this.propertyTitle,
    required this.propertyImage,
    required this.buyerId,
    required this.buyerName,
    required this.sellerId,
    required this.sellerName,
    required this.updatedAt,
    this.lastMessage = '',
    this.lastSenderId = '',
    this.buyerReadAt,
    this.sellerReadAt,
  });

  /// The fixed ID of the conversation about [propertyId] with [buyerId].
  static String idFor(String propertyId, String buyerId) =>
      '${propertyId}_$buyerId';

  bool isSeller(String uid) => uid == sellerId;

  /// Name of the other person, as seen by [uid].
  String otherName(String uid) => isSeller(uid) ? buyerName : sellerName;

  /// "Buyer" or "Seller": the other person's role, as seen by [uid].
  String otherRole(String uid) => isSeller(uid) ? 'Buyer' : 'Seller';

  /// True when the other person wrote something [uid] has not opened yet.
  bool isUnreadFor(String uid) {
    if (lastMessage.isEmpty || lastSenderId == uid) return false;
    final readAt = isSeller(uid) ? sellerReadAt : buyerReadAt;
    return readAt == null || readAt.isBefore(updatedAt);
  }

  ChatThread copyWith({
    String? lastMessage,
    String? lastSenderId,
    DateTime? updatedAt,
    DateTime? buyerReadAt,
    DateTime? sellerReadAt,
  }) {
    return ChatThread(
      id: id,
      propertyId: propertyId,
      propertyTitle: propertyTitle,
      propertyImage: propertyImage,
      buyerId: buyerId,
      buyerName: buyerName,
      sellerId: sellerId,
      sellerName: sellerName,
      lastMessage: lastMessage ?? this.lastMessage,
      lastSenderId: lastSenderId ?? this.lastSenderId,
      updatedAt: updatedAt ?? this.updatedAt,
      buyerReadAt: buyerReadAt ?? this.buyerReadAt,
      sellerReadAt: sellerReadAt ?? this.sellerReadAt,
    );
  }

  /// Dates must already be DateTime (the database code converts them).
  factory ChatThread.fromMap(String id, Map<String, dynamic> map) {
    return ChatThread(
      id: id,
      propertyId: map['propertyId'] as String? ?? '',
      propertyTitle: map['propertyTitle'] as String? ?? '',
      propertyImage: map['propertyImage'] as String? ?? '',
      buyerId: map['buyerId'] as String? ?? '',
      buyerName: map['buyerName'] as String? ?? 'Buyer',
      sellerId: map['sellerId'] as String? ?? '',
      sellerName: map['sellerName'] as String? ?? 'Seller',
      lastMessage: map['lastMessage'] as String? ?? '',
      lastSenderId: map['lastSenderId'] as String? ?? '',
      updatedAt: map['updatedAt'] as DateTime? ?? DateTime.now(),
      buyerReadAt: map['buyerReadAt'] as DateTime?,
      sellerReadAt: map['sellerReadAt'] as DateTime?,
    );
  }
}

/// One message inside a [ChatThread].
class ChatMessage {
  /// Longest message the app (and the security rules) accept.
  static const int maxLength = 1000;

  final String id;
  final String senderId;
  final String text;
  final DateTime sentAt;

  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.text,
    required this.sentAt,
  });
}
