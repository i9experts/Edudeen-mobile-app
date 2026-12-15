import 'package:book_store_app/app/modules/seller/widgets/screen_states.dart';
import 'package:book_store_app/core/design/luxe.dart';
import 'package:book_store_app/app/components/custom_refresh_wrapper.dart';
import 'package:book_store_app/app/data/models/analytics/product_performance_model.dart';
import 'package:book_store_app/app/modules/seller_analytics/controllers/seller_analytics_controller.dart';
import 'package:book_store_app/app/modules/seller_analytics/widgets/analytics_shimmer.dart';
import 'package:book_store_app/core/theme/base_spacing.dart';
import 'package:book_store_app/utils/currency_formatter.dart';
import 'package:book_store_app/core/design/luxe_commerce.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class ProductsTab extends StatelessWidget {
  final SellerAnalyticsController controller;
  const ProductsTab({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (controller.isLoadingProducts.value && controller.products.isEmpty) {
        return const AnalyticsShimmer();
      }

      if (controller.products.isEmpty) {
        return EmptyMessage(icon: Icons.inventory_2_outlined, title: 'No products yet');
      }

      return CustomRefreshWrapper(
        onRefresh: controller.loadProducts,
        child: ListView.separated(
          padding: EdgeInsets.fromLTRB(
            BaseSpacing.md,
            BaseSpacing.sm,
            BaseSpacing.md,
            16 + MediaQuery.paddingOf(context).bottom,
          ),
          itemCount:
              controller.products.length +
              (controller.productsPage.value <
                      controller.productsTotalPages.value
                  ? 1
                  : 0),
          separatorBuilder: (_, __) => SizedBox(height: BaseSpacing.sm),
          itemBuilder: (_, i) {
            if (i >= controller.products.length) {
              return Center(
                child: TextButton(
                  onPressed: controller.isLoadingProducts.value
                      ? null
                      : () => controller.loadProducts(loadMore: true),
                  child: controller.isLoadingProducts.value
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text('Load More', style: TextStyle(color: Luxe.brand, fontSize: 12, fontWeight: FontWeight.w700)),
                ),
              );
            }
            return _ProductRow(
              product: controller.products[i],
              currency: controller.currency,
            );
          },
        ),
      );
    });
  }
}

class _ProductRow extends StatelessWidget {
  final ProductPerformanceModel product;
  final String? currency;
  const _ProductRow({required this.product, this.currency});

  @override
  Widget build(BuildContext context) {
    return LuxeSurface(padding: const EdgeInsets.all(16), child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(product.name, overflow: TextOverflow.ellipsis, maxLines: 1, style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 12, fontWeight: FontWeight.w700)),
              ),
              if (product.isLowPerformer)
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: BaseSpacing.xs,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE39B2D).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(BaseRadius.pill),
                  ),
                  child: Text('Low performer', style: TextStyle(color: const Color(0xFFE39B2D), fontSize: 12, fontWeight: FontWeight.w700)),
                ),
            ],
          ),
          SizedBox(height: BaseSpacing.xs),
          Row(
            children: [
              _Stat(
                icon: Icons.shopping_bag_outlined,
                label: '${product.unitsSold} sold',
              ),
              SizedBox(width: BaseSpacing.md),
              _Stat(
                icon: Icons.attach_money_rounded,
                label: CurrencyFormatter.amount(
                  product.revenue,
                  currency,
                  decimals: 0,
                ),
              ),
              SizedBox(width: BaseSpacing.md),
              _Stat(
                icon: Icons.inventory_outlined,
                label: '${product.currentStock} in stock',
              ),
            ],
          ),
          if (product.refundRatePercent > 0) ...[
            SizedBox(height: BaseSpacing.xxs),
            Text('${product.refundRatePercent.toStringAsFixed(1)}% refund rate', style: TextStyle(color: Theme.of(context).colorScheme.error, fontSize: 12, fontWeight: FontWeight.w600)),
          ],
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final IconData icon;
  final String label;
  const _Stat({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: Theme.of(context).colorScheme.onSurfaceVariant),
        SizedBox(width: BaseSpacing.xxs / 2),
        Text(label, style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 12, fontWeight: FontWeight.w600)),
      ],
    );
  }
}
