import 'package:book_store_app/app/modules/seller_orders/controllers/seller_orders_controller.dart';
import 'package:book_store_app/core/design/luxe.dart';
import 'package:book_store_app/core/design/luxe_commerce.dart';
import 'package:book_store_app/core/design/luxe_seller.dart';
import 'package:book_store_app/core/design/luxe_widgets.dart';
import 'package:book_store_app/core/design/luxe_filter.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

/// Orders tabs with the server's counts (docs Part B 6.5).
class OrdersTabsBar extends StatelessWidget {
  const OrdersTabsBar({super.key, required this.controller});
  final SellerOrdersController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      // Read the observables here (Obx only tracks what build touches).
      final selected = controller.selectedTab.value;
      final counts = {for (final t in OrdersTab.values) t: controller.countForTab(t)};
      return LuxeFilterBar<OrdersTab>(
        title: 'Filter orders',
        noun: 'orders',
        values: OrdersTab.values,
        selected: selected,
        labelOf: (t) => t.label,
        countOf: (t) => counts[t],
        keyOf: (t) => Key('tab_${t.api}'),
        iconOf: (t) => switch (t) {
          OrdersTab.needsAction => Icons.error_outline_rounded,
          OrdersTab.shipped => Icons.local_shipping_outlined,
          OrdersTab.delivered => Icons.inventory_2_outlined,
          OrdersTab.completed => Icons.check_circle_outline_rounded,
          OrdersTab.cancelled => Icons.cancel_outlined,
          OrdersTab.all => Icons.grid_view_rounded,
        },
        onSelected: controller.setTab,
      );
    });
  }
}

/// Ship-by badge: grey, amber under 12 h, red when overdue.
class ShipByBadge extends StatelessWidget {
  const ShipByBadge({super.key, required this.due});
  final DateTime due;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final urgency = switch (shipByLevel(due, now)) {
      ShipByLevel.overdue => SellerUrgency.overdue,
      ShipByLevel.soon => SellerUrgency.soon,
      ShipByLevel.normal => SellerUrgency.normal,
    };
    return SellerUrgencyBadge(shipByLabel(due, now), urgency: urgency);
  }
}

/// Free claims card: free digital items buyers availed (not revenue).
class FreeClaimsCard extends StatelessWidget {
  const FreeClaimsCard({super.key, required this.controller});
  final SellerOrdersController controller;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Obx(() {
      Widget body;
      if (controller.freeClaimsLoading.value && controller.freeClaims.isEmpty) {
        body = const Padding(padding: EdgeInsets.all(12), child: LinearProgressIndicator());
      } else if (controller.freeClaimsFailed.value) {
        body = Row(children: [
          Expanded(child: Text('Could not load free claims.', style: TextStyle(fontSize: 13, color: cs.error))),
          LuxeButton(label: 'Retry', style: LuxeButtonStyle.ghost, expand: false, height: 44, onPressed: controller.loadFreeClaims),
        ]);
      } else if (controller.freeClaims.isEmpty) {
        body = Text('No free items claimed yet.', style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant));
      } else {
        body = Column(children: [
          for (final c in controller.freeClaims.take(5))
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(c.productName.isEmpty ? 'Free item' : c.productName, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: cs.onSurface)),
                    Text(
                      [
                        if (c.buyerName.isNotEmpty) c.buyerName,
                        if (c.orderNumber.isNotEmpty) '#${c.orderNumber}',
                        if (c.date != null) DateFormat('d MMM').format(c.date!),
                      ].join(' · '),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                    ),
                  ]),
                ),
                const SizedBox(width: 8),
                const LuxeBadge('Availed', tone: LuxeTone.ok),
              ]),
            ),
        ]);
      }
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
        child: LuxeExpandCard(
          key: const Key('freeClaims'),
          title: 'Free claims (${controller.freeClaimsTotal.value})',
          leading: const Icon(Icons.card_giftcard_rounded, color: Luxe.goldDeep, size: 20),
          body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Free items buyers availed. Not counted as revenue.', style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
            const SizedBox(height: 10),
            body,
          ]),
        ),
      );
    });
  }
}
