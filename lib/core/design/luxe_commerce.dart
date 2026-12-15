import 'package:book_store_app/app/components/common_image_view.dart';
import 'package:book_store_app/core/design/luxe.dart';
import 'package:flutter/material.dart';

/// Commerce building blocks shared by the buyer screens (cards, covers,
/// chips, hero). Colours come from the theme / Luxe tokens, never from a
/// hard-coded surface colour, so dark mode is a theme switch away.

const List<List<Color>> _coverPalettes = [
  [Color(0xFF1F5A9C), Color(0xFF0A2342)],
  [Color(0xFF6D28D9), Color(0xFF2E1065)],
  [Color(0xFF15803D), Color(0xFF052E16)],
  [Color(0xFFC2410C), Color(0xFF431407)],
  [Color(0xFFBE185D), Color(0xFF4A0D2B)],
  [Color(0xFF0F766E), Color(0xFF042F2E)],
];

/// A product cover. [style] 'book' adds a spine and soft sheen, anything else
/// is flat. With no image it paints a gradient cover with the [title] in the
/// display serif, so a product without a photo still looks intentional.
class LuxeProductCover extends StatelessWidget {
  const LuxeProductCover({super.key, required this.title, this.imageUrl, this.style, this.radius = 16, this.endInset = 0});

  final String title;
  final String? imageUrl;
  final String? style;
  final double radius;

  /// Space kept free at the end of the cover for something laid on top of it
  /// (the add-to-cart button), so the title is never clipped under it.
  final double endInset;

  bool get _book => style == 'book';

  @override
  Widget build(BuildContext context) {
    final hasImage = imageUrl != null && imageUrl!.isNotEmpty;
    final palette = _coverPalettes[title.hashCode.abs() % _coverPalettes.length];
    final br = BorderRadiusDirectional.only(
      topStart: Radius.circular(_book ? 6 : radius),
      bottomStart: Radius.circular(_book ? 6 : radius),
      topEnd: Radius.circular(radius),
      bottomEnd: Radius.circular(radius),
    );
    final cover = ClipRRect(
      borderRadius: br,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (hasImage)
            CommonImageView(url: imageUrl, fit: BoxFit.cover, width: double.infinity, height: double.infinity)
          else
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: palette),
              ),
              child: Padding(
                padding: EdgeInsetsDirectional.fromSTEB(12, 12, 12 + endInset, 12),
                child: Align(
                  alignment: AlignmentDirectional.bottomStart,
                  child: Text(
                    title,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    // Decorative cover text: it does not grow with the text scale (it would clip in small covers).
                    textScaler: TextScaler.noScaling,
                    style: const TextStyle(fontFamily: Luxe.serif, fontSize: 16, height: 1.15, fontWeight: FontWeight.w600, color: Colors.white),
                  ),
                ),
              ),
            ),
          if (_book) ...[
            // Spine: a dark band with a bright hinge line, mirrored in RTL.
            PositionedDirectional(
              start: 0,
              top: 0,
              bottom: 0,
              width: 9,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: AlignmentDirectional.centerStart,
                    end: AlignmentDirectional.centerEnd,
                    colors: [Colors.black.withValues(alpha: .38), Colors.white.withValues(alpha: .22), Colors.transparent],
                    stops: const [0, .55, 1],
                  ),
                ),
              ),
            ),
            // Soft sheen across the cover.
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Colors.white.withValues(alpha: .14), Colors.transparent, Colors.black.withValues(alpha: .12)],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: br,
        boxShadow: _book
            ? [BoxShadow(color: Colors.black.withValues(alpha: .28), blurRadius: 16, offset: const Offset(3, 8), spreadRadius: -6)]
            : null,
      ),
      child: cover,
    );
  }
}

/// Grid/rail product card. Everything shown is passed in already formatted
/// (prices come from the server and are formatted by the caller); the card
/// never computes money. [ratingCount] below 1 hides the rating.
class LuxeProductCard extends StatelessWidget {
  const LuxeProductCard({
    super.key,
    required this.title,
    required this.priceText,
    this.imageUrl,
    this.coverStyle,
    this.compareAtText,
    this.subtitle,
    this.badge,
    this.rating = 0,
    this.ratingCount = 0,
    this.heart,
    this.onAddToCart,
    this.onTap,
    this.verified = false,
  });

