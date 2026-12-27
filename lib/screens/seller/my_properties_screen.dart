import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/property_service.dart';
import '../../services/seller_service.dart';
import '../../theme/app_palette.dart';
import '../../theme/app_theme.dart';
import '../../widgets/animations.dart';
import '../../widgets/custom_button.dart';
import 'seller_navigation.dart';
import 'widgets/listing_actions.dart';
import 'widgets/seller_cards.dart';
import 'widgets/seller_ui.dart';

/// Seller panel → Listings: the seller's own properties with status
/// filters (Figma 03). Tap a card for details; long-press for actions.
class MyPropertiesScreen extends StatefulWidget {
  const MyPropertiesScreen({super.key});

  @override
  State<MyPropertiesScreen> createState() => _MyPropertiesScreenState();
}

class _MyPropertiesScreenState extends State<MyPropertiesScreen> {
  ListingFilter _filter = ListingFilter.all;

  static String _label(ListingFilter f) {
    switch (f) {
      case ListingFilter.all:
        return 'All';
      case ListingFilter.active:
        return 'Active';
      case ListingFilter.underOffer:
        return 'Under Offer';
      case ListingFilter.sold:
        return 'Sold';
      case ListingFilter.rented:
        return 'Rented';
    }
  }

  @override
  Widget build(BuildContext context) {
    final seller = context.watch<SellerService>();
    final status = context.watch<PropertyService>().status;
    final total = seller.count(ListingFilter.all);
    final list = seller.filtered(_filter);

    return Scaffold(
      appBar: sellerAppBar(
        context,
        'My properties',
        showBack: false,
        actions: [
          IconButton(
            tooltip: 'Add property',
            icon: Icon(Icons.add, color: context.colors.primary),
            onPressed: () => SellerNav.addProperty(context),
          ),
        ],
      ),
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
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: PageTitle(
                'My properties',
                subtitle:
                    'Manage the $total ${total == 1 ? 'listing' : 'listings'} '
                    'published by your account.',
              ),
            ),
            const SizedBox(height: 12),
            FilterChipsRow<ListingFilter>(
              values: ListingFilter.values,
              selected: _filter,
              label: (f) => f == ListingFilter.all
                  ? 'All · $total'
                  : '${_label(f)} · ${seller.count(f)}',
              onSelected: (f) => setState(() => _filter = f),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  if (status == LoadStatus.loading && total == 0)
                    const Padding(
                      padding: EdgeInsets.all(32),
                      child: CircularProgressIndicator(),
                    )
                  else if (status == LoadStatus.error)
                    const InfoBox(
                      title: 'Could not load your listings',
                      message: 'Check your internet and pull down to retry.',
                      tone: InfoTone.danger,
                    )
                  else if (list.isEmpty)
                    InfoBox(
                      title: total == 0
                          ? 'No listings yet'
                          : 'No ${_label(_filter).toLowerCase()} listings',
                      message: total == 0
                          ? 'Tap Add Property to publish your first listing. '
                                'Buyers will see it in Home and Search.'
                          : 'Choose another filter to see your other listings.',
                    )
                  else
                    for (var i = 0; i < list.length; i++)
                      FadeSlideIn(
                        index: i,
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: GestureDetector(
                            onLongPress: () =>
                                ListingActions.show(context, list[i]),
                            child: SellerListingTile(
                              property: list[i],
                              onTap: () => SellerNav.property(context, list[i]),
                            ),
                          ),
                        ),
                      ),
                  const SizedBox(height: 4),
                  CustomButton(
                    label: 'Add Property',
                    icon: Icons.add,
                    onPressed: () => SellerNav.addProperty(context),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
