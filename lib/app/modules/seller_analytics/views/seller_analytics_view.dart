import 'package:book_store_app/app/modules/seller/widgets/plan_locked_card.dart';
import 'package:book_store_app/app/modules/seller/widgets/seller_app_bar.dart';
import 'package:book_store_app/app/modules/seller_analytics/controllers/seller_analytics_controller.dart';
import 'package:book_store_app/app/modules/seller_analytics/widgets/analytics_export_button.dart';
import 'package:book_store_app/app/modules/seller_analytics/widgets/analytics_range_selector.dart';
import 'package:book_store_app/app/modules/seller_analytics/widgets/analytics_tab_bar.dart';
import 'package:book_store_app/app/modules/seller_analytics/widgets/customers_tab.dart';
import 'package:book_store_app/app/modules/seller_analytics/widgets/inventory_tab.dart';
import 'package:book_store_app/app/modules/seller_analytics/widgets/overview_tab.dart';
import 'package:book_store_app/app/modules/seller_analytics/widgets/products_tab.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class SellerAnalyticsView extends StatelessWidget {
  SellerAnalyticsView({super.key});

  final SellerAnalyticsController controller = Get.put(SellerAnalyticsController());

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      body: Column(
        children: [
          SellerAppBar(title: 'Analytics'),
          // The subtitle gets its own line: next to the range picker and the
          // export button it only had ~130 dp on a 360 dp phone and was cut off.
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Your store performance and growth'.tr,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
            child: Row(
              children: [
                const Spacer(),
                AnalyticsRangeSelector(controller: controller),
                const SizedBox(width: 8),
                AnalyticsExportButton(controller: controller),
              ],
            ),
          ),
          AnalyticsTabBar(controller: controller),
          const SizedBox(height: 8),
          Expanded(
            child: Obx(() {
              final lock = controller.lockFor(controller.tab.value);
              if (lock != null) {
                return PlanLockedCard(title: 'Advanced analytics', message: lock);
              }
              return switch (controller.tab.value) {
                AnalyticsTab.overview => OverviewTab(controller: controller),
                AnalyticsTab.products => ProductsTab(controller: controller),
                AnalyticsTab.customers => CustomersTab(controller: controller),
                AnalyticsTab.inventory => InventoryTab(controller: controller),
              };
            }),
          ),
        ],
      ),
    );
  }
}
