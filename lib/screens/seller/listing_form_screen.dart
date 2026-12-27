import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../data/cities.dart';
import '../../models/listing_draft.dart';
import '../../models/property_model.dart';
import '../../services/profile_service.dart';
import '../../services/seller_service.dart';
import '../../theme/app_palette.dart';
import '../../theme/app_theme.dart';
import '../../utils/price_formatter.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/property_image.dart';
import 'listing_published_screen.dart';
import 'seller_navigation.dart';
import 'widgets/pin_location_field.dart';
import 'widgets/seller_ui.dart';

/// Add property (Figma 04) and Edit property (Figma 05), with the
/// "Check the fields below" validation state (Figma 08).
///
/// Photos are picked from the phone's gallery with the image_picker
/// package and made smaller (max 1024 px, JPEG) before saving, so each one
/// fits in the database.
class ListingFormScreen extends StatefulWidget {
  final Property? original; // null = Add property

  /// Lets tests supply photos without opening the real gallery.
  final Future<List<Uint8List>> Function()? pickPhotos;

  const ListingFormScreen({super.key, this.original, this.pickPhotos});

  @override
  State<ListingFormScreen> createState() => _ListingFormScreenState();
}

/// One photo in the form: either already saved ([path]) or just picked.
class _Photo {
  final String? path;
  final Uint8List? bytes;

  const _Photo.saved(this.path) : bytes = null;
  const _Photo.picked(this.bytes) : path = null;
}

class _ListingFormScreenState extends State<ListingFormScreen> {
  static const int maxPhotos = 8;
  static const int maxPhotoBytes = 700 * 1024; // keeps a document < 1 MB

  final _formKey = GlobalKey<FormState>();
  late final Property? _p = widget.original;
  late final _title = TextEditingController(text: _p?.title);
  late final _description = TextEditingController(text: _p?.description);
  late final _location = TextEditingController(text: _p?.location);
  late final _address = TextEditingController(text: _p?.address);
  late final _price = TextEditingController(
    text: _p == null ? '' : PriceFormatter.withCommas(_p.price),
  );
  late final _area = TextEditingController(text: _p?.area);
  late final _beds = TextEditingController(
    text: _p == null ? '' : '${_p.bedrooms}',
  );
  late final _baths = TextEditingController(
    text: _p == null ? '' : '${_p.bathrooms}',
  );

  late PropertyPurpose _purpose = _p?.purpose ?? PropertyPurpose.buy;
  late PropertyType _type = _p?.propertyType ?? PropertyType.house;
  late String? _city = _p == null
      ? null
      : (propertyCities.contains(_p.city) ? _p.city : null);
  late LatLng? _pin = (_p?.hasExactLocation ?? false)
      ? LatLng(_p!.latitude!, _p.longitude!)
      : null;
  late final List<String> _amenities = [...?_p?.features];
  late final List<_Photo> _photos = [
    for (final path in _p?.images ?? const <String>[]) _Photo.saved(path),
  ];

  bool _submitted = false; // show the red banner after the first try
  bool _fieldsInvalid = false;
  bool _saving = false;

  bool get _isEdit => _p != null;
  bool get _photosMissing => _photos.isEmpty;