  final String title;
  final String priceText;
  final String? imageUrl;
  final String? coverStyle;
  final String? compareAtText;
  final String? subtitle;
  final String? badge;
  final double rating;
  final int ratingCount;
  final Widget? heart;
  final VoidCallback? onAddToCart;
  final VoidCallback? onTap;
  final bool verified;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Semantics(
      button: true,
      label: title,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            color: cs.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: cs.outlineVariant.withValues(alpha: .6)),
            boxShadow: Luxe.shadowSoft(dark),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(child: LuxeProductCover(title: title, imageUrl: imageUrl, style: coverStyle, endInset: onAddToCart != null ? 40 : 0)),
                    if (badge != null)
                      PositionedDirectional(
                        top: 8,
                        start: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(gradient: Luxe.goldGradient, borderRadius: BorderRadius.circular(99)),
                          child: Text(badge!, style: const TextStyle(color: Luxe.onGold, fontSize: 12, fontWeight: FontWeight.w600)),
                        ),
                      ),
                    if (heart != null) PositionedDirectional(top: 4, end: 4, child: heart!),
                    if (onAddToCart != null)
                      PositionedDirectional(
                        bottom: 6,
                        end: 6,
                        child: Semantics(
                          button: true,
                          label: 'Add to cart',
                          child: GestureDetector(
                            onTap: onAddToCart,
                            behavior: HitTestBehavior.opaque,
                            child: SizedBox(
                              width: 44,
                              height: 44,
                              child: Center(
                                child: Container(
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    gradient: Luxe.inkGradient,
                                    shape: BoxShape.circle,
                                    boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .3), blurRadius: 10, offset: const Offset(0, 4))],
                                  ),
                                  child: const Icon(Icons.add_shopping_cart_rounded, size: 17, color: Colors.white),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, height: 1.3, fontWeight: FontWeight.w500, color: cs.onSurface)),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Row(
                  children: [
                    Flexible(child: Text(subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant))),
                    if (verified) ...[const SizedBox(width: 3), Icon(Icons.verified_rounded, size: 12, color: Luxe.royal)],
                  ],
                ),
              ],
              const SizedBox(height: 4),
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 6,
                children: [
                  Text(priceText, style: TextStyle(fontFamily: Luxe.serif, fontSize: 15, fontWeight: FontWeight.w600, color: cs.onSurface)),
                  if (compareAtText != null)
                    Text(compareAtText!, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant, decoration: TextDecoration.lineThrough)),
                ],
              ),
              if (ratingCount >= 1) ...[
                const SizedBox(height: 3),
                Row(
                  children: [
                    const Icon(Icons.star_rounded, size: 13, color: Luxe.gold),
                    const SizedBox(width: 2),
                    Text(rating.toStringAsFixed(1), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: cs.onSurfaceVariant)),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Selectable pill (filters, child picker, store tabs). Min height 44.
class LuxeChip extends StatelessWidget {
  const LuxeChip({super.key, required this.label, required this.selected, this.onTap, this.icon});

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fg = selected ? (dark ? Luxe.onGold : Colors.white) : cs.onSurface;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          constraints: const BoxConstraints(minHeight: 44, minWidth: 72),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            gradient: selected ? (dark ? Luxe.goldGradient : Luxe.inkGradient) : null,
            color: selected ? null : cs.surface,
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: selected ? Colors.transparent : cs.outlineVariant),
          ),
          // widthFactor 1: size to the content (a Container with `alignment`
          // would stretch to the full width inside a Wrap).
          child: Center(
            widthFactor: 1,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[Icon(icon, size: 16, color: fg), const SizedBox(width: 6)],
                Flexible(child: Text(label, style: TextStyle(color: fg, fontSize: 13, fontWeight: FontWeight.w600))),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A thin progress bar that fills on first paint (250-600 ms). [value] is
/// 0..1. Only for non-money values (progress, ratings, stock).
class LuxeProgressBar extends StatelessWidget {
  const LuxeProgressBar({super.key, required this.value, this.height = 8});

  final double value;
  final double height;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(99),
      child: Container(
        height: height,
        color: cs.outlineVariant.withValues(alpha: .6),
        alignment: AlignmentDirectional.centerStart,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: value.clamp(0, 1)),
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeOutCubic,
          builder: (_, v, __) => FractionallySizedBox(
            widthFactor: v,
            child: DecoratedBox(decoration: BoxDecoration(gradient: Luxe.goldGradient, borderRadius: BorderRadius.circular(99))),
          ),
        ),
      ),
    );
  }
}

