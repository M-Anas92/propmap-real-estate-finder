import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../models/property_model.dart';
import '../../../services/seller_service.dart';
import '../../../theme/app_palette.dart';
import '../../../theme/app_theme.dart';
import '../seller_navigation.dart';
import 'seller_ui.dart';

/// "Listing actions" sheet (Figma 09) and the confirmation sheets for
/// Mark as Sold / Mark as Rented / Delete (Figma 10–12).
class ListingActions {
  ListingActions._();

  /// [fromDetails] hides "View property details" when already there.
  static Future<void> show(
    BuildContext context,
    Property property, {
    bool fromDetails = false,
  }) async {
    final choice = await showModalBottomSheet<_Action>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) =>
          _ActionsSheet(property: property, fromDetails: fromDetails),
    );
    if (choice == null || !context.mounted) return;
    switch (choice) {
      case _Action.view:
        await SellerNav.property(context, property);
      case _Action.edit:
        await SellerNav.editProperty(context, property);
      case _Action.sold:
        await confirmStatus(context, property, PropertyStatus.sold);
      case _Action.rented:
        await confirmStatus(context, property, PropertyStatus.rented);
      case _Action.active:
        await confirmStatus(context, property, PropertyStatus.active);
      case _Action.delete:
        final deleted = await confirmDelete(context, property);
        if (deleted && fromDetails && context.mounted) {
          Navigator.pop(context); // the details page no longer exists
        }
    }
  }

  static Future<void> confirmStatus(
    BuildContext context,
    Property property,
    PropertyStatus status,
  ) async {
    final String title;
    final String message;
    final String button;
    switch (status) {
      case PropertyStatus.sold:
        title = 'Mark as sold?';
        message =
            'Buyer Search and Property Details will show Sold. New purchase '
            'requests will be blocked, and pending offers will become '
            'unavailable.';
        button = 'Mark as Sold';
      case PropertyStatus.rented:
        title = 'Mark as rented?';
        message =
            'Buyer Search and Property Details will show Rented. New rental '
            'requests and inquiries will be blocked, and pending offers will '
            'become unavailable.';
        button = 'Mark as Rented';
      case PropertyStatus.active:
        title = 'Make available again?';
        message =
            'Buyers will be able to send requests and inquiries for this '
            'listing again. Offers already marked unavailable stay that way.';
        button = 'Mark as Active';
    }
    final ok = await _confirm(
      context,
      property: property,
      title: title,
      box: InfoBox(
        title: 'Updates buyer availability',
        message: message,
        tone: InfoTone.warning,
      ),
      button: button,
    );
    if (ok != true || !context.mounted) return;
    await _run(
      context,
      () => context.read<SellerService>().setAvailability(property, status),
      done: '${property.title} is now ${status.label}.',
    );
  }

  /// Returns true when the listing was deleted.
  static Future<bool> confirmDelete(
    BuildContext context,
    Property property,
  ) async {
    final ok = await _confirm(
      context,
      property: property,
      title: 'Delete this property?',
      box: const InfoBox(
        title: 'Permanent action',
        message:
            'This removes the listing and its photos from My Properties and '
            'buyer discovery. This action cannot be undone.',
        tone: InfoTone.danger,
      ),
      button: 'Delete property',
      danger: true,
    );
    if (ok != true || !context.mounted) return false;
    return _run(
      context,
      () => context.read<SellerService>().delete(property),
      done: 'Property deleted.',
    );
  }

  static Future<bool> _run(
    BuildContext context,
    Future<void> Function() action, {
    required String done,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await action();
      messenger.showSnackBar(SnackBar(content: Text(done)));
      return true;
    } catch (e) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Could not save the change. Check your internet.'),
        ),
      );
      return false;
    }
  }

  static Future<bool?> _confirm(
    BuildContext context, {
    required Property property,
    required String title,
    required Widget box,
    required String button,
    bool danger = false,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SheetTitle(title),
              const SizedBox(height: 6),
              Text(
                _subtitle(property),
                style: TextStyle(
                  fontSize: 13,
                  color: context.colors.textSecondary,
                ),
              ),
              const SizedBox(height: 16),
              box,
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context, false),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 50),
                      ),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.pop(context, true),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 50),
                        backgroundColor: danger
                            ? const Color(0xFFB91C1C)
                            : context.colors.primary,
                        foregroundColor: danger
                            ? Colors.white
                            : context.colors.onPrimary,
                      ),
                      child: Text(button),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _subtitle(Property p) =>
    p.code.isEmpty ? p.title : '${p.title} · ${p.code}';

enum _Action { view, edit, sold, rented, active, delete }

class _ActionsSheet extends StatelessWidget {
  final Property property;
  final bool fromDetails;

  const _ActionsSheet({required this.property, required this.fromDetails});

  @override
  Widget build(BuildContext context) {
    final active = property.status == PropertyStatus.active;
    final forSale = !property.isForRent;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(child: _SheetTitle('Listing actions')),
                IconButton(
                  tooltip: 'Close',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            Text(
              _subtitle(property),
              style: TextStyle(
                fontSize: 13,
                color: context.colors.textSecondary,
              ),
            ),
            const SizedBox(height: 14),
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
                border: Border.all(color: context.colors.border),
              ),
              child: Column(
                children: [
                  if (!fromDetails)
                    _ActionRow(
                      icon: Icons.home_outlined,
                      label: 'View property details',
                      onTap: () => Navigator.pop(context, _Action.view),
                    ),
                  _ActionRow(
                    icon: Icons.edit_outlined,
                    label: 'Edit property',
                    onTap: () => Navigator.pop(context, _Action.edit),
                  ),
                  if (active) ...[
                    _ActionRow(
                      icon: Icons.check,
                      label: 'Mark as Sold',
                      hint: forSale
                          ? 'For sale listings'
                          : 'For sale listings only',
                      onTap: forSale
                          ? () => Navigator.pop(context, _Action.sold)
                          : null,
                    ),
                    _ActionRow(
                      icon: Icons.schedule,
                      label: 'Mark as Rented',
                      hint: forSale
                          ? 'Unavailable for this sale listing'
                          : 'For rental listings',
                      onTap: forSale
                          ? null
                          : () => Navigator.pop(context, _Action.rented),
                    ),
                  ] else
                    _ActionRow(
                      icon: Icons.refresh,
                      label: 'Mark as Active',
                      hint: 'Make it available to buyers again',
                      onTap: () => Navigator.pop(context, _Action.active),
                    ),
                  _ActionRow(
                    icon: Icons.delete_outline,
                    label: 'Delete property',
                    danger: true,
                    last: true,
                    onTap: () => Navigator.pop(context, _Action.delete),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: () => Navigator.pop(context),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(50),
              ),
              child: const Text('Cancel'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? hint;
  final VoidCallback? onTap; // null = not possible for this listing
  final bool danger;
  final bool last;

  const _ActionRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.hint,
    this.danger = false,
    this.last = false,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final color = danger ? context.colors.error : context.colors.primary;
    return Opacity(
      opacity: enabled ? 1 : 0.5,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            border: last
                ? null
                : Border(bottom: BorderSide(color: context.colors.border)),
          ),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: danger
                      ? context.colors.error.withValues(alpha: 0.1)
                      : context.colors.tint,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 18, color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: context.colors.textPrimary,
                      ),
                    ),
                    if (hint != null)
                      Text(
                        hint!,
                        style: TextStyle(
                          fontSize: 11,
                          color: context.colors.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: context.colors.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}

class _SheetTitle extends StatelessWidget {
  final String text;

  const _SheetTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: context.colors.textPrimary,
      ),
    );
  }
}
