import 'property_model.dart';

/// How the buyer or tenant plans to pay.
enum PaymentPlan { fullPayment, installments, bankFinancing, monthlyRent }

extension PaymentPlanLabel on PaymentPlan {
  String get label {
    switch (this) {
      case PaymentPlan.fullPayment:
        return 'Full payment';
      case PaymentPlan.installments:
        return 'Installments';
      case PaymentPlan.bankFinancing:
        return 'Bank financing';
      case PaymentPlan.monthlyRent:
        return 'Monthly rent';
    }
  }

  /// Plans that make sense for buying vs renting.
  static List<PaymentPlan> optionsFor(PropertyPurpose purpose) =>
      purpose == PropertyPurpose.rent
      ? const [PaymentPlan.monthlyRent]
      : const [
          PaymentPlan.fullPayment,
          PaymentPlan.installments,
          PaymentPlan.bankFinancing,
        ];
}

/// A request to buy or rent a property ("Buy" / "Rent" button).
///
/// This is NOT a payment: PropMap takes no money. It records the user's
/// offer so they can follow it under Profile → My Requests, and cancel it.
class PurchaseRequest {
  static const String pending = 'Pending';
  static const String cancelled = 'Cancelled';

  // Set by the seller of the listing (Seller panel → Requests).
  static const String accepted = 'Accepted';
  static const String rejected = 'Rejected';

  /// The listing was marked Sold / Rented while this request was pending.
  static const String unavailable = 'Unavailable';

  final String id;
  final String propertyId;
  final String propertyTitle;
  final PropertyPurpose purpose; // buy or rent
  final int listedPrice; // PKR, the price shown on the listing
  final int offerPrice; // PKR, what the user offers
  final PaymentPlan paymentPlan;
  final DateTime visitDate; // preferred date to visit the property
  final String fullName;
  final String phone;
  final String note;
  final DateTime createdAt;
  final String status;

  /// uid of the seller who owns the listing; null for starter listings.
  final String? sellerId;

  /// uid of the buyer who sent it (Firestore field `userId`), so the
  /// seller can start a chat. Empty until the request has been saved.
  final String buyerId;

  const PurchaseRequest({
    required this.id,
    required this.propertyId,
    required this.propertyTitle,
    required this.purpose,
    required this.listedPrice,
    required this.offerPrice,
    required this.paymentPlan,
    required this.visitDate,
    required this.fullName,
    required this.phone,
    required this.note,
    required this.createdAt,
    this.status = pending,
    this.sellerId,
    this.buyerId = '',
  });

  bool get isActive => status == pending;

  /// Short reference shown to sellers and buyers, e.g. "PR-0284".
  String get code => 'PR-${shortCode(id)}';

  String get kindLabel =>
      purpose == PropertyPurpose.rent ? 'Rent request' : 'Buy request';

  PurchaseRequest copyWith({String? id, String? status, String? buyerId}) =>
      PurchaseRequest(
        id: id ?? this.id,
        propertyId: propertyId,
        propertyTitle: propertyTitle,
        purpose: purpose,
        listedPrice: listedPrice,
        offerPrice: offerPrice,
        paymentPlan: paymentPlan,
        visitDate: visitDate,
        fullName: fullName,
        phone: phone,
        note: note,
        createdAt: createdAt,
        status: status ?? this.status,
        sellerId: sellerId,
        buyerId: buyerId ?? this.buyerId,
      );

  /// Fields saved to Firestore (the database adds userId and timestamps).
  Map<String, dynamic> toMap() => {
    'propertyId': propertyId,
    'propertyTitle': propertyTitle,
    'purpose': purpose.name,
    'listedPrice': listedPrice,
    'offerPrice': offerPrice,
    'paymentPlan': paymentPlan.name,
    'visitDate': visitDate,
    'fullName': fullName,
    'phone': phone,
    'note': note,
    'status': status,
    'sellerId': sellerId,
  };

  /// Reads a saved request with safe defaults for missing fields.
  factory PurchaseRequest.fromMap(String id, Map<String, dynamic> map) {
    DateTime date(Object? value) => value is DateTime ? value : DateTime.now();
    int number(Object? value) => value is num ? value.toInt() : 0;
    return PurchaseRequest(
      id: id,
      propertyId: map['propertyId'] as String? ?? '',
      propertyTitle: map['propertyTitle'] as String? ?? 'Property',
      purpose: map['purpose'] == 'rent'
          ? PropertyPurpose.rent
          : PropertyPurpose.buy,
      listedPrice: number(map['listedPrice']),
      offerPrice: number(map['offerPrice']),
      paymentPlan: PaymentPlan.values.firstWhere(
        (plan) => plan.name == map['paymentPlan'],
        orElse: () => PaymentPlan.fullPayment,
      ),
      visitDate: date(map['visitDate']),
      fullName: map['fullName'] as String? ?? '',
      phone: map['phone'] as String? ?? '',
      note: map['note'] as String? ?? '',
      createdAt: date(map['createdAt']),
      status: map['status'] as String? ?? pending,
      sellerId: map['sellerId'] as String?,
      buyerId: map['userId'] as String? ?? '',
    );
  }
}

/// Turns a long database ID into 4 stable digits for display
/// ("PR-0284", "INQ-0108"). Only for showing, never for looking things up.
String shortCode(String id) {
  var hash = 0;
  for (final unit in id.codeUnits) {
    hash = (hash * 31 + unit) % 10000;
  }
  return hash.toString().padLeft(4, '0');
}
