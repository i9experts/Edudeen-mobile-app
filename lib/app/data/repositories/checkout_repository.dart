import 'package:book_store_app/app/modules/checkout/models/create_checkout_response.dart';
import 'package:book_store_app/app/network/api_error.dart';
import 'package:book_store_app/app/network/api_constaints.dart';
import 'package:book_store_app/app/network/base_client.dart';
import 'package:book_store_app/app/network/dio_exception_handler.dart';
import 'package:book_store_app/utils/toast_util.dart';
import 'package:dio/dio.dart';

class CheckoutRepository {
  CheckoutRepository({BaseClient? client}) : _client = client ?? BaseClient();
  final BaseClient _client;

  /// POST /api/checkout/create-checkout
  /// The server reads the cart from the auth token. [items] narrows the
  /// checkout to specific cart lines (`{productId, variantId}` pairs) —
  /// without it the backend checks out the ENTIRE cart, ignoring the
  /// selection checkboxes in the cart UI.
  ///
  /// Physical items (backend 5adba44): [addressId] is the chosen address
  /// (else the server uses the default, and rejects only when the buyer has
  /// none: [addressRequired]); [shippingZoneId] is required once any active
  /// zone exists ("Choose a delivery option for your address").
  Future<({bool success, CreateCheckoutResponse? data, bool addressRequired, String? message})> createCheckout({
    List<Map<String, String>>? items,
    String? attributedBannerId,
    String? attributedStoreBannerId,
    String? currencyPreference,
    String? addressId,
    String? shippingZoneId,
    Map<String, Object>? buyNow,
  }) => _create({
        if (items != null && items.isNotEmpty) 'items': items,
        if (attributedBannerId != null) 'attributedBannerId': attributedBannerId,
        if (attributedStoreBannerId != null) 'attributedStoreBannerId': attributedStoreBannerId,
        if (currencyPreference != null) 'currencyPreference': currencyPreference,
        if (addressId != null) 'addressId': addressId,
        if (shippingZoneId != null) 'shippingZoneId': shippingZoneId,
        // Buy Now (B8): one product-page line; the cart is not touched.
        if (buyNow != null) 'buyNow': buyNow,
      });

  /// A new checkout for the same lines with another way of receiving them:
  /// [pickupPointId] collects from a point (the server ignores the zone then);
  /// without it the order goes home using [shippingZoneId].
  Future<({bool success, CreateCheckoutResponse? data, bool addressRequired, String? message})> recreateCheckout(
    Map<String, dynamic> request, {
    String? pickupPointId,
    String? shippingZoneId,
  }) => _create({
        // The previous choice must not leak into the new checkout.
        ...{...request}..remove('pickupPointId'),
        if (pickupPointId != null) 'pickupPointId': pickupPointId,
        if (shippingZoneId != null) 'shippingZoneId': shippingZoneId,
      });

  Future<({bool success, CreateCheckoutResponse? data, bool addressRequired, String? message})> _create(Map<String, dynamic> body) async {
    try {
      final response = await _client.post(ApiConstants.createCheckout, data: body, requiresAuth: true);

      if (response.data['success'] == true) {
        return (
          success: true,
          data: CreateCheckoutResponse.fromJson(response.data['data'] as Map<String, dynamic>)..request = body,
          addressRequired: false,
          message: null,
        );
      }

      final message = ApiError.msg(response.data['message']);
      return (success: false, data: null, addressRequired: _isAddressRequiredMessage(message), message: message ?? 'Failed to create checkout');
    } on DioException catch (e) {
      final data = e.response?.data;
      final message = data is Map ? ApiError.msg(data['message']) : null;
      return (success: false, data: null, addressRequired: _isAddressRequiredMessage(message), message: message ?? 'Failed to create checkout');
    } catch (e) {
      return (success: false, data: null, addressRequired: false, message: 'Failed to create checkout');
    }
  }

  bool _isAddressRequiredMessage(String? message) =>
      message?.toLowerCase().contains('default address') ?? false;

  /// POST /api/checkout/addShippingInCheckout
  /// Called whenever the user selects a shipping zone on the checkout screen.
  Future<AddShippingResult?> addShippingToCheckout({
    required String checkoutId,
    required String shippingZoneId,
  }) async {
    try {
      final response = await _client.post(
        ApiConstants.addShippingInCheckout,
        data: {
          'checkoutId': checkoutId,
          'shippingZoneId': shippingZoneId,
        },
        requiresAuth: true,
      );

      if (response.data['success'] == true) {
        return AddShippingResult.fromJson(
          response.data['data'] as Map<String, dynamic>,
        );
      }

      ToastUtil.showToast(
        ApiError.msg(response.data['message']) ?? 'Failed to update shipping',
      );
      return null;
    } on DioException catch (e) {
      DioExceptionHandler.handleDioException(e);
      return null;
    } catch (e) {
      ToastUtil.showToast('Failed to update shipping');
      return null;
    }
  }

