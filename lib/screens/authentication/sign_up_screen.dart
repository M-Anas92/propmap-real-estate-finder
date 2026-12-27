import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/app_images.dart';
import '../../models/user_model.dart';
import '../../routes/app_routes.dart';
import '../../services/auth_service.dart';
import '../../services/backend/auth_backend.dart';
import '../../services/profile_service.dart';
import '../../utils/validators.dart';
import '../../widgets/app_logo.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';
import 'widgets/auth_widgets.dart';
import '../../theme/app_palette.dart';

/// "Create Your Account" screen.
///
/// Creates a Firebase Authentication account, saves the profile (name,
/// email, phone) to Firestore, then opens the main app.
class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _acceptedTerms = false;
  bool _showTermsError = false;
  bool _isLoading = false;

  // Tap handlers for the two links inside the checkbox text.
  // Created once and disposed, as Flutter recommends.
  late final TapGestureRecognizer _termsTap = TapGestureRecognizer()
    ..onTap = () => _showTerms('Terms & Conditions');
  late final TapGestureRecognizer _privacyTap = TapGestureRecognizer()
    ..onTap = () => _showTerms('Privacy Policy');

  @override
  void dispose() {
    _termsTap.dispose();
    _privacyTap.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _createAccount() async {
    FocusScope.of(context).unfocus();
    final fieldsValid = _formKey.currentState!.validate();
    setState(() => _showTermsError = !_acceptedTerms);
    if (!fieldsValid || !_acceptedTerms) return;

    setState(() => _isLoading = true);
    final auth = context.read<AuthService>();
    final profileService = context.read<ProfileService>();

    final error = await auth.signUp(
      fullName: _nameController.text,
      email: _emailController.text,
      password: _passwordController.text,
    );
    if (!mounted) return;
    if (error != null) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error), backgroundColor: context.colors.error),
      );
      return;
    }
    await profileService.update(
      UserProfile(
        fullName: _nameController.text.trim(),
        email: _emailController.text.trim(),
        phone: _phoneController.text.trim(),
      ),
    );
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Welcome to PropMap, ${_nameController.text.trim()}!'),
      ),
    );
    AppRoutes.openHome(context);
  }

  void _showTerms(String title) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: const Text(
          'PropMap is a university semester project. Your account is managed '
          'by Firebase Authentication, and your name, phone number, favorites '
          'and enquiries are stored in PropMap\'s Firebase database. '
          'Your details are not sold or shared. Listings are sample data.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Align(alignment: Alignment.centerLeft, child: AppLogo()),
            const SizedBox(height: 28),
            const AuthHeader(
              title: 'Create Your Account',
              subtitle: "Join PropMap and discover properties you'll love.",
            ),
            const SizedBox(height: 20),
            CustomTextField(
              controller: _nameController,
              hint: 'Full Name',
              icon: Icons.person_outline,
              keyboardType: TextInputType.name,
              fillColor: authFieldFill(context),
              validator: Validators.fullName,
            ),
            const SizedBox(height: 12),
            CustomTextField(
              controller: _emailController,
              hint: 'Email Address',
              icon: Icons.mail_outline,
              keyboardType: TextInputType.emailAddress,
              fillColor: authFieldFill(context),
              validator: Validators.email,
            ),
            const SizedBox(height: 12),
            CustomTextField(
              controller: _phoneController,
              hint: 'Phone Number',
              icon: Icons.phone_outlined,
              keyboardType: TextInputType.phone,
              fillColor: authFieldFill(context),
              validator: Validators.phone,
            ),
            const SizedBox(height: 12),
            CustomTextField(
              controller: _passwordController,
              hint: 'Password',
              icon: Icons.lock_outline,
              isPassword: true,
              fillColor: authFieldFill(context),
              validator: Validators.newPassword,
            ),
            const SizedBox(height: 12),
            CustomTextField(
              controller: _confirmController,
              hint: 'Confirm Password',
              icon: Icons.lock_outline,
              isPassword: true,
              textInputAction: TextInputAction.done,
              fillColor: authFieldFill(context),
              validator: Validators.confirmPassword(
                () => _passwordController.text,
              ),
            ),
            const SizedBox(height: 8),
            _termsCheckbox(),
            if (_showTermsError)
              Padding(
                padding: EdgeInsets.only(left: 12, bottom: 4),
                child: Text(
                  'Please accept the Terms & Conditions to continue',
                  style: TextStyle(fontSize: 12, color: context.colors.error),
                ),
              ),
            const SizedBox(height: 12),
            CustomButton(
              label: 'Create Account',
              isLoading: _isLoading,
              onPressed: _createAccount,
            ),
            const SizedBox(height: 20),
            const OrDivider(),
            const SizedBox(height: 20),
            const SocialButton(
              label: 'Google Sign Up',
              logoAsset: AppImages.googleLogo,
              provider: SocialProvider.google,
            ),
            const SizedBox(height: 12),
            const SocialButton(
              label: 'Facebook Sign Up',
              logoAsset: AppImages.facebookLogo,
              provider: SocialProvider.facebook,
            ),
            const SizedBox(height: 12),
            AuthFooterLink(
              question: 'Already have an account?',
              action: 'Sign In',
              // Sign Up is opened from Login, so going back returns there.
              onTap: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _termsCheckbox() {
    final linkStyle = TextStyle(
      color: context.colors.primary,
      fontWeight: FontWeight.w600,
    );
    return Row(
      children: [
        Checkbox(
          value: _acceptedTerms,
          activeColor: context.colors.primary,
          side: BorderSide(
            color: _showTermsError
                ? context.colors.error
                : context.colors.textMuted,
          ),
          onChanged: (value) => setState(() {
            _acceptedTerms = value ?? false;
            if (_acceptedTerms) _showTermsError = false;
          }),
        ),
        Expanded(
          child: Text.rich(
            TextSpan(
              style: TextStyle(
                fontSize: 13,
                color: context.colors.textSecondary,
              ),
              children: [
                const TextSpan(text: 'I agree to the '),
                TextSpan(
                  text: 'Terms & Conditions',
                  style: linkStyle,
                  recognizer: _termsTap,
                ),
                const TextSpan(text: ' and '),
                TextSpan(
                  text: 'Privacy Policy',
                  style: linkStyle,
                  recognizer: _privacyTap,
                ),
                const TextSpan(text: '.'),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
