import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/profile_service.dart';
import '../../services/property_service.dart';
import '../../services/seller_service.dart';
import '../../theme/app_palette.dart';
import '../../theme/app_theme.dart';
import '../../widgets/animations.dart';
import '../../widgets/custom_button.dart';
import 'seller_navigation.dart';
import 'seller_shell.dart';
import 'widgets/seller_cards.dart';
import 'widgets/seller_ui.dart';

/// Seller panel → Overview: welcome card, listing counts, quick actions and
/// the latest purchase requests (Figma 02 / 25).
class SellerDashboardScreen extends StatelessWidget {
  const SellerDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final seller = context.watch<SellerService>();
    final listingsStatus = context.watch<PropertyService>().status;
    final tabs = context.read<SellerTabs>();
    final recent = seller.requests.take(3).toList();
    final inquiries = seller.inquiries.length;

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          const PanelHeader(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => Future.wait([
                context.read<PropertyService>().load(),
                seller.reload(),
              ]),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  24,
                  16,
                  24,
                  AppSizes.navBarClearance,
                ),
                children: [
                  const FadeSlideIn(child: _WelcomeCard()),
                  const SizedBox(height: 20),
                  const SectionTitle('Listing overview'),
                  const SizedBox(height: 10),
                  if (listingsStatus == LoadStatus.error)
                    const InfoBox(
                      title: 'Could not load your listings',
                      message: 'Check your internet and pull down to retry.',
                      tone: InfoTone.danger,
                    )
                  else
                    Row(
                      children: [
                        _StatTile(
                          value: seller.count(ListingFilter.all),
                          label: 'Total',
                        ),
                        const SizedBox(width: 8),
                        _StatTile(
                          value: seller.count(ListingFilter.active),
                          label: 'Active',
                        ),
                        const SizedBox(width: 8),
                        _StatTile(
                          value: seller.count(ListingFilter.underOffer),
                          label: 'Pending¹',
                        ),
                        const SizedBox(width: 8),
                        _StatTile(
                          value:
                              seller.count(ListingFilter.sold) +
                              seller.count(ListingFilter.rented),
                          label: 'Sold/Rented',
                        ),
                      ],
                    ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '¹ Pending = Under Offer',
                          style: TextStyle(
                            fontSize: 11,
                            color: context.colors.textSecondary,
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: () => tabs.goTo(SellerTabs.inquiries),
                        child: Text(
                          '$inquiries buyer ${inquiries == 1 ? 'inquiry' : 'inquiries'}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: context.colors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const SectionTitle('Quick actions'),
                  const SizedBox(height: 10),
                  CustomButton(
                    label: 'Add Property',
                    icon: Icons.add,
                    onPressed: () => SellerNav.addProperty(context),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _QuickAction(
                        icon: Icons.grid_view_outlined,
                        label: 'My Properties',
                        onTap: () => tabs.goTo(SellerTabs.listings),
                      ),
                      const SizedBox(width: 10),
                      _QuickAction(
                        icon: Icons.chat_bubble_outline,
                        label: 'Buyer Inquiries',
                        onTap: () => tabs.goTo(SellerTabs.inquiries),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _QuickAction(
                        icon: Icons.description_outlined,
                        label: 'Purchase Requests',
                        onTap: () => tabs.goTo(SellerTabs.requests),
                      ),
                      const SizedBox(width: 10),
                      _QuickAction(
                        icon: Icons.person_outline,
                        label: 'Seller Profile',
                        onTap: () => tabs.goTo(SellerTabs.profile),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  SectionTitle(
                    'Recent purchase requests',
                    actionLabel: 'View all',
                    onAction: () => tabs.goTo(SellerTabs.requests),
                  ),
                  const SizedBox(height: 8),
                  if (recent.isEmpty)
                    const InfoBox(
                      title: 'No purchase requests yet',
                      message:
                          'When a buyer taps Buy or Rent on one of your '
                          'listings, the request appears here.',
                    )
                  else
                    for (final request in recent)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: RequestCard(
                          request: request,
                          compact: true,
                          onTap: () => SellerNav.request(context, request),
                        ),
                      ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WelcomeCard extends StatelessWidget {
  const _WelcomeCard();

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ProfileService>().profile;
    final code = context.watch<SellerService>().sellerCode;
    const white = Colors.white;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
        color: const Color(0xFF14532D),
        borderRadius: BorderRadius.circular(AppSizes.radiusLarge),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const SellerAvatar(size: 46),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Long names shrink to fit instead of being cut off.
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Welcome back, ${profile.firstName}',
                        maxLines: 1,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: white,
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${profile.fullName.isEmpty ? 'PropMap user' : profile.fullName} · Seller',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: white.withValues(alpha: 0.8),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              const Text(
                'SELLER WORKSPACE',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                  color: white,
                ),
              ),
              const Spacer(),
              Text(
                code,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: white,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final int value;
  final String label;

  const _StatTile({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
          border: Border.all(color: context.colors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$value',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: context.colors.primary,
              ),
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 11,
                  color: context.colors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _QuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: OutlinedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 18),
        label: FittedBox(fit: BoxFit.scaleDown, child: Text(label)),
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 46),
          padding: const EdgeInsets.symmetric(horizontal: 8),
        ),
      ),
    );
  }
}
