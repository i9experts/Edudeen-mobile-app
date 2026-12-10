import 'package:book_store_app/app/data/repositories/trust_repository.dart';
import 'package:book_store_app/app/modules/trust/widgets/advance_banner.dart';
import 'package:book_store_app/app/modules/myorders/models/my_order_model.dart';
import 'package:book_store_app/app/modules/payment/controllers/payment_success_controller.dart';
import 'package:book_store_app/core/design/luxe.dart';
import 'package:book_store_app/core/design/luxe_widgets.dart';
import 'package:book_store_app/utils/currency_formatter.dart';
import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Post-checkout screen — shown identically after COD, free and online orders
/// orders since [CheckoutController.onPaymentSuccess] is the single hand-off
/// point for both. Gold check that draws in, a confetti burst, the number of
/// orders created, the COD amount due (server value) and the two ways out.
/// The per-package payment status and Download shortcut are not shown: the
/// hand-off carries only order ids and the COD amount, and nothing is faked.
class PaymentSuccessView extends StatelessWidget {
  PaymentSuccessView({super.key, PaymentSuccessController? controller, this.trustRepository})
    : controller = Get.put(controller ?? PaymentSuccessController());

  final PaymentSuccessController controller;

  /// Lets tests keep the advance banner off the network.
  final TrustRepository? trustRepository;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return Scaffold(
      body: Stack(
        alignment: Alignment.topCenter,
        children: [
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: controller.confettiController,
              blastDirectionality: BlastDirectionality.explosive,
              numberOfParticles: reduce ? 0 : 26,
              maxBlastForce: 28,
              minBlastForce: 10,
              gravity: 0.25,
              shouldLoop: false,
              colors: const [
                Luxe.gold,
                Luxe.goldLight,
                Luxe.royal,
                Luxe.brand,
                Luxe.ivory,
              ],
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, c) => SingleChildScrollView(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: 24,
                  vertical: 16,
                ),
                // Scrolls on small screens (packages + buttons can be taller
                // than the screen); centred when there is room.
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: c.maxHeight - 32),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const _GoldCheck(),
                      const SizedBox(height: 28),
                      LuxeRise(
                        order: 1,
                        child: Text(
                          'Order placed!'.tr,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: Luxe.serif,
                            fontSize: 22,
                            height: 1.15,
                            fontWeight: FontWeight.w600,
                            color: cs.onSurface,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      LuxeRise(
                        order: 2,
                        child: Text(
                          controller.orderIds.length > 1
                              ? '${controller.orderIds.length} ${'orders have been confirmed and are being prepared.'.tr}'
                              : 'Your order has been confirmed and is being prepared.'
                                    .tr,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 15,
                            height: 1.5,
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ),
                      if (controller.codAmountDue != null) ...[
                        const SizedBox(height: 16),
                        LuxeRise(
                          order: 2,
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Luxe.gold.withValues(alpha: .12),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: Luxe.gold.withValues(alpha: .45),
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.payments_outlined,
                                  color: Luxe.goldDeep,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    // Server amount, formatted only.
                                    '${'Pay'.tr} ${CurrencyFormatter.amount(controller.codAmountDue!, controller.currency)} ${'in cash when your physical order is delivered.'.tr}',
                                    style: TextStyle(
                                      fontSize: 14,
                                      height: 1.4,
                                      color: cs.onSurface,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                      // Cash-on-delivery orders that ask for an online advance.
                      Obx(
                        () => Column(
                          children: [
                            for (final o in controller.packages)
                              if (o.paymentType == 'cash_on_delivery') AdvanceBanner(key: ValueKey(o.orderId), orderId: o.orderId, repository: trustRepository),
                          ],
                        ),
                      ),
                      Obx(
                        () => controller.packages.isEmpty
                            ? const SizedBox.shrink()
                            : Padding(
                                padding: const EdgeInsets.only(top: 18),
                                child: LuxeRise(
                                  order: 3,
                                  child: _Packages(controller: controller),
                                ),
                              ),
                      ),
                      const SizedBox(height: 24),
                      LuxeRise(
                        order: 3,
                        child: Column(
                          children: [
                            Obx(
                              () =>
                                  controller.packages.any((o) => _hasDigital(o))
                                  ? Padding(
                                      padding: const EdgeInsets.only(
                                        bottom: 10,
                                      ),
                                      child: LuxeButton(
                                        key: const Key('successDownload'),
                                        label: 'Download'.tr,
                                        icon: Icons.download_rounded,
                                        onPressed: controller.openLibrary,
                                      ),
                                    )
                                  : const SizedBox.shrink(),
                            ),
                            if (controller.hasOrders) ...[
                              LuxeButton(
                                label: 'Track order'.tr,
                                icon: Icons.local_shipping_outlined,
                                style: LuxeButtonStyle.ghost,
                                onPressed: controller.viewOrderDetails,
                              ),
                              const SizedBox(height: 10),
                            ],
                            LuxeButton(
                              label: 'Continue Shopping'.tr,
                              style: LuxeButtonStyle.ghost,
                              onPressed: controller.continueShopping,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Gold disc that pops in, then the tick draws itself (about 600 ms total).
class _GoldCheck extends StatelessWidget {
  const _GoldCheck();

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: reduce ? 1 : 0, end: 1),
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeOutCubic,
      builder: (_, t, __) {
        final pop = Curves.easeOutBack.transform(Luxe.seg(t, 0, .6));
        final tick = Luxe.seg(t, .45, 1, Curves.easeOut);
        return Transform.scale(
          scale: pop,
          child: Container(
            width: 132,
            height: 132,
            decoration: BoxDecoration(
              gradient: Luxe.goldGradient,
              shape: BoxShape.circle,
              boxShadow: Luxe.shadowGold,
            ),
            child: CustomPaint(painter: _TickPainter(tick)),
          ),
        );
      },
    );
  }
}

class _TickPainter extends CustomPainter {
  _TickPainter(this.progress);
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final path = Path()
      ..moveTo(w * .32, w * .52)
      ..lineTo(w * .45, w * .65)
      ..lineTo(w * .70, w * .38);
    final paint = Paint()
      ..color = Luxe.onGold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final m in path.computeMetrics()) {
      canvas.drawPath(m.extractPath(0, m.length * progress), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _TickPainter old) => old.progress != progress;
}

bool _hasDigital(OrderModel o) =>
    o.allItems.any((i) => i.type == 'digital' || i.type == 'educational');

/// One card per package (order): what it is, who sells it and its payment
/// status, all from GET /api/orders/by-checkout/:id.
class _Packages extends StatelessWidget {
  const _Packages({required this.controller});
  final PaymentSuccessController controller;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final orders = controller.packages;
    return Container(
      key: const Key('successPackages'),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: .7)),
      ),
      child: Column(
        children: [
          for (var i = 0; i < orders.length; i++) ...[
            _PackageRow(index: i + 1, order: orders[i]),
            if (i < orders.length - 1)
              Divider(height: 1, color: cs.outlineVariant),
          ],
        ],
      ),
    );
  }
}

class _PackageRow extends StatelessWidget {
  const _PackageRow({required this.index, required this.order});
  final int index;
  final OrderModel order;

  String _how() {
    switch (order.paymentType) {
      case 'cash_on_delivery':
        return 'Cash on delivery'.tr;
      case 'free':
        return 'Free'.tr;
      case 'manual_transfer':
      case 'bank_transfer':
        return 'Bank Transfer'.tr;
      default:
        return 'Paid online'.tr;
    }
  }

  LuxeTone _tone() {
    switch (order.paymentStatus) {
      case 'paid':
        return LuxeTone.ok;
      case 'failed':
        return LuxeTone.bad;
      case 'partially_paid':
        return LuxeTone.blue;
      default:
        return LuxeTone.warn;
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final digital = _hasDigital(order);
    final stores = order.stores
        .map((s) => s.sellerName)
        .whereType<String>()
        .where((e) => e.isNotEmpty)
        .toSet()
        .join(', ');
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Luxe.gold.withValues(alpha: .16),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              digital
                  ? Icons.insert_drive_file_outlined
                  : Icons.local_shipping_outlined,
              color: Luxe.goldDeep,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${'Package'.tr} $index${stores.isEmpty ? '' : ' · $stores'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: cs.onSurface,
                  ),
                ),
                Text(
                  _how(),
                  style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                ),
                // Cash on delivery, not collected yet: what the rider will ask for,
                // in the order's own currency (the server's total, formatted only).
                if (order.paymentType == 'cash_on_delivery' && order.paymentStatus != 'paid')
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      '${'Pay'.tr} ${order.formattedTotal} ${'on delivery'.tr}',
                      key: Key('codDue_$index'),
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: cs.onSurface),
                    ),
                  ),
              ],
            ),
          ),
          LuxeBadge(order.paymentStatusDisplay.tr, tone: _tone()),
        ],
      ),
    );
  }
}
