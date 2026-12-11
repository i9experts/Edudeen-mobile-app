import 'package:book_store_app/app/modules/notifications/controllers/notifications_controller.dart';
import 'package:book_store_app/core/design/luxe_filter.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

const _kFilters = [
  ('all', 'All'),
  ('order', 'Orders'),
  ('message', 'Messages'),
  ('promo', 'Promos'),
  ('system', 'System'),
];

class NotificationFilterChips extends StatelessWidget {
  final NotificationsController controller;
  const NotificationFilterChips({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final current = controller.selectedFilter.value;
      return LuxeFilterBar<String>(
        translate: true,
        title: 'Filter notifications'.tr,
        values: [for (final f in _kFilters) f.$1],
        selected: current,
        labelOf: (k) => _kFilters.firstWhere((f) => f.$1 == k).$2.tr,
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
        onSelected: controller.setFilter,
      );
    });
  }
}
