import 'dart:math' as math;

import 'package:book_store_app/core/design/luxe.dart';
import 'package:book_store_app/core/design/luxe_commerce.dart';
import 'package:book_store_app/core/design/luxe_widgets.dart';
import 'package:flutter/material.dart';

// Shared seller widgets (English only, theme colours, no data of their own).
// They only draw what the screen passes in: money arrives as a server value or
// an already formatted string, counts may animate, nothing is computed here.

// ───────────────────────────── Urgency badges ─────────────────────────────

enum SellerUrgency { overdue, soon, isNew, normal }

/// Overdue / ship soon / new / normal pill built on [LuxeBadge].
class SellerUrgencyBadge extends StatelessWidget {
  const SellerUrgencyBadge(
    this.label, {
    super.key,
    this.urgency = SellerUrgency.normal,
    this.icon,
  });

  final String label;
  final SellerUrgency urgency;

  /// Overrides the default icon (a truck for "ship by"; use a clock for other deadlines).
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final (tone, icon) = switch (urgency) {
      SellerUrgency.overdue => (LuxeTone.bad, Icons.timer_off_outlined),
      SellerUrgency.soon => (LuxeTone.warn, Icons.schedule_rounded),
      SellerUrgency.isNew => (LuxeTone.gold, Icons.fiber_new_rounded),
      SellerUrgency.normal => (LuxeTone.muted, Icons.local_shipping_outlined),
    };
    return LuxeBadge(label, tone: tone, icon: this.icon ?? icon);
  }
}

// ───────────────────────────── Stat card ─────────────────────────────

/// Small KPI tile: label, a count that counts up, and an optional delta
/// (e.g. "+12% vs last week"). Pass [delta] only when the server sent a real
/// comparison; null hides it.
class SellerStatCard extends StatelessWidget {
  const SellerStatCard({
    super.key,
    required this.label,
    this.count,
    this.valueText,
    this.delta,
    this.deltaUp,
    this.icon,
    this.onTap,
  }) : assert(count != null || valueText != null);

  final String label;

