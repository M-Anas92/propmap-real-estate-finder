import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../routes/app_routes.dart';
import '../../services/role_service.dart';
import '../../theme/app_motion.dart';
import '../../theme/app_palette.dart';
import '../../theme/app_theme.dart';
import '../../widgets/animations.dart';
import '../../widgets/custom_button.dart';
import '../seller/widgets/seller_ui.dart';

/// "How will you use PropMap?" – shown after onboarding and before
/// Login / Sign Up (Figma: Account setup, step 2).
///
/// The user picks Buyer or Seller, then signs in as usual. After sign-in a
/// buyer opens the normal app and a seller opens the Seller panel.
class RoleSelectionScreen extends StatefulWidget {
  const RoleSelectionScreen({super.key});

  @override
  State<RoleSelectionScreen> createState() => _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends State<RoleSelectionScreen> {
  late AccountRole _role = context.read<RoleService>().role;

  Future<void> _continue() async {
    await context.read<RoleService>().setRole(_role);
    if (!mounted) return;
    Navigator.pushNamed(context, AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            PanelHeader(chip: '${_role.label} panel'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                children: [
                  const FadeSlideIn(
                    child: PageTitle(
                      'How will you use PropMap?',
                      eyebrow: 'Account setup  /  Step 2',
                      subtitle:
                          'Choose an account role to open the right panel.',
                    ),
                  ),
                  const SizedBox(height: 18),
                  FadeSlideIn(
                    index: 1,
                    child: _RoleCard(
                      icon: Icons.search,
                      title: 'Buyer',
                      subtitle: 'Search homes, save favorites and make offers.',
                      selected: _role == AccountRole.buyer,
                      onTap: () => setState(() => _role = AccountRole.buyer),
                    ),
                  ),
                  const SizedBox(height: 16),
                  FadeSlideIn(
                    index: 2,
                    child: _RoleCard(
                      icon: Icons.home_outlined,
                      title: 'Seller',
                      subtitle:
                          'Publish listings and manage inquiries and offers.',
                      selected: _role == AccountRole.seller,
                      onTap: () => setState(() => _role = AccountRole.seller),
                    ),
                  ),
                  const SizedBox(height: 16),
                  FadeSlideIn(
                    index: 3,
                    child: const InfoBox(
                      title: 'Your PropMap account',
                      message:
                          'Your role is saved on this device. Next, sign in '
                          'or create an account – the same account works '
                          'in both panels.',
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(24, 10, 24, 16),
              decoration: BoxDecoration(
                color: context.colors.surface,
                border: Border(top: BorderSide(color: context.colors.border)),
              ),
              child: CustomButton(
                label: 'Continue as ${_role.label}',
                onPressed: _continue,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  const _RoleCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      selected: selected,
      button: true,
      child: PressableScale(
        child: Material(
          color: selected
              ? (context.isDarkMode ? colors.tint : const Color(0xFFEEF7F1))
              : colors.surface,
          borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
            child: AnimatedContainer(
              duration: AppMotion.fast,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
                border: Border.all(
                  color: selected ? colors.primary : colors.border,
                  width: selected ? 1.5 : 1,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: colors.tint,
                      borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
                    ),
                    child: Icon(icon, color: colors.primary),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: colors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          subtitle,
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.35,
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    selected ? Icons.check : Icons.radio_button_unchecked,
                    color: selected ? colors.primary : colors.textMuted,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
