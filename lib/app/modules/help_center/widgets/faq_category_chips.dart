import 'package:book_store_app/core/design/luxe_filter.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/help_center_controller.dart';

String faqCategoryLabel(String value) {
  if (value.isEmpty) return value;
  if (value == 'all') return 'All Topics';
  return value
      .split(RegExp(r'[_\s]+'))
      .where((w) => w.isNotEmpty)
      .map((w) => '${w[0].toUpperCase()}${w.substring(1)}')
      .join(' ');
}

/// Category chips for filtering FAQs (Luxe).
class FaqCategoryChips extends StatelessWidget {
  const FaqCategoryChips({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<FaqController>();
    return Obx(() {
      if (controller.categories.length <= 1) return const SizedBox.shrink();
      return LuxeFilterBar<String>(
        translate: true,
        title: 'Filter topics'.tr,
        values: controller.categories.toList(),
        selected: controller.selectedCategory.value,
        labelOf: (category) => faqCategoryLabel(category).tr,
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
        onSelected: controller.filterByCategory,
      );
    });
  }
}