  /// A plain count (animated). Use [valueText] for money / formatted values.
  final int? count;
  final String? valueText;
  final String? delta;
  final bool? deltaUp;
  final IconData? icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final big = TextStyle(
      fontFamily: Luxe.serif,
      fontSize: 24,
      fontWeight: FontWeight.w600,
      color: cs.onSurface,
    );
    final deltaColor = deltaUp == null
        ? cs.onSurfaceVariant
        : (deltaUp! ? const Color(0xFF17A07A) : const Color(0xFFDE4560));
    return Semantics(
      button: onTap != null,
      label: '$label ${count ?? valueText}',
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: LuxeSurface(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: 16, color: Luxe.goldDeep),
                      const SizedBox(width: 6),
                    ],
                    Expanded(
                      child: Text(
                        label,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: count != null
                      ? LuxeCountUp(count!, style: big)
                      : Text(valueText!, style: big),
                ),
                if (delta != null) ...[
                  const SizedBox(height: 4),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (deltaUp != null)
                        Icon(
                          deltaUp!
                              ? Icons.trending_up_rounded
                              : Icons.trending_down_rounded,
                          size: 14,
                          color: deltaColor,
                        ),
                      if (deltaUp != null) const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          delta!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: deltaColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ───────────────────────────── Hero money card ─────────────────────────────

/// Navy hero card with the headline money figure. [value] is the number the
/// SERVER sent; the card counts up from zero to exactly that and always ends
/// on it, formatted by [format]. A null [value] shows "—" (nothing animates).
class SellerHeroMoneyCard extends StatelessWidget {
  const SellerHeroMoneyCard({
    super.key,
    required this.label,
    required this.value,
    required this.format,
    this.delta,
    this.deltaUp,
    this.footer = const [],
    this.animate = true,
  });

  final String label;
  final num? value;
  final String Function(num) format;
  final String? delta;
  final bool? deltaUp;

  /// Up to three (label, text) pairs shown under a divider.
  final List<(String, String)> footer;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    const bigStyle = TextStyle(
      fontFamily: Luxe.serif,
      fontSize: 34,
      fontWeight: FontWeight.w600,
      color: Colors.white,
      height: 1.1,
    );
    final v = value;
    return LuxeHeroCard(
      padding: const EdgeInsets.all(20),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: Luxe.mutedOnDark,
                letterSpacing: .4,
              ),
            ),
            const SizedBox(height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: v == null
                  ? const Text('—', style: bigStyle)
                  : TweenAnimationBuilder<double>(
                      tween: Tween(
                        begin: animate ? 0 : v.toDouble(),
                        end: v.toDouble(),
                      ),
                      duration: const Duration(milliseconds: 700),
                      curve: Curves.easeOutCubic,
                      // At the end the text is the server value verbatim.
                      builder: (_, t, __) => Text(
                        t == v.toDouble() ? format(v) : format(t),
                        style: bigStyle,
                      ),
                    ),
            ),
            if (delta != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (deltaUp != null)
                      Icon(
                        deltaUp!
                            ? Icons.trending_up_rounded
                            : Icons.trending_down_rounded,
                        size: 14,
                        color: deltaUp!
                            ? const Color(0xFF6FE3C0)
                            : const Color(0xFFFF8CA0),
                      ),
                    if (deltaUp != null) const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        delta!,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (footer.isNotEmpty) ...[
              const SizedBox(height: 14),
              Divider(height: 1, color: Colors.white.withValues(alpha: .18)),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < footer.length; i++)
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            footer[i].$2,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            footer[i].$1,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Luxe.mutedOnDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ───────────────────────────── Order card ─────────────────────────────

/// Order summary card. [orderNumber] is the real number (never an id).
/// Actions go in [actions] (already-built buttons); badges in [badges].
class SellerOrderCard extends StatelessWidget {
  const SellerOrderCard({
    super.key,
    required this.orderNumber,
    required this.statusLabel,
    required this.statusTone,
    required this.title,
    required this.meta,
    required this.amountText,
    this.date,
    this.badges = const [],
    this.note,
    this.actions,
    this.onTap,
  });

  final String orderNumber;
  final String statusLabel;
  final LuxeTone statusTone;
  final String title;
  final String meta;
  final String amountText;
  final String? date;
  final List<Widget> badges;
  final String? note;
  final Widget? actions;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Semantics(
      container: true,
      label: 'Order $orderNumber',
      child: LuxeSurface(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GestureDetector(
              onTap: onTap,
              behavior: HitTestBehavior.opaque,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '#$orderNumber',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Luxe.goldDeep,
                            letterSpacing: .3,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      LuxeBadge(statusLabel, tone: statusTone),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: cs.onSurface,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          meta,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        amountText,
                        style: TextStyle(
                          fontFamily: Luxe.serif,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: cs.onSurface,
                        ),
                      ),
                    ],
                  ),
                  if (date != null && date!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      date!,
                      style: TextStyle(
                        fontSize: 12,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                  if (badges.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Wrap(spacing: 6, runSpacing: 6, children: badges),
                  ],
                  if (note != null && note!.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      note!,
                      style: TextStyle(
                        fontSize: 12,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (actions != null) ...[
              const SizedBox(height: 12),
              Divider(
                height: 1,
                color: cs.outlineVariant.withValues(alpha: .7),
              ),
              const SizedBox(height: 12),
              actions!,
            ],
          ],
        ),
      ),
    );
  }
}

// ───────────────────────────── Product row ─────────────────────────────

/// Product list row: cover, title, status badges and inline price / stock
/// chips. Price and stock chips are hidden when their text is null; when
/// [onPriceTap] / [onStockTap] are given the chip is a 44 px edit target.
class SellerProductRow extends StatelessWidget {
  const SellerProductRow({
    super.key,
    required this.title,
    this.imageUrl,
    this.badges = const [],
    this.priceText,
    this.stockText,
    this.lowStock = false,
    this.onPriceTap,
    this.onStockTap,
    this.subtitle,
    this.footer,
    this.trailing,
    this.selected = false,
    this.onTap,
    this.onLongPress,
  });

  final String title;
  final String? imageUrl;
  final List<Widget> badges;
  final String? priceText;
  final String? stockText;
  final bool lowStock;
  final VoidCallback? onPriceTap;
  final VoidCallback? onStockTap;
  final String? subtitle;

  /// Full-width block under the row (e.g. the "Fix now" note).
  final Widget? footer;
  final Widget? trailing;
  final bool selected;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  Widget _chip(
    String text,
    LuxeTone tone,
    VoidCallback? onTap,
    String semantic,
  ) {
    final badge = LuxeBadge(
      text,
      tone: tone,
      icon: onTap != null ? Icons.edit_outlined : null,
    );
    if (onTap == null) return badge;
    return Semantics(
      button: true,
      label: semantic,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Center(widthFactor: 1, child: badge),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final hasChips =
        badges.isNotEmpty || priceText != null || stockText != null;
    return Semantics(
      button: onTap != null,
      selected: selected,
      label: title,
      child: GestureDetector(
        onTap: onTap,
        onLongPress: onLongPress,
        behavior: HitTestBehavior.opaque,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: cs.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: selected
                  ? Luxe.gold
                  : cs.outlineVariant.withValues(alpha: .7),
              width: selected ? 2 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 56,
                    height: 72,
                    child: LuxeProductCover(
                      title: title,
                      imageUrl: imageUrl,
                      radius: 12,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: cs.onSurface,
                          ),
                        ),
                        if (subtitle != null && subtitle!.isNotEmpty)
                          Text(
                            subtitle!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                        if (hasChips) ...[
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 2,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              ...badges,
                              if (priceText != null)
                                _chip(
                                  priceText!,
                                  LuxeTone.blue,
                                  onPriceTap,
                                  'Edit price $priceText',
                                ),
                              if (stockText != null)
                                _chip(
                                  stockText!,
                                  lowStock ? LuxeTone.warn : LuxeTone.muted,
                                  onStockTap,
                                  'Edit stock $stockText',
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (trailing != null)
                    trailing!
                  else if (onTap != null)
                    Icon(
                      Icons.chevron_right_rounded,
                      color: cs.onSurfaceVariant,
                    ),
                ],
              ),
              if (footer != null) ...[const SizedBox(height: 10), footer!],
            ],
          ),
        ),
      ),
    );
  }
}

/// Search box (theme surface, 48 px) with a clear button while text is typed.
class SellerSearchField extends StatelessWidget {
  const SellerSearchField({
    super.key,
    required this.controller,
    required this.hint,
    required this.onChanged,
    this.onClear,
    this.showClear = false,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;
  final VoidCallback? onClear;
  final bool showClear;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      height: 52,
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: cs.outlineVariant),
      ),
      padding: const EdgeInsetsDirectional.only(start: 16, end: 4),
      child: Row(
        children: [
          Icon(Icons.search_rounded, color: cs.onSurfaceVariant),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              textInputAction: TextInputAction.search,
              style: TextStyle(fontSize: 15, color: cs.onSurface),
              decoration: InputDecoration(
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                isCollapsed: true,
                hintText: hint,
                hintStyle: TextStyle(color: cs.onSurfaceVariant),
              ),
            ),
          ),
          if (showClear)
            Semantics(
              button: true,
              label: 'Clear search',
              child: GestureDetector(
                onTap: onClear,
                behavior: HitTestBehavior.opaque,
                child: SizedBox(
                  width: 44,
                  height: 44,
                  child: Icon(Icons.close_rounded, color: cs.onSurfaceVariant),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ───────────────────────────── Form input ─────────────────────────────

/// Plain text input for seller forms (the label sits above it, in a form
/// section). Surface fill, 17 px radius, gold focus ring, 48 px minimum.
class SellerInput extends StatelessWidget {
  const SellerInput({
    super.key,
    this.controller,
    this.onChanged,
    this.hintText,
    this.maxLines = 1,
    this.maxLength,
    this.keyboardType,
    this.prefixIcon,
    this.suffixIcon,
    this.readOnly = false,
    this.enabled = true,
    this.validator,
    this.onTap,
    this.textInputAction,
  });

  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final String? hintText;
  final int? maxLines;
  final int? maxLength;
  final TextInputType? keyboardType;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final bool readOnly;
  final bool enabled;
  final String? Function(String?)? validator;
  final VoidCallback? onTap;
  final TextInputAction? textInputAction;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(17),
      borderSide: BorderSide(color: c, width: w),
    );
    return TextFormField(
      controller: controller,
      onChanged: onChanged,
      maxLines: maxLines,
      maxLength: maxLength,
      keyboardType: keyboardType,
      readOnly: readOnly,
      enabled: enabled,
      validator: validator,
      onTap: onTap,
      textInputAction: textInputAction,
      cursorColor: Luxe.gold,
      style: TextStyle(
        fontWeight: FontWeight.w500,
        fontSize: 15,
        color: cs.onSurface,
      ),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: TextStyle(
          color: cs.onSurfaceVariant.withValues(alpha: .7),
          fontWeight: FontWeight.w400,
        ),
        counterText: '',
        prefixIcon: prefixIcon,
        prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: enabled ? cs.surface : cs.surfaceContainerHighest,
        isDense: false,
        constraints: const BoxConstraints(minHeight: 48),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: border(cs.outlineVariant),
        enabledBorder: border(cs.outlineVariant),
        disabledBorder: border(cs.outlineVariant.withValues(alpha: .6)),
        focusedBorder: border(Luxe.gold, 1.6),
        errorBorder: border(cs.error),
        focusedErrorBorder: border(cs.error, 1.6),
      ),
    );
  }
}

/// Titled card for one section of a long seller form (serif title, optional
/// hint, body).
class SellerFormSection extends StatelessWidget {
  const SellerFormSection({
    super.key,
    required this.title,
    this.hint,
    required this.child,
  });

