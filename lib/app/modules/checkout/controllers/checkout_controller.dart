import 'package:book_store_app/app/data/services/currency_controller.dart';
import 'package:book_store_app/app/modules/checkout/utils/checkout_fx.dart';
import 'package:book_store_app/app/modules/checkout/utils/checkout_money.dart';
import 'package:book_store_app/utils/money.dart';
import 'package:book_store_app/app/components/shimmer/trip_shimmer.dart';
import 'package:book_store_app/core/design/luxe_widgets.dart';
import 'package:book_store_app/core/design/luxe_commerce.dart';
import 'package:book_store_app/core/design/luxe_overlays.dart';
import 'package:book_store_app/config/app_config.dart';
import 'package:book_store_app/app/components/custom_bottom_sheet.dart';
import 'package:book_store_app/app/components/custom_text.dart';
import 'package:book_store_app/app/data/repositories/checkout_repository.dart';
import 'package:book_store_app/app/modules/checkout/widgets/pickup_point_widgets.dart';
import 'package:book_store_app/app/data/repositories/pickup_points_repository.dart';
import 'package:book_store_app/app/data/repositories/delivery_offer_repository.dart';
import 'package:book_store_app/app/data/repositories/trust_repository.dart';
import 'package:book_store_app/app/modules/trust/widgets/cod_otp_sheet.dart';
import 'package:book_store_app/app/data/repositories/shipping_repository.dart';
import 'package:book_store_app/app/modules/address/controllers/address_controller.dart';
import 'package:book_store_app/app/modules/checkout/utils/checkout_delivery.dart';
import 'package:book_store_app/app/modules/cart/controllers/cart_controller.dart';
import 'package:book_store_app/app/modules/checkout/models/create_checkout_response.dart';
import 'package:book_store_app/app/modules/checkout/models/shipping_options_model.dart';
import 'package:book_store_app/app/modules/payment/models/payment_success_args.dart';
import 'package:book_store_app/app/network/dio_exception_handler.dart';
import 'package:book_store_app/app/routes/app_pages.dart';
import 'package:book_store_app/utils/app_font_size.dart';
import 'package:book_store_app/utils/toast_util.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../models/checkout_item_model.dart';

class CheckoutController extends GetxController {
  CheckoutController({
    ShippingRepository? shippingRepository,
    CheckoutRepository? checkoutRepository,
    AddressController? addressController,
    CreateCheckoutResponse? initialCheckoutResponse,
    DeliveryOfferRepository? deliveryOfferRepository,
    TrustRepository? trustRepository,
    PickupPointsRepository? pickupRepository,
  }) : // Same for pickup points.
       pickupRepository = pickupRepository ?? (checkoutRepository == null ? PickupPointsRepository() : null),
       // No offer lookup when a test supplies its own checkout repository.
       _offerRepository = deliveryOfferRepository ?? (checkoutRepository == null ? DeliveryOfferRepository() : null),
       _trustRepository = trustRepository ?? TrustRepository(),
       _shippingRepository = shippingRepository ?? ShippingRepository(),
       _checkoutRepository = checkoutRepository ?? CheckoutRepository(),
       _initialCheckoutResponse = initialCheckoutResponse,
       addressController =
           addressController ??
           (Get.isRegistered<AddressController>()
               ? Get.find<AddressController>()
               : Get.put(AddressController()));

  final ShippingRepository _shippingRepository;
  final CheckoutRepository _checkoutRepository;
  final DeliveryOfferRepository? _offerRepository;
  final TrustRepository _trustRepository;

  // ── Pickup points ────────────────────────────────────────────────────────
  final PickupPointsRepository? pickupRepository;

  /// Cities with a pickup point; empty = the choice is not offered.
  final RxList<String> pickupCities = <String>[].obs;

  /// The chosen point; null = home delivery.
  final Rxn<PickupPoint> pickupPoint = Rxn<PickupPoint>();
  final RxBool wantsPickup = false.obs;
  Map<String, dynamic>? _request;

  bool get canOfferPickup => !isAllDigital && _request != null && pickupCities.isNotEmpty;

  Future<void> loadPickupCities() async {
    final repo = pickupRepository;
    if (repo == null || isAllDigital) return;
    pickupCities.assignAll(await repo.fetchCities());
  }

