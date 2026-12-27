import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/property_model.dart';
import '../../models/purchase_request_model.dart';
import '../../routes/app_routes.dart';
import '../../services/property_service.dart';
import '../../services/purchase_request_service.dart';
import '../../theme/app_palette.dart';
import '../../utils/date_formatter.dart';
import '../../utils/price_formatter.dart';
import '../../widgets/animations.dart';
import '../../widgets/empty_state.dart';
import 'my_inquiries_screen.dart' show StatusChip;

/// Profile → My Requests: the user's Buy / Rent requests with offer,
/// payment plan, visit date and status. Pending requests can be cancelled.
class MyRequestsScreen extends StatelessWidget {
  const MyRequestsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final service = context.watch<PurchaseRequestService>();
    final requests = service.requests;

    final Widget body;
    if (service.status == LoadStatus.loading && requests.isEmpty) {
      body = const Center(
        key: ValueKey('loading'),
        child: CircularProgressIndicator(),
      );
    } else if (service.status == LoadStatus.error && requests.isEmpty) {
      body = Padding(
        key: const ValueKey('error'),
        padding: const EdgeInsets.all(24),
        child: EmptyState(
          icon: Icons.wifi_off,
          title: 'Could not load requests',
          message: 'Please check your internet connection.',
          actionLabel: 'Try again',
          onAction: service.reload,
        ),
      );
    } else if (requests.isEmpty) {
      body = const Padding(
        key: ValueKey('empty'),
        padding: EdgeInsets.all(24),
        child: EmptyState(
          icon: Icons.receipt_long_outlined,
          title: 'No requests yet',
          message:
              'Tap Buy or Rent on a property to send a request. No payment '
              'is taken; your requests are listed here.',
        ),
      );
    } else {
      body = RefreshIndicator(
        key: const ValueKey('list'),
        onRefresh: service.reload,
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
          itemCount: requests.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, index) => FadeSlideIn(
            index: index,
            child: _RequestCard(request: requests[index]),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'My Requests',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        ),
      ),
      body: SmoothSwitcher(child: body),
    );
  }
}

class _RequestCard extends StatelessWidget {
  final PurchaseRequest request;

  const _RequestCard({required this.request});

  Future<void> _confirmCancel(BuildContext context) async {
    final service = context.read<PurchaseRequestService>();
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel this request?'),
        content: Text(
          'Your ${request.kindLabel.toLowerCase()} for '
          '"${request.propertyTitle}" will be marked as cancelled.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Cancel request'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await service.cancel(request.id);
      messenger.showSnackBar(
        const SnackBar(content: Text('Request cancelled')),
      );
    } catch (e) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Could not cancel. Please check your connection.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final property = context.read<PropertyService>().byId(request.propertyId);
    final isRent = request.purpose == PropertyPurpose.rent;
    String pkr(int amount) =>
        'PKR ${PriceFormatter.short(amount)}${isRent ? '/month' : ''}';

    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: property == null
            ? null
            : () => AppRoutes.openPropertyDetails(context, property),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      request.propertyTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  StatusChip(
                    label: request.status,
                    muted:
                        !request.isActive &&
                        request.status != PurchaseRequest.accepted,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                request.kindLabel,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: colors.primary,
                ),
              ),
              const SizedBox(height: 10),
              _Line('Your offer', pkr(request.offerPrice)),
              _Line('Listed price', pkr(request.listedPrice)),
              _Line('Payment plan', request.paymentPlan.label),
              _Line('Visit date', DateFormatter.date(request.visitDate)),
              if (request.note.isNotEmpty) _Line('Note', request.note),
              // Answers from a seller who listed the property in PropMap.
              if (_sellerNote(request) case final note?) ...[
                const SizedBox(height: 6),
                Text(
                  note,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.4,
                    fontWeight: FontWeight.w600,
                    color: colors.primary,
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.schedule, size: 14, color: colors.textMuted),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      'Sent ${DateFormatter.dateTime(request.createdAt)}',
                      style: TextStyle(fontSize: 12, color: colors.textMuted),
                    ),
                  ),
                  if (request.isActive)
                    TextButton(
                      onPressed: () => _confirmCancel(context),
                      style: TextButton.styleFrom(
                        foregroundColor: colors.error,
                        visualDensity: VisualDensity.compact,
                      ),
                      child: const Text('Cancel'),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String? _sellerNote(PurchaseRequest request) {
  switch (request.status) {
    case PurchaseRequest.accepted:
      return 'The seller accepted your offer. This is an offer update, not a '
          'completed sale – no payment is made in PropMap.';
    case PurchaseRequest.rejected:
      return 'The seller declined this offer.';
    case PurchaseRequest.unavailable:
      return 'This property is no longer available.';
  }
  return null;
}

class _Line extends StatelessWidget {
  final String label;
  final String value;

  const _Line(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 104,
            child: Text(
              label,
              style: TextStyle(fontSize: 13, color: colors.textSecondary),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: colors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