  @override
  void dispose() {
    for (final c in [
      _title,
      _description,
      _location,
      _address,
      _price,
      _area,
      _beds,
      _baths,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  // ----- Photos -----

  Future<List<Uint8List>> _pickFromGallery() async {
    final files = await ImagePicker().pickMultiImage(
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 70,
      limit: maxPhotos,
    );
    return [for (final f in files) await f.readAsBytes()];
  }

  Future<void> _addPhotos() async {
    final messenger = ScaffoldMessenger.of(context);
    List<Uint8List> picked;
    try {
      picked = await (widget.pickPhotos ?? _pickFromGallery)();
    } on PlatformException {
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not open your photo gallery.')),
      );
      return;
    }
    if (!mounted || picked.isEmpty) return;
    final tooBig = picked.where((b) => b.length > maxPhotoBytes).length;
    final ok = picked.where((b) => b.length <= maxPhotoBytes);
    setState(() {
      for (final bytes in ok) {
        if (_photos.length < maxPhotos) _photos.add(_Photo.picked(bytes));
      }
    });
    if (tooBig > 0) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            '$tooBig photo${tooBig == 1 ? ' was' : 's were'} too large and '
            'skipped.',
          ),
        ),
      );
    }
  }

  // ----- Amenities -----

  Future<void> _addAmenity() async {
    final controller = TextEditingController();
    final text = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add amenity'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 30,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(hintText: 'e.g. Covered parking'),
          onSubmitted: (v) => Navigator.pop(context, v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Add'),
          ),
        ],
      ),
    );
    final value = text?.trim() ?? '';
    if (value.isEmpty || _amenities.contains(value)) return;
    setState(() => _amenities.add(value));
  }

  // ----- Save -----

  static int _number(String text) =>
      int.tryParse(text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

  Future<void> _save() async {
    final fieldsOk = _formKey.currentState!.validate();
    setState(() {
      _submitted = true;
      _fieldsInvalid = !fieldsOk;
    });
    if (!fieldsOk || _photosMissing) return;

    final draft = ListingDraft(
      title: _title.text,
      description: _description.text,
      purpose: _purpose,
      propertyType: _type,
      city: _city!,
      location: _location.text,
      address: _address.text,
      price: _number(_price.text),
      area: _area.text,
      bedrooms: _number(_beds.text),
      bathrooms: _number(_baths.text),
      features: _amenities,
      latitude: _pin?.latitude,
      longitude: _pin?.longitude,
      keptPhotos: [
        for (final p in _photos)
          if (p.path != null) p.path!,
      ],
      newPhotos: [
        for (final p in _photos)
          if (p.bytes != null) p.bytes!,
      ],
    );

    setState(() => _saving = true);
    final seller = context.read<SellerService>();
    final profile = context.read<ProfileService>().profile;
    final messenger = ScaffoldMessenger.of(context);
    try {
      if (_isEdit) {
        await seller.update(_p!, draft);
        if (!mounted) return;
        messenger.showSnackBar(
          const SnackBar(content: Text('Changes saved. Buyers see them now.')),
        );
        Navigator.pop(context);
      } else {
        final property = await seller.publish(draft, profile);
        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => SellerNav.wrapWithTabs(
              context,
              ListingPublishedScreen(propertyId: property.id),
            ),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Could not save the listing. Check your internet.'),
        ),
      );
    }
  }

  // ----- UI -----

  String? _required(String? v, String message) =>
      (v == null || v.trim().isEmpty) ? message : null;

  @override
  Widget build(BuildContext context) {
    final showBanner = _submitted && (_photosMissing || _fieldsInvalid);
    return Scaffold(
      appBar: sellerAppBar(context, _isEdit ? 'Edit property' : 'Add property'),
      body: Form(
        key: _formKey,
        // After the first try, check the fields again as the seller types,
        // and hide the red banner once everything is fixed.
        onChanged: () {
          if (!_submitted) return;
          final invalid = !_formKey.currentState!.validate();
          if (invalid != _fieldsInvalid) {
            setState(() => _fieldsInvalid = invalid);
          }
        },
        // A plain scroll view (not a lazy ListView) builds every field, so
        // validate() also checks the fields that are off-screen.
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PageTitle(
                _isEdit ? 'Edit property' : 'Add property',
                eyebrow: _isEdit && _p!.code.isNotEmpty
                    ? 'Listing  /  ${_p.code}'
                    : 'Seller  /  Listings',
                subtitle: _isEdit
                    ? 'Update the listing buyers see on PropMap.'
                    : 'Create a listing for Buyer Home and Search.',
              ),
              const SizedBox(height: 8),
              _hint('* Required fields'),
              // Always in the tree (empty when hidden): adding or removing
              // children here would make Flutter rebuild the fields below
              // and lose their error messages.
              _Collapsible(
                visible: showBanner,
                child: const Padding(
                  padding: EdgeInsets.only(top: 12),
                  child: InfoBox(
                    title: 'Check the fields below',
                    message:
                        'Enter a title, a valid asking price and at least one '
                        'photo.',
                    tone: InfoTone.danger,
                  ),
                ),
              ),
              _section('Listing basics'),
              _label('Property title'),
              TextFormField(
                controller: _title,
                maxLength: 60,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  hintText: 'e.g. Modern Family Villa',
                  counterText: '',
                ),
                validator: (v) => _required(v, 'Enter a property title.'),
              ),
              _label('Property description'),
              TextFormField(
                controller: _description,
                minLines: 2,
                maxLines: 5,
                maxLength: 600,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  hintText: 'What makes this property special?',
                  counterText: '',
                ),
                validator: (v) => _required(v, 'Enter a short description.'),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _label('Purpose'),
                        DropdownButtonFormField<PropertyPurpose>(
                          isExpanded: true, // long names shrink with …
                          initialValue: _purpose,
                          items: const [
                            DropdownMenuItem(
                              value: PropertyPurpose.buy,
                              child: Text('Buy'),
                            ),
                            DropdownMenuItem(
                              value: PropertyPurpose.rent,
                              child: Text('Rent'),
                            ),
                          ],
                          onChanged: (v) => setState(() => _purpose = v!),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _label('Property type'),
                        DropdownButtonFormField<PropertyType>(
                          isExpanded: true, // long names shrink with …
                          initialValue: _type,
                          items: [
                            for (final t in PropertyType.values)
                              DropdownMenuItem(value: t, child: Text(t.label)),
                          ],
                          onChanged: (v) => setState(() => _type = v!),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              _hint(
                'Purpose: Buy or Rent  ·  Type: House, Apartment, Plot or '
                'Commercial',
              ),
              _section('Location'),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _label('City'),
                        DropdownButtonFormField<String>(
                          isExpanded: true, // long names shrink with …
                          initialValue: _city,
                          hint: const Text('Select'),
                          items: [
                            for (final c in propertyCities)
                              DropdownMenuItem(value: c, child: Text(c)),
                          ],
                          onChanged: (v) => setState(() => _city = v),
                          validator: (v) => v == null ? 'Select a city.' : null,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _label('Area / location'),
                        TextFormField(
                          controller: _location,
                          maxLength: 40,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(
                            hintText: 'DHA Phase 6',
                            counterText: '',
                          ),
                          validator: (v) => _required(v, 'Enter the area.'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              _label('Full address'),
              TextFormField(
                controller: _address,
                maxLength: 100,
                decoration: const InputDecoration(
                  hintText: '12, Block K, DHA Phase 6',
                  counterText: '',
                ),
                validator: (v) => _required(v, 'Enter the full address.'),
              ),
              _label('Map pin (optional)', required: false),
              ListenableBuilder(
                listenable: _location, // the picker starts at the typed area
                builder: (context, _) => PinLocationField(
                  pin: _pin,
                  city: _city,
                  area: _location.text,
                  onChanged: (p) => setState(() => _pin = p),
                ),
              ),
              _section('Price & property size'),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _label(
                          _purpose == PropertyPurpose.rent
                              ? 'Monthly rent (PKR)'
                              : 'Asking price (PKR)',
                        ),
                        TextFormField(
                          controller: _price,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp(r'[0-9,]'),
                            ),
                            LengthLimitingTextInputFormatter(14),
                          ],
                          decoration: const InputDecoration(
                            hintText: '45,000,000',
                          ),
                          validator: (v) => _number(v ?? '') > 0
                              ? null
                              : 'Enter an amount above 0.',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _label('Property area'),
                        TextFormField(
                          controller: _area,
                          maxLength: 20,
                          decoration: const InputDecoration(
                            hintText: '10 Marla',
                            counterText: '',
                          ),
                          validator: (v) => _required(v, 'Enter the size.'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  Expanded(child: _countField('Bedrooms', _beds)),
                  const SizedBox(width: 12),
                  Expanded(child: _countField('Bathrooms', _baths)),
                ],
              ),
              _section('Amenities & photos'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final a in _amenities)
                    InputChip(
                      label: Text(a),
                      onDeleted: () => setState(() => _amenities.remove(a)),
                      deleteButtonTooltipMessage: 'Remove $a',
                    ),
                  ActionChip(
                    avatar: const Icon(Icons.add, size: 16),
                    label: const Text('Add amenity'),
                    onPressed: _addAmenity,
                  ),
                ],
              ),
              _label('Property photographs'),
              _PhotoGrid(
                photos: _photos,
                canAdd: _photos.length < maxPhotos,
                onAdd: _addPhotos,
                onRemove: (i) => setState(() => _photos.removeAt(i)),
                error: _submitted && _photosMissing,
              ),
              const SizedBox(height: 8),
              _Collapsible(
                visible: _submitted && _photosMissing,
                child: Text(
                  'Select at least one photo.',
                  style: TextStyle(fontSize: 12, color: context.colors.error),
                ),
              ),
              _hint(
                'Choose up to $maxPhotos photos from your gallery. The '
                'first photo is the cover. Tap × on a photo to remove it.',
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(24, 10, 24, 12),
          decoration: BoxDecoration(
            color: context.colors.surface,
            border: Border(top: BorderSide(color: context.colors.border)),
          ),
          child: CustomButton(
            label: _isEdit ? 'Save changes' : 'Publish Property',
            icon: _isEdit ? Icons.check : Icons.add,
            isLoading: _saving,
            onPressed: _saving ? null : _save,
          ),
        ),
      ),
    );
  }

  Widget _countField(String label, TextEditingController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(label, required: false),
        TextFormField(
          controller: controller,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(2),
          ],
          decoration: InputDecoration(
            hintText: _type == PropertyType.plot ? '0' : '3',
          ),
        ),
      ],
    );
  }

  Widget _section(String text) => Padding(
    padding: const EdgeInsets.only(top: 22, bottom: 2),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w700,
        color: context.colors.textPrimary,
      ),
    ),
  );

  Widget _label(String text, {bool required = true}) => Padding(
    padding: const EdgeInsets.only(top: 12, bottom: 6),
    child: Text.rich(
      TextSpan(
        text: text,
        children: [
          if (required)
            TextSpan(
              text: ' *',
              style: TextStyle(color: context.colors.error),
            ),
        ],
      ),
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: context.colors.textPrimary,
      ),
    ),
  );

  Widget _hint(String text) => Padding(
    padding: const EdgeInsets.only(top: 4),
    child: Text(
      text,
      style: TextStyle(fontSize: 11, color: context.colors.textSecondary),
    ),
  );
}

