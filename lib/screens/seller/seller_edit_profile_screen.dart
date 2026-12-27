import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../models/user_model.dart';
import '../../services/profile_service.dart';
import '../../services/seller_service.dart';
import '../../theme/app_palette.dart';
import '../../utils/validators.dart';
import '../../widgets/custom_button.dart';
import 'widgets/seller_cards.dart';
import 'widgets/seller_ui.dart';

/// Edit seller profile (Figma 23): profile photo from the gallery, name and
/// phone. The email is the sign-in address, so it is shown but locked.
class SellerEditProfileScreen extends StatefulWidget {
  /// Lets tests supply a photo without opening the real gallery.
  final Future<Uint8List?> Function()? pickPhoto;

  const SellerEditProfileScreen({super.key, this.pickPhoto});

  @override
  State<SellerEditProfileScreen> createState() =>
      _SellerEditProfileScreenState();
}

class _SellerEditProfileScreenState extends State<SellerEditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final UserProfile _original = context.read<ProfileService>().profile;
  late final _name = TextEditingController(text: _original.fullName);
  late final _email = TextEditingController(text: _original.email);
  late final _phone = TextEditingController(text: _original.phone);
  bool _saving = false;
  bool _savingPhoto = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<Uint8List?> _pickFromGallery() async {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 400,
      maxHeight: 400,
      imageQuality: 75,
    );
    return file?.readAsBytes();
  }

  Future<void> _changePhoto() async {
    final messenger = ScaffoldMessenger.of(context);
    final seller = context.read<SellerService>();
    Uint8List? bytes;
    try {
      bytes = await (widget.pickPhoto ?? _pickFromGallery)();
    } on PlatformException {
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not open your photo gallery.')),
      );
      return;
    }
    if (bytes == null || !mounted) return;
    setState(() => _savingPhoto = true);
    try {
      await seller.saveAvatar(bytes);
      messenger.showSnackBar(
        const SnackBar(content: Text('Profile photo updated.')),
      );
    } catch (e) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Could not save the photo. Check your internet.'),
        ),
      );
    }
    if (mounted) setState(() => _savingPhoto = false);
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await context.read<ProfileService>().update(
        _original.copyWith(
          fullName: _name.text.trim(),
          phone: _phone.text.trim(),
        ),
      );
      if (!mounted) return;
      messenger.showSnackBar(const SnackBar(content: Text('Profile saved.')));
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not save. Check your internet.')),
      );
    }
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(top: 14, bottom: 6),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: context.colors.textPrimary,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: sellerAppBar(context, 'Edit profile'),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
          children: [
            const PageTitle(
              'Edit profile',
              eyebrow: 'Seller  /  Account',
              subtitle: 'Update the seller details saved in your account.',
            ),
            const SizedBox(height: 16),
            SellerCard(
              child: Column(
                children: [
                  Row(
                    children: [
                      const SellerAvatar(size: 60),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Profile photograph',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: context.colors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Choose an image from your gallery.',
                              style: TextStyle(
                                fontSize: 12,
                                color: context.colors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _savingPhoto ? null : _changePhoto,
                    icon: _savingPhoto
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.photo_outlined, size: 18),
                    label: const Text('Change photo'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(46),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SellerCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _label('Full name *'),
                  TextFormField(
                    controller: _name,
                    textCapitalization: TextCapitalization.words,
                    validator: Validators.fullName,
                  ),
                  _label('Email address'),
                  TextFormField(controller: _email, enabled: false),
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      'Your email is your sign-in address and cannot be '
                      'changed here.',
                      style: TextStyle(
                        fontSize: 12,
                        color: context.colors.textMuted,
                      ),
                    ),
                  ),
                  _label('Phone number *'),
                  TextFormField(
                    controller: _phone,
                    keyboardType: TextInputType.phone,
                    validator: Validators.phone,
                    onFieldSubmitted: (_) => _save(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 10, 24, 12),
          child: CustomButton(
            label: 'Save profile',
            icon: Icons.check,
            isLoading: _saving,
            onPressed: _saving ? null : _save,
          ),
        ),
      ),
    );
  }
}
