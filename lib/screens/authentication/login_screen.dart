import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/app_images.dart';
import '../../routes/app_routes.dart';
import '../../services/auth_service.dart';
import '../../services/backend/auth_backend.dart';
import '../../utils/validators.dart';
import '../../widgets/app_logo.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';
import 'widgets/auth_widgets.dart';
import '../../theme/app_palette.dart';

/// "Welcome Back!" sign-in screen (Firebase Authentication).
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // The form key lets us validate all fields at once.
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    // Controllers must be disposed to free memory.
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    FocusScope.of(context).unfocus(); // hide the keyboard
    if (!_formKey.currentState!.validate()) return; // show field errors

    setState(() => _isLoading = true);
    final error = await context.read<AuthService>().signIn(
      email: _emailController.text,
      password: _passwordController.text,
    );
    if (!mounted) return;
    setState(() => _isLoading = false);

    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error), backgroundColor: context.colors.error),
      );
      return;
    }
    // Remove all previous screens so Back doesn't return to Login.
    AppRoutes.openHome(context);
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
            const SizedBox(height: 56),
            const AuthHeader(
              title: 'Welcome Back!',
              subtitle: 'Sign in to continue finding your perfect home.',
            ),
            const SizedBox(height: 28),
            CustomTextField(
              controller: _emailController,
              hint: 'Email',
              icon: Icons.mail_outline,
              keyboardType: TextInputType.emailAddress,
              fillColor: authFieldFill(context),
              validator: Validators.email,
            ),
            const SizedBox(height: 16),
            CustomTextField(
              controller: _passwordController,
              hint: 'Password',
              icon: Icons.lock_outline,
              isPassword: true,
              textInputAction: TextInputAction.done,
              fillColor: authFieldFill(context),
              validator: Validators.loginPassword,
              onSubmitted: (_) => _signIn(),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () =>
                    Navigator.pushNamed(context, AppRoutes.forgotPassword),
                child: const Text('Forgot Password?'),
              ),
            ),
            const SizedBox(height: 16),
            CustomButton(
              label: 'Sign In',
              isLoading: _isLoading,
              onPressed: _signIn,
            ),
            const SizedBox(height: 24),
            const OrDivider(),
            const SizedBox(height: 24),
            const SocialButton(
              label: 'Continue with Google',
              logoAsset: AppImages.googleLogo,
              provider: SocialProvider.google,
            ),
            const SizedBox(height: 12),
            const SocialButton(
              label: 'Continue with Facebook',
              logoAsset: AppImages.facebookLogo,
              provider: SocialProvider.facebook,
            ),
            const SizedBox(height: 20),
            AuthFooterLink(
              question: "Don't have an account?",
              action: 'Sign Up',
              onTap: () => Navigator.pushNamed(context, AppRoutes.signUp),
            ),
          ],
        ),
      ),
    );
  }
}
