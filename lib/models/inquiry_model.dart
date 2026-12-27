import 'purchase_request_model.dart' show shortCode;

/// One "Contact Owner" message sent by the user.
///
/// Stored in Firestore (`enquiries/{id}`) together with the property ID,
/// so the My Inquiries screen can list it later.
class Inquiry {
  /// Status shown for every new inquiry. Listing owners are sample data, so
  /// nobody changes it; a real version would show "Replied" etc.
  static const String submitted = 'Submitted';

  // Set by the seller of the listing (Seller panel → Inquiries). Only the
  // status changes: no email or message is sent.
  static const String reviewed = 'Reviewed';
  static const String responded = 'Responded';

  final String id;
  final String propertyId;
  final String propertyTitle;
  final String senderName;
  final String senderEmail;
  final String senderPhone;
  final String message;
  final DateTime createdAt;
  final String status;

  /// uid of the seller who owns the listing; null for starter listings.
  final String? sellerId;

  /// uid of the buyer who sent it (Firestore field `userId`), so the
  /// seller can start a chat.
  final String buyerId;

  const Inquiry({
    required this.id,
    required this.propertyId,
    required this.propertyTitle,
    required this.senderName,
    required this.senderEmail,
    required this.senderPhone,
    required this.message,
    required this.createdAt,
    this.status = submitted,
    this.sellerId,
    this.buyerId = '',
  });

  /// Short reference shown to sellers, e.g. "INQ-0108".
  String get code => 'INQ-${shortCode(id)}';

  /// The seller sees a new, untouched inquiry as "New".
  String get sellerStatus => status == submitted ? 'New' : status;

  Inquiry copyWith({String? status}) => Inquiry(
    id: id,
    propertyId: propertyId,
    propertyTitle: propertyTitle,
    senderName: senderName,
    senderEmail: senderEmail,
    senderPhone: senderPhone,
    message: message,
    createdAt: createdAt,
    status: status ?? this.status,
    sellerId: sellerId,
    buyerId: buyerId,
  );

  /// Reads a saved inquiry. Missing or wrong fields get safe defaults,
  /// so one bad record can never crash the list.
  factory Inquiry.fromMap(String id, Map<String, dynamic> map) {
    final created = map['createdAt'];
    return Inquiry(
      id: id,
      propertyId: map['propertyId'] as String? ?? '',
      propertyTitle: map['propertyTitle'] as String? ?? 'Property',
      senderName: map['senderName'] as String? ?? '',
      senderEmail: map['senderEmail'] as String? ?? '',
      senderPhone: map['senderPhone'] as String? ?? '',
      message: map['message'] as String? ?? '',
      createdAt: created is DateTime ? created : DateTime.now(),
      status: map['status'] as String? ?? submitted,
      sellerId: map['sellerId'] as String?,
      buyerId: map['userId'] as String? ?? '',
    );
  }
}