  final String title;
  final String? hint;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return SizedBox(
      width: double.infinity,
      child: LuxeSurface(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(
                fontFamily: Luxe.serif,
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: cs.onSurface,
              ),
            ),
            if (hint != null)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  hint!,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.4,
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ),
            const SizedBox(height: 14),
            child,
          ],
        ),
      ),
    );
  }
}

/// Row with an icon, title, subtitle and a switch (list on marketplace, PDF
/// stamping, visibility ...). 56 px minimum.
class SellerToggleTile extends StatelessWidget {
  const SellerToggleTile({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final bool value;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Semantics(
      toggled: value,
      label: title,
      child: GestureDetector(
        onTap: onChanged,
        behavior: HitTestBehavior.opaque,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
          decoration: BoxDecoration(
            color: cs.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: cs.outlineVariant),
          ),
          child: Row(
            children: [
              Icon(icon, size: 20, color: Luxe.goldDeep),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: cs.onSurface,
                      ),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        style: TextStyle(
                          fontSize: 12,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              Switch(
                value: value,
                onChanged: (_) => onChanged(),
                activeThumbColor: Colors.white,
                activeTrackColor: Luxe.brand,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Dashed-outline "add another" button (Add variant, Add file ...). 48 px.
class SellerAddButton extends StatelessWidget {
  const SellerAddButton({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 48),
          decoration: BoxDecoration(
            color: Luxe.gold.withValues(alpha: .08),
            borderRadius: BorderRadius.circular(17),
            border: Border.all(color: Luxe.gold.withValues(alpha: .6)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.add_rounded, size: 18, color: Luxe.goldDeep),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Luxe.goldDeep,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Checkbox row (44 px target) bound to a plain bool + callback.
class SellerCheckRow extends StatelessWidget {
  const SellerCheckRow({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Semantics(
      checked: value,
      label: label,
      child: GestureDetector(
        onTap: onChanged,
        behavior: HitTestBehavior.opaque,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: value ? Luxe.brand : cs.surface,
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(
                    color: value ? Luxe.brand : cs.outline,
                    width: 1.5,
                  ),
                ),
                child: value
                    ? const Icon(
                        Icons.check_rounded,
                        size: 15,
                        color: Colors.white,
                      )
                    : null,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(fontSize: 14, color: cs.onSurface),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tap-to-open select field (looks like an input with a chevron).
class SellerPickerField extends StatelessWidget {
  const SellerPickerField({
    super.key,
    required this.text,
    required this.placeholder,
    required this.onTap,
    this.loading = false,
  });

  final String text;
  final String placeholder;
  final VoidCallback onTap;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: text.isEmpty ? placeholder : text,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: cs.surface,
            borderRadius: BorderRadius.circular(17),
            border: Border.all(color: cs.outlineVariant),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  text.isEmpty ? placeholder : text,
                  style: TextStyle(
                    fontSize: 15,
                    color: text.isEmpty ? cs.onSurfaceVariant : cs.onSurface,
                  ),
                ),
              ),
              loading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Luxe.goldDeep,
                      ),
                    )
                  : Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: cs.onSurfaceVariant,
                    ),
            ],
          ),
        ),
      ),
    );
  }
}

// ───────────────────────────── Filter chip row ─────────────────────────────

/// Horizontal chip row with optional counts, e.g. "To ship (12)". Counts are
/// the server's; a null count shows the bare label.
class SellerFilterChipRow<T> extends StatelessWidget {
  const SellerFilterChipRow({
    super.key,
    required this.values,
    required this.selected,
    required this.labelOf,
    required this.onSelected,
    this.countOf,
    this.keyOf,
    this.padding = const EdgeInsetsDirectional.only(start: 16, end: 40),
  });

  final List<T> values;
  final T selected;
  final String Function(T) labelOf;
  final int? Function(T)? countOf;
  final Key? Function(T)? keyOf;
  final ValueChanged<T> onSelected;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 60,
      child: LuxeEdgeFade(
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: padding,
          itemCount: values.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (_, i) {
            final v = values[i];
            final c = countOf?.call(v);
            return Center(
              child: LuxeChip(
                key: keyOf?.call(v),
                label: c == null ? labelOf(v) : '${labelOf(v)} ($c)',
                selected: v == selected,
                onTap: () => onSelected(v),
              ),
            );
          },
        ),
      ),
    );
  }
}

