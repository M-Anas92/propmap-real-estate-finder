import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/property_model.dart';
import '../../services/chat_service.dart';
import '../../services/compare_service.dart';
import '../../services/favorites_service.dart';
import '../../services/profile_service.dart';
import '../chat/chat_screen.dart';
import '../../theme/app_theme.dart';
import '../seller/widgets/seller_ui.dart' show InfoBox, InfoTone;
import '../../widgets/animations.dart';
import '../../widgets/compare_button.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/square_icon_button.dart';
import 'widgets/contact_owner_sheet.dart';
import 'widgets/feature_grid.dart';
import 'widgets/property_gallery.dart';
import 'widgets/purchase_request_sheet.dart';
import 'widgets/spec_boxes.dart';
import '../../theme/app_palette.dart';

/// Full information about one property (Figma "Property details").
///
/// Opened on top of the main shell, so Back returns to the same tab.
class PropertyDetailsScreen extends StatelessWidget {
  final Property property;

  /// Photo tag of the card that was tapped (for the fly-in photo).
  final String? heroTag;

  const PropertyDetailsScreen({
    super.key,
    required this.property,
    this.heroTag,
  });

  @override
  Widget build(BuildContext context) {
    // Chat only for listings published by a seller account (the starter
    // listings have no seller).
    final canChat = context.watch<ChatService>().canChatAbout(property);
    return Scaffold(
      backgroundColor: context.colors.background,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        centerTitle: true,
        toolbarHeight: 64,
        leadingWidth: 72,
        leading: Padding(
          padding: const EdgeInsets.only(left: 24),
          child: Center(
            child: SquareIconButton(
              icon: Icons.arrow_back,
              tooltip: 'Back',
              onPressed: () => Navigator.pop(context),
            ),
          ),
        ),
        title: const Text(
          'Property Details',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        actions: [
          _CompareSquareButton(property: property),
          const SizedBox(width: 8),
          _FavoriteSquareButton(propertyId: property.id),
          const SizedBox(width: 24),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          PropertyGallery(
            images: property.images,
            title: property.title,
            heroTag: heroTag,
          ),
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSizes.screenPadding,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Each section slides up a moment after the one above it.
                FadeSlideIn(index: 1, child: _Summary(property: property)),
                const SizedBox(height: 20),
                FadeSlideIn(index: 2, child: SpecBoxes(property: property)),
                const SizedBox(height: 24),
                FadeSlideIn(
                  index: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _SectionTitle('About this home'),
                      const SizedBox(height: 10),
                      Text(
                        property.description,
                        style: TextStyle(
                          fontSize: 14,
                          color: context.colors.textSecondary,
                          height: 1.6,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                FadeSlideIn(
                  index: 4,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _SectionTitle('Features & amenities'),
                      const SizedBox(height: 12),
                      FeatureGrid(features: property.features),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                FadeSlideIn(index: 5, child: OwnerTile(property: property)),
              ],
            ),
          ),
        ],
      ),
      // Contact Owner stays fixed at the bottom while the page scrolls.
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: context.colors.surface,
          border: Border(top: BorderSide(color: context.colors.border)),
        ),
        child: SafeArea(
          minimum: const EdgeInsets.fromLTRB(24, 12, 24, 12),
          // The button rises from the bottom when the page opens.
          child: FadeSlideIn(
            index: 3,
            offset: const Offset(0, 40),
            child: !property.isAvailable
                ? _UnavailableBar(property: property)
                : Row(
                    children: [
                      if (canChat) ...[
                        _ChatButton(property: property),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        child: SizedBox(
                          height: 56,
                          child: OutlinedButton.icon(
                            onPressed: () =>
                                showContactOwnerSheet(context, property),
                            icon: const Icon(Icons.phone_outlined, size: 20),
                            // Shorter when the chat button needs the room.
                            label: Text(canChat ? 'Contact' : 'Contact Owner'),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: CustomButton(
                          label: property.isForRent ? 'Rent' : 'Buy',
                          icon: Icons.handshake_outlined,
                          onPressed: () =>
                              showPurchaseRequestSheet(context, property),
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

/// Square button that opens the chat with the listing's seller.
class _ChatButton extends StatelessWidget {
  final Property property;

  const _ChatButton({required this.property});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 56,
      height: 56,
      child: IconButton.filledTonal(
        tooltip: 'Chat with seller',
        style: IconButton.styleFrom(
          backgroundColor: context.colors.tint,
          foregroundColor: context.colors.primary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
          ),
        ),
        onPressed: () => openChat(
          context,
          () => context.read<ChatService>().openWithSeller(
            property,
            context.read<ProfileService>().profile.fullName,
          ),
        ),
        icon: const Icon(Icons.forum_outlined),
      ),
    );
  }
}

/// Shown instead of Contact Owner / Buy / Rent when the seller has marked
/// the listing Sold or Rented: the listing stays visible for reference.
class _UnavailableBar extends StatelessWidget {
  final Property property;

  const _UnavailableBar({required this.property});

  @override
  Widget build(BuildContext context) {
    final sold = property.status == PropertyStatus.sold;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        InfoBox(
          title: sold
              ? 'This property has been sold'
              : 'No longer available to rent',
          message: sold
              ? 'The listing is visible for reference but no longer accepts '
                    'purchase requests.'
              : 'The listing is visible for reference but no longer accepts '
                    'rental requests or inquiries.',
          tone: InfoTone.warning,
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          height: 50,
          child: FilledButton(
            onPressed: null, // disabled on purpose
            child: Text(
              sold
                  ? 'Purchase request unavailable'
                  : 'Rental request unavailable',
            ),
          ),
        ),
      ],
    );
  }
}

/// "HOUSE FOR SALE · Added 2 days ago", title, location, price.
class _Summary extends StatelessWidget {
  final Property property;

  const _Summary({required this.property});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                property.typeAndPurposeLabel,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                  color: context.colors.primary,
                ),
              ),
            ),
            Text(
              property.listedLabel,
              style: TextStyle(
                fontSize: 12,
                color: context.colors.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          property.title,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            color: context.colors.textPrimary,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Icon(
              Icons.location_on_outlined,
              size: 16,
              color: context.colors.textSecondary,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                property.fullLocation,
                style: TextStyle(
                  fontSize: 14,
                  color: context.colors.textSecondary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          property.formattedPrice,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: context.colors.primary,
          ),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;

  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: context.colors.textPrimary,
      ),
    );
  }
}

/// Square heart in the top-right corner (Figma). Watches favorites so it
/// always shows the current state.
/// Header button that adds/removes this property from the comparison.
class _CompareSquareButton extends StatelessWidget {
  final Property property;

  const _CompareSquareButton({required this.property});

  @override
  Widget build(BuildContext context) {
    final selected = context.watch<CompareService>().contains(property.id);
    return SquareIconButton(
      icon: selected ? Icons.check_box_outlined : Icons.compare_arrows,
      iconColor: context.colors.primary,
      tooltip: selected ? 'Remove from compare' : 'Add to compare',
      onPressed: () => toggleCompare(context, property),
    );
  }
}

class _FavoriteSquareButton extends StatelessWidget {
  final String propertyId;

  const _FavoriteSquareButton({required this.propertyId});

  @override
  Widget build(BuildContext context) {
    final favorites = context.watch<FavoritesService>();
    final isFavorite = favorites.isFavorite(propertyId);

    return SquareIconButton(
      icon: isFavorite ? Icons.favorite : Icons.favorite_border,
      iconColor: context.colors.primary,
      tooltip: isFavorite ? 'Remove from favorites' : 'Add to favorites',
      onPressed: () async {
        final added = await favorites.toggle(propertyId);
        if (!context.mounted) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                added ? 'Added to favorites' : 'Removed from favorites',
              ),
              duration: const Duration(seconds: 1),
            ),
          );
      },
    );
  }
}
