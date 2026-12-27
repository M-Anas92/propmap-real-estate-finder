import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../models/property_model.dart';
import '../../../models/purchase_request_model.dart';
import '../../../routes/app_routes.dart';
import '../../../services/profile_service.dart';
import '../../../services/purchase_request_service.dart';
import '../../../theme/app_palette.dart';
import '../../../utils/date_formatter.dart';
import '../../../utils/price_formatter.dart';
import '../../../utils/validators.dart';
import '../../../widgets/custom_button.dart';
import '../../../widgets/property_summary_tile.dart';

/// Opens the "Buy" / "Rent" request form for [property].
///
/// A request records the user's offer, payment plan and preferred visit
/// date with the status "Pending". PropMap takes NO payment: there is no
/// card or bank field, and the app says so clearly.
Future<void> showPurchaseRequestSheet(BuildContext context, Property property) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _PurchaseRequestSheet(property: property),
  );
}

class _PurchaseRequestSheet extends StatefulWidget {
  final Property property;

  const _PurchaseRequestSheet({required this.property});

  @override
  State<_PurchaseRequestSheet> createState() => _PurchaseRequestSheetState();
}

class _PurchaseRequestSheetState extends State<_PurchaseRequestSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  late final _offerController = TextEditingController(
    text: widget.property.price.toString(),
  );
  final _noteController = TextEditingController();

  late PaymentPlan _plan = PaymentPlanLabel.optionsFor(
    widget.property.purpose,
  ).first;
  DateTime _visitDate = DateUtils.dateOnly(
    DateTime.now().add(const Duration(days: 3)),
  );
  bool _isSending = false;
  PurchaseRequest? _saved; // set after success: shows the success view

  bool get _isRent => widget.property.isForRent;

  @override
  void initState() {
    super.initState();
    final profile = context.read<ProfileService>().profile;
    _nameController.text = profile.fullName;
    _phoneController.text = profile.phone;
    _offerController.addListener(() => setState(() {})); // Lakh/Crore helper
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _offerController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickVisitDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: _visitDate,
      firstDate: today,
      lastDate: today.add(const Duration(days: 90)),
      helpText: 'Preferred visit date',
    );
    if (picked != null) setState(() => _visitDate = picked);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _isSending = true);

    final property = widget.property;
    try {
      final saved = await context.read<PurchaseRequestService>().submit(
        PurchaseRequest(
          id: '',
          propertyId: property.id,
          propertyTitle: property.title,
          purpose: property.purpose,
          listedPrice: property.price,
          offerPrice: int.parse(_offerController.text),
          paymentPlan: _plan,
          visitDate: _visitDate,
          fullName: _nameController.text.trim(),
          phone: _phoneController.text.trim(),
          note: _noteController.text.trim(),
          createdAt: DateTime.now(),
          sellerId: property.ownerId, // lets the seller see the request
        ),
      );
      if (!mounted) return;
      setState(() {
        _isSending = false;
        _saved = saved;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSending = false);
      final message = e is StateError
          ? e.message
          : 'Could not save your request. Please check your internet '
                'connection.';
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final existing = context.watch<PurchaseRequestService>().activeFor(
      widget.property.id,
    );

    final Widget body;
    if (_saved != null) {
      body = _ResultView(
        key: const ValueKey('success'),
        icon: Icons.check_rounded,
        title: '${_isRent ? 'Rent' : 'Buy'} request submitted',
        message:
            'Your request for "${widget.property.title}" is saved with the '
            'status "Pending". No payment was taken. Listing owners are '
            'sample data, so the status will not change by itself; you can '
            'cancel it any time.',
      );
    } else if (existing != null) {
      body = _ResultView(
        key: const ValueKey('existing'),
        icon: Icons.hourglass_top_rounded,
        title: 'Request already pending',
        message:
            'You sent a ${existing.kindLabel.toLowerCase()} for this '
            'property on ${DateFormatter.date(existing.createdAt)}. '
            'Cancel it in My Requests to send a new one.',
      );
    } else {
      body = _form(context);
    }

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: body,
        ),
      ),
    );
  }

  Widget _form(BuildContext context) {
    final colors = context.colors;
    final offer = int.tryParse(_offerController.text);
    final plans = PaymentPlanLabel.optionsFor(widget.property.purpose);

    return Form(
      key: _formKey,
      child: Column(
        key: const ValueKey('form'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            _isRent ? 'Request to Rent' : 'Request to Buy',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 16),
          PropertySummaryTile(property: widget.property),
          const SizedBox(height: 16),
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
            controller: _offerController,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(11),
            ],
            decoration: InputDecoration(
              labelText: _isRent
                  ? 'Your monthly rent offer (PKR)'
                  : 'Your offer (PKR)',
              prefixIcon: const Icon(Icons.payments_outlined),
              helperText: offer == null
                  ? 'Listed at ${widget.property.formattedPrice}'
                  : '= PKR ${PriceFormatter.short(offer)} · listed at '
                        '${widget.property.formattedPrice}',
              helperStyle: TextStyle(color: colors.primary),
            ),
            validator: (value) {
              final amount = int.tryParse(value ?? '');
              if (amount == null || amount <= 0) {
                return 'Please enter your offer';
              }
              // A very low offer is almost always a typing mistake.
              if (amount < widget.property.price ~/ 2) {
                return 'Offer must be at least half the listed price';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          Text(
            'Payment plan',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final plan in plans)
                ChoiceChip(
                  label: Text(plan.label),
                  selected: plan == _plan,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => _plan = plan),
                  labelStyle: TextStyle(
                    fontSize: 13,
                    fontWeight: plan == _plan
                        ? FontWeight.w600
                        : FontWeight.w400,
                    color: plan == _plan
                        ? colors.primary
                        : colors.textSecondary,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          // Tapping opens a calendar; the chosen date is shown in the field.
          InkWell(
            onTap: _pickVisitDate,
            borderRadius: BorderRadius.circular(16),
            child: InputDecorator(
              decoration: const InputDecoration(
                labelText: 'Preferred visit date',
                prefixIcon: Icon(Icons.event_outlined),
                suffixIcon: Icon(Icons.edit_calendar_outlined),
              ),
              child: Text(
                DateFormatter.date(_visitDate),
                style: TextStyle(fontSize: 15, color: colors.textPrimary),
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _noteController,
            maxLines: 3,
            minLines: 2,
            maxLength: 300,
            decoration: const InputDecoration(
              labelText: 'Note (optional)',
              hintText: 'Anything the owner should know',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 8),
          CustomButton(
            label: _isRent ? 'Send Rent Request' : 'Send Buy Request',
            icon: Icons.handshake_outlined,
            isLoading: _isSending,
            onPressed: _submit,
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.info_outline, size: 16, color: colors.textMuted),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'This is a request, not a payment. PropMap never asks for '
                  'card or bank details. Your request is saved in My '
                  'Requests; owners are sample listing data.',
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

/// Success / "already pending" message with a link to My Requests.
class _ResultView extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;

  const _ResultView({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 8),
        CircleAvatar(
          radius: 34,
          backgroundColor: colors.tint,
          child: Icon(icon, size: 38, color: colors.primary),
        ),
        const SizedBox(height: 16),
        Text(
          title,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: colors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          message,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14, color: colors.textSecondary),
        ),
        const SizedBox(height: 24),
        CustomButton(
          label: 'View My Requests',
          icon: Icons.receipt_long_outlined,
          onPressed: () {
            Navigator.pop(context);
            AppRoutes.openMyRequests(context);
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
}
