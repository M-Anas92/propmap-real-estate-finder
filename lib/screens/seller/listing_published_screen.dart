import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/seller_service.dart';
import '../../theme/app_palette.dart';
import '../../theme/app_theme.dart';
import '../../widgets/animations.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/property_image.dart';
import 'seller_navigation.dart';
import 'seller_property_details_screen.dart';
import 'seller_shell.dart';
import 'widgets/seller_ui.dart';

/// "Property published" confirmation after Add property (Figma 07).
class ListingPublishedScreen extends StatelessWidget {
  final String propertyId;

  const ListingPublishedScreen({super.key, required this.propertyId});

  @override
  Widget build(BuildContext context) {
    final seller = context.watch<SellerService>();
    final property = seller.listing(propertyId);

    return Scaffold(
      appBar: sellerAppBar(context, 'Listing published'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
        children: [
          FadeSlideIn(
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: context.isDarkMode
                    ? context.colors.tint
                    : const Color(0xFFEEF5F0),
                borderRadius: BorderRadius.circular(AppSizes.radiusLarge),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: context.colors.tint,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(Icons.check, color: context.colors.primary),
                  ),
                  const SizedBox(height: 14),
                  const Eyebrow('Listing is active'),
                  const SizedBox(height: 6),
                  Text(
                    'Property published',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      color: context.colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Buyers can now find this listing in Home and Search.',
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.4,
                      color: context.colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (property != null) ...[
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppSizes.radiusLarge),
              child: AspectRatio(
                aspectRatio: 2.2,
                child: PropertyImage(
                  property.image,
                  semanticLabel: property.title,
                ),
              ),
            ),
            const SizedBox(height: 16),
            SellerCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    property.title,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: context.colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  InfoRow('Property ID', property.code),
                  InfoRow('Seller ID', seller.sellerCode),
                  InfoRow(
                    'Availability',
                    '',
                    trailing: SellerStatusChip(seller.statusLabel(property)),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          const InfoBox(
            title: 'Saved to your PropMap account',
            message:
                'Seller listings and buyer discovery use the same property '
                'records, so buyers see this listing right away.',
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 10, 24, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CustomButton(
                label: 'View property',
                onPressed: property == null
                    ? null
                    : () => Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (_) => SellerNav.wrapWithTabs(
                            context,
                            SellerPropertyDetailsScreen(
                              propertyId: property.id,
                            ),
                          ),
                        ),
                      ),
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: () =>
                    SellerNav.backToTab(context, SellerTabs.listings),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                ),
                child: const Text('Back to My Properties'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
