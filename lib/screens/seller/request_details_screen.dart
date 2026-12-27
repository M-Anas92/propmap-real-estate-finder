import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/property_model.dart';
import '../../models/purchase_request_model.dart';
import '../../services/seller_service.dart';
import '../../theme/app_palette.dart';
import '../../utils/date_formatter.dart';
import '../../widgets/custom_button.dart';
import 'widgets/listing_actions.dart';
import 'widgets/message_buyer_button.dart';
import 'widgets/seller_cards.dart';
import 'widgets/seller_ui.dart';

/// Review one purchase request (Figma 16) and its results: Request accepted
/// (17), Request rejected (18) and Request unavailable (19).
///
/// Accepting is an answer to the offer, not a sale: no money moves and the
/// listing stays Active until the seller marks it Sold or Rented.
class RequestDetailsScreen extends StatefulWidget {
  final String requestId;

  const RequestDetailsScreen({super.key, required this.requestId});

  @override
  State<RequestDetailsScreen> createState() => _RequestDetailsScreenState();
}

class _RequestDetailsScreenState extends State<RequestDetailsScreen> {
  bool? _saving; // true = accepting, false = rejecting

  Future<void> _decide(PurchaseRequest request, bool accept) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(accept ? 'Accept this offer?' : 'Reject this offer?'),
        content: Text(
          accept
              ? 'The buyer will see "Accepted" in My Purchase Requests. The '
                    'listing stays Active until you mark it Sold or Rented.'
              : 'The buyer will see "Rejected" in My Purchase Requests. This '
                    'decision cannot be changed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(accept ? 'Accept' : 'Reject'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _saving = accept);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await context.read<SellerService>().decide(request, accept: accept);
    } catch (e) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Could not save the decision. Check your internet.'),
        ),
      );
    }
    if (mounted) setState(() => _saving = null);
  }

  @override
  Widget build(BuildContext context) {
    final seller = context.watch<SellerService>();
    final request = seller.request(widget.requestId);
    if (request == null) {
      return Scaffold(
        appBar: sellerAppBar(context, 'Purchase request'),
        body: const Padding(
          padding: EdgeInsets.all(24),
          child: InfoBox(
            title: 'Request not found',
            message: 'Pull down on Purchase requests to refresh the list.',
          ),
        ),
      );
    }
    final property = seller.listing(request.propertyId);
    final status = request.status;
    final pending = request.isActive;

    late final String title;
    late final String subtitle;
    switch (status) {
      case PurchaseRequest.accepted:
        title = 'Request accepted';
        subtitle = 'The buyer can see this status in My Purchase Requests.';
      case PurchaseRequest.rejected:
        title = 'Request rejected';
        subtitle = 'The buyer can see this status in My Purchase Requests.';
      case PurchaseRequest.unavailable:
        title = 'Request unavailable';
        subtitle = property == null
            ? 'The listing is no longer available.'
            : 'The property has been marked ${property.status.label}.';
      case PurchaseRequest.cancelled:
        title = 'Request cancelled';
        subtitle = 'The buyer cancelled this request.';
      default:
        title = 'Review purchase request';
        subtitle = 'Compare the submitted offer with your asking price.';
    }

    return Scaffold(
      appBar: sellerAppBar(context, 'Purchase request'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
        children: [
          PageTitle(
            title,
            eyebrow: 'Offer  /  ${request.code}',
            subtitle: subtitle,
          ),
          const SizedBox(height: 16),
          SellerCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Eyebrow(request.code)),
                    SellerStatusChip(status),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '${DateFormatter.date(request.createdAt)}  ·  '
                  '${request.kindLabel}',
                  style: TextStyle(
                    fontSize: 12,
                    color: context.colors.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                PropertyMiniRow(
                  title: request.propertyTitle,
                  property: property,
                ),
                Divider(height: 24, color: context.colors.border),
                InfoRow('Buyer name', request.fullName),
                InfoRow('Phone', request.phone),
                InfoRow('Payment plan', request.paymentPlan.label),
                InfoRow(
                  'Preferred visit',
                  DateFormatter.date(request.visitDate),
                ),
                const SizedBox(height: 8),
                PriceCompare(
                  asking: request.listedPrice,
                  offered: request.offerPrice,
                  rent: request.purpose == PropertyPurpose.rent,
                ),
                MessageBuyerButton(
                  property: property,
                  buyerId: request.buyerId,
                  buyerName: request.fullName,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const SectionTitle('Buyer message'),
          const SizedBox(height: 8),
          MessageBox(request.note),
          const SizedBox(height: 16),
          _statusBox(status, property),
          if (status == PurchaseRequest.accepted && property != null) ...[
            const SizedBox(height: 16),
            SellerCard(
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Listing availability',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: context.colors.textPrimary,
                          ),
                        ),
                      ),
                      SellerStatusChip(seller.statusLabel(property)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () => ListingActions.show(context, property),
                    icon: const Icon(Icons.tune, size: 18),
                    label: const Text('Manage availability'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(46),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 10, 24, 12),
          child: pending
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CustomButton(
                      label: 'Accept Request',
                      icon: Icons.check,
                      isLoading: _saving == true,
                      onPressed: _saving != null
                          ? null
                          : () => _decide(request, true),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: _saving != null
                          ? null
                          : () => _decide(request, false),
                      icon: const Icon(Icons.close, size: 18),
                      label: const Text('Reject Request'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(50),
                        foregroundColor: context.colors.error,
                      ),
                    ),
                  ],
                )
              : OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(50),
                  ),
                  child: const Text('Back to Purchase Requests'),
                ),
        ),
      ),
    );
  }

  Widget _statusBox(String status, Property? property) {
    switch (status) {
      case PurchaseRequest.accepted:
        return const InfoBox(
          title: 'Listing is still Active',
          message:
              'Accepting the request does not complete a sale and no payment '
              'is made in PropMap. Mark the property Sold or Rented yourself '
              'after the agreement.',
        );
      case PurchaseRequest.rejected:
        return const InfoBox(
          title: 'Decision recorded',
          message:
              'This offer can no longer be accepted or rejected. The '
              'property\'s availability is unchanged.',
        );
      case PurchaseRequest.unavailable:
        return InfoBox(
          title: 'Listing ${property?.status.label.toLowerCase() ?? 'closed'}',
          message:
              'This pending offer is no longer available. It cannot be '
              'accepted or rejected.',
          tone: InfoTone.warning,
        );
      case PurchaseRequest.cancelled:
        return const InfoBox(
          title: 'Cancelled by the buyer',
          message: 'There is nothing to decide for this request.',
        );
      default:
        return const InfoBox(
          title: 'Only pending requests can be decided',
          message:
              'Accepting an offer does not mark the property Sold. You can '
              'update availability separately.',
        );
    }
  }
}
