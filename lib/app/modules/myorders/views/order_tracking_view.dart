import 'package:book_store_app/app/modules/myorders/widgets/order_delivery_cards.dart';
import 'package:book_store_app/core/design/luxe_commerce.dart';
import 'package:book_store_app/core/design/luxe.dart';
import 'package:book_store_app/app/modules/checkout/widgets/pickup_point_widgets.dart';
import 'package:book_store_app/app/modules/trust/widgets/advance_banner.dart';
import 'package:book_store_app/app/components/custom_app_bar_two.dart';
import 'package:book_store_app/app/modules/myorders/controllers/my_orders_controller.dart';
import 'package:book_store_app/app/modules/myorders/widgets/custom_action_buttons.dart';
import 'package:book_store_app/app/modules/myorders/widgets/order_info.dart';
import 'package:book_store_app/app/modules/myorders/widgets/order_items.dart';
import 'package:book_store_app/app/modules/myorders/widgets/product_detail_summary.dart';
import 'package:book_store_app/app/modules/myorders/widgets/order_status_history.dart';
import 'package:book_store_app/app/modules/myorders/widgets/bill_to_tile.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class OrderTrackingView extends StatelessWidget {
  final int index;
  const OrderTrackingView({super.key, required this.index});

  // Was unconditional `Get.put(MyOrdersController())` — this screen is
  // pushed (not a tab) every time an order is tapped from `MyOrdersView`,
  // so it was replacing that tab's live, shared `MyOrdersController`
  // (with its filtered list / selected tab state) on every single tap.
  MyOrdersController get controller {
    if (!Get.isRegistered<MyOrdersController>()) Get.put(MyOrdersController());
    return Get.find<MyOrdersController>();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
            appBar: CustomAppBarTwo(
        title: controller.filteredOrders[index].orderNumber,
      ),
      body: SingleChildScrollView(
        physics: AlwaysScrollableScrollPhysics(parent: ClampingScrollPhysics()),
        padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 20, 24),
        child: Column(
          children: [
            // Real status history only (hidden when there is none).
            OrderStatusHistory(order: controller.filteredOrders[index]),
            OrderDeliveryCards(orderId: controller.filteredOrders[index].orderId),
            BillToTile(orderId: controller.filteredOrders[index].orderId),
            if (controller.filteredOrders[index].pickupPoint != null) ...[
              const SizedBox(height: 18),
              LuxeSurface(
                key: const Key('orderPickupPoint'),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Collect from'.tr, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Luxe.goldDeep)),
                    const SizedBox(height: 6),
                    PickupPointDetails(point: controller.filteredOrders[index].pickupPoint!),
                  ],
                ),
              ),
            ],
            if (controller.filteredOrders[index].paymentType == 'cash_on_delivery') AdvanceBanner(orderId: controller.filteredOrders[index].orderId),
            const SizedBox(height: 18),
            OrderInfo(index: index),
            const SizedBox(height: 18),
            OrderItems(index: index),
            const SizedBox(height: 18),
            ProductDetailSummary(index: index),
          ],
        ),
      ),
      bottomNavigationBar: Padding(
        padding: EdgeInsetsDirectional.fromSTEB(20, 12, 20, MediaQuery.of(context).padding.bottom + 12),
        child: CustomActionButtons(index: index),
      ),
    );
  }
}