  /// POST /api/checkout/apply-coupon
  /// Validates a seller coupon against this checkout and, if valid,
  /// discounts only the items belonging to that coupon's store. [message]
  /// carries the backend's validation error (e.g. "invalid code", "minimum
  /// order not met") so the caller can show it directly.
  Future<({bool success, CouponApplyResult? result, String? message})> applyCoupon({
    required String checkoutId,
    required String code,
  }) async {
    try {
      final response = await _client.post(
        ApiConstants.applyCoupon,
        data: {'checkoutId': checkoutId, 'code': code},
        requiresAuth: true,
      );

      if (response.data['success'] == true) {
        return (
          success: true,
          result: CouponApplyResult.fromJson(response.data['data'] as Map<String, dynamic>),
          message: null,
        );
      }
      return (success: false, result: null, message: ApiError.msg(response.data['message']));
    } on DioException catch (e) {
      final data = e.response?.data;
      final message = data is Map ? ApiError.msg(data['message']) : null;
      return (success: false, result: null, message: message ?? 'Failed to apply coupon');
    } catch (e) {
      return (success: false, result: null, message: 'Failed to apply coupon');
    }
  }

  /// DELETE /api/checkout/remove-coupon/:checkoutId
  Future<AddShippingResult?> removeCoupon(String checkoutId) async {
    try {
      final response = await _client.delete(
        ApiConstants.removeCoupon(checkoutId),
        requiresAuth: true,
      );

      if (response.data['success'] == true) {
        return AddShippingResult.fromJson(response.data['data'] as Map<String, dynamic>);
      }
      ToastUtil.showToast(ApiError.msg(response.data['message']) ?? 'Failed to remove coupon');
      return null;
    } on DioException catch (e) {
      DioExceptionHandler.handleDioException(e);
      return null;
    } catch (e) {
      ToastUtil.showToast('Failed to remove coupon');
      return null;
    }
  }

  /// POST /api/payment/cod-payment
  /// Places a Cash on Delivery order for physical products. [orderIds] lets
  /// the success screen deep-link into the order(s) just created — a
  /// multi-seller checkout produces one order per store.
  /// [otpRequired]: the server wants the delivery phone confirmed first
  /// (409 COD_OTP_REQUIRED); no toast, the caller shows the code sheet.
  Future<({bool success, List<String> orderIds, bool otpRequired, String? phoneMasked})> placeCodOrder(String checkoutId) async {
    try {
      final response = await _client.post(
        ApiConstants.codPayment,
        data: {'checkoutId': checkoutId},
        requiresAuth: true,
        headers: {'Idempotency-Key': 'cod:$checkoutId'},
      );

      if (response.data['success'] == true) {
        return (success: true, orderIds: _extractOrderIds(response.data['data']), otpRequired: false, phoneMasked: null);
      }

      ToastUtil.showToast(
        ApiError.msg(response.data['message']) ?? 'Failed to place order',
      );
      return (success: false, orderIds: <String>[], otpRequired: false, phoneMasked: null);
    } on DioException catch (e) {
      if (ApiError.codeFromDio(e) == 'COD_OTP_REQUIRED') {
        final data = e.response?.data;
        return (success: false, orderIds: <String>[], otpRequired: true, phoneMasked: data is Map ? data['phoneMasked'] as String? : null);
      }
      DioExceptionHandler.handleDioException(e);
      return (success: false, orderIds: <String>[], otpRequired: false, phoneMasked: null);
    } catch (e) {
      ToastUtil.showToast('Failed to place order');
      return (success: false, orderIds: <String>[], otpRequired: false, phoneMasked: null);
    }
  }

  /// POST /api/payment/wallet - pays the whole order from wallet credit; only
  /// when the server offers 'wallet'. The balance is re-checked there.
  Future<({bool success, List<String> orderIds})> placeWalletOrder(String checkoutId, String currency) async {
    try {
      final response = await _client.post(
        ApiConstants.walletPayment,
        data: {'checkoutId': checkoutId, 'currency': currency},
        requiresAuth: true,
        headers: {'Idempotency-Key': 'wallet:$checkoutId'},
      );
      if (response.data['success'] == true) {
        return (success: true, orderIds: _extractOrderIds(response.data['data']));
      }
      ToastUtil.showToast(ApiError.msg(response.data['message']) ?? 'Failed to place order');
      return (success: false, orderIds: <String>[]);
    } on DioException catch (e) {
      DioExceptionHandler.handleDioException(e);
      return (success: false, orderIds: <String>[]);
    } catch (e) {
      ToastUtil.showToast('Failed to place order');
      return (success: false, orderIds: <String>[]);
    }
  }

