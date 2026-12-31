// NOTE (duplication): see custom_action_buttons.dart — same branching logic,
// different visual container. Flagged for consolidation there.
import 'package:book_store_app/app/modules/myorders/controllers/my_orders_controller.dart';
import 'package:book_store_app/app/modules/myorders/models/my_order_model.dart';
import 'package:book_store_app/app/modules/myorders/widgets/review_item_picker_sheet.dart';
import 'package:book_store_app/app/routes/app_pages.dart';
import 'package:book_store_app/core/theme/base_spacing.dart';
import 'package:book_store_app/core/design/luxe_widgets.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class OrderActions extends StatelessWidget {
  final OrderModel order;
  const OrderActions({super.key, required this.order});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<MyOrdersController>();

    if (order.isCompleted || order.canReview || order.hasRefundableDigital) {
      return Row(
        children: [
          if (order.canReview) ...[
            Expanded(
              child: LuxeButton(
                style: LuxeButtonStyle.ghost,
                height: 46,
                onPressed: () => ReviewItemPickerSheet.show(context, order),
                label: 'Review'.tr,
              ),
            ),
          ],
          if (order.canRequestReturn) ...[
            SizedBox(width: BaseSpacing.xs + 2),
            Expanded(
              child: LuxeButton(
                style: LuxeButtonStyle.danger,
                height: 46,
                onPressed: () => Get.toNamed(Routes.refundRequestView, arguments: order),
                label: 'Request Refund'.tr,
              ),
            ),
          ],
        ],
      );
    }

    if (order.canCancel) {
      return LuxeButton(
        style: LuxeButtonStyle.danger,
        height: 46,
        onPressed: () => controller.confirmCancel(context, order.orderId),
        label: 'Cancel Order'.tr,
      );
    }

    return const SizedBox.shrink();
  }
}
