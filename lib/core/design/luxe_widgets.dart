import 'dart:ui';

import 'package:book_store_app/core/design/luxe.dart';
import 'package:book_store_app/core/design/edudeen_logo.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Shared "Luxe" building blocks. Screens should use these instead of
/// hand-styled containers so the whole app stays consistent
/// (see docs/DESIGN_SYSTEM.md and docs/design/Edudeen_Luxe_UI.html).

// ───────────────────────────── Button ─────────────────────────────

enum LuxeButtonStyle { gold, ink, ghost, danger }

class LuxeButton extends StatefulWidget {
  const LuxeButton({
    super.key,
    required this.label,
    this.onPressed,
    this.style = LuxeButtonStyle.gold,
    this.icon,
    this.trailing,
    this.loading = false,
    this.expand = true,
    this.height = 54,
    this.dark = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final LuxeButtonStyle style;
  final IconData? icon;
  final IconData? trailing;
  final bool loading;
  final bool expand;
  final double height;

  /// Ghost buttons on dark screens.
  final bool dark;

  @override
  State<LuxeButton> createState() => _LuxeButtonState();
}

class _LuxeButtonState extends State<LuxeButton> with SingleTickerProviderStateMixin {
  // Created only when a style actually shows the sheen (a lazy `late final`
  // that first ran inside dispose() created a controller on a dead element).
  AnimationController? _sheenController;
  AnimationController get _sheen =>
      _sheenController ??= AnimationController(vsync: this, duration: const Duration(milliseconds: 4500))..repeat();
  bool _down = false;

  @override
  void dispose() {
    _sheenController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final enabled = widget.onPressed != null && !widget.loading;
    final radius = BorderRadius.circular(18);

    late final BoxDecoration deco;
    late final Color fg;
    var shine = true;
    switch (widget.style) {
      case LuxeButtonStyle.gold:
        deco = BoxDecoration(gradient: Luxe.goldGradient, borderRadius: radius, boxShadow: Luxe.shadowGold);
        fg = Luxe.onGold;
      case LuxeButtonStyle.ink:
        deco = BoxDecoration(gradient: Luxe.inkGradient, borderRadius: radius, boxShadow: Luxe.shadowSoft(false));
        fg = Colors.white;
      case LuxeButtonStyle.ghost:
        deco = BoxDecoration(
          color: widget.dark ? Colors.white.withValues(alpha: .06) : cs.surface,
          borderRadius: radius,
          border: Border.all(color: widget.dark ? Colors.white.withValues(alpha: .2) : cs.outlineVariant),
        );
        fg = widget.dark ? Colors.white : cs.onSurface;
        shine = false;
      case LuxeButtonStyle.danger:
        deco = BoxDecoration(
          color: cs.error.withValues(alpha: .1),
          borderRadius: radius,
          border: Border.all(color: cs.error.withValues(alpha: .25)),
        );
        fg = cs.error;
        shine = false;
    }

    final content = widget.loading
        ? SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: fg))
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.icon != null) ...[Icon(widget.icon, size: 20, color: fg), const SizedBox(width: 9)],
              Flexible(
                child: Text(
                  widget.label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: fg, fontWeight: FontWeight.w600, fontSize: 15, letterSpacing: .2),
                ),
              ),
              if (widget.trailing != null) ...[
                const SizedBox(width: 6),
                Icon(widget.trailing, size: 20, color: fg),
              ],
            ],
          );

    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? (_) => setState(() => _down = true) : null,
        onTapUp: enabled ? (_) => setState(() => _down = false) : null,
        onTapCancel: () => setState(() => _down = false),
        onTap: enabled ? widget.onPressed : null,
        child: AnimatedScale(
          scale: _down ? .97 : 1,
          duration: const Duration(milliseconds: 120),
          child: Opacity(
            opacity: enabled || widget.loading ? 1 : .55,
            child: Container(
              height: widget.height,
              width: widget.expand ? double.infinity : null,
              padding: widget.expand ? null : const EdgeInsets.symmetric(horizontal: 20),
              decoration: deco,
              child: ClipRRect(
                borderRadius: radius,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    if (shine && enabled)
                      Positioned.fill(
                        child: IgnorePointer(
                          child: AnimatedBuilder(
                            animation: _sheen,
                            builder: (_, __) {
                              final p = ((_sheen.value - .6) / .4).clamp(0.0, 1.0);
                              return FractionalTranslation(
                                translation: Offset(-1 + p * 3.4, 0),
                                child: FractionallySizedBox(
                                  widthFactor: .35,
                                  alignment: AlignmentDirectional.centerStart,
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [
                                          Colors.white.withValues(alpha: 0),
                                          Colors.white.withValues(alpha: .42),
                                          Colors.white.withValues(alpha: 0),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    content,
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ───────────────────────────── Text field ─────────────────────────────

class LuxeField extends StatelessWidget {
  const LuxeField({
    super.key,
    required this.label,
    this.controller,
    this.obscure = false,
    this.keyboardType,
    this.textInputAction,
    this.validator,
    this.onChanged,
    this.onSubmitted,
    this.suffix,
    this.dark = false,
    this.maxLines = 1,
    this.maxLength,
    this.errorText,
    this.enabled = true,
    this.autofillHints,
  });

  final String label;
  final TextEditingController? controller;
  final bool obscure;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final Widget? suffix;

  /// Use on dark screens (splash/auth/onboarding).
  final bool dark;
  final int maxLines;
  final int? maxLength;
  final String? errorText;
  final bool enabled;
  final Iterable<String>? autofillHints;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final fill = dark ? Colors.white.withValues(alpha: .07) : cs.surface;
    final line = dark ? Colors.white.withValues(alpha: .14) : cs.outlineVariant;
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(17),
          borderSide: BorderSide(color: c, width: w),
        );

    return TextFormField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      validator: validator,
      onChanged: onChanged,
      onFieldSubmitted: onSubmitted,
      enabled: enabled,
      maxLines: obscure ? 1 : maxLines,
      maxLength: maxLength,
      autofillHints: autofillHints,
      cursorColor: Luxe.gold,
      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15, color: dark ? Colors.white : cs.onSurface),
      decoration: InputDecoration(
        labelText: label,
        errorText: errorText,
        errorStyle: dark ? const TextStyle(color: Color(0xFFFF9C94), fontWeight: FontWeight.w600) : null,
        counterText: '',
        suffixIcon: suffix,
        filled: true,
        fillColor: fill,
        contentPadding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
        labelStyle: TextStyle(color: dark ? Luxe.mutedOnDark : cs.onSurfaceVariant, fontWeight: FontWeight.w500),
        floatingLabelStyle: TextStyle(
          color: dark ? Luxe.goldLight : Luxe.goldDeep,
          fontWeight: FontWeight.w600,
          letterSpacing: .6,
        ),
        border: border(line),
        enabledBorder: border(line),
        focusedBorder: border(Luxe.gold, 1.6),
        errorBorder: border(cs.error),
        focusedErrorBorder: border(cs.error, 1.6),
      ),
    );
  }
}

// ───────────────────────────── Surfaces ─────────────────────────────

class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 24,
    this.dark = false,
    this.borderColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final bool dark;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final br = BorderRadius.circular(radius);
    return ClipRRect(
      borderRadius: br,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: br,
            color: dark ? Colors.white.withValues(alpha: .08) : cs.surface.withValues(alpha: .72),
            border: Border.all(color: borderColor ?? (dark ? Colors.white.withValues(alpha: .13) : cs.outlineVariant)),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Dark gradient backdrop with soft glows: splash, onboarding, auth.
class LuxeNightBackdrop extends StatelessWidget {
  const LuxeNightBackdrop({super.key, required this.child, this.glows = true});

  final Widget child;
  final bool glows;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: Luxe.nightBackdrop),
      // expand: the backdrop fills the screen even when the content is short
      // (it used to stop where the content ended).
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (glows) ...[
            Positioned(
              right: -90,
              top: 40,
              child: _glow(300, Luxe.gold.withValues(alpha: .26)),
            ),
            Positioned(
              left: -110,
              bottom: 120,
              child: _glow(320, Luxe.royal.withValues(alpha: .45)),
            ),
          ],
          child,
        ],
      ),
    );
  }

  static Widget _glow(double size, Color color) => IgnorePointer(
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(colors: [color, color.withValues(alpha: 0)]),
          ),
        ),
      );
}

// ───────────────────────────── Badge / header ─────────────────────────────

enum LuxeTone { ok, bad, warn, gold, blue, muted }

class LuxeBadge extends StatelessWidget {
  const LuxeBadge(this.label, {super.key, this.tone = LuxeTone.gold, this.icon, this.dark = false});

  final String label;
  final LuxeTone tone;
  final IconData? icon;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final (Color fg, Color bg) = switch (tone) {
      LuxeTone.ok => (const Color(0xFF17A07A), const Color(0xFF17A07A).withValues(alpha: .13)),
      LuxeTone.bad => (const Color(0xFFDE4560), const Color(0xFFDE4560).withValues(alpha: .12)),
      LuxeTone.warn => (const Color(0xFFB97A14), const Color(0xFFE39B2D).withValues(alpha: .16)),
      LuxeTone.gold => (dark ? Luxe.goldLight : Luxe.goldDeep, Luxe.gold.withValues(alpha: .2)),
      LuxeTone.blue => (dark ? const Color(0xFFCFE0F7) : Luxe.royal, Luxe.royal.withValues(alpha: .14)),
      LuxeTone.muted => (cs.onSurfaceVariant, cs.surfaceContainerHighest),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(99)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 12, color: fg), const SizedBox(width: 4)],
          Text(label, style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: .3)),
        ],
      ),
    );
  }
}

