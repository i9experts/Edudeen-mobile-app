import 'package:book_store_app/app/modules/checkout/widgets/pay_buttons.dart';
import 'package:book_store_app/app/data/services/currency_controller.dart';
import 'package:book_store_app/utils/app_format.dart';
import 'package:book_store_app/app/base_view/base_view_screen.dart';
import 'package:book_store_app/app/components/custom_refresh_wrapper.dart';
import 'package:book_store_app/app/components/skeleton.dart';
import 'package:book_store_app/app/modules/checkout/utils/checkout_money.dart';
import 'package:book_store_app/app/modules/checkout/widgets/coupon_code_list_tile.dart';
import 'package:book_store_app/app/modules/checkout/widgets/delivery_offer_card.dart';
import 'package:book_store_app/app/modules/checkout/widgets/pickup_point_widgets.dart';
import 'package:book_store_app/core/design/luxe.dart';
import 'package:book_store_app/core/design/luxe_commerce.dart';
import 'package:book_store_app/core/design/luxe_widgets.dart';
import 'package:book_store_app/app/modules/map_picker/controllers/mappicker_controller.dart';
import 'package:book_store_app/app/modules/payment/controllers/payment_controller.dart';
import 'package:book_store_app/app/routes/app_pages.dart';
import 'package:book_store_app/core/theme/base_spacing.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/checkout_controller.dart';

class CheckoutView extends StatelessWidget {
  CheckoutView({super.key});

  // Fresh per navigation is correct here — a new checkout needs its own
  // state (matches ProductDetailController's pattern).
  final controller = Get.put(CheckoutController());

  // These two are shared controllers used by other standalone screens
  // (MapPickerView, PaymentView) — was unconditional `Get.put(...)` here
  // too, which replaced their live singleton every time Checkout opened.
  MapPickerController get mapPickerController {
    if (!Get.isRegistered<MapPickerController>()) Get.put(MapPickerController());
    return Get.find<MapPickerController>();
  }

