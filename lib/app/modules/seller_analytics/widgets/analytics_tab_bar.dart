import 'package:book_store_app/app/modules/seller_analytics/controllers/seller_analytics_controller.dart';
import 'package:book_store_app/core/design/luxe_filter.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class AnalyticsTabBar extends StatelessWidget {
  final SellerAnalyticsController controller;
  const AnalyticsTabBar({super.key, required this.controller});

  static const _labels = {
    AnalyticsTab.overview: 'Overview',
    AnalyticsTab.products: 'Products',
    AnalyticsTab.customers: 'Customers',
    AnalyticsTab.inventory: 'Inventory',
  };

  @override
  Widget build(BuildContext context) {
    return Obx(() => LuxeFilterBar<AnalyticsTab>(
          title: 'Choose report',
          buttonLabel: 'Change',
          buttonIcon: Icons.swap_horiz_rounded,
          values: AnalyticsTab.values,
          selected: controller.tab.value,
          labelOf: (t) => _labels[t] ?? t.name,
          iconOf: (t) => switch (t) {
            AnalyticsTab.overview => Icons.insights_rounded,
            AnalyticsTab.products => Icons.inventory_2_outlined,
            AnalyticsTab.customers => Icons.people_outline_rounded,
            AnalyticsTab.inventory => Icons.warehouse_outlined,
          },
          onSelected: controller.changeTab,
        ));
  }
}