/// Navy hero surface with soft glows, for sale / premium / course banners.
class LuxeHeroCard extends StatelessWidget {
  const LuxeHeroCard({super.key, required this.child, this.padding = const EdgeInsets.all(18), this.radius = 26, this.backgroundImage});

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final String? backgroundImage;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Container(
        decoration: BoxDecoration(
          gradient: Luxe.heroGradient,
          boxShadow: Luxe.shadowSoft(false),
        ),
        child: Stack(
          children: [
            if (backgroundImage != null && backgroundImage!.isNotEmpty)
              Positioned.fill(
                child: Opacity(opacity: .28, child: CommonImageView(url: backgroundImage, fit: BoxFit.cover, width: double.infinity, height: double.infinity)),
              ),
            PositionedDirectional(
              end: -40,
              top: -40,
              child: Container(
                width: 190,
                height: 190,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [Luxe.gold.withValues(alpha: .3), Luxe.gold.withValues(alpha: 0)]),
                ),
              ),
            ),
            Padding(padding: padding, child: child),
          ],
        ),
      ),
    );
  }
}

/// Counts up to [value] on first paint (400-600 ms). For plain counts only
/// (followers, products, reviews). NEVER use it for money.
class LuxeCountUp extends StatelessWidget {
  const LuxeCountUp(this.value, {super.key, this.style});

  final int value;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.toDouble()),
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeOutCubic,
      builder: (_, v, __) => Text('${v.round()}', style: style),
    );
  }
}

/// Horizontal stepper. [done] marks finished steps, [current] the active one.
/// Purely visual: it reflects state the screen already has.
class LuxeStepper extends StatelessWidget {
  const LuxeStepper({super.key, required this.steps, required this.current, this.done = const {}});

  final List<String> steps;
  final int current;
  final Set<int> done;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < steps.length; i++) ...[
          Expanded(
            child: Column(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    gradient: done.contains(i) || i == current ? Luxe.goldGradient : null,
                    shape: BoxShape.circle,
                    border: done.contains(i) || i == current ? null : Border.all(color: cs.outlineVariant, width: 1.5),
                    boxShadow: i == current ? Luxe.shadowGold : null,
                  ),
                  alignment: Alignment.center,
                  child: done.contains(i)
                      ? const Icon(Icons.check_rounded, size: 18, color: Luxe.onGold)
                      : Text('${i + 1}', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: i == current ? Luxe.onGold : cs.onSurfaceVariant)),
                ),
                const SizedBox(height: 6),
                Text(steps[i],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, fontWeight: i == current ? FontWeight.w600 : FontWeight.w600, color: i == current ? cs.onSurface : cs.onSurfaceVariant)),
              ],
            ),
          ),
          if (i < steps.length - 1)
            Container(
              width: 24,
              height: 2,
              margin: const EdgeInsets.only(top: 16),
              color: done.contains(i) ? Luxe.gold : cs.outlineVariant,
            ),
        ],
      ],
    );
  }
}

/// Selectable option card (address, delivery option, payment method).
class LuxeOptionCard extends StatelessWidget {
  const LuxeOptionCard({super.key, required this.child, required this.selected, this.onTap});

  final Widget child;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: cs.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? Luxe.gold : cs.outlineVariant, width: selected ? 1.8 : 1),
          boxShadow: selected ? Luxe.shadowSoft(false) : null,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 22,
              height: 22,
              margin: const EdgeInsetsDirectional.only(end: 12, top: 2),
              decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: selected ? Luxe.gold : cs.outlineVariant, width: 2)),
              child: selected ? Center(child: Container(width: 10, height: 10, decoration: const BoxDecoration(shape: BoxShape.circle, color: Luxe.gold))) : null,
            ),
            Expanded(child: child),
          ],
        ),
      ),
    );
  }
}

/// Circular progress ring that fills on first paint (500 ms). [percent] is
/// 0..100 and must be a real value; the label shows it as a whole number.
class LuxeProgressRing extends StatelessWidget {
  const LuxeProgressRing({super.key, required this.percent, this.size = 46, this.stroke = 5, this.showLabel = true});