  PaymentController get paymentController {
    if (!Get.isRegistered<PaymentController>()) Get.put(PaymentController());
    return Get.find<PaymentController>();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return BaseViewScreen(
      resizeToAvoidBottomInset: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      screenName: "Checkout",
      showCustomAppBar: true,
      customBottomBar: _BottomBar(
        controller: controller,
        paymentController: paymentController,
        size: size,
      ),
      horizontalPadding: false,
      child: Obx(() {
        if (controller.isLoading.value) {
          return const _CheckoutShimmer();
        }
        return CustomRefreshWrapper(
          onRefresh: controller.refresh,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            // `BaseViewScreen`'s Scaffold uses `extendBody: true`, so this
            // scroll view's content area extends behind `customBottomBar`
            // rather than being resized around it — without this, the last
            // couple of summary rows render underneath the fixed bottom bar.
            padding: EdgeInsets.only(bottom: _BottomBar.heightFor(controller.paymentButtonCount, context) + MediaQuery.of(context).padding.bottom),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _stepper(),
                if (!controller.isAllDigital) _deliveryAddress(),
                _voucherSection(size),
                _orderList(),
                _subscriptionUpsell(),
                _receiveSection(),
                if (!controller.isAllDigital) shippingSection(size),
                _deliveryOffer(),
                _summary(),
                _codNote(),
                SizedBox(height: BaseSpacing.xl),
              ],
            ),
          ),
        );
      }),
    );
  }

  // ── Stepper (reflects real state: address chosen, delivery chosen) ─────────

  Widget _stepper() {
    return Obx(() {
      final digital = controller.isAllDigital;
      final addressDone = digital || controller.addressController.defaultAddress.value != null;
      final shippingDone = digital || controller.pickupPoint.value != null || controller.noShippingZones || controller.selectedShipping.value != null;
      final steps = digital ? ['Review'.tr, 'Pay'.tr] : ['Address'.tr, 'Delivery'.tr, 'Pay'.tr];
      final done = <int>{
        if (!digital && addressDone) 0,
        if (!digital && shippingDone) 1,
      };
      final current = digital ? 0 : (!addressDone ? 0 : (!shippingDone ? 1 : 2));
      return Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(24, 8, 24, 4),
        child: LuxeRise(child: LuxeStepper(steps: steps, current: current, done: done)),
      );
    });
  }

  // ── Delivery Address ─────────────────────────────────────────────────────

  Widget _deliveryAddress() {
    return _section(
      title: "Where should we deliver?",
      child: Obx(() {
        final address = controller.addressController.defaultAddress.value;
        final cs = Theme.of(Get.context!).colorScheme;

        if (address == null) {
          return Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: cs.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: cs.outlineVariant),
            ),
            child: Row(
              children: [
                Expanded(child: Text('Please select the address'.tr, style: TextStyle(fontWeight: FontWeight.w600, color: cs.onSurfaceVariant))),
                LuxeButton(
                  label: 'Add'.tr,
                  icon: Icons.add_rounded,
                  expand: false,
                  height: 46,
                  onPressed: () {
                    controller.addressController.clearForm();
                    Get.toNamed(Routes.addAddressView);
                  },
                ),
              ],
            ),
          );
        }

        return LuxeOptionCard(
          selected: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text('${address.label} · ${address.recipientName}',
                        maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: cs.onSurface)),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(minimumSize: const Size(44, 44), foregroundColor: Luxe.goldDeep),
                    onPressed: () => Get.toNamed(Routes.addressView),
                    child: Text('Change'.tr, style: const TextStyle(fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
              Text(
                [
                  address.addressLine1,
                  if (address.addressLine2 != null && address.addressLine2!.isNotEmpty) address.addressLine2!,
                  address.city,
                  address.state,
                  address.zipCode,
                ].join(', '),
                style: TextStyle(fontSize: 13, height: 1.4, color: cs.onSurfaceVariant),
              ),
              const SizedBox(height: 2),
              Text(address.phoneNumber, style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant)),
            ],
          ),
        );
      }),
    );
  }

  // ── Voucher ───────────────────────────────────────────────────────────────

  Widget _voucherSection(size) {
    return _section(
      title: "Voucher and reward points",
      child: Column(
        children: [
          Obx(
            () => CouponCodeListTile(
              isSubtitle: controller.hasCouponApplied,
              subTitle: "You saved ${CheckoutMoney.summary(controller.couponDiscountUSD.value, controller.currency.value)} — tap to remove",
              title: controller.hasCouponApplied ? controller.appliedCouponCode.value : 'Use Voucher'.tr,
              onTap: () => controller.useVoucher(size),
            ),
          ),
          // The Reward Points tile is hidden: there is no points data source
          // (its "150 points" text was a placeholder). Controller logic is kept.
        ],
      ),
    );
  }

  // ── Order list ────────────────────────────────────────────────────────────

  Widget _orderList() {
    return _section(
      title: "Your Order",
      child: Obx(() {
        final cs = Theme.of(Get.context!).colorScheme;
        final items = controller.orderItems;
        return Container(
          decoration: BoxDecoration(
            color: cs.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: cs.outlineVariant.withValues(alpha: .7)),
          ),
          child: Column(
            children: [
              for (var i = 0; i < items.length; i++) ...[
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(width: 54, height: 70, child: LuxeProductCover(title: items[i].name, imageUrl: items[i].image, style: 'book', radius: 10)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(items[i].name, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, height: 1.25, fontWeight: FontWeight.w600, color: cs.onSurface)),
                            if (items[i].sellerName?.isNotEmpty == true)
                              Row(
                                children: [
                                  Flexible(child: Text('${'by'.tr} ${items[i].sellerName!}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant))),
                                  if (items[i].sellerVerified) ...[const SizedBox(width: 3), const Icon(Icons.verified_rounded, color: Luxe.royal, size: 12)],
                                ],
                              ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                LuxeBadge('${'Qty'.tr} ${items[i].quantity}', tone: LuxeTone.muted),
                                _ProductTypeBadge(type: items[i].productType),
                                if (items[i].hasMemberDiscount) const _MemberPriceBadge(),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          if (items[i].hasMemberDiscount)
                            Text(
                              CheckoutMoney.line(items[i], controller.currency.value, original: true, fx: controller.fx),
                              style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant, decoration: TextDecoration.lineThrough),
                            ),
                          Text(
                            CheckoutMoney.line(items[i], controller.currency.value, fx: controller.fx),
                            style: TextStyle(fontFamily: Luxe.serif, fontSize: 16, fontWeight: FontWeight.w600, color: cs.onSurface),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (i < items.length - 1) Divider(height: 1, color: cs.outlineVariant),
              ],
            ],
          ),
        );
      }),
    );
  }

  // ── Home delivery or pickup point ─────────────────────────────────────────

  Widget _receiveSection() {
    return Obx(() {
      // Read the observables first so Obx tracks them.
      final wants = controller.wantsPickup.value;
      final point = controller.pickupPoint.value;
      final cities = controller.pickupCities.length;
      if (cities == 0 || !controller.canOfferPickup) return const SizedBox.shrink();
      return _section(
        title: "How do you want it?",
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LuxeSegmented(
              items: ['Home delivery'.tr, 'Pickup point'.tr],
              index: wants ? 1 : 0,
              onChanged: (i) => controller.setWantsPickup(i == 1),
            ),
            if (wants) ...[
              const SizedBox(height: 10),
              if (point == null)
                LuxeButton(
                  key: const Key('choosePickup'),
                  label: 'Choose a pickup point'.tr,
                  icon: Icons.store_mall_directory_outlined,
                  style: LuxeButtonStyle.ghost,
                  onPressed: controller.choosePickupPoint,
                )
              else ...[
                LuxeOptionCard(
                  selected: true,
                  onTap: controller.choosePickupPoint,
                  child: PickupPointDetails(point: point),
                ),
                Builder(
                  builder: (context) => Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      'Tap to change. Your name and phone come from the address above; pay online or by bank transfer.'.tr,
                      style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
                    ),
                  ),
                ),
              ],
            ],
          ],
        ),
      );
    });
  }

  // ── Shipping ──────────────────────────────────────────────────────────────

  Widget shippingSection(Size size) {
    return Obx(() {
      // The point's own fee replaces the delivery zone.
      // No delivery zones exist: the server charges each seller's own delivery fee, there is nothing to choose.
      if (controller.pickupPoint.value != null || controller.noShippingZones) return const SizedBox.shrink();
      final shipping = controller.selectedShipping.value;
      final cs = Theme.of(Get.context!).colorScheme;

      return _section(
        title: "Shipping Option",
        child: shipping == null
            ? GestureDetector(
                onTap: () => controller.shippingOptionsBottomSheet(size),
                behavior: HitTestBehavior.opaque,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 56),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: cs.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: cs.outlineVariant),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.local_shipping_outlined, color: cs.onSurfaceVariant),
                      const SizedBox(width: 12),
                      Expanded(child: Text('Select Shipping Method'.tr, style: TextStyle(fontWeight: FontWeight.w600, color: cs.onSurface))),
                      Icon(Icons.chevron_right_rounded, color: cs.onSurfaceVariant),
                    ],
                  ),
                ),
              )
            : LuxeOptionCard(
                selected: true,
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(shipping.type.tr, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: cs.onSurface)),
                          const SizedBox(height: 2),
                          if (shipping.time.isNotEmpty) Text('${'Estimated delivery'.tr}: ${AppFormat.ltr(shipping.time)}', style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(CheckoutMoney.summary(controller.shippingCost.value, controller.currency.value), style: TextStyle(fontFamily: Luxe.serif, fontSize: 16, fontWeight: FontWeight.w600, color: cs.onSurface)),
                        TextButton(
                          style: TextButton.styleFrom(minimumSize: const Size(44, 36), padding: EdgeInsets.zero, foregroundColor: Luxe.goldDeep),
                          onPressed: () => controller.shippingOptionsBottomSheet(size),
                          child: Text('Change'.tr, style: const TextStyle(fontWeight: FontWeight.w600)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
      );
    });
  }

  // ── Subscription upsell ───────────────────────────────────────────────────
  // Server-computed: shown only for stores in this cart the buyer is NOT
  // subscribed to whose plan would have saved money on this exact order.

  Widget _subscriptionUpsell() {
    return Obx(() {
      if (controller.savingsHints.isEmpty) return const SizedBox.shrink();
      final cs = Theme.of(Get.context!).colorScheme;
      return Padding(
        padding: const EdgeInsetsDirectional.symmetric(horizontal: 20, vertical: 4),
        child: Column(
          children: controller.savingsHints
              .map(
                (hint) => GestureDetector(
                  onTap: () => controller.openStoreFromHint(hint),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Luxe.gold.withValues(alpha: .12),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: Luxe.gold.withValues(alpha: .45)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.workspace_premium_outlined, color: Luxe.goldDeep, size: 24),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Save ${CheckoutMoney.summary(hint.potentialSavingsUSD, controller.currency.value)} on this order",
                                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: cs.onSurface),
                              ),
                              Text("Join ${hint.storeName}'s ${hint.planName} plan for member pricing", style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                            ],
                          ),
                        ),
                        if (hint.storeSlug.isNotEmpty) Icon(Icons.chevron_right_rounded, color: cs.onSurfaceVariant),
                      ],
                    ),
                  ),
                ),
              )
              .toList(),
        ),
      );
    });
  }

  // ── Free delivery offer (server rules) ────────────────────────────────────

  Widget _deliveryOffer() {
    return Obx(() {
      final offer = controller.deliveryOffer.value;
      if (offer == null || !offer.visible) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(20, 14, 20, 6),
        child: DeliveryOfferCard(offer: offer, busy: controller.isChoosingOffer.value, onChoose: controller.chooseDeliveryOffer),
      );
    });
  }

  /// Why cash on delivery is missing, if the server says so.
  Widget _codNote() {
    return Builder(builder: (context) {
      final info = controller.codInfo;
      final reason = info != null && !info.available ? info.reason : null;
      if (reason == null || reason.isEmpty) return const SizedBox.shrink();
      final cs = Theme.of(context).colorScheme;
      return Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 20, 0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.info_outline_rounded, size: 18, color: Luxe.goldDeep),
            const SizedBox(width: 8),
            Expanded(child: Text(reason.tr, key: const Key('codReason'), style: TextStyle(fontSize: 13, height: 1.4, color: cs.onSurfaceVariant))),
          ],
        ),
      );
    });
  }

  // ── Summary (server totals) ───────────────────────────────────────────────

  Widget _summary() {
    return _section(
      title: "Summary",
      child: Obx(() {
        final cs = Theme.of(Get.context!).colorScheme;
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cs.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: cs.outlineVariant.withValues(alpha: .7)),
          ),
          child: Column(
            children: [
              _summaryRow("${'Subtotal'.tr} (${controller.totalItems} ${'items'.tr})", controller.subtotal),
              if (!controller.isAllDigital) _summaryRow("Shipping Cost", controller.shippingCost.value),
              if (controller.hasCouponApplied)
                _summaryRow("Discount (${controller.appliedCouponCode.value})", controller.couponDiscountUSD.value, negative: true),
              Divider(color: cs.outlineVariant),
              _summaryRow("Total", controller.total, bold: true),
              _approxLine(),
              // Member savings are already baked into the item prices above —
              // a "you saved" note, not another deduction.
              if (controller.subscriberSavings.value > 0)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.workspace_premium_outlined, size: 16, color: Color(0xFF17A07A)),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          "You saved ${CheckoutMoney.summary(controller.subscriberSavings.value, controller.currency.value)} with your membership",
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF17A07A)),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 8),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text('Totals are always confirmed by the server.'.tr, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
              ),
            ],
          ),
        );
      }),
    );
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  /// "Approx. Rs X in your currency" when the buyer's display currency is not
  /// the currency this order is charged in. Display rates are the server's.
  Widget _approxLine() {
    return Builder(builder: (context) {
      final cs = Theme.of(context).colorScheme;
      final display = Get.isRegistered<CurrencyController>() ? Get.find<CurrencyController>() : null;
      final text = display == null
          ? null
          : CheckoutMoney.approxLine(controller.total, controller.currency.value, display.selectedCurrency.value, display.rates);
      if (text == null) return const SizedBox.shrink();
      return Align(
        alignment: AlignmentDirectional.centerEnd,
        child: Text('Approx. @s in your currency'.trParams({'s': text}), style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
      );
    });
  }

  Widget _section({required String title, required Widget child}) {
    return Builder(builder: (context) {
      final cs = Theme.of(context).colorScheme;
      return Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(20, 14, 20, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title.tr, style: TextStyle(fontFamily: Luxe.serif, fontSize: 17, height: 1.2, fontWeight: FontWeight.w600, color: cs.onSurface)),
            const SizedBox(height: 10),
            child,
          ],
        ),
      );
    });
  }

  Widget _summaryRow(String title, num value, {bool bold = false, bool negative = false, String? currency}) {
    return Builder(builder: (context) {
      final cs = Theme.of(context).colorScheme;
      final text = '${negative ? '- ' : ''}${CheckoutMoney.summary(value, currency ?? controller.currency.value)}';
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(child: Text(title.tr, style: TextStyle(fontSize: bold ? 16 : 14, fontWeight: bold ? FontWeight.w600 : FontWeight.w500, color: bold ? cs.onSurface : cs.onSurfaceVariant))),
            Text(
              text,
              style: bold
                  ? TextStyle(fontFamily: Luxe.serif, fontSize: 22, fontWeight: FontWeight.w600, color: cs.onSurface)
                  : TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: cs.onSurface),
            ),
          ],
        ),
      );
    });
  }
}