// ───────────────────────────── Sticky save bar ─────────────────────────────

/// Bottom bar for forms: a primary action (plus optional secondary), padded
/// above the keyboard / home indicator. Use as `bottomNavigationBar`.
class SellerSaveBar extends StatelessWidget {
  const SellerSaveBar({
    super.key,
    required this.label,
    required this.onPressed,
    this.busy = false,
    this.secondaryLabel,
    this.onSecondary,
    this.hint,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool busy;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        border: Border(
          top: BorderSide(color: cs.outlineVariant.withValues(alpha: .7)),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (hint != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    hint!,
                    style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                  ),
                ),
              Row(
                children: [
                  if (secondaryLabel != null) ...[
                    Expanded(
                      child: LuxeButton(
                        label: secondaryLabel!,
                        style: LuxeButtonStyle.ghost,
                        height: 48,
                        onPressed: busy ? null : onSecondary,
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    flex: 2,
                    child: LuxeButton(
                      key: const Key('sellerSave'),
                      label: label,
                      height: 48,
                      onPressed: busy ? null : onPressed,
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

// ───────────────────────────── Section list row ─────────────────────────────

/// Grouped list row (More menu, settings): icon tile, title, subtitle, and an
/// optional count/lock chip. 56+ px target.
class SellerSectionRow extends StatelessWidget {
  const SellerSectionRow({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailingText,
    this.badge,
    this.locked = false,
    this.onTap,
    this.danger = false,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final String? trailingText;

  /// A count pill (e.g. returns waiting). Hidden when null or 0.
  final int? badge;
  final bool locked;
  final bool danger;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tint = danger ? const Color(0xFFDE4560) : Luxe.goldDeep;
    return LuxeListItem(
      title: title,
      subtitle: subtitle,
      danger: danger,
      onTap: onTap,
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: tint.withValues(alpha: .13),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, size: 19, color: tint),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (badge != null && badge! > 0)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 4),
              child: LuxeBadge('$badge', tone: LuxeTone.gold),
            ),
          if (trailingText != null)
            Text(
              trailingText!,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: cs.onSurfaceVariant,
              ),
            ),
          if (locked)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 6),
              child: Icon(
                Icons.lock_outline_rounded,
                size: 16,
                color: cs.onSurfaceVariant,
              ),
            ),
          if (onTap != null)
            Icon(Icons.chevron_right_rounded, color: cs.onSurfaceVariant),
        ],
      ),
    );
  }
}

// ───────────────────────────── Note / lock cards ─────────────────────────────

/// Informational note card (neutral, gold-tinted).
class SellerNoteCard extends StatelessWidget {
  const SellerNoteCard({
    super.key,
    required this.text,
    this.title,
    this.icon = Icons.info_outline_rounded,
    this.tone = LuxeTone.gold,
    this.action,
  });

  final String text;
  final String? title;
  final IconData icon;
  final LuxeTone tone;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tint = switch (tone) {
      LuxeTone.bad => const Color(0xFFDE4560),
      LuxeTone.warn => const Color(0xFFB97A14),
      LuxeTone.ok => const Color(0xFF17A07A),
      LuxeTone.blue => Luxe.royal,
      _ => Luxe.goldDeep,
    };
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: tint.withValues(alpha: .09),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: tint.withValues(alpha: .3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: tint),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: Text(
                      title!,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: cs.onSurface,
                      ),
                    ),
                  ),
                Text(
                  text,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: cs.onSurface,
                  ),
                ),
                if (action != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: action!,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Plan-lock card: shown instead of an error when the seller's plan does not
/// include a feature. [action] is typically a "See plans" button.
class SellerLockCard extends StatelessWidget {
  const SellerLockCard({
    super.key,
    required this.title,
    required this.text,
    this.action,
  });

  final String title;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return LuxeSurface(
      padding: const EdgeInsets.all(18),
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: Luxe.gold.withValues(alpha: .16),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(
              Icons.lock_outline_rounded,
              color: Luxe.goldDeep,
              size: 24,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: Luxe.serif,
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: cs.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              height: 1.4,
              color: cs.onSurfaceVariant,
            ),
          ),
          if (action != null) ...[const SizedBox(height: 14), action!],
        ],
      ),
    );
  }
}

