import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../routes/app_routes.dart';
import '../../../services/auth_service.dart';
import '../../../services/backend/auth_backend.dart';
import '../../../widgets/animations.dart';
import '../../../theme/app_palette.dart';

/// Light grey used inside auth text fields (the page itself is white);
/// a dark fill in Dark Mode.
Color authFieldFill(BuildContext context) => context.colors.background;

/// Page layout shared by Login, Sign Up and Forgot Password:
/// white background with a soft green glow in the top-left corner (Figma),
/// scrollable so the keyboard never hides the fields.
class AuthScaffold extends StatelessWidget {
  final Widget child;

  const AuthScaffold({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.surface,
      body: Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: Alignment.topLeft,
            radius: 0.9,
            colors: [context.colors.heroTint, context.colors.surface],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(28, 20, 28, 24),
            // The whole form glides up gently when the screen opens.
            child: FadeSlideIn(child: child),
          ),
        ),
      ),
    );
  }
}

/// Outlined "Continue with Google / Facebook" button.
///
/// Signs in through Firebase Authentication. Android and iOS open a secure
/// Google/Facebook page; Web opens a pop-up. If the provider is not turned on
/// in the Firebase project, the user sees a clear message instead.
class SocialButton extends StatefulWidget {
  final String label;
  final String logoAsset;
  final SocialProvider provider;

  const SocialButton({
    super.key,
    required this.label,
    required this.logoAsset,
    required this.provider,
  });

  @override
  State<SocialButton> createState() => _SocialButtonState();
}

class _SocialButtonState extends State<SocialButton> {
  bool _isLoading = false;

  Future<void> _signIn() async {
    setState(() => _isLoading = true);
    final error = await context.read<AuthService>().signInWithProvider(
      widget.provider,
    );
    if (!mounted) return;
    setState(() => _isLoading = false);

    if (error != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    AppRoutes.openHome(context);
  }

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: _isLoading ? null : _signIn,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_isLoading)
            SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: context.colors.primary,
              ),
            )
          else
            Image.asset(widget.logoAsset, width: 20, height: 20),
          const SizedBox(width: 12),
          // Flexible + ellipsis: never overflows on narrow screens or
          // when the user has a large system font size.
          Flexible(child: Text(widget.label, overflow: TextOverflow.ellipsis)),
        ],
      ),
    );
  }
}

/// ———— OR ———— divider between the main button and social buttons.
class OrDivider extends StatelessWidget {
  const OrDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Divider(color: context.colors.border)),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            'OR',
            style: TextStyle(fontSize: 12, color: context.colors.textMuted),
          ),
        ),
        Expanded(child: Divider(color: context.colors.border)),
      ],
    );
  }
}

/// "Don't have an account? Sign Up" style footer.
class AuthFooterLink extends StatelessWidget {
  final String question;
  final String action;
  final VoidCallback onTap;

  const AuthFooterLink({
    super.key,
    required this.question,
    required this.action,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // Wrap moves the link to a second line if both don't fit on one.
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          question,
          style: TextStyle(fontSize: 14, color: context.colors.textSecondary),
        ),
        TextButton(
          onPressed: onTap,
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            minimumSize: const Size(0, 36),
          ),
          child: Text(action),
        ),
      ],
    );
  }
}

/// Big title + grey subtitle at the top of each auth screen.
class AuthHeader extends StatelessWidget {
  final String title;
  final String subtitle;

  const AuthHeader({super.key, required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 8),
        Text(
          subtitle,
          style: TextStyle(
            fontSize: 15,
            color: context.colors.textSecondary,
            height: 1.5,
          ),
        ),
      ],
    );
  }
}