  /// "Home delivery" / "Pickup point". Picking the second only shows the
  /// chooser; the checkout changes once a point is picked.
  Future<void> setWantsPickup(bool value) async {
    wantsPickup.value = value;
    if (!value && pickupPoint.value != null) await _switchDelivery(null);
  }

  Future<void> choosePickupPoint() async {
    final repo = pickupRepository;
    if (repo == null || pickupCities.isEmpty) return;
    final point = await PickupPointPicker.open(
      cities: pickupCities.toList(),
      repository: repo,
      initialCity: pickupPoint.value?.city ?? addressController.defaultAddress.value?.city,
      selectedId: pickupPoint.value?.id,
    );
    if (point != null && point.id != pickupPoint.value?.id) await _switchDelivery(point);
  }

  /// The server prices a pickup order when the checkout is created, so
  /// switching makes a new checkout from the same request.
  Future<void> _switchDelivery(PickupPoint? point) async {
    final request = _request;
    if (request == null) return;
    isLoading.value = true;
    final coupon = appliedCouponCode.value;
    try {
      final result = await _checkoutRepository.recreateCheckout(
        request,
        pickupPointId: point?.id,
        shippingZoneId: point == null ? selectedShipping.value?.id : null,
      );
      final data = result.data;
      if (!result.success || data == null) {
        wantsPickup.value = pickupPoint.value != null;
        ToastUtil.showToast(result.message ?? 'Failed to update shipping', error: true);
        return;
      }
      _apply(data);
      pickupPoint.value = point;
      deliveryOffer.value = null;
      // A coupon belongs to the old checkout; apply it to the new one.
      appliedCouponCode.value = '';
      couponDiscountUSD.value = 0;
      if (coupon.isNotEmpty) {
        final again = await _checkoutRepository.applyCoupon(checkoutId: _checkoutId, code: coupon);
        if (again.success && again.result != null) {
          appliedCouponCode.value = again.result!.couponCode;
          couponDiscountUSD.value = again.result!.couponDiscountUSD;
          shippingCost.value = again.result!.shippingFee;
        }
      }
      await loadDeliveryOffer();
    } finally {
      isLoading.value = false;
    }
  }

  // ── Wallet ───────────────────────────────────────────────────────────────
  /// Listed by the server only when the balance covers the whole total.
  bool get canPayWallet => !canPayFree && _allowedPaymentMethods.contains('wallet');

  Future<void> placeWalletOrder() async {
    if (!validateAddressSelected() || isPlacingOrder.value) return;
    final confirmed = await LuxeDialog.show(
      icon: Icons.account_balance_wallet_outlined,
      title: 'Pay with Wallet',
      content: Text(
        '@amount will be taken from your wallet.'.trParams({'amount': Money.format(total, currency.value)}),
        style: TextStyle(fontSize: 14, height: 1.4, color: Get.theme.colorScheme.onSurfaceVariant),
      ),
      confirmLabel: 'Place Order',
    );
    if (confirmed != true) return;
    isPlacingOrder.value = true;
    try {
      final result = await _checkoutRepository.placeWalletOrder(_checkoutId, currency.value);
      if (result.success) onPaymentSuccess(orderIds: result.orderIds);
    } finally {
      isPlacingOrder.value = false;
    }
  }

  /// Free delivery offer for this checkout (null = none to show).
  final Rxn<DeliveryOffer> deliveryOffer = Rxn<DeliveryOffer>();
  final RxBool isChoosingOffer = false.obs;

  /// Cash-on-delivery facts from create-checkout.
  CodInfo? codInfo;

  Future<void> loadDeliveryOffer() async {
    final repo = _offerRepository;
    if (repo == null || _checkoutId.isEmpty || isAllDigital) return;
    deliveryOffer.value = await repo.view(_checkoutId);
  }