// ── Bottom bar ────────────────────────────────────────────────────────────────

class _BottomBar extends StatelessWidget {
  final CheckoutController controller;
  final PaymentController paymentController;
  final Size size;

  const _BottomBar({
    required this.controller,
    required this.paymentController,
    required this.size,
  });

  // Vertical padding (top + bottom) below plus the buttons' fixed height —
  // kept in sync here so the scroll view above can reserve exactly this
  // much space instead of guessing.
  static double heightFor(int buttons, BuildContext context) {
    final mq = MediaQuery.of(context);
    return PayButtons.heightFor(buttons, textScale: mq.textScaler.scale(1), width: mq.size.width);
  }

  /// Online methods slot (JazzCash, Faysal Bank). Intentionally empty for now:
  /// [CheckoutController.availableOnlineMethods] is always empty until the
  /// gateways are wired. Later: switch on each id in that list and add a
  /// `LuxeButton` that starts the hosted-gateway flow (then poll
  /// `PaymentController.confirmOrderCreated`).
  List<Widget> _onlineMethodButtons(bool busy) => const [];

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final isPlacing = controller.isPlacingOrder.value;
      final isPaying = paymentController.isProcessing.value;
      final busy = isPlacing || isPaying;

      final cs = Theme.of(context).colorScheme;
      return Container(
        padding: EdgeInsetsDirectional.fromSTEB(20, 12, 20, MediaQuery.of(context).padding.bottom + 12),
        decoration: BoxDecoration(
          color: cs.surface,
          border: Border(top: BorderSide(color: cs.outlineVariant)),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .08), blurRadius: 24, offset: const Offset(0, -8))],
        ),
        child: PayButtons(
          buttons: [
            if (controller.canPayFree)
              LuxeButton(
                key: const Key('placeFreeOrder'),
                label: 'Place free order'.tr,
                loading: isPlacing,
                onPressed: busy ? null : controller.placeFreeOrder,
              ),
            if (controller.canPayWallet)
              LuxeButton(
                key: const Key('payWallet'),
                label: 'Pay with Wallet'.tr,
                icon: Icons.account_balance_wallet_outlined,
                loading: isPlacing,
                onPressed: busy ? null : controller.placeWalletOrder,
              ),
            if (controller.canPayCOD)
              LuxeButton(
                label: 'Cash on Delivery'.tr,
                style: LuxeButtonStyle.ghost,
                loading: isPlacing,
                onPressed: busy ? null : controller.placeCodOrder,
              ),
            if (controller.canPayManualBankTransfer)
              LuxeButton(
                label: 'Bank Transfer'.tr,
                icon: Icons.account_balance_outlined,
                style: LuxeButtonStyle.ghost,
                onPressed: busy ? null : controller.goToManualBankTransfer,
              ),
            ..._onlineMethodButtons(busy),
          ],
        ),
      );
    });
  }
}

