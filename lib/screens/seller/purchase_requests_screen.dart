import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/purchase_request_model.dart';
import '../../services/property_service.dart';
import '../../services/seller_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/animations.dart';
import 'seller_navigation.dart';
import 'widgets/seller_cards.dart';
import 'widgets/seller_ui.dart';

/// Seller panel → Requests: Buy / Rent offers buyers sent for the seller's
/// listings (Figma 15).
class PurchaseRequestsScreen extends StatefulWidget {
  const PurchaseRequestsScreen({super.key});

  @override
  State<PurchaseRequestsScreen> createState() => _PurchaseRequestsScreenState();
}

class _PurchaseRequestsScreenState extends State<PurchaseRequestsScreen> {
  static const List<String> _filters = [
    'All',
    PurchaseRequest.pending,
    PurchaseRequest.accepted,
    PurchaseRequest.rejected,
    PurchaseRequest.unavailable,
    PurchaseRequest.cancelled,
  ];
  String _filter = 'All';

  @override
  Widget build(BuildContext context) {
    final seller = context.watch<SellerService>();
    final all = seller.requests;
    int count(String f) =>
        f == 'All' ? all.length : all.where((r) => r.status == f).length;
    final list = _filter == 'All'
        ? all
        : all.where((r) => r.status == _filter).toList();

    return Scaffold(
      appBar: sellerAppBar(context, 'Purchase requests', showBack: false),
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
                'Purchase requests',
                subtitle: 'Review offers on your sale and rental listings.',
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
              child: Column(children: _body(context, seller.status, list)),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _body(
    BuildContext context,
    LoadStatus status,
    List<PurchaseRequest> list,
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
          title: 'Could not load purchase requests',
          message: 'Check your internet and pull down to retry.',
          tone: InfoTone.danger,
        ),
      ];
    }
    if (list.isEmpty) {
      return [
        InfoBox(
          title: _filter == 'All'
              ? 'No purchase requests yet'
              : 'No ${_filter.toLowerCase()} requests',
          message:
              'When a buyer taps Buy or Rent on one of your listings, their '
              'offer appears here.',
        ),
      ];
    }
    return [
      for (var i = 0; i < list.length; i++)
        FadeSlideIn(
          index: i,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: RequestCard(
              request: list[i],
              onTap: () => SellerNav.request(context, list[i]),
            ),
          ),
        ),
    ];
  }
}