  /// 'advance', 'online' or null (pay delivery as normal). The server
  /// re-prices the checkout; its figures are shown as they come.
  Future<void> chooseDeliveryOffer(String? choice) async {
    final repo = _offerRepository;
    if (repo == null || isChoosingOffer.value) return;
    isChoosingOffer.value = true;
    try {
      final answer = await repo.choose(_checkoutId, choice);
      if (answer.error != null) {
        ToastUtil.showToast(answer.error!, error: true);
        return;
      }
      if (answer.shippingFee != null) shippingCost.value = answer.shippingFee!;
      deliveryOffer.value = answer.offer;
    } finally {
      isChoosingOffer.value = false;
    }
  }
  // Testing seam: `Get.arguments` has no public setter, so a plain unit test
  // can't otherwise populate `_checkoutId`/`orderItems` — every coupon/
  // shipping/COD method early-returns while `_checkoutId` is empty.
  final CreateCheckoutResponse? _initialCheckoutResponse;

  String _checkoutId = '';
  String? _checkoutZoneId;

  /// Order Items (coming from Cart)
  RxList<CheckoutItem> orderItems = <CheckoutItem>[].obs;
  final rewardController = TextEditingController();
  final voucherController = TextEditingController();
  final RxString rewardPointCode = "123".obs;

  /// Address
  RxString address = "".obs;

  /// Reward points — still a local placeholder (not backed by any API yet;
  /// unrelated to the coupon feature below).
  RxBool rewardPointsUsed = false.obs;
  static const double rewardPointDiscount = 0.0; // optional for future

  /// Coupon — validated server-side against the seller's real coupon
  /// records (POST /api/checkout/apply-coupon), scoped to whichever store
  /// in the cart the code belongs to.
  final RxString appliedCouponCode = ''.obs;
  final RxDouble couponDiscountUSD = 0.0.obs;
  final RxBool isApplyingCoupon = false.obs;
  bool get hasCouponApplied => appliedCouponCode.value.isNotEmpty;

  RxDouble shippingCost = 0.0.obs;
  final RxList<ShippingOption> shippingOptions = <ShippingOption>[].obs;
  final Rx<ShippingOption?> selectedShipping = Rx<ShippingOption?>(null);
  final RxBool isLoadingShipping = false.obs;
  final RxBool isLoading = true.obs;
  final AddressController addressController;

  /// The checkout's resolved currency ('PKR'|'USD') — set once from the
  /// create-checkout response.
  final RxString currency = 'PKR'.obs;

  /// The rates the server froze on this checkout (for display conversion of
  /// lines priced in another currency).
  List<FxRate> fx = const [];

  // Allowed payment methods from the create-checkout API response
  final RxList<String> _allowedPaymentMethods = <String>[].obs;

  // Digital/physical split of the subtotal — only meaningful (non-zero) for
  // a mixed cart, where `canSplitPay` is true. Refreshed after coupon
  // apply/remove since coupon discounts are baked into `item.totalPrice`
  // server-side.
  final RxDouble digitalSubtotal = 0.0.obs;
  final RxDouble physicalSubtotal = 0.0.obs;

  // ── Subscriber (membership) benefits — all server-computed ────────────────
  // Total member savings already baked into item prices (display-only).
  final RxDouble subscriberSavings = 0.0.obs;

  // Upsell hints for stores in this cart the buyer isn't subscribed to.
  final RxList<SubscriptionSavingsHint> savingsHints =
      <SubscriptionSavingsHint>[].obs;

  void openStoreFromHint(SubscriptionSavingsHint hint) {
    if (hint.storeSlug.isEmpty) return;
    Get.toNamed(Routes.sellerStorefront, arguments: hint.storeSlug);
  }

  /// Read by [PaymentController] for this checkout's id (e.g. to poll
  /// `/payment/status` for a hosted gateway) — set once `_loadInitialData()`
  /// resolves.
  String get checkoutId => _checkoutId;

  /// True when none of the payment actions can be offered (e.g. a PKR
  /// checkout whose only server method is an online one the app doesn't
  /// support yet) - the view says so.
  bool get noPaymentMethod => !canPayFree && !canPayWallet && !canPayCOD && !canPayManualBankTransfer && onlineMethodCount == 0;

  /// Server total is 0: the only action is "Place free order".
  bool get canPayFree => _allowedPaymentMethods.contains('free');

