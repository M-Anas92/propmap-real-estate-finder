import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../models/inquiry_model.dart';
import '../../../models/property_model.dart';
import '../../../models/purchase_request_model.dart';
import '../../../services/backend/app_database.dart';
import '../../../services/profile_service.dart';
import '../../../services/seller_service.dart';
import '../../../theme/app_palette.dart';
import '../../../theme/app_theme.dart';
import '../../../utils/date_formatter.dart';
import '../../../utils/price_formatter.dart';
import '../../../widgets/property_image.dart';
import 'seller_ui.dart';

/// Cards used on more than one Seller panel screen.

/// The seller's round profile photo, or their initials if none is saved.
class SellerAvatar extends StatelessWidget {
  final double size;

  const SellerAvatar({super.key, this.size = 48});

  @override
  Widget build(BuildContext context) {
    final seller = context.watch<SellerService>();
    final profile = context.watch<ProfileService>().profile;
    final initials = Center(
      child: Text(
        profile.initials,
        style: TextStyle(
          fontSize: size * 0.36,
          fontWeight: FontWeight.w700,
          color: context.colors.primary,
        ),
      ),
    );
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: context.colors.tint,
        shape: BoxShape.circle,
        border: Border.all(color: context.colors.surface, width: 2),
      ),
      clipBehavior: Clip.antiAlias,
      child: seller.uid == null
          ? initials
          : FutureBuilder<Uint8List?>(
              future: PhotoCache.load(
                context.read<AppDatabase>(),
                seller.avatarId,
              ),
              builder: (context, snapshot) {
                final bytes = snapshot.data;
                if (bytes == null) return initials;
                return Image.memory(
                  bytes,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                  semanticLabel: 'Profile photo',
                );
              },
            ),
    );
  }
}

/// One of the seller's listings: photo, title, place, price, purpose and
/// status (My properties).
class SellerListingTile extends StatelessWidget {
  final Property property;
  final VoidCallback onTap;

  const SellerListingTile({
    super.key,
    required this.property,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final status = context.watch<SellerService>().statusLabel(property);
    return SellerCard(
      onTap: onTap,
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: PropertyImage(
                  property.image,
                  width: 66,
                  height: 60,
                  semanticLabel: property.title,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      property.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: context.colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      property.fullLocation,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: context.colors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      property.formattedPrice,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: context.colors.primary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: context.colors.textMuted),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Text(
                'Purpose: ${property.isForRent ? 'Rent' : 'Buy'}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: context.colors.textSecondary,
                ),
              ),
              const Spacer(),
              SellerStatusChip(status),
            ],
          ),
        ],
      ),
    );
  }
}

/// Two side-by-side boxes: "Asking price" and the buyer's "Offered price".
class PriceCompare extends StatelessWidget {
  final int asking;
  final int offered;
  final bool rent;

  const PriceCompare({
    super.key,
    required this.asking,
    required this.offered,
    this.rent = false,
  });

  @override
  Widget build(BuildContext context) {
    String money(int v) =>
        rent ? 'PKR ${PriceFormatter.withCommas(v)}/mo' : PriceFormatter.pkr(v);
    Widget box(String label, String value, {bool highlight = false}) =>
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: highlight
                  ? context.colors.tint
                  : context.colors.background,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    color: context.colors.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: highlight
                          ? context.colors.primary
                          : context.colors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
    return Row(
      children: [
        box('Asking price', money(asking)),
        const SizedBox(width: 8),
        box('Offered price', money(offered), highlight: true),
      ],
    );
  }
}

/// A buyer's Buy/Rent request in a list (dashboard and Requests tab).
class RequestCard extends StatelessWidget {
  final PurchaseRequest request;
  final VoidCallback onTap;
  final bool compact; // dashboard: id, title, buyer and offer only

  const RequestCard({
    super.key,
    required this.request,
    required this.onTap,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final rent = request.purpose == PropertyPurpose.rent;
    final muted = TextStyle(fontSize: 12, color: context.colors.textSecondary);
    return SellerCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  compact
                      ? request.code
                      : '${request.code}  ·  '
                            '${DateFormatter.date(request.createdAt)}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: context.colors.textSecondary,
                  ),
                ),
              ),
              SellerStatusChip(request.status),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      request.propertyTitle,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: context.colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      compact ? request.fullName : 'Buyer: ${request.fullName}',
                      style: muted,
                    ),
                  ],
                ),
              ),
              if (compact)
                Text(
                  rent
                      ? 'PKR ${PriceFormatter.withCommas(request.offerPrice)}/mo'
                      : PriceFormatter.pkr(request.offerPrice),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: context.colors.primary,
                  ),
                )
              else
                Icon(Icons.chevron_right, color: context.colors.textMuted),
            ],
          ),
          if (!compact) ...[
            const SizedBox(height: 10),
            PriceCompare(
              asking: request.listedPrice,
              offered: request.offerPrice,
              rent: rent,
            ),
            if (request.note.trim().isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                request.note,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: muted,
              ),
            ],
          ],
        ],
      ),
    );
  }
}

/// A buyer's inquiry in the Inquiries tab.
class InquiryCard extends StatelessWidget {
  final Inquiry inquiry;
  final VoidCallback onTap;

  const InquiryCard({super.key, required this.inquiry, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final property = context.watch<SellerService>().listing(inquiry.propertyId);
    final muted = TextStyle(fontSize: 12, color: context.colors.textSecondary);
    return SellerCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  inquiry.code,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: context.colors.primary,
                  ),
                ),
              ),
              SellerStatusChip(inquiry.sellerStatus),
            ],
          ),
          const SizedBox(height: 6),
          Text(DateFormatter.dateTime(inquiry.createdAt), style: muted),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      inquiry.senderName.isEmpty ? 'Buyer' : inquiry.senderName,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: context.colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      property == null || property.code.isEmpty
                          ? inquiry.propertyTitle
                          : '${inquiry.propertyTitle} · ${property.code}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: context.colors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      inquiry.message,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.4,
                        color: context.colors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: context.colors.textMuted),
            ],
          ),
          Divider(height: 20, color: context.colors.border),
          Text(
            [
              inquiry.senderEmail,
              inquiry.senderPhone,
            ].where((s) => s.isNotEmpty).join('  ·  '),
            style: muted,
          ),
        ],
      ),
    );
  }
}

/// Small property row: photo, title and "PM-1043 · DHA Phase 6, Lahore".
class PropertyMiniRow extends StatelessWidget {
  final String title;
  final Property? property;

  const PropertyMiniRow({super.key, required this.title, this.property});

  @override
  Widget build(BuildContext context) {
    final p = property;
    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: PropertyImage(p?.image ?? '', width: 56, height: 50),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: context.colors.textPrimary,
                ),
              ),
              if (p != null) ...[
                const SizedBox(height: 2),
                Text(
                  [if (p.code.isNotEmpty) p.code, p.fullLocation].join(' · '),
                  style: TextStyle(
                    fontSize: 12,
                    color: context.colors.textSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Plain bordered box for a message.
class MessageBox extends StatelessWidget {
  final String text;

  const MessageBox(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        border: Border.all(color: context.colors.border),
      ),
      child: Text(
        text.trim().isEmpty ? 'No message.' : text,
        style: TextStyle(
          fontSize: 14,
          height: 1.45,
          color: context.colors.textPrimary,
        ),
      ),
    );
  }
}
