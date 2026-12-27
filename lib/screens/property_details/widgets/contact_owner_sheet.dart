import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../models/property_model.dart';
import '../../../models/user_model.dart';
import '../../../routes/app_routes.dart';
import '../../../services/inquiry_service.dart';
import '../../../services/profile_service.dart';
import '../../../theme/app_palette.dart';
import '../../../utils/validators.dart';
import '../../../widgets/custom_button.dart';
import '../../../widgets/property_summary_tile.dart';
import 'feature_grid.dart';

/// Opens the Contact Owner bottom sheet.
///
/// Shows the property and the owner (sample listing data), lets the user
/// copy the number, and saves an inquiry to the user's PropMap account
/// (Profile → My Inquiries). Owners are sample data, so the app never says
/// the message was delivered to a real person.
Future<void> showContactOwnerSheet(BuildContext context, Property property) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true, // lets the sheet move up above the keyboard
    showDragHandle: true,
    builder: (_) => _ContactOwnerSheet(property: property),
  );
}

/// Message placed in the form when it opens (from the project brief).
const String defaultInquiryMessage =
    'Hello, I am interested in this property. Please provide more information.';

class _ContactOwnerSheet extends StatefulWidget {
  final Property property;

  const _ContactOwnerSheet({required this.property});

  @override
  State<_ContactOwnerSheet> createState() => _ContactOwnerSheetState();
}

class _ContactOwnerSheetState extends State<_ContactOwnerSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _messageController = TextEditingController(text: defaultInquiryMessage);
  bool _isSending = false;
  bool _submitted = false; // shows the success view

  @override
  void initState() {
    super.initState();
    // Save typing: start with the details from the user's profile.
    final profile = context.read<ProfileService>().profile;
    _nameController.text = profile.fullName;
    _emailController.text = profile.email;
    _phoneController.text = profile.phone;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _copyNumber() async {
    await Clipboard.setData(ClipboardData(text: widget.property.ownerPhone));
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Phone number copied')));
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _isSending = true);

    try {
      await context.read<InquiryService>().submit(
        property: widget.property,
        sender: UserProfile(
          fullName: _nameController.text.trim(),
          email: _emailController.text.trim(),
          phone: _phoneController.text.trim(),
        ),
        message: _messageController.text,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSending = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Could not save your inquiry. Please check your internet '
            'connection.',
          ),
        ),
      );
      return;
    }
    if (!mounted) return;
    // Clear the form after a successful submission, then show success.
    _formKey.currentState?.reset();
    _nameController.clear();
    _emailController.clear();
    _phoneController.clear();
    _messageController.clear();
    setState(() {
      _isSending = false;
      _submitted = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      // Pushes the sheet above the on-screen keyboard.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: _submitted ? _successView(context) : _formView(context),
        ),
      ),
    );
  }

  Widget _successView(BuildContext context) {
    final colors = context.colors;
    return Column(
      key: const ValueKey('success'),
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 8),
        CircleAvatar(
          radius: 34,
          backgroundColor: colors.tint,
          child: Icon(Icons.check_rounded, size: 40, color: colors.primary),
        ),
        const SizedBox(height: 16),
        Text(
          'Inquiry submitted',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: colors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Your inquiry about "${widget.property.title}" is saved in your '
          'account with the status "Submitted". This listing\'s owner is '
          'sample data, so you will not receive a reply.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14, color: colors.textSecondary),
        ),
        const SizedBox(height: 24),
        CustomButton(
          label: 'View My Inquiries',
          icon: Icons.mark_email_read_outlined,
          onPressed: () {
            Navigator.pop(context);
            AppRoutes.openMyInquiries(context);
          },
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Done'),
        ),
      ],
    );
  }

  Widget _formView(BuildContext context) {
    final property = widget.property;
    final colors = context.colors;

    return Form(
      key: _formKey,
      child: Column(
        key: const ValueKey('form'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Contact Owner',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 16),
          PropertySummaryTile(property: property),
          const SizedBox(height: 12),
          OwnerTile(property: property),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 6, 6, 6),
            decoration: BoxDecoration(
              color: colors.background,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: colors.border),
            ),
            child: Row(
              children: [
                Icon(Icons.phone_outlined, size: 20, color: colors.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    property.ownerPhone,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: colors.textPrimary,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: _copyNumber,
                  icon: const Icon(Icons.copy, size: 16),
                  label: const Text('Copy'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Inquiry form',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _nameController,
            textInputAction: TextInputAction.next,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Full Name',
              prefixIcon: Icon(Icons.person_outline),
            ),
            validator: Validators.fullName,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Email Address',
              prefixIcon: Icon(Icons.mail_outline),
            ),
            validator: Validators.email,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Phone Number',
              hintText: '03001234567',
              prefixIcon: Icon(Icons.phone_outlined),
            ),
            validator: Validators.phone,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _messageController,
            maxLines: 4,
            minLines: 3,
            maxLength: 1000,
            decoration: const InputDecoration(
              labelText: 'Message',
              alignLabelWithHint: true,
            ),
            validator: (value) {
              final text = value?.trim() ?? '';
              if (text.isEmpty) return 'Please write a message';
              if (text.length < 10) {
                return 'Please write at least 10 characters';
              }
              return null;
            },
          ),
          const SizedBox(height: 12),
          CustomButton(
            label: 'Submit Inquiry',
            icon: Icons.send_outlined,
            isLoading: _isSending,
            onPressed: _submit,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(Icons.info_outline, size: 16, color: colors.textMuted),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Your inquiry is saved with PropMap (Profile → My '
                  'Inquiries). Owner details are sample listing data, so '
                  'it is not delivered to a real owner.',
                  style: TextStyle(fontSize: 12, color: colors.textMuted),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
