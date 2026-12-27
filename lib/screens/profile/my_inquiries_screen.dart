import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/inquiry_model.dart';
import '../../routes/app_routes.dart';
import '../../services/inquiry_service.dart';
import '../../services/property_service.dart';
import '../../theme/app_palette.dart';
import '../../utils/date_formatter.dart';
import '../../widgets/animations.dart';
import '../../widgets/empty_state.dart';

/// Profile → My Inquiries: every Contact Owner message the user saved,
/// newest first, with its property, date and status.
class MyInquiriesScreen extends StatelessWidget {
  const MyInquiriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final service = context.watch<InquiryService>();
    final inquiries = service.inquiries;

    final Widget body;
    if (service.status == LoadStatus.loading && inquiries.isEmpty) {
      body = const Center(
        key: ValueKey('loading'),
        child: CircularProgressIndicator(),
      );
    } else if (service.status == LoadStatus.error && inquiries.isEmpty) {
      body = Padding(
        key: const ValueKey('error'),
        padding: const EdgeInsets.all(24),
        child: EmptyState(
          icon: Icons.wifi_off,
          title: 'Could not load inquiries',
          message: 'Please check your internet connection.',
          actionLabel: 'Try again',
          onAction: service.reload,
        ),
      );
    } else if (inquiries.isEmpty) {
      body = const Padding(
        key: ValueKey('empty'),
        padding: EdgeInsets.all(24),
        child: EmptyState(
          icon: Icons.mark_email_unread_outlined,
          title: 'No inquiries yet',
          message:
              'Open a property and tap Contact Owner to send an inquiry. '
              'It will be listed here.',
        ),
      );
    } else {
      body = RefreshIndicator(
        key: const ValueKey('list'),
        onRefresh: service.reload,
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
          itemCount: inquiries.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, index) => FadeSlideIn(
            index: index,
            child: _InquiryCard(inquiry: inquiries[index]),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'My Inquiries',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        ),
      ),
      body: SmoothSwitcher(child: body),
    );
  }
}

class _InquiryCard extends StatelessWidget {
  final Inquiry inquiry;

  const _InquiryCard({required this.inquiry});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final property = context.read<PropertyService>().byId(inquiry.propertyId);

    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        // Opens the property again, if it is still listed.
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
                      inquiry.propertyTitle,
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
                  StatusChip(label: inquiry.status),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                inquiry.message,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  color: colors.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(Icons.schedule, size: 14, color: colors.textMuted),
                  const SizedBox(width: 4),
                  Text(
                    DateFormatter.dateTime(inquiry.createdAt),
                    style: TextStyle(fontSize: 12, color: colors.textMuted),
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

/// Small coloured label for a status ("Submitted", "Pending", "Cancelled").
class StatusChip extends StatelessWidget {
  final String label;
  final bool muted; // grey for finished/cancelled items

  const StatusChip({super.key, required this.label, this.muted = false});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: muted ? colors.background : colors.tint,
        borderRadius: BorderRadius.circular(100),
        border: muted ? Border.all(color: colors.border) : null,
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: muted ? colors.textSecondary : colors.primary,
        ),
      ),
    );
  }
}
