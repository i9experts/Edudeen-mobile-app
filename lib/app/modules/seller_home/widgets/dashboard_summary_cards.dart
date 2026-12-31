import 'package:book_store_app/app/modules/seller/controllers/seller_bottom_nav_controller.dart';
import 'package:book_store_app/app/modules/seller/utils/seller_store_gate.dart';
import 'package:book_store_app/app/modules/seller_home/controllers/seller_home_controller.dart';
import 'package:book_store_app/app/routes/app_pages.dart';
import 'package:book_store_app/utils/money.dart';
import 'package:book_store_app/core/design/luxe.dart';
import 'package:book_store_app/core/design/luxe_commerce.dart';
import 'package:book_store_app/core/design/luxe_seller.dart';
import 'package:book_store_app/core/design/luxe_widgets.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

// Dashboard summary cards (docs Part B 6.2; checklist #10). English only.

void _goTab(int i) {
  if (Get.isRegistered<SellerBottomNavController>()) {
    Get.find<SellerBottomNavController>().changeTab(i);
  }
}

/// "Needs your attention": counts from actionItems. Hidden when all zero.
class DashboardActionsCard extends StatelessWidget {
  const DashboardActionsCard({super.key, required this.controller});
  final SellerHomeController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final s = controller.summary.value;
      if (s == null) return const SizedBox.shrink();
      final a = s.actions;
      final rows = <(IconData, String, int, VoidCallback)>[
        (Icons.local_shipping_outlined, 'Orders to ship', a.ordersToShip, () => _goTab(1)),
        (Icons.timer_off_outlined, 'Orders overdue (48 h)', a.ordersOverdue, () => _goTab(1)),
        (Icons.assignment_return_outlined, 'Returns to answer', a.returnsPending, () => Get.toNamed(Routes.sellerReturns)),
        (Icons.mark_chat_unread_outlined, 'Unread messages', a.unreadMessages, () => Get.toNamed(Routes.sellerMessages)),
        (Icons.hourglass_top_rounded, 'Products in review', a.pendingReview, () => _goTab(2)),
        (Icons.report_gmailerrorred_rounded, 'Products need changes', a.rejected, () => _goTab(2)),
        (Icons.account_balance_outlined, 'Add a payout method', a.payoutMissing, () => Get.toNamed(Routes.sellerFinance)),
      ].where((r) => r.$3 > 0).toList();
      if (rows.isEmpty) return const SizedBox.shrink();
      return Padding(
        key: const Key('dashboardActions'),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const LuxeSectionHeader('Needs your attention', padding: EdgeInsets.fromLTRB(4, 12, 4, 10)),
          LuxeSurface(
            child: Column(children: [
              for (var i = 0; i < rows.length; i++) ...[
                if (i > 0) Divider(height: 1, indent: 14, endIndent: 14, color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: .6)),
                SellerSectionRow(
                  icon: rows[i].$1,
                  title: rows[i].$2,
                  trailingText: rows[i].$2 == 'Add a payout method' ? null : '${rows[i].$3}',
                  onTap: rows[i].$4,
                ),
              ],
            ]),
          ),
        ]),
      );
    });
  }
}

/// 30-day KPIs in Pakistan time (server period + timezone). Free claims are
/// counted separately from revenue.
class DashboardKpisCard extends StatelessWidget {
  const DashboardKpisCard({super.key, required this.controller});
  final SellerHomeController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final cs = Theme.of(context).colorScheme;
      if (controller.summaryFailed.value && controller.summary.value == null) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: LuxeSurface(
            padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
            child: Row(children: [
              Expanded(child: Text('Could not load your store summary.', style: TextStyle(fontSize: 13, color: cs.error))),
              LuxeButton(label: 'Retry', style: LuxeButtonStyle.ghost, expand: false, height: 44, onPressed: controller.loadSummary),
            ]),
          ),
        );
      }
      final s = controller.summary.value;
      if (s == null) return const SizedBox.shrink();
      final o = s.overview;
      String m(num v) => Money.format(v, o.currency);
      final fmt = DateFormat('d MMM');
      final range = o.from != null && o.to != null ? '${fmt.format(o.from!.toLocal())} – ${fmt.format(o.to!.toLocal())}' : 'Last 30 days';
      final cells = <Widget>[
        SellerStatCard(label: 'Booked', valueText: m(o.bookedValue)),
        SellerStatCard(label: 'Collected', valueText: m(o.collected)),
        SellerStatCard(label: 'Orders', count: o.totalOrders.toInt()),
        SellerStatCard(label: 'Avg order', valueText: m(o.avgOrderValue)),
        SellerStatCard(label: 'Free claims', count: o.freeClaims.toInt()),
        SellerStatCard(label: 'Products live', valueText: '${s.activeProducts}/${s.totalProducts}'),
      ];
      return Padding(
        key: const Key('dashboardKpis'),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const LuxeSectionHeader('Last 30 days', padding: EdgeInsets.fromLTRB(4, 12, 4, 2)),
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 10),
            child: Text('$range · ${o.timezone == 'Asia/Karachi' ? 'Pakistan time' : o.timezone}', style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
          ),
          for (var i = 0; i < cells.length; i += 2)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: IntrinsicHeight(
                child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Expanded(child: cells[i]),
                  const SizedBox(width: 10),
                  Expanded(child: cells[i + 1]),
                ]),
              ),
            ),
        ]),
      );
    });
  }
}

/// Setup checklist (SetupChecklistCard on the web). Hidden when all done.
class DashboardChecklistCard extends StatelessWidget {
  const DashboardChecklistCard({super.key, required this.controller});
  final SellerHomeController controller;

  /// Web path -> app screen; null = no app screen yet (shown, not tappable).
  static VoidCallback? actionFor(String path) => switch (path) {
        'settings' => () => Get.toNamed(Routes.sellerStoreProfile),
        'store-builder' => () => Get.toNamed(Routes.sellerStoreBanners),
        'finance' => () => Get.toNamed(Routes.sellerFinance),
        'products/add' => openAddProductOrRequireVerification,
        'products' => () => _goTab(2),
        // Delivery settings live in Store settings (#15).
        'shipping' => () => Get.toNamed(Routes.sellerStoreSettings),
        'inventory' => () => Get.toNamed(Routes.sellerInventory),
        'verification' => () => Get.toNamed(Routes.sellerVerification),
        _ => null,
      };

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final s = controller.summary.value;
      if (s == null || s.checklistDone || s.steps.isEmpty) return const SizedBox.shrink();
      final cs = Theme.of(context).colorScheme;
      return Padding(
        key: const Key('dashboardChecklist'),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
        child: LuxeSurface(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
              child: Row(children: [
                const Expanded(child: Text('Set up your store', style: TextStyle(fontFamily: Luxe.serif, fontSize: 17, fontWeight: FontWeight.w600))),
                Text('${s.checklistPercent}%', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Luxe.goldDeep)),
              ]),
            ),
            Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: LuxeProgressBar(value: s.checklistPercent / 100)),
            const SizedBox(height: 4),
            for (final step in s.steps)
              LuxeListItem(
                title: step.label,
                subtitle: step.notNeeded ? 'Not needed for your store' : (step.done ? null : step.detail),
                leading: Icon(step.done ? Icons.check_circle_rounded : Icons.radio_button_unchecked, color: step.done ? const Color(0xFF17A07A) : cs.outline),
                trailing: step.done || actionFor(step.path) == null ? const SizedBox.shrink() : null,
                onTap: step.done ? null : actionFor(step.path),
              ),
          ]),
        ),
      );
    });
  }
}
