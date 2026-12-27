import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/inquiry_model.dart';
import '../../services/seller_service.dart';
import '../../theme/app_palette.dart';
import '../../utils/date_formatter.dart';
import '../../widgets/custom_button.dart';
import 'widgets/message_buyer_button.dart';
import 'widgets/seller_cards.dart';
import 'widgets/seller_ui.dart';

/// One buyer inquiry (Figma 14 / 28 / 29). The seller can mark it Reviewed
/// or Responded – only the status changes, nothing is sent.
class InquiryDetailsScreen extends StatefulWidget {
  final String inquiryId;

  const InquiryDetailsScreen({super.key, required this.inquiryId});

  @override
  State<InquiryDetailsScreen> createState() => _InquiryDetailsScreenState();
}

class _InquiryDetailsScreenState extends State<InquiryDetailsScreen> {
  String? _saving; // the status being saved

  Future<void> _set(Inquiry inquiry, String status) async {
    setState(() => _saving = status);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await context.read<SellerService>().setInquiryStatus(inquiry, status);
      messenger.showSnackBar(SnackBar(content: Text('Marked as $status.')));
    } catch (e) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Could not save the change. Check your internet.'),
        ),
      );
    }
    if (mounted) setState(() => _saving = null);
  }

  @override
  Widget build(BuildContext context) {
    final seller = context.watch<SellerService>();
    final inquiry = seller.inquiry(widget.inquiryId);
    if (inquiry == null) {
      return Scaffold(
        appBar: sellerAppBar(context, 'Inquiry details'),
        body: const Padding(
          padding: EdgeInsets.all(24),
          child: InfoBox(
            title: 'Inquiry not found',
            message: 'Pull down on Buyer inquiries to refresh the list.',
          ),
        ),
      );
    }
    final property = seller.listing(inquiry.propertyId);
    final status = inquiry.status;
    final firstName = inquiry.senderName.trim().split(' ').first;

    final String boxTitle;
    final String boxMessage;
    switch (status) {
      case Inquiry.reviewed:
        boxTitle = 'Marked as reviewed';
        boxMessage =
            'You have read this inquiry. Mark it Responded after you contact '
            'the buyer.';
      case Inquiry.responded:
        boxTitle = 'Marked as responded';
        boxMessage =
            'This records that you replied to the buyer (in chat, by phone or '
            'by email). Changing the status does not send anything.';
      default:
        boxTitle = 'Status changes only';
        boxMessage =
            'Marking an inquiry as Responded does not send anything. Use the '
            'Message button above to chat with the buyer.';
    }

    return Scaffold(
      appBar: sellerAppBar(context, 'Inquiry details'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
        children: [
          SellerCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Eyebrow(inquiry.code)),
                    SellerStatusChip(inquiry.sellerStatus),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  DateFormatter.dateTime(inquiry.createdAt),
                  style: TextStyle(
                    fontSize: 12,
                    color: context.colors.textSecondary,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Inquiry from ${firstName.isEmpty ? 'a buyer' : firstName}',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: context.colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  property?.isForRent ?? false
                      ? 'Received for your rental listing.'
                      : 'Received for your sale listing.',
                  style: TextStyle(color: context.colors.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const SectionTitle('Buyer contact'),
          const SizedBox(height: 8),
          SellerCard(
            child: Column(
              children: [
                InfoRow('Buyer name', inquiry.senderName),
                InfoRow('Email', inquiry.senderEmail),
                InfoRow(
                  'Phone',
                  inquiry.senderPhone.isEmpty ? '—' : inquiry.senderPhone,
                ),
                MessageBuyerButton(
                  property: property,
                  buyerId: inquiry.buyerId,
                  buyerName: inquiry.senderName,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const SectionTitle('Property'),
          const SizedBox(height: 8),
          SellerCard(
            child: PropertyMiniRow(
              title: inquiry.propertyTitle,
              property: property,
            ),
          ),
          const SizedBox(height: 20),
          const SectionTitle('Inquiry message'),
          const SizedBox(height: 8),
          MessageBox(inquiry.message),
          const SizedBox(height: 16),
          InfoBox(title: boxTitle, message: boxMessage),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 10, 24, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (status == Inquiry.submitted) ...[
                CustomButton(
                  label: 'Mark as Reviewed',
                  icon: Icons.check,
                  isLoading: _saving == Inquiry.reviewed,
                  onPressed: _saving != null
                      ? null
                      : () => _set(inquiry, Inquiry.reviewed),
                ),
                const SizedBox(height: 10),
              ],
              if (status != Inquiry.responded)
                OutlinedButton.icon(
                  onPressed: _saving != null
                      ? null
                      : () => _set(inquiry, Inquiry.responded),
                  icon: const Icon(Icons.chat_bubble_outline, size: 18),
                  label: const Text('Mark as Responded'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(50),
                  ),
                )
              else
                OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(50),
                  ),
                  child: const Text('Back to Buyer Inquiries'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
