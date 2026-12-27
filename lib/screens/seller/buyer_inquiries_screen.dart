import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/inquiry_model.dart';
import '../../services/property_service.dart';
import '../../services/seller_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/animations.dart';
import 'seller_navigation.dart';
import 'widgets/seller_cards.dart';
import 'widgets/seller_ui.dart';

/// Seller panel → Inquiries: Contact Owner messages buyers sent about the
/// seller's listings (Figma 13), filtered by New / Reviewed / Responded.
class BuyerInquiriesScreen extends StatefulWidget {
  const BuyerInquiriesScreen({super.key});

  @override
  State<BuyerInquiriesScreen> createState() => _BuyerInquiriesScreenState();
}

class _BuyerInquiriesScreenState extends State<BuyerInquiriesScreen> {
  static const List<String> _filters = ['All', 'New', 'Reviewed', 'Responded'];
  String _filter = 'All';

  @override
  Widget build(BuildContext context) {
    final seller = context.watch<SellerService>();
    final all = seller.inquiries;
    int count(String f) =>
        f == 'All' ? all.length : all.where((q) => q.sellerStatus == f).length;
    final list = _filter == 'All'
        ? all
        : all.where((q) => q.sellerStatus == _filter).toList();

    return Scaffold(
      appBar: sellerAppBar(context, 'Buyer inquiries', showBack: false),
      body: RefreshIndicator(
        onRefresh: () => Future.wait([
          context.read<PropertyService>().load(),
          seller.reload(),
        ]),
        child: ListView(
          padding: const EdgeInsets.only(
            top: 20,
            bottom: AppSizes.navBarClearance,
          ),
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 24),
              child: PageTitle(
                'Buyer inquiries',
                subtitle: 'Messages about listings you published.',
              ),
            ),
            const SizedBox(height: 12),
            FilterChipsRow<String>(
              values: _filters,
              selected: _filter,
              label: (f) => '$f · ${count(f)}',
              onSelected: (f) => setState(() => _filter = f),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  ..._body(context, seller.status, list),
                  const SizedBox(height: 4),
                  const InfoBox(
                    title: 'Status updates only',
                    message:
                        'Marking an inquiry Reviewed or Responded only changes '
                        'its status; nothing is sent to the buyer. Open an '
                        'inquiry and tap Message to chat with the buyer.',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _body(
    BuildContext context,
    LoadStatus status,
    List<Inquiry> list,
  ) {
    if (status == LoadStatus.loading && list.isEmpty) {
      return const [
        Padding(
          padding: EdgeInsets.all(32),
          child: CircularProgressIndicator(),
        ),
      ];
    }
    if (status == LoadStatus.error) {
      return const [
        InfoBox(
          title: 'Could not load inquiries',
          message: 'Check your internet and pull down to retry.',
          tone: InfoTone.danger,
        ),
        SizedBox(height: 12),
      ];
    }
    if (list.isEmpty) {
      return [
        InfoBox(
          title: _filter == 'All'
              ? 'No inquiries yet'
              : 'No ${_filter.toLowerCase()} inquiries',
          message:
              'When a buyer taps Contact Owner on one of your listings, the '
              'message appears here.',
        ),
        const SizedBox(height: 12),
      ];
    }
    return [
      for (var i = 0; i < list.length; i++)
        FadeSlideIn(
          index: i,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: InquiryCard(
              inquiry: list[i],
              onTap: () => SellerNav.inquiry(context, list[i]),
            ),
          ),
        ),
    ];
  }
}
