import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/profile_service.dart';
import '../../services/theme_service.dart';
import '../../theme/app_palette.dart';
import 'seller_profile_screen.dart';
import 'widgets/seller_ui.dart';

/// Seller settings (Figma 24): Light / Dark appearance and the account.
class SellerSettingsScreen extends StatelessWidget {
  const SellerSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeService>();
    final email = context.watch<ProfileService>().profile.email;

    Widget option(bool dark, IconData icon, String title, String subtitle) {
      final selected = theme.isDark == dark;
      return ListTile(
        onTap: () => theme.setDark(dark),
        leading: Icon(icon, color: context.colors.primary),
        title: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: context.colors.textPrimary,
          ),
        ),
        subtitle: Text(selected ? 'Current theme' : subtitle),
        trailing: Icon(
          selected ? Icons.check : Icons.radio_button_unchecked,
          color: selected ? context.colors.primary : context.colors.textMuted,
        ),
      );
    }

    return Scaffold(
      appBar: sellerAppBar(context, 'Settings'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
        children: [
          const PageTitle(
            'Settings',
            eyebrow: 'Seller  /  Preferences',
            subtitle: 'Manage appearance and your account.',
          ),
          const SizedBox(height: 20),
          const SectionTitle('Appearance'),
          const SizedBox(height: 8),
          SellerCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                option(
                  false,
                  Icons.light_mode_outlined,
                  'Light',
                  'Use the light colour palette',
                ),
                Divider(height: 1, color: context.colors.border),
                option(
                  true,
                  Icons.dark_mode_outlined,
                  'Dark',
                  'Use a darker colour palette',
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const InfoBox(
            title: 'Theme preference is saved',
            message:
                'Your light or dark setting stays the same when you switch '
                'panels or log out.',
          ),
          const SizedBox(height: 20),
          const SectionTitle('Account'),
          const SizedBox(height: 8),
          SellerCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                SettingsRow(
                  icon: Icons.person_outline,
                  title: 'Seller account',
                  subtitle: email,
                ),
                Divider(height: 1, color: context.colors.border),
                SettingsRow(
                  icon: Icons.logout,
                  title: 'Logout',
                  subtitle: 'Return to the account role screen',
                  onTap: () => confirmSellerLogout(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
