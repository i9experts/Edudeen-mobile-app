import 'package:book_store_app/app/modules/seller_orders/widgets/seller_delivery_card.dart';
import 'package:book_store_app/app/modules/seller_orders/widgets/courier_widgets.dart';
import 'package:book_store_app/app/components/custom_app_bar_two.dart';
import 'package:book_store_app/app/components/custom_refresh_wrapper.dart';
import 'package:book_store_app/app/modules/seller_orders/controllers/seller_order_detail_controller.dart';
import 'package:book_store_app/app/modules/seller_orders/controllers/seller_orders_controller.dart';
import 'package:book_store_app/app/modules/seller_orders/models/seller_order_extras.dart';
import 'package:book_store_app/app/modules/seller_orders/widgets/order_detail_widgets.dart';
import 'package:book_store_app/app/modules/seller_orders/widgets/order_filter_bar.dart';
import 'package:book_store_app/app/modules/seller_orders/widgets/order_status_badge.dart';
import 'package:book_store_app/app/modules/seller_orders/widgets/order_status_picker_sheet.dart';
import 'package:book_store_app/app/modules/seller_orders/widgets/order_type_badge.dart';
import 'package:book_store_app/app/modules/seller_orders/widgets/seller_order_detail_shimmer.dart';
import 'package:book_store_app/core/design/luxe.dart';
import 'package:book_store_app/core/design/luxe_commerce.dart';
import 'package:book_store_app/core/design/luxe_widgets.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class SellerOrderDetailView extends StatelessWidget {
  const SellerOrderDetailView({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<SellerOrderDetailController>();

    return Scaffold(
      appBar: CustomAppBarTwo(
        title: 'Order Detail',
        child: Obx(
          () => Text(
            '#${ctrl.order.value.orderNumber}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Luxe.goldDeep),
          ),
        ),
      ),
      body: CustomRefreshWrapper(
        onRefresh: ctrl.refreshOrder,
        child: Obx(() {
          if (ctrl.isLoading.value) {
            return const SellerOrderDetailShimmer();
          }
          final order = ctrl.order.value;
          const gap = SizedBox(height: 12);
          return SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _StatusCard(order: order),
                if (order.hold != null) ...[gap, OrderHoldCard(hold: order.hold!)],
                if (order.trust != null) ...[gap, BuyerRiskCard(trust: order.trust!)],
                if (order.shipByDeadline != null) ...[
                  gap,
                  Align(alignment: AlignmentDirectional.centerStart, child: ShipByBadge(due: order.shipByDeadline!)),
                ],
                gap,
                _InfoCard(
                  title: 'Customer',
                  icon: Icons.person_outline_rounded,
                  rows: [
                    _Row('Name', order.customerName),
                    _Row('Email', order.customerEmail),
                  ],
                ),
                if (!order.delivery.isEmpty || order.status == OrderStatus.shipped) ...[gap, SellerDeliveryCard(order: order, controller: ctrl)],
                if (order.pickupPoint != null) ...[
                  gap,
                  _InfoCard(
                    title: 'Pickup point',
                    icon: Icons.store_mall_directory_outlined,
                    rows: [
                      _Row('Send to', order.pickupPoint!.name),
                      if (order.pickupPoint!.address.isNotEmpty) _Row('Address', '${order.pickupPoint!.address}, ${order.pickupPoint!.city}'),
                      if (order.pickupPoint!.courier != null) _Row('Courier', order.pickupPoint!.courierLabel),
                      if (order.pickupPoint!.phone.isNotEmpty) _Row('Point phone', order.pickupPoint!.phone),
                      if (order.pickupPoint!.hours.isNotEmpty) _Row('Hours', order.pickupPoint!.hours),
                      _Row('Note', 'The buyer collects this order. Write their name and phone on the parcel.'),
                    ],
                  ),
                ],
                if (order.shippingAddress != null) ...[
                  gap,
                  _InfoCard(
                    title: order.pickupPoint == null ? 'Shipping Address' : 'Parcel label',
                    icon: Icons.location_on_outlined,
                    rows: [
                      _Row('Recipient', order.shippingAddress!.recipientName),
                      _Row('Phone', order.shippingAddress!.phoneNumber),
                      _Row('Address', order.shippingAddress!.fullAddress),
                    ],
                  ),
                ],
                gap,
                _ItemsCard(order: order),
                gap,
                if (order.buyerPhone != null ||
                    order.giftNote != null ||
                    (order.status == OrderStatus.cancelled && order.cancelReason != null)) ...[
                  _InfoCard(
                    title: 'Buyer',
                    icon: Icons.badge_outlined,
                    rows: [
                      if (order.customerName.isNotEmpty) _Row('Name', order.customerName),
                      if (order.buyerPhone != null) _Row('Phone', order.buyerPhone!),
                      if (order.giftNote != null) _Row('Gift note', order.giftNote!),
                      if (order.status == OrderStatus.cancelled && order.cancelReason != null) _Row('Cancel reason', order.cancelReason!),
                    ],
                  ),
                  gap,
                ],
                _InfoCard(
                  title: 'Payment',
                  icon: Icons.credit_card_rounded,
                  rows: [
                    _Row('Method', order.isCod ? 'Cash on Delivery' : _formatPaymentType(order.paymentType)),
                    if (order.isCod) _Row('Cash collected by', order.effectiveCodCollector == 'platform' ? 'Edudeen courier' : 'You'),
                    if ((order.advancePaid ?? 0) > 0) ...[
                      _Row('Paid online in advance', order.money(order.advancePaid!)),
                      _Row('Cash to collect', order.money(order.cashDue)),
                    ],
                    _Row('Status', order.paymentLabel, valueColor: order.isPaid ? const Color(0xFF17A07A) : const Color(0xFFB97A14)),
                  ],
                ),
                gap,
                if (order.tracking != null) ...[
                  DetailCard(icon: Icons.local_shipping_outlined, title: 'Courier & tracking', child: TrackingBlock(tracking: order.tracking!)),
                  gap,
                ],
                if (order.shipment?.isPostex ?? false) ...[
                  PostexParcelCard(orderId: order.id, shipment: order.shipment!, onChanged: ctrl.refreshOrder),
                  gap,
                ],
                if (order.canBookCourier) CourierBookingCard(orderId: order.id, onBooked: ctrl.refreshOrder),
                DetailCard(icon: Icons.timeline_rounded, title: 'Status', child: OrderTimeline(steps: buildTimeline(order))),
                gap,
                DetailCard(
                  icon: Icons.receipt_long_outlined,
                  title: 'Order Info',
                  child: Column(children: [
                    CopyRow(label: 'Order #', value: order.orderNumber, copyLabel: 'Order number'),
                    _RowWidget(row: _Row('Date', order.date)),
                  ]),
                ),
                if (order.canMarkPaid) ...[
                  const SizedBox(height: 20),
                  _DetailMarkAsPaidButton(order: order),
                ],
                if (order.canUpdateStatus) ...[
                  gap,
                  const _DetailUpdateStatusButton(),
                ],
                const SizedBox(height: 8),
              ],
            ),
          );
        }),
      ),
    );
  }

  static String _formatPaymentType(String raw) {
    if (raw.isEmpty) return '—';
    return raw
        .replaceAll('_', ' ')
        .split(' ')
        .map((w) {
          if (w.isEmpty) return w;
          return w[0].toUpperCase() + w.substring(1);
        })
        .join(' ');
  }
}