  final double percent;
  final double size;
  final double stroke;
  final bool showLabel;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final v = (percent / 100).clamp(0.0, 1.0);
    return Semantics(
      label: '${percent.round()}%',
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: v),
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeOutCubic,
        builder: (_, t, __) => SizedBox(
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: size,
                height: size,
                child: CircularProgressIndicator(
                  value: t,
                  strokeWidth: stroke,
                  strokeCap: StrokeCap.round,
                  backgroundColor: cs.outlineVariant.withValues(alpha: .6),
                  valueColor: const AlwaysStoppedAnimation(Luxe.gold),
                ),
              ),
              if (showLabel) Text('${percent.round()}%', style: TextStyle(fontSize: size * .21, fontWeight: FontWeight.w600, color: cs.onSurface)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Raised list row used across Account / Orders / Library: a 44+ px target
/// with a leading widget, title, optional subtitle and trailing widget.
class LuxeListItem extends StatelessWidget {
  const LuxeListItem({super.key, required this.title, this.subtitle, this.leading, this.trailing, this.onTap, this.danger = false});

  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final fg = danger ? const Color(0xFFDE4560) : cs.onSurface;
    return Semantics(
      button: onTap != null,
      label: title,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(14, 10, 10, 10),
            child: Row(
              children: [
                if (leading != null) ...[leading!, const SizedBox(width: 12)],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: fg)),
                      if (subtitle != null && subtitle!.isNotEmpty) Text(subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                    ],
                  ),
                ),
                trailing ?? (onTap != null ? Icon(Icons.chevron_right_rounded, color: cs.onSurfaceVariant) : const SizedBox.shrink()),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Soft rounded surface for grouped rows / blocks.
class LuxeSurface extends StatelessWidget {
  const LuxeSurface({super.key, required this.child, this.padding = EdgeInsets.zero, this.radius = 22});

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: .7)),
      ),
      child: child,
    );
  }
}

/// Expandable raised card (FAQ rows, rule lists): a title row with a chevron
/// that rotates, and a body revealed with a short animation. 44+ px target,
/// direction-aware, announces its expanded state to screen readers.
class LuxeExpandCard extends StatefulWidget {
  const LuxeExpandCard({super.key, required this.title, required this.body, this.leading, this.initiallyExpanded = false, this.onExpandedChanged});

  final String title;
  final Widget body;
  final Widget? leading;
  final bool initiallyExpanded;
  final ValueChanged<bool>? onExpandedChanged;

  @override
  State<LuxeExpandCard> createState() => _LuxeExpandCardState();
}

class _LuxeExpandCardState extends State<LuxeExpandCard> {
  late bool _open = widget.initiallyExpanded;

  void _toggle() {
    setState(() => _open = !_open);
    widget.onExpandedChanged?.call(_open);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _open ? Luxe.gold : cs.outlineVariant.withValues(alpha: .7), width: _open ? 1.4 : 1),
        boxShadow: Luxe.shadowSoft(false),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            button: true,
            expanded: _open,
            label: widget.title,
            child: GestureDetector(
              onTap: _toggle,
              behavior: HitTestBehavior.opaque,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 56),
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(14, 10, 10, 10),
                  child: Row(
                    children: [
                      if (widget.leading != null) ...[widget.leading!, const SizedBox(width: 12)],
                      Expanded(child: Text(widget.title, style: TextStyle(fontSize: 15, height: 1.35, fontWeight: FontWeight.w500, color: cs.onSurface))),
                      AnimatedRotation(
                        turns: _open ? .5 : 0,
                        duration: const Duration(milliseconds: 200),
                        child: Icon(Icons.keyboard_arrow_down_rounded, color: cs.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            alignment: Alignment.topCenter,
            child: _open
                ? Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(14, 0, 14, 14),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Divider(height: 1, color: cs.outlineVariant), const SizedBox(height: 12), widget.body]),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}

/// Fades the end edge of a horizontal scroller (RTL-aware) so the last visible
/// chip never looks clipped: wrap a horizontal list that has end padding.
class LuxeEdgeFade extends StatelessWidget {
  const LuxeEdgeFade({super.key, required this.child, this.width = 28});

  final Widget child;
  final double width;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (rect) {
        final stop = (width / rect.width).clamp(0.0, 0.5);
        return LinearGradient(
          begin: rtl ? Alignment.centerRight : Alignment.centerLeft,
          end: rtl ? Alignment.centerLeft : Alignment.centerRight,
          colors: const [Colors.black, Colors.black, Colors.transparent],
          stops: [0, 1 - stop, 1],
        ).createShader(rect);
      },
      child: child,
    );
  }
}
