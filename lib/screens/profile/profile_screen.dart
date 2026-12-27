import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../routes/app_routes.dart';
import '../../services/auth_service.dart';
import '../../services/compare_service.dart';
import '../../services/inquiry_service.dart';
import '../../services/profile_service.dart';
import '../../services/purchase_request_service.dart';
import '../../services/recently_viewed_service.dart';
import '../../services/theme_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/animations.dart';
import '../../widgets/app_logo.dart';
import '../../widgets/tab_header.dart';
import 'edit_profile_screen.dart';
import '../../theme/app_palette.dart';

/// "My Profile" tab (Figma): avatar, name, email, Edit Profile,
/// personal information, Settings (notifications, About) and Logout.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  // Used by the header icon to scroll down to the Settings card.
  final _settingsKey = GlobalKey();

  void _openEditProfile() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const EditProfileScreen()),
    );
  }

  void _scrollToSettings() {
    final settingsContext = _settingsKey.currentContext;
    if (settingsContext != null) {
      Scrollable.ensureVisible(
        settingsContext,
        duration: const Duration(milliseconds: 400),
        alignment: 0.2,
      );
    }
  }

  void _showAbout() {
    // Flutter's built-in About dialog (also lists open-source licenses).
    showAboutDialog(
      context: context,
      applicationName: 'PropMap – Real Estate Finder',
      applicationVersion: 'Version 1.0.0',
      applicationIcon: const AppLogo(iconSize: 40, showName: false),
      children: const [
        SizedBox(height: 8),
        Text(
          'PropMap helps you find homes, apartments and plots to buy or rent '
          'across Pakistan.\n\n'
          'Semester project – Mobile Application Development, UET Taxila.\n\n'
          'Accounts use Firebase Authentication. Your profile, favorites and '
          'enquiries are saved in Cloud Firestore. Listings are sample data.',
        ),
      ],
    );
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text(
          'You will need to sign in again. Your profile and favorites stay saved in your account.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: context.colors.error),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    await context.read<AuthService>().logout();
    if (!mounted) return;
    // Back to the role screen, so the next sign-in can pick Buyer or Seller.
    Navigator.pushNamedAndRemoveUntil(context, AppRoutes.role, (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final profileService = context.watch<ProfileService>();
    final profile = profileService.profile;

    return Column(
      children: [
        TabHeader(
          title: 'My Profile',
          action: IconButton(
            tooltip: 'Settings',
            icon: Icon(Icons.tune, color: context.colors.primary),
            onPressed: _scrollToSettings,
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              24,
              20,
              24,
              AppSizes.navBarClearance,
            ),
            children: [
              FadeSlideIn(
                index: 0,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: context.colors.tint,
                      shape: BoxShape.circle,
                    ),
                    child: CircleAvatar(
                      radius: 40,
                      backgroundColor: context.colors.primary,
                      child: Text(
                        profile.initials,
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                          color: context.colors.onPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              FadeSlideIn(
                index: 1,
                child: Text(
                  profile.fullName,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: context.colors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              FadeSlideIn(
                index: 2,
                child: Text(
                  profile.email,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: context.colors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              FadeSlideIn(
                index: 3,
                child: Center(
                  child: FilledButton.icon(
                    onPressed: _openEditProfile,
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Edit Profile'),
                    style: FilledButton.styleFrom(
                      backgroundColor: context.colors.tint,
                      foregroundColor: context.colors.primary,
                      shape: const StadiumBorder(),
                      textStyle: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              FadeSlideIn(
                index: 4,
                child: const _SectionTitle('Personal information'),
              ),
              const SizedBox(height: 12),
              FadeSlideIn(
                index: 5,
                child: _InfoField(
                  label: 'Full name',
                  icon: Icons.person_outline,
                  value: profile.fullName,
                ),
              ),
              FadeSlideIn(
                index: 6,
                child: _InfoField(
                  label: 'Email address',
                  icon: Icons.mail_outline,
                  value: profile.email,
                ),
              ),
              FadeSlideIn(
                index: 7,
                child: _InfoField(
                  label: 'Phone number',
                  icon: Icons.phone_outlined,
                  value: profile.phone.isEmpty
                      ? 'Not added yet'
                      : profile.phone,
                ),
              ),
              const SizedBox(height: 12),
              const FadeSlideIn(index: 8, child: _SectionTitle('My activity')),
              const SizedBox(height: 12),
              const FadeSlideIn(index: 8, child: _ActivityCard()),
              const SizedBox(height: 24),
              FadeSlideIn(
                index: 8,
                child: _SectionTitle('Settings', key: _settingsKey),
              ),
              const SizedBox(height: 12),
              FadeSlideIn(
                index: 9,
                child: _Card(
                  children: [
                    SwitchListTile(
                      secondary: Icon(
                        Icons.notifications_none,
                        color: context.colors.primary,
                      ),
                      title: const Text('Notifications'),
                      subtitle: const Text('Saved to your account'),
                      value: profileService.notificationsEnabled,
                      activeThumbColor: context.colors.onPrimary,
                      activeTrackColor: context.colors.primary,
                      onChanged: profileService.setNotificationsEnabled,
                    ),
                    const Divider(height: 1, indent: 16, endIndent: 16),
                    SwitchListTile(
                      secondary: Icon(
                        context.isDarkMode
                            ? Icons.dark_mode_outlined
                            : Icons.light_mode_outlined,
                        color: context.colors.primary,
                      ),
                      title: const Text('Dark mode'),
                      subtitle: const Text('Saved on this phone'),
                      value: context.watch<ThemeService>().isDark,
                      activeThumbColor: context.colors.onPrimary,
                      activeTrackColor: context.colors.primary,
                      onChanged: context.read<ThemeService>().setDark,
                    ),
                    const Divider(height: 1, indent: 16, endIndent: 16),
                    ListTile(
                      leading: Icon(
                        Icons.info_outline,
                        color: context.colors.primary,
                      ),
                      title: const Text('About PropMap'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: _showAbout,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              FadeSlideIn(
                index: 10,
                child: _Card(
                  children: [
                    ListTile(
                      leading: Icon(Icons.logout, color: context.colors.error),
                      title: Text(
                        'Logout',
                        style: TextStyle(
                          color: context.colors.error,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      onTap: _confirmLogout,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;

  const _SectionTitle(this.text, {super.key});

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

/// Read-only field that looks like the Figma inputs (label above, icon + value).
class _InfoField extends StatelessWidget {
  final String label;
  final IconData icon;
  final String value;

  const _InfoField({
    required this.label,
    required this.icon,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: context.colors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            height: 50,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: context.colors.surface,
              borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
              border: Border.all(color: context.colors.border),
            ),
            child: Row(
              children: [
                Icon(icon, size: 20, color: context.colors.textSecondary),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    value,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      color: context.colors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Rounded white card holding settings rows.
class _Card extends StatelessWidget {
  final List<Widget> children;

  const _Card({required this.children});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        side: BorderSide(color: context.colors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }
}

/// Links to the user's inquiries, requests, viewing history and
/// comparison, each with a live count.
class _ActivityCard extends StatelessWidget {
  const _ActivityCard();

  @override
  Widget build(BuildContext context) {
    final inquiries = context.watch<InquiryService>().inquiries.length;
    final requests = context
        .watch<PurchaseRequestService>()
        .requests
        .where((r) => r.isActive)
        .length;
    final viewed = context.watch<RecentlyViewedService>().properties.length;
    final compared = context.watch<CompareService>().count;

    Widget tile(
      IconData icon,
      String title,
      String subtitle,
      VoidCallback onTap,
    ) => ListTile(
      leading: Icon(icon, color: context.colors.primary),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );

    String count(int n, String one, String many) =>
        n == 1 ? '1 $one' : '$n $many';

    return _Card(
      children: [
        tile(
          Icons.mark_email_read_outlined,
          'My Inquiries',
          count(inquiries, 'inquiry', 'inquiries'),
          () => AppRoutes.openMyInquiries(context),
        ),
        const Divider(height: 1, indent: 16, endIndent: 16),
        tile(
          Icons.receipt_long_outlined,
          'My Requests',
          '${count(requests, 'request', 'requests')} pending · '
              'no payment taken',
          () => AppRoutes.openMyRequests(context),
        ),
        const Divider(height: 1, indent: 16, endIndent: 16),
        tile(
          Icons.history,
          'Recently Viewed',
          count(viewed, 'property', 'properties'),
          () => AppRoutes.openRecentlyViewed(context),
        ),
        const Divider(height: 1, indent: 16, endIndent: 16),
        tile(
          Icons.compare_arrows,
          'Compare Properties',
          '$compared of 3 selected',
          () => AppRoutes.openCompare(context),
        ),
      ],
    );
  }
}