class LuxeSectionHeader extends StatelessWidget {
  const LuxeSectionHeader(this.title, {super.key, this.action, this.onAction, this.padding = const EdgeInsets.fromLTRB(20, 26, 20, 12)});

  final String title;
  final String? action;
  final VoidCallback? onAction;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Expanded(
            child: Text(title, style: const TextStyle(fontFamily: Luxe.serif, fontSize: 17, fontWeight: FontWeight.w600)),
          ),
          if (action != null)
            GestureDetector(
              onTap: onAction,
              child: Text(action!, style: const TextStyle(color: Luxe.goldDeep, fontWeight: FontWeight.w600, fontSize: 12)),
            ),
        ],
      ),
    );
  }
}

// ───────────────────────────── Segmented control ─────────────────────────────

class LuxeSegmented extends StatelessWidget {
  const LuxeSegmented({super.key, required this.items, required this.index, required this.onChanged, this.dark = false});

  final List<String> items;
  final int index;
  final ValueChanged<int> onChanged;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final goldThumb = dark || Theme.of(context).brightness == Brightness.dark;
    final muted = dark ? Luxe.mutedOnDark : cs.onSurfaceVariant;
    return LayoutBuilder(builder: (context, c) {
      final w = (c.maxWidth - 8) / items.length;
      return Container(
        height: 48,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: dark ? Colors.white.withValues(alpha: .07) : cs.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: dark ? Colors.white.withValues(alpha: .12) : cs.outlineVariant),
        ),
        child: Stack(
          children: [
            AnimatedPositionedDirectional(
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOutBack,
              start: w * index,
              top: 0,
              bottom: 0,
              width: w,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: goldThumb ? Luxe.goldGradient : Luxe.inkGradient,
                  borderRadius: BorderRadius.circular(13),
                ),
              ),
            ),
            Row(
              children: [
                for (var i = 0; i < items.length; i++)
                  Expanded(
                    child: Semantics(
                      button: true,
                      selected: i == index,
                      label: items[i],
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => onChanged(i),
                        child: Center(
                          child: AnimatedDefaultTextStyle(
                            duration: const Duration(milliseconds: 250),
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                              color: i == index ? (goldThumb ? Luxe.onGold : Colors.white) : muted,
                            ),
                            child: Text(items[i], maxLines: 1, overflow: TextOverflow.ellipsis),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      );
    });
  }
}

// ───────────────────────────── Floating dock ─────────────────────────────

/// The text scaler for dock labels: the user's scale, never above [max].
TextScaler dockLabelScaler(TextScaler user, {double max = 1.15}) {
  final f = user.scale(1);
  return TextScaler.linear(f > max ? max : f);
}

class LuxeDockItem {
  const LuxeDockItem({this.icon, this.activeIcon, this.svgAsset, this.activeSvgAsset, required this.label, this.badge = 0})
      : assert(icon != null || svgAsset != null, 'Provide an IconData or an SVG asset');

  final IconData? icon;
  final IconData? activeIcon;

  /// Optional SVG asset; when set it replaces [icon] and is tinted with the
  /// dock colour for the current state.
  final String? svgAsset;
  final String? activeSvgAsset;
  final String label;
  final int badge;
}

/// Floating glass navigation dock with a sliding indicator. Used by both the
/// buyer and the seller shells. Pass it as `Scaffold.bottomNavigationBar`.
class LuxeDock extends StatelessWidget {
  const LuxeDock({super.key, required this.items, required this.index, required this.onChanged});

  final List<LuxeDockItem> items;
  final int index;
  final ValueChanged<int> onChanged;

  static const double height = 74;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final radius = BorderRadius.circular(30);
    final selectedFg = dark ? Luxe.onGold : Colors.white;

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 6, 14, 4),
        child: DecoratedBox(
          decoration: BoxDecoration(borderRadius: radius, boxShadow: Luxe.shadowSoft(dark)),
          child: ClipRRect(
            borderRadius: radius,
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
              child: Container(
                height: height,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  borderRadius: radius,
                  color: cs.surface.withValues(alpha: dark ? .78 : .8),
                  border: Border.all(color: cs.outlineVariant),
                ),
                child: LayoutBuilder(builder: (context, c) {
                  final w = c.maxWidth / items.length;
                  return Stack(
                    children: [
                      AnimatedPositionedDirectional(
                        duration: const Duration(milliseconds: 450),
                        curve: Curves.easeOutBack,
                        start: w * index,
                        top: 0,
                        bottom: 0,
                        width: w,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: dark ? Luxe.goldGradient : Luxe.inkGradient,
                            borderRadius: BorderRadius.circular(22),
                            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .35), blurRadius: 18, offset: const Offset(0, 8), spreadRadius: -8)],
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          for (var i = 0; i < items.length; i++)
                            Expanded(
                              child: Semantics(
                                button: true,
                                selected: i == index,
                                label: items[i].label,
                                child: GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () => onChanged(i),
                                  child: _DockTile(
                                    item: items[i],
                                    selected: i == index,
                                    color: i == index ? selectedFg : cs.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  );
                }),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DockTile extends StatelessWidget {
  const _DockTile({required this.item, required this.selected, required this.color});

  final LuxeDockItem item;
  final bool selected;
  final Color color;

  @override
  Widget build(BuildContext context) {
    Widget icon = AnimatedScale(
      scale: selected ? 1.1 : 1,
      duration: const Duration(milliseconds: 300),
      child: item.svgAsset != null
          ? SvgPicture.asset(
              (selected ? item.activeSvgAsset : null) ?? item.svgAsset!,
              width: 23,
              height: 23,
              colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
            )
          : Icon(selected ? (item.activeIcon ?? item.icon) : item.icon, size: 23, color: color),
    );
    if (item.badge > 0) {
      icon = Badge(
        backgroundColor: Luxe.gold,
        textColor: Luxe.onGold,
        label: Text(item.badge > 99 ? '99+' : '${item.badge}'),
        child: icon,
      );
    }
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        icon,
        const SizedBox(height: 3),
        // Dock labels grow with the text size only up to x1.15 (the tab bar has a
        // fixed width); the full label stays in the Semantics node above.
        // The 5 tiles are ~63 dp wide on a 360 dp phone: keep a little air on
        // both sides so a long label ("Dashboard") never touches the pill edge.
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 5),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              item.label,
              maxLines: 1,
              textScaler: dockLabelScaler(MediaQuery.textScalerOf(context)),
              style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ],
    );
  }
}


// ───────────────────────────── Motion ─────────────────────────────

/// Fade + rise on first paint. Siblings pass an increasing [order] so they
/// stagger by 45 ms (capped, total stays under 600 ms). Skipped when the
/// system asks to reduce motion.
class LuxeRise extends StatefulWidget {
  const LuxeRise({super.key, required this.child, this.order = 0});

  final Widget child;
  final int order;

  @override
  State<LuxeRise> createState() => _LuxeRiseState();
}

class _LuxeRiseState extends State<LuxeRise> with SingleTickerProviderStateMixin {
  static const int _baseMs = 400;
  late final int _delayMs = (widget.order * 45).clamp(0, 180);
  late final AnimationController _c = AnimationController(vsync: this, duration: Duration(milliseconds: _baseMs + _delayMs));
  late final Animation<double> _t = CurvedAnimation(
    parent: _c,
    curve: Interval(_delayMs / (_baseMs + _delayMs), 1, curve: Curves.easeOutCubic),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _c.value = 1;
    } else {
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _t,
      child: widget.child,
      builder: (_, child) => Opacity(
        opacity: _t.value,
        child: Transform.translate(offset: Offset(0, 16 * (1 - _t.value)), child: child),
      ),
    );
  }
}

// ───────────────────────────── Auth scaffold ─────────────────────────────

/// Shared frame of the dark auth screens: night backdrop, logo tile, optional
/// back button, serif title + subtitle, then [children] in a scroll view.
/// RTL-safe (directional paddings and a direction-aware back arrow).
class LuxeAuthScaffold extends StatelessWidget {
  const LuxeAuthScaffold({
    super.key,
    required this.title,
    this.subtitle,
    required this.children,
    this.showBack = true,
    this.onBack,
    this.titleWidget,
    this.subtitleWidget,
    this.scrollKey,
  });

  final String title;
  final String? subtitle;
  final List<Widget> children;
  final bool showBack;
  final VoidCallback? onBack;

  /// Replaces the title text (e.g. an animated switcher).
  final Widget? titleWidget;
  final Widget? subtitleWidget;
  final Key? scrollKey;

  @override
  Widget build(BuildContext context) {
    final canPop = showBack && Navigator.of(context).canPop();
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Luxe.midnight,
        body: LuxeNightBackdrop(
          child: SafeArea(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: () => FocusScope.of(context).unfocus(),
              child: SingleChildScrollView(
                key: scrollKey,
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsetsDirectional.fromSTEB(24, 16, 24, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LuxeRise(
                      child: Row(
                        children: [
                          const EdudeenLogoTile(size: 56, radius: 18),
                          const Spacer(),
                          if (canPop)
                            Semantics(
                              button: true,
                              label: MaterialLocalizations.of(context).backButtonTooltip,
                              child: GestureDetector(
                                onTap: onBack ?? () => Navigator.of(context).maybePop(),
                                child: Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: .08),
                                    borderRadius: BorderRadius.circular(15),
                                    border: Border.all(color: Colors.white.withValues(alpha: .14)),
                                  ),
                                  child: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 22),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 26),
                    LuxeRise(
                      order: 1,
                      child: titleWidget ??
                          Text(
                            title,
                            style: const TextStyle(
                              fontFamily: Luxe.serif,
                              fontSize: 22,
                              height: 1.15,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                    ),
                    if (subtitle != null || subtitleWidget != null) ...[
                      const SizedBox(height: 8),
                      LuxeRise(
                        order: 1,
                        child: subtitleWidget ?? Text(subtitle!, style: TextStyle(color: Luxe.mutedOnDark, fontSize: 15, height: Directionality.of(context) == TextDirection.rtl ? 1.9 : 1.45)),
                      ),
                    ],
                    const SizedBox(height: 24),
                    ...children,
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
