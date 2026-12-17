import 'package:book_store_app/app/modules/myorders/controllers/my_orders_controller.dart';
import 'package:book_store_app/app/modules/myorders/models/my_order_model.dart';
import 'package:book_store_app/app/modules/myorders/models/order_item_model.dart';
import 'package:book_store_app/core/design/luxe.dart';
import 'package:book_store_app/core/design/luxe_commerce.dart';
import 'package:book_store_app/core/design/luxe_form_sheet.dart';
import 'package:book_store_app/core/design/luxe_widgets.dart';
import 'package:book_store_app/utils/app_format.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Per-package delivery follow-up on the order screen: the collection code of
/// a pickup parcel, and "I received it" / "Not received" once it is delivered.
/// Shows nothing for packages that need neither. Reads the live order from the
/// controller, so it refreshes after each action.
class OrderDeliveryCards extends StatelessWidget {
  const OrderDeliveryCards({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<MyOrdersController>();
    return Obx(() {
      final order = controller.orders.firstWhereOrNull((o) => o.orderId == orderId);
      if (order == null) return const SizedBox.shrink();
      final cards = [for (final s in order.stores) if (_hasContent(s)) _PackageCard(order: order, store: s, showSeller: order.stores.length > 1)];
      if (cards.isEmpty) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(top: 18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [for (final c in cards) Padding(padding: const EdgeInsets.only(bottom: 12), child: c)]),
      );
    });
  }

  static bool _hasContent(OrderStore s) =>
      (s.pickup != null && s.pickup!.state != 'none') || s.canConfirmReceived || s.canReportNotReceived || s.notReceivedOpen || s.buyerConfirmedAt != null;
}

class _PackageCard extends StatelessWidget {
  const _PackageCard({required this.order, required this.store, required this.showSeller});
  final OrderModel order;
  final OrderStore store;
  final bool showSeller;

  String _date(DateTime d) => AppFormat.date('d MMM y', d.toLocal());

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final muted = TextStyle(fontSize: 12.5, height: 1.45, color: cs.onSurfaceVariant);
    final pickup = store.pickup;
    final controller = Get.find<MyOrdersController>();
    return LuxeSurface(
      key: Key('deliveryCard_${store.storeId}'),
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (showSeller && (store.sellerName ?? '').isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(store.sellerName!, style: TextStyle(fontWeight: FontWeight.w600, color: cs.onSurface))),
        if (pickup != null && pickup.state == 'ready') ...[
          Text('Your parcel is ready to collect'.tr, style: const TextStyle(fontFamily: Luxe.serif, fontSize: 17, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text('Show this code at the pickup point.'.tr, style: muted),
          if ((pickup.code ?? '').isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              key: const Key('pickupCode'),
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(color: Luxe.gold.withValues(alpha: .13), borderRadius: BorderRadius.circular(16)),
              child: Center(
                child: Text(AppFormat.ltr(pickup.code!), style: const TextStyle(fontFamily: Luxe.serif, fontSize: 32, letterSpacing: 6, fontWeight: FontWeight.w700, color: Luxe.goldDeep)),
              ),
            ),
          ],
          if (pickup.deadlineAt != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text('${'Collect before'.tr} ${_date(pickup.deadlineAt!)}', style: muted)),
        ] else if (pickup != null && pickup.state == 'collected') ...[
          Row(children: [LuxeBadge('Collected'.tr, tone: LuxeTone.ok), const SizedBox(width: 8), if (pickup.collectedAt != null) Text(_date(pickup.collectedAt!), style: muted)]),
        ] else if (pickup != null && pickup.state == 'expired') ...[
          Text('The collection time has passed'.tr, style: TextStyle(fontWeight: FontWeight.w600, color: cs.error)),
          const SizedBox(height: 4),
          Text('Please contact support if you still want this order.'.tr, style: muted),
        ] else if (pickup != null && pickup.state == 'returned') ...[
          Text('This parcel went back to the seller'.tr, style: TextStyle(fontWeight: FontWeight.w600, color: cs.onSurface)),
        ],
        if (store.buyerConfirmedAt != null)
          Row(children: [const Icon(Icons.check_circle_rounded, size: 18, color: Color(0xFF17A07A)), const SizedBox(width: 8), Expanded(child: Text('${'You confirmed you received this on'.tr} ${_date(store.buyerConfirmedAt!)}', style: muted))]),
        if (store.notReceivedOpen)
          Text('You reported this as not received. The seller and Edudeen have been told.'.tr, key: const Key('notReceivedOpen'), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: cs.error)),
        if (store.canConfirmReceived || store.canReportNotReceived) ...[
          Text('Did this package arrive?'.tr, style: TextStyle(fontWeight: FontWeight.w600, color: cs.onSurface)),
          if (store.autoCompleteAt != null) Padding(padding: const EdgeInsets.only(top: 2), child: Text('${'It completes by itself on'.tr} ${_date(store.autoCompleteAt!)} ${'if there is no problem.'.tr}', style: muted)),
          const SizedBox(height: 10),
          Row(children: [
            if (store.canConfirmReceived)
              Expanded(
                child: LuxeButton(key: const Key('confirmReceived'), label: 'I received it'.tr, icon: Icons.check_rounded, height: 46, onPressed: () => controller.confirmReceived(order, store)),
              ),
            if (store.canConfirmReceived && store.canReportNotReceived) const SizedBox(width: 10),
            if (store.canReportNotReceived)
              Expanded(
                child: LuxeButton(
                  key: const Key('reportNotReceived'),
                  label: 'Not received'.tr,
                  style: LuxeButtonStyle.ghost,
                  height: 46,
                  onPressed: () => LuxeFormSheet.show(
                    title: 'Not received',
                    intro: 'Tell us what happened. The seller and the Edudeen team will look into it.',
                    submitLabel: 'Send report',
                    danger: true,
                    fields: const [FormSheetField(id: 'reason', label: 'What happened?', minLength: 10, maxLength: 500, lines: 4)],
                    onSubmit: (v) => controller.reportNotReceived(order, store, v['reason']!),
                  ),
                ),
              ),
          ]),
        ],
      ]),
    );
  }
}