// ───────────────────────────── Area chart card ─────────────────────────────

/// Title + area/line chart of server-sent [values]. Renders nothing when
/// there are fewer than two points (no fake curve). [caption] is e.g. the
/// date range. The chart only plots; it never computes money.
class SellerAreaChartCard extends StatelessWidget {
  const SellerAreaChartCard({
    super.key,
    required this.title,
    required this.values,
    this.caption,
    this.headline,
    this.startLabel,
    this.endLabel,
  });

  final String title;
  final List<double> values;
  final String? caption;
  final String? headline;
  final String? startLabel;
  final String? endLabel;

  @override
  Widget build(BuildContext context) {
    if (values.length < 2) return const SizedBox.shrink();
    final cs = Theme.of(context).colorScheme;
    return LuxeSurface(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: cs.onSurface,
                  ),
                ),
              ),
              if (headline != null)
                Text(
                  headline!,
                  style: TextStyle(
                    fontFamily: Luxe.serif,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: cs.onSurface,
                  ),
                ),
            ],
          ),
          if (caption != null)
            Text(
              caption!,
              style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
            ),
          const SizedBox(height: 12),
          SizedBox(
            height: 120,
            width: double.infinity,
            child: Semantics(
              label: '$title chart',
              child: CustomPaint(
                painter: _AreaPainter(values, Luxe.gold, cs.outlineVariant),
              ),
            ),
          ),
          if (startLabel != null || endLabel != null) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: Text(
                    startLabel ?? '',
                    style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                  ),
                ),
                Text(
                  endLabel ?? '',
                  style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _AreaPainter extends CustomPainter {
  _AreaPainter(this.values, this.color, this.grid);
  final List<double> values;
  final Color color;
  final Color grid;

  @override
  void paint(Canvas canvas, Size size) {
    final maxV = values.reduce(math.max);
    final minV = math.min(0.0, values.reduce(math.min));
    final span = (maxV - minV) == 0 ? 1.0 : (maxV - minV);
    final gridPaint = Paint()
      ..color = grid.withValues(alpha: .6)
      ..strokeWidth = 1;
    for (var i = 0; i < 3; i++) {
      final y = size.height * i / 2;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
    Offset pt(int i) => Offset(
      size.width * i / (values.length - 1),
      size.height - (values[i] - minV) / span * (size.height - 6) - 3,
    );
    final line = Path()..moveTo(pt(0).dx, pt(0).dy);
    for (var i = 1; i < values.length; i++) {
      final a = pt(i - 1), b = pt(i);
      final mx = (a.dx + b.dx) / 2;
      line.cubicTo(mx, a.dy, mx, b.dy, b.dx, b.dy);
    }
    final fill = Path.from(line)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withValues(alpha: .35), color.withValues(alpha: 0)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      line,
      Paint()
        ..color = Luxe.goldDeep
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_AreaPainter old) =>
      old.values != values || old.color != color;
}