  /// Cash on Delivery is shown only when the server lists it. An empty list
  /// means "no payment method available" (never "default to COD").
  /// "Free delivery, pay all online" cannot be paid in cash.
  bool get canPayCOD => codAllowed(_allowedPaymentMethods) && deliveryOffer.value?.choice != 'online';

  /// Pure rule (tested): COD needs 'cash_on_delivery' in the list and not a free order.
  static bool codAllowed(List<String> allowed) =>
      !allowed.contains('free') && allowed.contains('cash_on_delivery');

  /// Server method ids of the online (hosted-gateway) methods the app will
  /// support: JazzCash and Faysal Bank. NOT WIRED YET - [onlineMethodCount]
  /// stays 0 so nothing is shown. To enable one later: add its id to
  /// [enabledOnlineMethods] and render its button in the "Online methods" slot
  /// of `_BottomBar` (checkout_view.dart). Stripe ('stripe') and 'split' are
  /// retired: if the server still sends them they are ignored.
  static const List<String> supportedOnlineMethods = ['jazzcash', 'faysal'];

  /// Online methods turned on in this build. Empty until the gateways ship.
  static const List<String> enabledOnlineMethods = <String>[];

  /// Online methods to offer for this checkout: server-allowed AND enabled
  /// here AND not a free order.
  List<String> get availableOnlineMethods => canPayFree
      ? const []
      : enabledOnlineMethods.where(_allowedPaymentMethods.contains).toList();

  int get onlineMethodCount => availableOnlineMethods.length;

  Future<void> placeFreeOrder() async {
    if (!validateAddressSelected() || isPlacingOrder.value) return;
    isPlacingOrder.value = true;
    try {
      final result = await _checkoutRepository.placeFreeOrder(_checkoutId);
      if (result.success) onPaymentSuccess(orderIds: result.orderIds);
    } finally {
      isPlacingOrder.value = false;
    }
  }

  /// How many payment buttons the bottom bar shows (it stacks them from 3).
  int get paymentButtonCount => [canPayFree, canPayWallet, canPayCOD, canPayManualBankTransfer].where((e) => e).length + onlineMethodCount;

  /// The Pakistan "pay into the platform's own bank account, upload proof"
  /// method — not a COD substitute, so it's independent of the COD getter
  /// and only appears when an admin has enabled it platform-wide.
  bool get canPayManualBankTransfer => _allowedPaymentMethods.contains('manual_bank_transfer');

  /// True when every item is digital — drives hiding the address/shipping
  /// sections (backend already excludes shipping for digital-only checkouts).
  bool get isAllDigital =>
      orderItems.isNotEmpty &&
      orderItems.every((item) => item.productType == 'digital');

  @override
  void onInit() {
    super.onInit();
    _loadInitialData();
  }

  void _apply(CreateCheckoutResponse response) {
    _checkoutId = response.checkout.id;
    _checkoutZoneId = response.checkout.shippingZoneId ?? _checkoutZoneId;
    _request = response.request;
    currency.value = response.checkout.currency;
    fx = response.checkout.fxSnapshots;
    orderItems.assignAll(
      response.checkout.items.map((e) => e.toCheckoutItem()).toList(),
    );
    shippingCost.value = response.checkout.shippingFee;
    _allowedPaymentMethods.assignAll(response.allowedPaymentMethods);
    subscriberSavings.value = response.summary.subscriberSavingsUSD;
    digitalSubtotal.value = response.summary.digitalSubtotal;
    physicalSubtotal.value = response.summary.physicalSubtotal;
    savingsHints.assignAll(response.subscriptionSavingsHints);
    codInfo = response.cod;
  }

  Future<void> _loadInitialData() async {
    isLoading.value = true;

    final response =
        _initialCheckoutResponse ?? Get.arguments as CreateCheckoutResponse?;
    if (response != null) {
      _apply(response);
      // Safety net (deep link / stale checkout): never show a payable digital order.
      if (orderItems.any((i) => AppFeatures.blocksPurchase(i.productType))) {
        orderItems.clear();
        isLoading.value = false;
        ToastUtil.showToast(AppFeatures.digitalUnavailableMessage.tr);
        Future.microtask(() => Get.back());
        return;
      }
    }

    // Digital-only carts never ship — skip the zone fetch entirely so
    // `shippingCost` stays at the backend's `0` rather than being
    // auto-overridden by the first available physical shipping option.
    if (!isAllDigital) await fetchShippingZones();
    isLoading.value = false;
    await loadPickupCities();
    await loadDeliveryOffer();
  }

