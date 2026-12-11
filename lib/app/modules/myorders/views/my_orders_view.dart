import 'package:book_store_app/app/components/app_search_field.dart';
import 'package:book_store_app/app/components/custom_app_bar_two.dart';
import 'package:book_store_app/app/components/custom_refresh_wrapper.dart';
import 'package:book_store_app/app/components/recommended_product_list.dart';
import 'package:book_store_app/app/components/shimmer/shimmer_effect.dart';
import 'package:book_store_app/app/components/svg_icon.dart';
import 'package:book_store_app/app/modules/myorders/views/order_tracking_view.dart';
import 'package:book_store_app/app/modules/myorders/widgets/my_order_card.dart';
import 'package:book_store_app/app/modules/profile/widgets/login_signup_card.dart';
import 'package:book_store_app/config/resources/app_icons.dart';
import 'package:book_store_app/core/theme/base_spacing.dart';
import 'package:book_store_app/core/widgets/base_empty_view.dart';
import 'package:book_store_app/app/bottom_bar/widget/app_nav_bar.dart';
import 'package:book_store_app/core/design/luxe.dart';
import 'package:book_store_app/core/design/luxe_filter.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/my_orders_controller.dart';

class MyOrdersView extends StatelessWidget {
  const MyOrdersView({super.key});

  MyOrdersController get controller {
    if (!Get.isRegistered<MyOrdersController>()) Get.put(MyOrdersController());
    return Get.find<MyOrdersController>();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Root of the nav stack (root `MainView` is only reached via
      // `Get.offAllNamed`) when Orders is the active bottom-nav tab, so
      // `canPop` is false there and true when pushed via
      // `Get.toNamed(Routes.myOrdersView)` from Profile/Notifications.
      appBar: CustomAppBarTwo(
        title: 'My Orders',
        showLeading: Navigator.canPop(context),
      ),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // ── Search + status filters — a single elevated block that
            // reads as "sticky" above the scrolling list beneath it ─────
            Column(
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(20, 4, 20, 8),
                  child: Obx(
                    () => AppSearchField(
                      controller: controller.searchController,
                      onChanged: controller.updateSearchQuery,
                      staticHint: 'Search by order # or product'.tr,
                      suffixIcon: controller.searchQuery.value.isEmpty
                          ? null
                          : GestureDetector(
                              onTap: () {
                                controller.searchController.clear();
                                controller.updateSearchQuery('');
                              },
                              child: SvgIcon(
                                assetName: AppIcons.cross,
                                color: Get.theme.colorScheme.onSurface,
                              ),
                            ),
                    ),
                  ),
                ),
                Obx(() {
                  // Read the observables here (the list builder below is lazy,
                  // outside this Obx's build).
                  final selected = controller.selectedTab.value;
                  final counts = [
                    for (var i = 0; i < controller.tabs.length; i++)
                      controller.tabCount(i),
                  ];
                  return LuxeFilterBar<int>(
                    translate: true,
                    title: 'Filter orders'.tr,
                    values: List.generate(counts.length, (i) => i),
                    selected: selected,
                    labelOf: (i) => controller.tabs[i].tr,
                    countOf: (i) => counts[i] > 0 ? counts[i] : null,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    onSelected: controller.changeTab,
                  );
                }),
                const SizedBox(height: 8),
              ],
            ),
            Expanded(
              child: Obx(() {
                // Fixed: these branches previously built a widget without
                // returning it, so guests never saw the login prompt and the
                // loading shimmer never actually appeared — both fall through
                // to (an empty) order list instead.
                if (!controller.loginUser.value) {
                  // The `Expanded` above already gives this Column bounded
                  // height — no extra ConstrainedBox/SingleChildScrollView
                  // wrapper needed (that combination is what was producing
                  // "RenderFlex... unbounded height constraints" here).
                  return Column(
                    children: [
                      Expanded(
                        child: Center(
                          child: SingleChildScrollView(
                            child: Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: BaseSpacing.xl,
                              ),
                              child: LoginSignupCard(
                                onLoggedIn: controller.fetchOrders,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          BaseSpacing.md - 1,
                          0,
                          BaseSpacing.md - 1,
                          BaseSpacing.md,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Featured Items you may like'.tr,
                              style: TextStyle(
                                fontFamily: Luxe.serif,
                                fontSize: 20,
                                fontWeight: FontWeight.w600,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                            RecommendedProductList(),
                          ],
                        ),
                      ),
                    ],
                  );
                }

                if (controller.isLoading.value) {
                  return ShimmerEffect();
                }

                if (controller.filteredOrders.isEmpty) {
                  final hasQuery = controller.searchQuery.value.isNotEmpty;
                  return BaseEmptyView(
                    icon: hasQuery
                        ? Icons.search_off_rounded
                        : Icons.receipt_long_outlined,
                    title:
                        (hasQuery ? 'No matching orders' : 'No orders yet').tr,
                    subtitle:
                        (hasQuery
                                ? 'Try a different order # or product name.'
                                : 'Orders you place will show up here.')
                            .tr,
                  );
                }

                return CustomRefreshWrapper(
                  onRefresh: () => controller.refreshOrders(),
                  child: ListView.builder(
                    padding: EdgeInsets.fromLTRB(
                      20,
                      BaseSpacing.sm,
                      20,
                      AppNavBar.bottomInset(context),
                    ),
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: ClampingScrollPhysics(),
                    ),
                    itemCount: controller.filteredOrders.length,
                    itemBuilder: (_, i) {
                      final order = controller.filteredOrders[i];
                      return MyOrderCard(
                        order: order,
                        onTap: () => Get.to(() => OrderTrackingView(index: i)),
                      );
                    },
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }
}
