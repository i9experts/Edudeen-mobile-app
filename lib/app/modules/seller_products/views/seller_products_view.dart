import 'package:book_store_app/app/components/custom_refresh_wrapper.dart';
import 'package:book_store_app/app/modules/seller/utils/seller_store_gate.dart';
import 'package:book_store_app/app/modules/seller/widgets/seller_app_bar.dart';
import 'package:book_store_app/app/modules/seller_products/controllers/seller_products_controller.dart';
import 'package:book_store_app/app/modules/seller_products/widgets/product_card.dart';
import 'package:book_store_app/app/modules/seller_products/widgets/product_list_actions.dart';
import 'package:book_store_app/app/modules/seller_products/widgets/products_empty_state.dart';
import 'package:book_store_app/app/modules/seller_products/widgets/products_search_bar.dart';
import 'package:book_store_app/app/modules/seller_products/widgets/products_shimmer.dart';
import 'package:book_store_app/app/routes/app_pages.dart';
import 'package:book_store_app/app/modules/seller/widgets/screen_states.dart';
import 'package:book_store_app/core/design/luxe_widgets.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class SellerProductsView extends StatelessWidget {
  SellerProductsView({super.key});

  final SellerProductsController controller = Get.put(
    SellerProductsController(),
  );

  @override
  Widget build(BuildContext context) {
    // Read before the inner Scaffold below: because it has a bottomNavigationBar it
    // strips the bottom padding (the floating dock) from its own body.
    final dockInset = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      bottomNavigationBar: ProductsSelectionBar(controller: controller),
      body: Column(
        children: [
          SellerAppBar(title: 'Products'),
          ProductsSearchBar(),
          ProductsTabsBar(controller: controller),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: LuxeButton(
              label: 'Add Product',
              icon: Icons.add_rounded,
              height: 52,
              onPressed: openAddProductOrRequireVerification,
            ),
          ),
          Expanded(
            child: CustomRefreshWrapper(
              onRefresh: controller.refreshData,
              child: Obx(() {
                if (controller.isLoading.value) return const ProductsShimmer();

                if (controller.loadFailed.value) {
                  return LayoutBuilder(
                    builder: (_, box) => ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [SizedBox(height: box.maxHeight, child: Padding(padding: EdgeInsets.only(bottom: dockInset), child: ErrorRetry(message: 'Could not load products', onRetry: controller.refreshData)))],
                    ),
                  );
                }
                final products = controller.filteredProducts;
                final isSearch = controller.searchQuery.value.isNotEmpty;

                if (products.isEmpty) {
                  return LayoutBuilder(
                    builder: (_, box) => ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [SizedBox(height: box.maxHeight, child: Padding(padding: EdgeInsets.only(bottom: dockInset), child: ProductsEmptyState(isSearch: isSearch)))],
                    ),
                  );
                }

                return ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(16, 8, 16, 16 + dockInset),
                  itemCount: products.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (_, i) => ProductCard(
                    product: products[i],
                    controller: controller,
                    onEdit: () async {
                      final result = await Get.toNamed(
                        Routes.editSellerProduct,
                        arguments: products[i],
                      );
                      if (result == true) controller.refreshData();
                    },
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}