  @override
  Future<void> refresh() async {
    isLoading.value = true;
    if (!isAllDigital) await fetchShippingZones();
    isLoading.value = false;
    await loadDeliveryOffer();
  }

  /// The zone list loaded and is empty (the server then uses each seller's own delivery fee).
  bool get noShippingZones => !isLoadingShipping.value && shippingLoaded && shippingOptions.isEmpty;
  bool shippingLoaded = false;

  Future<void> fetchShippingZones() async {
    try {
      isLoadingShipping.value = true;

      final zones = await _shippingRepository.getShippingZones();

      // Same "active" filter as the server (status != 'inactive').
      final options = CheckoutDelivery.activeZones(zones).map((z) => z.toShippingOption()).toList();

      shippingOptions.assignAll(options);
      shippingLoaded = true;

      // The zone was chosen before the checkout was created (cart). Show it;
      // the fee stays the server's `checkout.shippingFee`, never the zone
      // list price.
      selectedShipping.value = options.firstWhereOrNull((o) => o.id == _checkoutZoneId);
    } on DioException catch (e) {
      DioExceptionHandler.handleDioException(e);
    } catch (e) {
      ToastUtil.showToast('Failed to load shipping options');
    } finally {
      isLoadingShipping.value = false;
    }
  }

  RxBool isPlacingOrder = false.obs;

  /// Physical-goods checkouts need a delivery address before placing an
  /// order — digital-only carts skip the address section entirely.
  bool validateAddressSelected() {
    if (isAllDigital || addressController.defaultAddress.value != null) {
      return true;
    }
    ToastUtil.showToast('Please add a delivery address to continue');
    return false;
  }