// ── Items card ────────────────────────────────────────────────────────────────

class _ItemsCard extends StatelessWidget {
  final SellerOrder order;
  const _ItemsCard({required this.order});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return LuxeSurface(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CardTitle(icon: Icons.inventory_2_outlined, title: 'Items (${order.items.length})'),
          const SizedBox(height: 12),
          ...order.items.map((item) => _ItemRow(item: item, order: order)),
          Divider(height: 1, color: cs.outlineVariant),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Total', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: cs.onSurface)),
              Text(order.money(order.amount), style: TextStyle(fontFamily: Luxe.serif, fontSize: 18, fontWeight: FontWeight.w600, color: cs.onSurface)),
            ],
          ),
        ],
      ),
    );
  }
}

class _CardTitle extends StatelessWidget {
  const _CardTitle({required this.icon, required this.title});
  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Icon(icon, size: 18, color: Luxe.goldDeep),
        const SizedBox(width: 8),
        Expanded(child: Text(title, style: TextStyle(fontFamily: Luxe.serif, fontSize: 16, fontWeight: FontWeight.w600, color: cs.onSurface))),
      ]),
      const SizedBox(height: 12),
      Divider(height: 1, color: cs.outlineVariant),
    ]);
  }
}

class _ItemRow extends StatelessWidget {
  final SellerOrderItem item;
  final SellerOrder order;
  const _ItemRow({required this.item, required this.order});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.productName, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: cs.onSurface)),
                const SizedBox(height: 4),
                OrderTypeBadge(type: item.type),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('x${item.quantity}', style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
              const SizedBox(height: 2),
              Text(order.money(item.totalPrice), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: cs.onSurface)),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Detail Update Status button ───────────────────────────────────────────────

