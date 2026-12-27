import 'package:flutter/material.dart';

import '../../../theme/app_palette.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/app_logo.dart';

/// Small building blocks shared by the Seller panel screens, so every
/// seller screen has the same header, chips and info boxes as in Figma.

/// "PropMap" logo on the left and a green "Seller panel" chip on the right.
class PanelHeader extends StatelessWidget {
  final String chip;

  const PanelHeader({super.key, this.chip = 'Seller panel'});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 12),
      decoration: BoxDecoration(
        color: context.colors.surface,
        border: Border(bottom: BorderSide(color: context.colors.border)),
      ),
      child: Row(
        children: [
          const AppLogo(iconSize: 26, fontSize: 22),
          const Spacer(),
          PillChip(label: chip),
        ],
      ),
    );
  }
}

/// Rounded light-green chip ("Seller panel", "Cover", amenity chips).
class PillChip extends StatelessWidget {
  final String label;
  final Color? background;
  final Color? foreground;

  const PillChip({
    super.key,
    required this.label,
    this.background,
    this.foreground,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background ?? context.colors.tint,
        borderRadius: BorderRadius.circular(AppSizes.radiusPill),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: foreground ?? context.colors.primary,
        ),
      ),
    );
  }
}

/// Coloured chip for a status: Active, Under Offer, Sold, Rented, Pending,
/// Accepted, Rejected, Unavailable, Cancelled, New, Reviewed, Responded.
class SellerStatusChip extends StatelessWidget {
  final String status;

  const SellerStatusChip(this.status, {super.key});

  @override
  Widget build(BuildContext context) {
    final dark = context.isDarkMode;
    late Color bg;
    late Color fg;
    switch (status) {
      case 'Active':
      case 'Accepted':
      case 'Responded':
        bg = context.colors.tint;
        fg = context.colors.primary;
      case 'Under Offer':
      case 'Pending':
      case 'New':
        bg = dark ? const Color(0xFF3B2F12) : const Color(0xFFFEF3C7);
        fg = dark ? const Color(0xFFFCD34D) : const Color(0xFF92400E);
      case 'Rejected':
        bg = dark ? const Color(0xFF3B1717) : const Color(0xFFFEE2E2);
        fg = dark ? const Color(0xFFFCA5A5) : const Color(0xFFB91C1C);
      case 'Reviewed':
        bg = dark ? const Color(0xFF172554) : const Color(0xFFDBEAFE);
        fg = dark ? const Color(0xFF93C5FD) : const Color(0xFF1D4ED8);
      default: // Sold, Rented, Unavailable, Cancelled
        bg = dark ? const Color(0xFF334155) : const Color(0xFFF1F5F9);
        fg = context.colors.textSecondary;
    }
    return PillChip(label: status, background: bg, foreground: fg);
  }
}

enum InfoTone { info, warning, danger }

/// Box with an icon, a bold title and a sentence, e.g. "Demo account",
/// "Updates buyer availability" (amber) or "Permanent action" (red).
class InfoBox extends StatelessWidget {
  final String title;
  final String message;
  final InfoTone tone;

  const InfoBox({
    super.key,
    required this.title,
    required this.message,
    this.tone = InfoTone.info,
  });

  @override
  Widget build(BuildContext context) {
    final dark = context.isDarkMode;
    late Color bg;
    late Color fg;
    late IconData icon;
    switch (tone) {
      case InfoTone.info:
        bg = dark ? context.colors.tint : const Color(0xFFEEF5F0);
        fg = context.colors.primary;
        icon = Icons.info_outline;
      case InfoTone.warning:
        bg = dark ? const Color(0xFF3B2F12) : const Color(0xFFFEF7E6);
        fg = dark ? const Color(0xFFFCD34D) : const Color(0xFF92400E);
        icon = Icons.warning_amber_rounded;
      case InfoTone.danger:
        bg = dark ? const Color(0xFF3B1717) : const Color(0xFFFEF2F2);
        fg = context.colors.error;
        icon = Icons.error_outline;
    }
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: fg),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: fg,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  message,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: context.colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Small green capitals above a title, e.g. "SELLER / LISTINGS".
class Eyebrow extends StatelessWidget {
  final String text;

  const Eyebrow(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.2,
        color: context.colors.primary,
      ),
    );
  }
}

/// Big page title with an optional grey subtitle.
class PageTitle extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? eyebrow;

  const PageTitle(this.title, {super.key, this.subtitle, this.eyebrow});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (eyebrow != null) ...[Eyebrow(eyebrow!), const SizedBox(height: 6)],
        Text(
          title,
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.5,
            color: context.colors.textPrimary,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 6),
          Text(
            subtitle!,
            style: TextStyle(
              fontSize: 14,
              height: 1.4,
              color: context.colors.textSecondary,
            ),
          ),
        ],
      ],
    );
  }
}

/// Section heading ("Listing overview", "Quick actions").
class SectionTitle extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  const SectionTitle(this.title, {super.key, this.actionLabel, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: context.colors.textPrimary,
            ),
          ),
        ),
        if (actionLabel != null)
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              minimumSize: const Size(0, 32),
            ),
            child: Text(
              actionLabel!,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
      ],
    );
  }
}

/// White rounded card with a thin border (all seller cards).
class SellerCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  const SellerCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(14),
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.colors.surface,
      borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
            border: Border.all(color: context.colors.border),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// One "label ........ value" row inside a details card.
class InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final Widget? trailing;

  const InfoRow(this.label, this.value, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 13, color: context.colors.textSecondary),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child:
                  trailing ??
                  Text(
                    value,
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: context.colors.textPrimary,
                    ),
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Horizontal row of filter chips with counts ("All · 4", "Active", ...).
class FilterChipsRow<T> extends StatelessWidget {
  final List<T> values;
  final T selected;
  final String Function(T) label;
  final ValueChanged<T> onSelected;

  const FilterChipsRow({
    super.key,
    required this.values,
    required this.selected,
    required this.label,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        children: [
          for (final value in values)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(label(value)),
                selected: value == selected,
                showCheckmark: false,
                onSelected: (_) => onSelected(value),
              ),
            ),
        ],
      ),
    );
  }
}

/// Plain app bar used by inner seller screens ("Add property" with a back
/// arrow), with a thin line underneath as in Figma.
PreferredSizeWidget sellerAppBar(
  BuildContext context,
  String title, {
  List<Widget>? actions,
  bool showBack = true,
}) {
  return AppBar(
    automaticallyImplyLeading: showBack,
    title: Text(title),
    actions: actions,
    bottom: PreferredSize(
      preferredSize: const Size.fromHeight(1),
      child: Divider(height: 1, color: context.colors.border),
    ),
  );
}
