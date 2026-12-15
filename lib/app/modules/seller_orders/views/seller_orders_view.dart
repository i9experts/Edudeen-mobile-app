import 'package:book_store_app/app/components/custom_refresh_wrapper.dart';
import 'package:book_store_app/app/modules/seller/widgets/seller_app_bar.dart';
import 'package:book_store_app/app/modules/seller_orders/controllers/seller_orders_controller.dart';
import 'package:book_store_app/app/modules/seller_orders/widgets/order_card.dart';
import 'package:book_store_app/app/modules/seller_orders/widgets/order_filter_bar.dart';
import 'package:book_store_app/app/modules/seller_orders/widgets/orders_empty_state.dart';
import 'package:book_store_app/app/modules/seller_orders/widgets/orders_shimmer.dart';
import 'package:book_store_app/app/routes/app_pages.dart';
import 'package:book_store_app/app/modules/seller/widgets/screen_states.dart';
import 'package:book_store_app/core/design/luxe_commerce.dart';
import 'package:book_store_app/core/design/luxe_seller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class SellerOrdersView extends StatelessWidget {
  SellerOrdersView({super.key});

  final SellerOrdersController controller = Get.put(SellerOrdersController());

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    // The floating dock's height; empty/error messages are lifted above it.
    final dockInset = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      body: Column(
        children: [
          SellerAppBar(title: 'Orders'),
          _ReturnsEntryPoint(),
          OrdersTabsBar(controller: controller),
          FreeClaimsCard(controller: controller),
          Divider(height: 1, color: cs.outlineVariant.withValues(alpha: .6)),
          Expanded(
            child: CustomRefreshWrapper(
              onRefresh: () async {
                await Future.wait([controller.refreshData(), controller.loadFreeClaims()]);
              },
              child: Obx(() {
                if (controller.isLoading.value) return const OrdersShimmer();
                if (controller.loadFailed.value) {
                  return LayoutBuilder(
                    builder: (_, box) => ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        SizedBox(
                          height: box.maxHeight,
                          child: Padding(padding: EdgeInsets.only(bottom: dockInset), child: ErrorRetry(message: 'Could not load orders', onRetry: controller.refreshData)),
                        ),
                      ],
                    ),
                  );
                }
                final orders = controller.filteredOrders;
                if (orders.isEmpty) {
                  return LayoutBuilder(
                    builder: (_, box) => ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [SizedBox(height: box.maxHeight, child: Padding(padding: EdgeInsets.only(bottom: dockInset), child: const OrdersEmptyState()))],
                    ),
                  );
                }
                return ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + dockInset),
                  itemCount: orders.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (_, i) => OrderCard(order: orders[i], controller: controller),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReturnsEntryPoint extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: LuxeSurface(
        radius: 18,
        child: SellerSectionRow(
          icon: Icons.assignment_return_outlined,
          title: 'Manage Returns & Refunds',
          onTap: () => Get.toNamed(Routes.sellerReturns),
        ),
      ),
    );
  }
}
