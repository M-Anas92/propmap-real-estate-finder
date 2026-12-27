import 'package:flutter/material.dart';

import '../theme/app_palette.dart';

/// A rounded input with an icon, matching the Figma text fields.
///
/// Set [isPassword] to get a hidden field with a show/hide eye button.
/// Pass a [validator] to show error messages when the form is validated.
class CustomTextField extends StatefulWidget {
  final TextEditingController? controller;
  final String hint;
  final IconData? icon;
  final bool isPassword;
  final TextInputType keyboardType;
  final TextInputAction textInputAction;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  /// Background colour. Auth screens (white page) use a light grey fill;
  /// leave null for the theme default (white) on grey pages.
  final Color? fillColor;

  /// false shows the value greyed out and read-only.
  final bool enabled;

  const CustomTextField({
    super.key,
    this.controller,
    required this.hint,
    this.icon,
    this.isPassword = false,
    this.keyboardType = TextInputType.text,
    this.textInputAction = TextInputAction.next,
    this.validator,
    this.onChanged,
    this.onSubmitted,
    this.fillColor,
    this.enabled = true,
  });

  @override
  State<CustomTextField> createState() => _CustomTextFieldState();
}

class _CustomTextFieldState extends State<CustomTextField> {
  // Stateful because the password visibility changes when the eye is tapped.
  late bool _obscure = widget.isPassword;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      enabled: widget.enabled,
      controller: widget.controller,
      obscureText: _obscure,
      keyboardType: widget.keyboardType,
      textInputAction: widget.textInputAction,
      validator: widget.validator,
      onChanged: widget.onChanged,
      onFieldSubmitted: widget.onSubmitted,
      style: TextStyle(fontSize: 15, color: context.colors.textPrimary),
      decoration: InputDecoration(
        hintText: widget.hint,
        fillColor: widget.fillColor,
        prefixIcon: widget.icon == null ? null : Icon(widget.icon, size: 22),
        suffixIcon: widget.isPassword
            ? IconButton(
                tooltip: _obscure ? 'Show password' : 'Hide password',
                icon: Icon(
                  _obscure
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
                onPressed: () => setState(() => _obscure = !_obscure),
              )
            : null,
      ),
    );
  }
}
