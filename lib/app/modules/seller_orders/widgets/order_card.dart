import 'package:book_store_app/app/modules/seller_orders/controllers/seller_orders_controller.dart';
import 'package:book_store_app/app/modules/seller_orders/widgets/order_filter_bar.dart';
import 'package:book_store_app/app/modules/seller_orders/widgets/order_status_badge.dart';
import 'package:book_store_app/app/modules/seller_orders/widgets/order_status_picker_sheet.dart';
import 'package:book_store_app/app/routes/app_pages.dart';
import 'package:book_store_app/core/design/luxe_seller.dart';
import 'package:book_store_app/core/design/luxe_widgets.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class OrderCard extends StatelessWidget {
  final SellerOrder order;
  final SellerOrdersController controller;

  const OrderCard({super.key, required this.order, required this.controller});

  bool get _isCompleted =>
      order.status == OrderStatus.completed ||
      order.status == OrderStatus.delivered ||
      order.status == OrderStatus.cancelled ||
      order.status == OrderStatus.refunded;

  // COD + unpaid + still active → show both Mark as Paid and View Details
  bool get _showMarkAsPaid => order.canMarkPaid;

  // Non-COD active orders → show Fulfill + View
  bool get _showActions =>
      !_isCompleted &&
      !_showMarkAsPaid &&
      (order.status == OrderStatus.pending ||
          order.status == OrderStatus.processing ||
          order.status == OrderStatus.shipped);

  void _openDetail() =>
      Get.toNamed(Routes.sellerOrderDetail, arguments: order);

  @override
  Widget build(BuildContext context) {
    final (statusLabel, statusTone) = OrderStatusBadge.resolve(order.status);
    final items = order.items;
    final extra = items.length - 1;
    final title = items.isEmpty
        ? order.primaryProductName
        : '${items.first.productName} x${items.first.quantity}${extra > 0 ? '  +$extra more item${extra > 1 ? 's' : ''}' : ''}';
    return SellerOrderCard(
      orderNumber: order.orderNumber,
      statusLabel: statusLabel,
      statusTone: statusTone,
      title: title,
      meta: '${order.customerName}${order.primaryType.isEmpty ? '' : ' · ${order.primaryType}'}',
      amountText: order.money(order.amount),
      date: order.date,
      onTap: _openDetail,
      badges: [
        if (order.shipByDeadline != null) ShipByBadge(due: order.shipByDeadline!),
        if (order.delivery.notReceivedOpen)
          LuxeBadge('Not received', key: Key('notReceivedBadge_${order.id}'), tone: LuxeTone.bad, icon: Icons.report_gmailerrorred_outlined),
        if (order.pickupPoint != null)
          LuxeBadge('Pickup · ${order.pickupPoint!.city}', key: Key('pickupBadge_${order.id}'), tone: LuxeTone.blue, icon: Icons.store_mall_directory_outlined),
        if (order.hold != null) const LuxeBadge('On hold', icon: Icons.pause_circle_outline_rounded),
        if (order.trust != null && !order.trust!.isLow) LuxeBadge(order.trust!.label, icon: Icons.shield_outlined),
      ],
      note: order.status == OrderStatus.cancelled && order.cancelReason != null ? 'Buyer cancelled: ${order.cancelReason}' : null,
      actions: _isCompleted
          ? _ViewButton(onTap: _openDetail)
          : _showMarkAsPaid
              ? Row(children: [
                  Expanded(child: _MarkAsPaidButton(order: order, controller: controller)),
                  const SizedBox(width: 8),
                  Expanded(child: _ViewButton(onTap: _openDetail)),
                ])
              : _showActions
                  ? (order.isPhysical
                      ? Row(children: [
                          Expanded(child: _UpdateStatusButton(order: order, controller: controller)),
                          const SizedBox(width: 8),
                          Expanded(child: _ViewButton(onTap: _openDetail)),
                        ])
                      : _ViewButton(onTap: _openDetail))
                  : null,
    );
  }
}

// ── Update Status button (physical active orders) ────────────────────────────

class _UpdateStatusButton extends StatelessWidget {
  final SellerOrder order;
  final SellerOrdersController controller;

  const _UpdateStatusButton({required this.order, required this.controller});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (controller.isPlatformFulfilled(order.id)) {
        return const SizedBox.shrink();
      }
      return LuxeButton(
        label: 'Update Status',
        icon: Icons.swap_vert_rounded,
        style: LuxeButtonStyle.ink,
        height: 44,
        onPressed: () => OrderStatusPickerSheet.show(order, controller),
      );
    });
  }
}

// ── View button ───────────────────────────────────────────────────────────────

class _ViewButton extends StatelessWidget {
  final VoidCallback onTap;
  const _ViewButton({required this.onTap});

  @override
  Widget build(BuildContext context) =>
      LuxeButton(label: 'View Order', icon: Icons.visibility_outlined, style: LuxeButtonStyle.ghost, height: 44, onPressed: onTap);
}

// ── Mark as Paid button ───────────────────────────────────────────────────────

class _MarkAsPaidButton extends StatelessWidget {
  final SellerOrder order;
  final SellerOrdersController controller;

  const _MarkAsPaidButton({required this.order, required this.controller});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (controller.isPlatformFulfilled(order.id)) {
        return const SizedBox.shrink();
      }
      final isLoading = controller.isMarkingPaid(order.id);
      return LuxeButton(
        label: 'Mark as Paid',
        icon: Icons.payments_outlined,
        height: 44,
        loading: isLoading,
        onPressed: isLoading ? null : () => controller.confirmAndMarkPaid(order),
      );
    });
  }
}