class _DetailUpdateStatusButton extends StatelessWidget {
  const _DetailUpdateStatusButton();

  @override
  Widget build(BuildContext context) {
    final detailCtrl = Get.find<SellerOrderDetailController>();
    final ordersCtrl = Get.find<SellerOrdersController>();
    return Obx(() {
      if (ordersCtrl.isPlatformFulfilled(detailCtrl.order.value.id)) {
        return const SizedBox.shrink();
      }
      return LuxeButton(
        label: 'Update Order Status',
        icon: Icons.swap_vert_rounded,
        style: LuxeButtonStyle.ink,
        height: 52,
        onPressed: () async {
          await OrderStatusPickerSheet.show(detailCtrl.order.value, ordersCtrl);
          detailCtrl.syncFromParent();
        },
      );
    });
  }
}

// ── Detail Mark as Paid button ────────────────────────────────────────────────

class _DetailMarkAsPaidButton extends StatelessWidget {
  final SellerOrder order;
  const _DetailMarkAsPaidButton({required this.order});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<SellerOrdersController>();
    return Obx(() {
      if (controller.isPlatformFulfilled(order.id)) {
        return const SizedBox.shrink();
      }
      final isLoading = controller.isMarkingPaid(order.id);
      return LuxeButton(
        label: 'Mark as Paid',
        icon: Icons.payments_outlined,
        height: 52,
        loading: isLoading,
        onPressed: isLoading
            ? null
            : () async {
                final success = await controller.confirmAndMarkPaid(order);
                if (success) Get.back();
              },
      );
    });
  }
}

// ── Status header card ────────────────────────────────────────────────────────

class _StatusCard extends StatelessWidget {
  final SellerOrder order;
  const _StatusCard({required this.order});

  @override
  Widget build(BuildContext context) {
    final (label, tone) = OrderStatusBadge.resolve(order.status);
    return LuxeHeroCard(
      padding: const EdgeInsets.all(20),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Expanded(child: Text('Order', style: const TextStyle(fontSize: 12, color: Luxe.mutedOnDark, letterSpacing: .4))),
              DecoratedBox(decoration: BoxDecoration(color: const Color(0xFFF7F4EC), borderRadius: BorderRadius.circular(99)), child: LuxeBadge(label, tone: tone)),
            ]),
            const SizedBox(height: 6),
            Text('#${order.orderNumber}', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontFamily: Luxe.serif, fontSize: 22, fontWeight: FontWeight.w600, color: Colors.white)),
            const SizedBox(height: 4),
            Text(order.date, style: const TextStyle(fontSize: 12, color: Luxe.mutedOnDark)),
            const SizedBox(height: 12),
            Text(order.money(order.amount), style: const TextStyle(fontFamily: Luxe.serif, fontSize: 26, fontWeight: FontWeight.w600, color: Luxe.goldLight)),
          ],
        ),
      ),
    );
  }
}

// ── Generic info card ─────────────────────────────────────────────────────────

class _InfoCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<_Row> rows;

  const _InfoCard({required this.title, required this.icon, required this.rows});

  @override
  Widget build(BuildContext context) {
    return LuxeSurface(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CardTitle(icon: icon, title: title),
          const SizedBox(height: 12),
          ...rows.map((r) => _RowWidget(row: r)),
        ],
      ),
    );
  }
}

class _Row {
  final String label;
  final String value;
  final Color? valueColor;

  const _Row(this.label, this.value, {this.valueColor});
}

class _RowWidget extends StatelessWidget {
  final _Row row;
  const _RowWidget({required this.row});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 104, child: Text(row.label, style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant))),
          Expanded(
            child: Text(
              row.value.isEmpty ? '—' : row.value,
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: row.valueColor ?? cs.onSurface),
            ),
          ),
        ],
      ),
    );
  }
}
