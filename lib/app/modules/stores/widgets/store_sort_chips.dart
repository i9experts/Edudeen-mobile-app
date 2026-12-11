import 'package:book_store_app/app/modules/stores/controllers/stores_controller.dart';
import 'package:book_store_app/core/design/luxe_filter.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Sort chips for the Stores browse screen (Luxe).
class StoreSortChips extends StatelessWidget {
  StoreSortChips({super.key});

  final StoresController controller = Get.find();

  static const _options = [
    ('followers', 'Followers'),
    ('rating', 'Top Rated'),
    ('newest', 'Newest'),
  ];

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => LuxeFilterBar<String>(
        translate: true,
        title: 'Sort stores'.tr,
        buttonLabel: 'Sort',
        buttonIcon: Icons.swap_vert_rounded,
        values: [for (final o in _options) o.$1],
        selected: controller.sort.value,
        labelOf: (v) => _options.firstWhere((o) => o.$1 == v).$2.tr,
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
        onSelected: controller.changeSort,
      ),
    );
  }
}
