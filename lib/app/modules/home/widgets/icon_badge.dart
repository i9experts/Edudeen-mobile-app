import 'package:book_store_app/app/components/svg_icon.dart';
import 'package:book_store_app/config/resources/app_icons.dart';
import 'package:book_store_app/core/design/luxe.dart';
import 'package:flutter/material.dart';

/// Rounded-square icon button face (44 dp by default; pass a smaller [size]
/// when it sits inside a 44 dp tap target so neighbours keep a gap) with an
/// optional gold count badge.
class IconBadge extends StatelessWidget {
  final String icon;
  final int count;
  final Widget? child;
  final bool ischild;

  /// Side of the square face. Below 44 the count badge shrinks with it.
  final double size;
  const IconBadge({
    super.key,
    this.ischild = false,
    this.icon = AppIcons.searchIcon,
    this.count = 0,
    this.child,
    this.size = 44,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final compact = size < 44;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: cs.primary.withValues(alpha: .08),
            borderRadius: BorderRadius.circular(size * 0.34),
          ),
          alignment: Alignment.center,
          child: ischild ? child : SvgIcon(assetName: icon, size: compact ? 18 : 20, color: cs.primary),
        ),
        if (count > 0)
          PositionedDirectional(
            top: -3,
            end: -3,
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: compact ? 4 : 5, vertical: 1),
              constraints: BoxConstraints(minWidth: compact ? 16 : 18, minHeight: compact ? 16 : 18),
              decoration: BoxDecoration(
                gradient: Luxe.goldGradient,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: cs.surface, width: 1.5),
              ),
              alignment: Alignment.center,
              child: Text(
                count > 9 ? '9+' : count.toString(),
                style: TextStyle(color: Luxe.onGold, fontSize: compact ? 10 : 12, fontWeight: FontWeight.w600, height: 1),
              ),
            ),
          ),
      ],
    );
  }
}
