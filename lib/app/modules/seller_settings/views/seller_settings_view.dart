import 'package:book_store_app/app/components/custom_refresh_wrapper.dart';
import 'package:book_store_app/app/modules/seller/widgets/seller_app_bar.dart';
import 'package:book_store_app/app/modules/seller_settings/controllers/seller_settings_controller.dart';
import 'package:book_store_app/app/modules/seller_settings/widgets/seller_more_menu.dart';
import 'package:book_store_app/app/modules/seller_settings/widgets/settings_shimmer.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// "More" tab: store card + grouped menu (Luxe). Every destination from the
/// old list is kept; entries without a screen are not shown.
class SellerSettingsView extends StatelessWidget {
  SellerSettingsView({super.key});

  final SellerSettingsController controller = Get.put(SellerSettingsController());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          SellerAppBar(title: 'More'),
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value) return const SettingsShimmer();
              // Read the observables the badges depend on inside this Obx.
              final sections = controller.sections;
              return CustomRefreshWrapper(
                onRefresh: controller.refreshData,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.only(bottom: 16 + MediaQuery.paddingOf(context).bottom),
                  children: [
                    SellerStoreCard(controller: controller),
                    for (final s in sections) SellerMenuSection(section: s),
                  ],
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}
