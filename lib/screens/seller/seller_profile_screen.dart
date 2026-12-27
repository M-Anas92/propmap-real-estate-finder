import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../routes/app_routes.dart';
import '../../services/auth_service.dart';
import '../../services/profile_service.dart';
import '../../services/seller_service.dart';
import '../../services/theme_service.dart';
import '../../theme/app_palette.dart';
import '../../theme/app_theme.dart';
import '../../widgets/animations.dart';
import 'seller_edit_profile_screen.dart';
import 'seller_navigation.dart';
import 'seller_settings_screen.dart';
import 'widgets/seller_cards.dart';
import 'widgets/seller_ui.dart';

/// Seller panel → Profile (Figma 22): photo, seller ID, personal
/// information, Settings / Appearance and Logout.
class SellerProfileScreen extends StatelessWidget {
  const SellerProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ProfileService>().profile;
    final code = context.watch<SellerService>().sellerCode;
    final dark = context.watch<ThemeService>().isDark;

    return Scaffold(
      appBar: sellerAppBar(
        context,
        'Seller profile',
        showBack: false,
        actions: [
          IconButton(
            tooltip: 'Settings',
            icon: Icon(Icons.tune, color: context.colors.primary),
            onPressed: () =>
                SellerNav.push(context, const SellerSettingsScreen()),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          24,
          20,
          24,
          AppSizes.navBarClearance,
        ),
        children: [
          FadeSlideIn(
            child: SellerCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const SellerAvatar(size: 76),
                  const SizedBox(height: 10),
                  PillChip(label: 'Seller · $code'),
                  const SizedBox(height: 8),
                  Text(
                    profile.fullName.isEmpty
                        ? 'PropMap seller'
                        : profile.fullName,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: context.colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    profile.email,
                    style: TextStyle(color: context.colors.textSecondary),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.tonalIcon(
                    onPressed: () => SellerNav.push(
                      context,
                      const SellerEditProfileScreen(),
                    ),
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Edit Profile'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          const SectionTitle('Personal information'),
          const SizedBox(height: 8),
          SellerCard(
            child: Column(
              children: [
                InfoRow('Full name', profile.fullName),
                InfoRow('Email address', profile.email),
                InfoRow(
                  'Phone number',
                  profile.phone.isEmpty ? 'Not added' : profile.phone,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const SectionTitle('Preferences'),
          const SizedBox(height: 8),
          SellerCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                SettingsRow(
                  icon: Icons.tune,
                  title: 'Settings',
                  subtitle: 'Theme and account',
                  onTap: () =>
                      SellerNav.push(context, const SellerSettingsScreen()),
                ),
                Divider(height: 1, color: context.colors.border),
                SettingsRow(
                  icon: dark
                      ? Icons.dark_mode_outlined
                      : Icons.light_mode_outlined,
                  title: 'Appearance',
                  subtitle: dark ? 'Dark mode' : 'Light mode',
                  onTap: () => context.read<ThemeService>().setDark(!dark),
                  trailing: Switch(
                    value: dark,
                    onChanged: (v) => context.read<ThemeService>().setDark(v),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () => confirmSellerLogout(context),
            icon: Icon(Icons.logout, color: context.colors.error, size: 18),
            label: Text(
              'Logout',
              style: TextStyle(color: context.colors.error),
            ),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(50),
            ),
          ),
        ],
      ),
    );
  }
}

/// A row in the Preferences / Account cards.
class SettingsRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final Widget? trailing;

  const SettingsRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: context.colors.tint,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 18, color: context.colors.primary),
      ),
      title: Text(
        title,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: context.colors.textPrimary,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(fontSize: 12, color: context.colors.textSecondary),
      ),
      trailing:
          trailing ??
          (onTap == null
              ? null
              : Icon(Icons.chevron_right, color: context.colors.textMuted)),
    );
  }
}

/// "Log out?" sheet (Figma 26). Signing out returns to the role screen, so
/// the next person can choose Buyer or Seller before signing in.
Future<void> confirmSellerLogout(BuildContext context) async {
  final ok = await showModalBottomSheet<bool>(
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Log out of the Seller panel?',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: context.colors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            const InfoBox(
              title: 'Your listings stay published',
              message:
                  'Listings, inquiries and requests are saved in your account. '
                  'Sign in again to manage them.',
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context, false),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 50),
                    ),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 50),
                      backgroundColor: const Color(0xFFB91C1C),
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('Logout'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
  if (ok != true || !context.mounted) return;
  final navigator = Navigator.of(context);
  await context.read<AuthService>().logout();
  navigator.pushNamedAndRemoveUntil(AppRoutes.role, (_) => false);
}