  /// Shows a confirmation dialog then calls POST /api/payment/cod-payment.
  /// A risky order first confirms the delivery phone with a code.
  Future<void> placeCodOrder() async {
    if (!validateAddressSelected()) return;

    final advance = codInfo?.advanceAmount;
    final confirmed = await LuxeDialog.show(
      icon: Icons.local_shipping_outlined,
      title: 'Confirm Order',
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Cash on Delivery'.tr, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Text('Your order will be placed immediately on your one tap. The delivery agent will collect payment on arrival.'.tr, style: TextStyle(fontSize: 14, height: 1.4, color: Get.theme.colorScheme.onSurfaceVariant)),
          if (advance != null) ...[
            const SizedBox(height: 10),
            Text(
              'After placing, pay @amount online within @hours hours. The rest is paid in cash.'.trParams({
                'amount': Money.format(advance, codInfo?.advanceCurrency ?? currency.value),
                'hours': '${codInfo?.advanceWithinHours ?? 24}',
              }),
              style: TextStyle(fontSize: 14, height: 1.4, fontWeight: FontWeight.w600, color: Get.theme.colorScheme.onSurface),
            ),
          ],
        ],
      ),
      confirmLabel: 'Place Order',
    );

    if (confirmed != true) return;

    if (codInfo?.otpRequired == true && !await _confirmPhone(codInfo?.otpPhone)) return;
    await _submitCodOrder();
  }

  Future<void> _submitCodOrder({bool afterCode = false}) async {
    isPlacingOrder.value = true;
    var needsCode = false;
    String? phone;
    try {
      final result = await _checkoutRepository.placeCodOrder(_checkoutId);
      if (result.success) onPaymentSuccess(orderIds: result.orderIds);
      needsCode = result.otpRequired;
      phone = result.phoneMasked;
    } finally {
      isPlacingOrder.value = false;
    }
    // The server asked for the code only now (the order changed since checkout).
    if (needsCode && !afterCode && await _confirmPhone(phone)) await _submitCodOrder(afterCode: true);
  }

  Future<bool> _confirmPhone(String? phoneMasked) async {
    final ok = await CodOtpSheet.show(checkoutId: _checkoutId, phoneMasked: phoneMasked, repository: _trustRepository);
    if (ok) codInfo = null; // confirmed for this checkout
    return ok;
  }

  /// Hands off to the full-screen bank-transfer flow (bank details + proof
  /// upload) — unlike COD/split there's a whole form to fill in first, so
  /// this navigates instead of showing an inline confirmation dialog.
  void goToManualBankTransfer() {
    if (!validateAddressSelected()) return;
    Get.toNamed(
      Routes.manualTransferView,
      arguments: {'checkoutId': _checkoutId, 'totalAmountUSD': total},
    );
  }

  /// Shared by every successful checkout (COD, free, online): re-sync the cart from the server
  /// (only the checked-out lines were removed server-side, so unselected
  /// lines must stay) and hand off to the success screen.
  void onPaymentSuccess({List<String> orderIds = const []}) {
    Get.find<CartController>().fetchCart();
    Get.offAllNamed(
      Routes.paymentSuccessView,
      arguments: PaymentSuccessArgs(
        checkoutId: _checkoutId,
        orderIds: orderIds,
        currency: currency.value,
      ),
    );
  }

  /// A zone's price (PKR) in a picker row: as-is for a PKR checkout, otherwise
  /// an "≈" figure in the checkout's currency from the server's display rates
  /// (the exact fee comes back from the server once the zone is chosen).
  String shippingOptionPrice(ShippingOption item) {
    if (currency.value.toUpperCase() == 'PKR') return item.charges;
    final rates = Get.isRegistered<CurrencyController>() ? Get.find<CurrencyController>().rates : <String, double>{};
    final approx = CheckoutFx.approx(item.amount, 'PKR', currency.value, rates);
    return approx == null ? item.charges : '≈ ${Money.format(approx, currency.value)}';
  }

  Future<void> selectShippingOption(ShippingOption option) async {
    // Optimistic update — close sheet and reflect selection immediately
    selectedShipping.value = option;
    // Zone prices are PKR. Show the amount at once only when the checkout is
    // PKR too; otherwise keep the previous figure until the server answers
    // with the fee in the checkout's own currency.
    if (currency.value.toUpperCase() == 'PKR') shippingCost.value = option.amount;
    Get.back();

    if (_checkoutId.isEmpty) return;

    isLoadingShipping.value = true;
    try {
      final result = await _checkoutRepository.addShippingToCheckout(
        checkoutId: _checkoutId,
        shippingZoneId: option.id,
      );
      if (result != null) {
        shippingCost.value = result.shippingFee;
        await loadDeliveryOffer();
      }
    } finally {
      isLoadingShipping.value = false;
    }
  }

  void useRewardPoints(Size size) {
    useCouponBottomSheet(size, rewardController, "Reward Points", true, () {
      applyRewardPoints(size);
    });
  }

  /// Tapping the voucher tile either opens the code-entry sheet (nothing
  /// applied yet) or removes the currently-applied coupon (tap again to undo).
  void useVoucher(Size size) {
    if (hasCouponApplied) {
      removeCouponCode();
      return;
    }
    useCouponBottomSheet(
      size,
      voucherController,
      "Enter Coupon code",
      false,
      applyCouponCode,
    );
  }

  void applyRewardPoints(Size size) {
    if (rewardController.text == rewardPointCode.value) {
      rewardPointsUsed.value = true;
      rewardController.clear();
      Get.back();
    } else {
      rewardPointsUsed.value = false;
      Get.back();
    }
  }

  /// Validates the typed code against the seller's real coupon records.
  /// Keeps the sheet open on failure (backend's message is shown via toast)
  /// so the buyer can correct a typo without reopening it.
  Future<void> applyCouponCode() async {
    final code = voucherController.text.trim();
    if (code.isEmpty || _checkoutId.isEmpty || isApplyingCoupon.value) return;

    isApplyingCoupon.value = true;
    try {
      final response = await _checkoutRepository.applyCoupon(
        checkoutId: _checkoutId,
        code: code,
      );
      if (response.success && response.result != null) {
        appliedCouponCode.value = response.result!.couponCode;
        couponDiscountUSD.value = response.result!.couponDiscountUSD;
        shippingCost.value = response.result!.shippingFee;
        digitalSubtotal.value = response.result!.digitalSubtotal;
        physicalSubtotal.value = response.result!.physicalSubtotal;
        loadDeliveryOffer();
        voucherController.clear();
        Get.back();
        ToastUtil.showToast('Coupon "${response.result!.couponCode}" applied');
      } else {
        ToastUtil.showToast(response.message ?? 'Invalid coupon code');
      }
    } finally {
      isApplyingCoupon.value = false;
    }
  }

  Future<void> removeCouponCode() async {
    if (_checkoutId.isEmpty || isApplyingCoupon.value) return;
    isApplyingCoupon.value = true;
    try {
      final result = await _checkoutRepository.removeCoupon(_checkoutId);
      if (result != null) {
        appliedCouponCode.value = '';
        couponDiscountUSD.value = 0.0;
        shippingCost.value = result.shippingFee;
        digitalSubtotal.value = result.digitalSubtotal;
        physicalSubtotal.value = result.physicalSubtotal;
        await loadDeliveryOffer();
      }
    } finally {
      isApplyingCoupon.value = false;
    }
  }

  void shippingOptionsBottomSheet(Size size) {
    Get.bottomSheet(
      CustomBottomSheet(
        height: size.height / 2.5,
        title: "Shipping Options",
        widget: Padding(
          padding: const EdgeInsets.only(top: 10.0),
          // ✅ Single top-level Obx wraps everything — rebuilds when
          //    shippingOptions or isLoadingShipping changes
          child: Obx(() {
            if (isLoadingShipping.value) {
              return TripShimmer(itemCount: 3); // ✅ return added
            }

            if (shippingOptions.isEmpty) {
              return const Center(
                child: CustomText(
                  text: "No shipping options available",
                  fontSize: AppFontSize.small,
                ),
              );
            }

            return Column(
              spacing: 15,
              children: List.generate(shippingOptions.length, (i) {
                final item = shippingOptions[i];
                final isSelected = selectedShipping.value?.type == item.type;

                return LuxeOptionCard(
                  selected: isSelected,
                  onTap: () => selectShippingOption(item),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item.type.tr, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
                            if (item.time.isNotEmpty) Text(item.time, style: TextStyle(fontSize: 12, color: Get.theme.colorScheme.onSurfaceVariant)),
                          ],
                        ),
                      ),
                      Text(shippingOptionPrice(item), style: const TextStyle(fontWeight: FontWeight.w600)),
                    ],
                  ),
                );
              }),
            );
          }),
        ),
      ),
    );
  }

  void useCouponBottomSheet(
    Size size,
    TextEditingController? controller,
    String title,
    bool isRewardPoint,
    Function() onPressed,
  ) {
    Get.bottomSheet(
      CustomBottomSheet(
        height: size.height / 3.1,
        title: title,
        widget: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              LuxeField(
                label: (isRewardPoint ? 'Enter your reward code' : 'Enter your coupon code').tr,
                controller: controller,
                textInputAction: TextInputAction.done,
              ),
              const SizedBox(height: 16),
              Obx(
                () => LuxeButton(
                  label: (isApplyingCoupon.value ? 'Applying...' : 'Apply').tr,
                  onPressed: isApplyingCoupon.value ? null : onPressed,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  double get discount {
    double totalDiscount = couponDiscountUSD.value;

    // Future extension
    if (rewardPointsUsed.value) {
      totalDiscount += rewardPointDiscount;
    }

    return totalDiscount;
  }

  /// Sum of the lines in the checkout's currency (a line priced in another
  /// currency is expressed with the server's frozen rates).
  double get subtotal => orderItems.fold(0, (sum, e) => sum + CheckoutFx.convert(e.price * e.quantity, e.currency, currency.value, fx));

  /// Split-payment amounts arrive in the lines' own currency; shown in the
  /// checkout's currency like everything else on the screen.
  double inCheckoutCurrency(double amount) => CheckoutFx.convert(amount, CheckoutMoney.sharedLineCurrency(orderItems), currency.value, fx);

  double get total {
    final calculatedTotal = subtotal + shippingCost.value - discount;

    return calculatedTotal < 0 ? 0 : calculatedTotal;
  }

  int get totalItems => orderItems.fold(0, (sum, e) => sum + e.quantity);

  void addAddress(String value) {
    address.value = value;
  }
}
