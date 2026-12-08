import 'package:book_store_app/app/components/custom_text.dart';
import 'package:book_store_app/app/components/svg_icon.dart';
import 'package:book_store_app/app/modules/category/models/category_model.dart';
import 'package:book_store_app/app/modules/home/controllers/home_controller.dart';
import 'package:book_store_app/config/resources/app_icons.dart';
import 'package:book_store_app/core/theme/base_shadows.dart';
import 'package:book_store_app/core/theme/base_spacing.dart';
import 'package:book_store_app/utils/app_font_size.dart';
import 'package:book_store_app/utils/dimens.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Compact trust-builder row — "500+ Sellers", "12 Categories",
/// "1.2k Resources", "4.8★ 1.2k reviews". Sellers, resources and rating come
/// from the unauthenticated, server-cached `publicPlatformStats` endpoint;
/// categories counts every level (main, sub and deeper) of the loaded category tree. Renders nothing while unloaded/on
/// failure (never a broken or zeroed strip for a guest).
class PlatformStatsStrip extends StatelessWidget {
  PlatformStatsStrip({super.key});

  final HomeController controller = Get.find<HomeController>();

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final stats = controller.platformStats.value;
      if (stats == null) return const SizedBox.shrink();

      return Padding(
        padding: EdgeInsets.symmetric(horizontal: AppDimen.allPadding),
        child: Container(
          padding: EdgeInsets.symmetric(
            vertical: BaseSpacing.sm,
            horizontal: BaseSpacing.xs,
          ),
          decoration: BoxDecoration(
            color: Get.theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(BaseRadius.lg),
            boxShadow: BaseShadows.forLevel(BaseElevation.level1),
          ),
          child: Row(
            children: [
              Expanded(
                child: _StatTile(
                  value: '${stats.sellersCount}+',
                  label: 'Sellers',
                ),
              ),
              _Divider(),
              Expanded(
                child: _StatTile(
                  value: '${_totalCategories(controller.categories)}',
                  label: 'Categories',
                ),
              ),
              _Divider(),
              Expanded(
                child: _StatTile(
                  value: _formatCount(stats.productsCount),
                  label: 'Resources',
                ),
              ),
              _Divider(),
              Expanded(
                child: _StatTile(
                  isIcon: true,
                  assetName: AppIcons.fillStar,
                  value: stats.avgRating.toStringAsFixed(1),
                  label: stats.ratingCount > 0
                      ? '${_formatCount(stats.ratingCount)} reviews'
                      : 'Avg rating',
                ),
              ),
            ],
          ),
        ),
      );
    });
  }

  /// Every category at every level: main + sub + sub-sub + deeper.
  static int _totalCategories(List<CategoryModel> roots) =>
      roots.fold(0, (sum, c) => sum + 1 + c.totalDescendants);

  static String _formatCount(int count) {
    if (count >= 1000) return '${(count / 1000).toStringAsFixed(1)}k';
    return '$count';
  }
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) {
    return Container(width: 1, height: 30, color: Get.theme.colorScheme.outlineVariant);
  }
}

class _StatTile extends StatelessWidget {
  final String value;
  final String label;
  final String assetName;
  final bool isIcon;

  const _StatTile({
    required this.value,
    required this.label,
    this.isIcon = false,
    this.assetName = AppIcons.cross,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 5,
          children: [
            CustomText(
              text: value,
              color: Get.theme.colorScheme.onSurface,
              fontSize: AppFontSize.small2,
              fontWeight: FontWeight.w600,
            ),
            isIcon
                ? SvgIcon(assetName: assetName, size: 15)
                : SizedBox.shrink(),
          ],
        ),
        SizedBox(height: BaseSpacing.xxs / 2),
        CustomText(
          text: label,
          color: Get.theme.colorScheme.onSurfaceVariant,
          fontSize: AppFontSize.tiny,
          fontWeight: FontWeight.w400,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}