// ── Member price badge ────────────────────────────────────────────────────────

class _MemberPriceBadge extends StatelessWidget {
  const _MemberPriceBadge();

  @override
  Widget build(BuildContext context) => LuxeBadge('Member price'.tr, tone: LuxeTone.ok, icon: Icons.workspace_premium_rounded);
}

// ── Product type badge ────────────────────────────────────────────────────────

class _ProductTypeBadge extends StatelessWidget {
  final String type;
  const _ProductTypeBadge({required this.type});

  @override
  Widget build(BuildContext context) {
    final isDigital = type == 'digital';
    return LuxeBadge((isDigital ? 'Digital' : 'Physical').tr, tone: isDigital ? LuxeTone.blue : LuxeTone.muted);
  }
}

// ── Full-page shimmer ─────────────────────────────────────────────────────────

class _CheckoutShimmer extends StatelessWidget {
  const _CheckoutShimmer();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: BaseSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _ShimmerSection(
              child: Column(
                spacing: BaseSpacing.xs,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Skeleton(width: 120, height: 14),
                      Skeleton(width: 60, height: 14),
                    ],
                  ),
                  Skeleton(width: 160, height: 14),
                  Skeleton(width: double.infinity, height: 12),
                  Skeleton(width: double.infinity, height: 12),
                ],
              ),
            ),
            SizedBox(height: BaseSpacing.xxs),

            _ShimmerSection(
              child: Column(spacing: BaseSpacing.xxs + 2, children: [_shimmerTile(), _shimmerTile()]),
            ),
            SizedBox(height: BaseSpacing.xxs),

            _ShimmerSection(
              child: Column(spacing: BaseSpacing.xs, children: [_shimmerOrderItem(), _shimmerOrderItem()]),
            ),
            SizedBox(height: BaseSpacing.xxs),

            _ShimmerSection(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: BaseSpacing.xs,
                    children: [
                      Skeleton(width: 120, height: 14),
                      Skeleton(width: 80, height: 12),
                    ],
                  ),
                  Skeleton(width: 60, height: 14),
                ],
              ),
            ),
            SizedBox(height: BaseSpacing.xxs),

            _ShimmerSection(
              child: Column(
                spacing: BaseSpacing.xxs + 2,
                children: [
                  _shimmerSummaryRow(),
                  _shimmerSummaryRow(),
                  const Divider(),
                  _shimmerSummaryRow(bold: true),
                ],
              ),
            ),
            SizedBox(height: BaseSpacing.xl),
          ],
        ),
      ),
    );
  }

  static Widget _shimmerTile() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: BaseSpacing.sm, vertical: BaseSpacing.md - 2),
      decoration: BoxDecoration(
        border: Border.all(color: Get.theme.colorScheme.outlineVariant, width: 0.5),
        borderRadius: BorderRadius.circular(BaseRadius.md),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Skeleton(width: 130, height: 13),
          Skeleton(width: 28, height: 28, cornerRadius: 8),
        ],
      ),
    );
  }

  static Widget _shimmerOrderItem() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: BaseSpacing.sm, vertical: BaseSpacing.sm),
      decoration: BoxDecoration(
        color: Get.theme.scaffoldBackgroundColor,
        borderRadius: BorderRadius.circular(BaseRadius.md),
      ),
      child: Row(
        spacing: BaseSpacing.sm,
        children: [
          Skeleton(width: 60, height: 60, cornerRadius: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: BaseSpacing.xs,
              children: [
                Skeleton(width: double.infinity, height: 13),
                Skeleton(width: 80, height: 11),
              ],
            ),
          ),
          Skeleton(width: 50, height: 13),
        ],
      ),
    );
  }

  static Widget _shimmerSummaryRow({bool bold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Skeleton(width: bold ? 60 : 140, height: bold ? 15 : 12),
        Skeleton(width: 50, height: bold ? 15 : 12),
      ],
    );
  }
}

// ── Shimmer section wrapper ───────────────────────────────────────────────────

class _ShimmerSection extends StatelessWidget {
  final Widget child;
  const _ShimmerSection({required this.child});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: BaseSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: BaseSpacing.xs,
        children: [Skeleton(width: 140, height: 15, cornerRadius: 4), child],
      ),
    );
  }
}