  /// POST /api/payment/free-checkout - only when the server offers 'free'
  /// (its total is 0); the server re-checks that.
  Future<({bool success, List<String> orderIds})> placeFreeOrder(String checkoutId) async {
    try {
      final response = await _client.post(
        ApiConstants.freeCheckout,
        data: {'checkoutId': checkoutId},
        requiresAuth: true,
        headers: {'Idempotency-Key': 'free:$checkoutId'},
      );
      if (response.data['success'] == true) {
        return (success: true, orderIds: _extractOrderIds(response.data['data']));
      }
      ToastUtil.showToast(ApiError.msg(response.data['message']) ?? 'Failed to place order');
      return (success: false, orderIds: <String>[]);
    } on DioException catch (e) {
      DioExceptionHandler.handleDioException(e);
      return (success: false, orderIds: <String>[]);
    } catch (_) {
      ToastUtil.showToast('Failed to place order');
      return (success: false, orderIds: <String>[]);
    }
  }

  List<String> _extractOrderIds(dynamic data) {
    final orders = data is Map ? data['orders'] as List? : null;
    if (orders == null) return [];
    return orders
        .map((o) => (o as Map)['orderId']?.toString())
        .whereType<String>()
        .toList();
  }

  /// GET /api/payment/status — polled after a hosted gateway sends the buyer
  /// back, since the gateway's callback timing can't be relied on from a
  /// mobile client. Returns 'pending' on any error so the caller can just
  /// keep polling rather than treat a transient network hiccup as failure.
  Future<PaymentStatusResult> getPaymentStatus(String checkoutId) async {
    try {
      final response = await _client.get(
        ApiConstants.paymentStatus,
        queryParameters: {'checkoutId': checkoutId},
        requiresAuth: true,
      );

      if (response.data['success'] == true) {
        final data = response.data['data'] as Map<String, dynamic>;
        return PaymentStatusResult(
          status: data['status'] as String? ?? 'pending',
          orderIds: _extractOrderIds(data),
        );
      }
      return const PaymentStatusResult(status: 'pending');
    } catch (e) {
      return const PaymentStatusResult(status: 'pending');
    }
  }
}

// ── Response models ────────────────────────────────────────────────────────────

class AddShippingResult {
  final double shippingFee;
  final double subtotal;
  final double totalAmount;
  final double digitalSubtotal;
  final double physicalSubtotal;

  AddShippingResult({
    required this.shippingFee,
    required this.subtotal,
    required this.totalAmount,
    this.digitalSubtotal = 0,
    this.physicalSubtotal = 0,
  });

  factory AddShippingResult.fromJson(Map<String, dynamic> json) {
    return AddShippingResult(
      shippingFee: (json['shippingFee'] ?? 0).toDouble(),
      subtotal: (json['subtotal'] ?? 0).toDouble(),
      totalAmount: (json['totalAmount'] ?? 0).toDouble(),
      digitalSubtotal: (json['digitalSubtotal'] ?? 0).toDouble(),
      physicalSubtotal: (json['physicalSubtotal'] ?? 0).toDouble(),
    );
  }
}

class CouponApplyResult {
  final String couponCode;
  final double couponDiscountUSD;
  final double subtotal;
  final double shippingFee;
  final double totalAmount;
  final double digitalSubtotal;
  final double physicalSubtotal;

  CouponApplyResult({
    required this.couponCode,
    required this.couponDiscountUSD,
    required this.subtotal,
    required this.shippingFee,
    required this.totalAmount,
    this.digitalSubtotal = 0,
    this.physicalSubtotal = 0,
  });

  factory CouponApplyResult.fromJson(Map<String, dynamic> json) {
    return CouponApplyResult(
      couponCode: json['couponCode'] as String? ?? '',
      couponDiscountUSD: (json['couponDiscountUSD'] ?? 0).toDouble(),
      subtotal: (json['subtotal'] ?? 0).toDouble(),
      shippingFee: (json['shippingFee'] ?? 0).toDouble(),
      totalAmount: (json['totalAmount'] ?? 0).toDouble(),
      digitalSubtotal: (json['digitalSubtotal'] ?? 0).toDouble(),
      physicalSubtotal: (json['physicalSubtotal'] ?? 0).toDouble(),
    );
  }
}

/// 'pending' | 'completed' | 'failed'
class PaymentStatusResult {
  final String status;
  final List<String> orderIds;

  const PaymentStatusResult({required this.status, this.orderIds = const []});

  bool get isCompleted => status == 'completed';
  bool get isFailed => status == 'failed';
}
