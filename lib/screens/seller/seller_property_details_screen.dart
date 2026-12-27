import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/property_model.dart';
import '../../services/seller_service.dart';
import '../../theme/app_palette.dart';
import '../../theme/app_theme.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/property_image.dart';
import 'seller_navigation.dart';
import 'widgets/listing_actions.dart';
import 'widgets/seller_ui.dart';

/// The seller's view of one of their listings (Figma 06): photo, status,
/// facts, description, and buttons to manage availability or edit it.
class SellerPropertyDetailsScreen extends StatelessWidget {
  final String propertyId;

  const SellerPropertyDetailsScreen({super.key, required this.propertyId});

  @override
  Widget build(BuildContext context) {
    final seller = context.watch<SellerService>();
    final property = seller.listing(propertyId);

    if (property == null) {
      // Deleted, or the listings are reloading.
      return Scaffold(
        appBar: sellerAppBar(context, 'Property details'),
        body: const Padding(
          padding: EdgeInsets.all(24),
          child: InfoBox(
            title: 'Listing not found',
            message: 'This listing was deleted or is no longer yours.',
          ),
        ),
      );
    }

    final rooms = property.propertyType == PropertyType.plot
        ? '—'
        : '${property.bedrooms} beds · ${property.bathrooms} baths';
    final heading = [
      if (property.code.isNotEmpty) property.code,
      property.typeAndPurposeLabel,
    ].join('  ·  ');

    return Scaffold(
      appBar: sellerAppBar(
        context,
        'Property details',
        actions: [
          IconButton(
            tooltip: 'Listing actions',
            icon: const Icon(Icons.more_horiz),
            onPressed: () =>
                ListingActions.show(context, property, fromDetails: true),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppSizes.radiusLarge),
            child: AspectRatio(
              aspectRatio: 2,
              child: PropertyImage(
                property.image,
                semanticLabel: property.title,
              ),
            ),
          ),
          if (property.images.length > 1) ...[
            const SizedBox(height: 8),
            SizedBox(
              height: 52,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: property.images.length - 1,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, i) => ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: PropertyImage(
                    property.images[i + 1],
                    width: 70,
                    height: 52,
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: Eyebrow(heading)),
              SellerStatusChip(seller.statusLabel(property)),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            property.title,
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              color: context.colors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            property.fullLocation,
            style: TextStyle(fontSize: 14, color: context.colors.textSecondary),
          ),
          const SizedBox(height: 10),
          Text(
            property.formattedPrice,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: context.colors.primary,
            ),
          ),
          const SizedBox(height: 14),
          SellerCard(
            child: Column(
              children: [
                InfoRow('Bedrooms / bathrooms', rooms),
                InfoRow('Property area', property.area),
                InfoRow(
                  'Full address',
                  property.address.isEmpty ? '—' : property.address,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const SectionTitle('About this home'),
          const SizedBox(height: 8),
          Text(
            property.description,
            style: TextStyle(
              fontSize: 14,
              height: 1.5,
              color: context.colors.textSecondary,
            ),
          ),
          if (property.features.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final f in property.features)
                  PillChip(
                    label: f,
                    background: context.colors.background,
                    foreground: context.colors.textSecondary,
                  ),
              ],
            ),
          ],
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(24, 10, 24, 12),
          decoration: BoxDecoration(
            color: context.colors.surface,
            border: Border(top: BorderSide(color: context.colors.border)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CustomButton(
                label: 'Manage availability',
                icon: Icons.tune,
                onPressed: () =>
                    ListingActions.show(context, property, fromDetails: true),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => SellerNav.editProperty(context, property),
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('Edit property'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
