import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/app_images.dart';
import '../../services/auth_service.dart';
import '../../utils/validators.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/square_icon_button.dart';
import 'widgets/auth_widgets.dart';
import '../../theme/app_palette.dart';

/// "Forgot Password?" screen.
///
/// Firebase Authentication e-mails a secure link for choosing a new password.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _sendResetLink() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    final error = await context.read<AuthService>().sendPasswordReset(
      _emailController.text,
    );
    if (!mounted) return;
    setState(() => _isLoading = false);

    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error), backgroundColor: context.colors.error),
      );
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        icon: Icon(
          Icons.mark_email_read_outlined,
          color: context.colors.primary,
          size: 40,
        ),
        title: const Text('Check your email'),
        content: Text(
          'If an account exists for ${_emailController.text.trim()}, '
          'we have sent a link to reset your password.\n\n'
          'Please check your inbox and spam folder.',
          textAlign: TextAlign.center,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
    if (mounted) Navigator.pop(context); // back to Login
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: SquareIconButton(
                icon: Icons.arrow_back,
                tooltip: 'Back',
                onPressed: () => Navigator.pop(context),
              ),
            ),
            const SizedBox(height: 24),
            Image.asset(AppImages.forgotPassword, height: 220),
            const SizedBox(height: 28),
            const AuthHeader(
              title: 'Forgot Password?',
              subtitle:
                  "Don't worry! Enter your registered email address and "
                  "we'll help you reset your password.",
            ),
            const SizedBox(height: 28),
            CustomTextField(
              controller: _emailController,
              hint: 'Email Address',
              icon: Icons.mail_outline,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              fillColor: authFieldFill(context),
              validator: Validators.email,
              onSubmitted: (_) => _sendResetLink(),
            ),
            const SizedBox(height: 24),
            CustomButton(
              label: 'Send Reset Link',
              isLoading: _isLoading,
              onPressed: _sendResetLink,
            ),
            const SizedBox(height: 48),
            AuthFooterLink(
              question: 'Remember your password?',
              action: 'Sign In',
              onTap: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }
}