class _PhotoGrid extends StatelessWidget {
  final List<_Photo> photos;
  final bool canAdd;
  final VoidCallback onAdd;
  final ValueChanged<int> onRemove;
  final bool error;

  const _PhotoGrid({
    required this.photos,
    required this.canAdd,
    required this.onAdd,
    required this.onRemove,
    required this.error,
  });

  @override
  Widget build(BuildContext context) {
    final addTile = Material(
      color: context.isDarkMode ? context.colors.tint : const Color(0xFFEEF5F0),
      borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
      child: InkWell(
        onTap: onAdd,
        borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
        // FittedBox shrinks the label when the tile is narrow (3 per row).
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.photo_outlined,
                    size: 18,
                    color: context.colors.primary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    photos.isEmpty ? 'Select from gallery' : 'Add photos',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: context.colors.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    if (photos.isEmpty) {
      return Container(
        height: 72,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
          border: error ? Border.all(color: context.colors.error) : null,
        ),
        child: addTile,
      );
    }

    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      childAspectRatio: 1.3,
      children: [
        for (var i = 0; i < photos.length; i++)
          Stack(
            fit: StackFit.expand,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: photos[i].bytes != null
                    ? Image.memory(
                        photos[i].bytes!,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stack) =>
                            const PropertyImage(''), // unreadable file
                      )
                    : PropertyImage(photos[i].path!),
              ),
              if (i == 0)
                const Positioned(left: 6, bottom: 6, child: _CoverTag()),
              Positioned(
                top: 4,
                right: 4,
                child: Material(
                  color: Colors.black54,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => onRemove(i),
                    child: Padding(
                      padding: const EdgeInsets.all(3),
                      child: Icon(
                        Icons.close,
                        size: 16,
                        color: Colors.white,
                        semanticLabel: 'Remove photo ${i + 1}',
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        if (canAdd) addTile,
      ],
    );
  }
}

class _CoverTag extends StatelessWidget {
  const _CoverTag();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.black87,
        borderRadius: BorderRadius.circular(4),
      ),
      child: const Text(
        'Cover',
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
    );
  }
}

/// Shows [child] only while [visible], but always keeps one widget in its
/// place in the column.
class _Collapsible extends StatelessWidget {
  final bool visible;
  final Widget child;

  const _Collapsible({required this.visible, required this.child});

  @override
  Widget build(BuildContext context) =>
      visible ? child : const SizedBox.shrink();
}
