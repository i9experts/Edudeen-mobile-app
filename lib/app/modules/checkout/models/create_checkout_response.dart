import 'package:book_store_app/app/modules/checkout/utils/checkout_fx.dart';
import 'package:book_store_app/app/modules/category/models/product_model.dart';
import 'package:book_store_app/app/modules/checkout/models/checkout_item_model.dart';

class CreateCheckoutResponse {
  final CheckoutSession checkout;
  final List<String> allowedPaymentMethods;
  final CheckoutSummary summary;

  /// Checkout-time upsell computed server-side: stores in this cart the buyer
  /// is NOT subscribed to whose cheapest active plan would have saved them
  /// money on this exact order.
  final List<SubscriptionSavingsHint> subscriptionSavingsHints;

  /// Cash-on-delivery facts for physical carts (null for digital-only).
  final CodInfo? cod;

  /// The body this checkout was created with, kept so the buyer can switch
  /// between home delivery and a pickup point (set by the repository).
  Map<String, dynamic>? request;

  CreateCheckoutResponse({
    this.cod,
    required this.checkout,
    required this.allowedPaymentMethods,
    required this.summary,
    this.subscriptionSavingsHints = const [],
  });

  factory CreateCheckoutResponse.fromJson(Map<String, dynamic> json) {
    return CreateCheckoutResponse(
      cod: json['cod'] is Map ? CodInfo.fromJson(Map<String, dynamic>.from(json['cod'] as Map)) : null,
      checkout: CheckoutSession.fromJson(json['checkout']),
      allowedPaymentMethods:
          List<String>.from(json['allowedPaymentMethods'] ?? []),
      summary: CheckoutSummary.fromJson(json['summary']),
      subscriptionSavingsHints: (json['subscriptionSavingsHints'] as List? ?? [])
          .map((e) => SubscriptionSavingsHint.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

// ── Cash on delivery facts ───────────────────────────────────────────────────

/// `data.cod` of create-checkout. Advisory: the server checks again when the
/// order is placed.
class CodInfo {
  const CodInfo({this.available = true, this.reason, this.otpRequired = false, this.otpPhone, this.advanceAmount, this.advanceCurrency, this.advanceWithinHours = 24, this.feeTotal = 0});

  final bool available;
  final String? reason;

  /// The buyer confirms the delivery phone with a code before placing.
  final bool otpRequired;
  final String? otpPhone;

  /// Part to pay online after placing; null = none.
  final double? advanceAmount;
  final String? advanceCurrency;
  final int advanceWithinHours;
  final double feeTotal;

  factory CodInfo.fromJson(Map<String, dynamic> json) {
    final advance = json['advance'] is Map ? json['advance'] as Map : null;
    return CodInfo(
      available: json['available'] != false,
      reason: json['reason'] as String?,
      otpRequired: json['otpRequired'] == true,
      otpPhone: json['otpPhone'] as String?,
      advanceAmount: (advance?['amount'] as num?)?.toDouble(),
      advanceCurrency: advance?['currency'] as String?,
      advanceWithinHours: (advance?['payWithinHours'] as num?)?.toInt() ?? 24,
      feeTotal: (json['feeTotal'] as num?)?.toDouble() ?? 0,
    );
  }
}

// ── Subscription upsell hint ──────────────────────────────────────────────────

class SubscriptionSavingsHint {
  final String storeId;
  final String storeName;
  final String storeSlug;
  final String planId;
  final String planName;
  final double potentialSavingsUSD;

  SubscriptionSavingsHint({
    required this.storeId,
    required this.storeName,
    required this.storeSlug,
    required this.planId,
    required this.planName,
    required this.potentialSavingsUSD,
  });

  factory SubscriptionSavingsHint.fromJson(Map<String, dynamic> json) {
    return SubscriptionSavingsHint(
      storeId: json['storeId'] as String? ?? '',
      storeName: json['storeName'] as String? ?? 'this store',
      storeSlug: json['storeSlug'] as String? ?? '',
      planId: json['planId'] as String? ?? '',
      planName: json['planName'] as String? ?? '',
      potentialSavingsUSD: (json['potentialSavingsUSD'] ?? 0).toDouble(),
    );
  }
}

// ── Checkout session returned by the API ─────────────────────────────────────

class CheckoutSession {
  final String id;
  final String userId;
  final String? addressId;
  final String? shippingZoneId;
  final String currency;

  /// 'pickup' when the buyer collects the order; null = home delivery.
  final String? deliveryType;

  /// Rates the server froze on this checkout (units per 1 USD).
  final List<FxRate> fxSnapshots;
  final List<ApiCheckoutItem> items;
  final double subtotal;
  final double shippingFee;
  final double taxAmount;
  final double totalAmount;
  final String status;
  final String? expiredAt;

  CheckoutSession({
    required this.id,
    required this.userId,
    this.addressId,
    this.shippingZoneId,
    this.deliveryType,
    required this.currency,
    this.fxSnapshots = const [],
    required this.items,
    required this.subtotal,
    required this.shippingFee,
    required this.taxAmount,
    required this.totalAmount,
    required this.status,
    this.expiredAt,
  });

  factory CheckoutSession.fromJson(Map<String, dynamic> json) {
    return CheckoutSession(
      id: json['_id'] as String,
      userId: json['userId'] as String,
      addressId: json['addressId'] as String?,
      shippingZoneId: json['shippingZoneId'] as String?,
      deliveryType: json['deliveryType'] as String?,
      // Matches the backend's own resolveCheckoutCurrency fallback (PKR,
      // since EduDeen is Pakistan-origin) — should never actually be hit
      // since the backend always sets Checkout.currency, but keeps this
      // consistent rather than silently assuming USD.
      currency: json['currency'] as String? ?? 'PKR',
      fxSnapshots: FxRate.parseList(json['fxSnapshots']),
      items: (json['items'] as List? ?? [])
          .map((e) => ApiCheckoutItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      subtotal: (json['subtotal'] ?? 0).toDouble(),
      shippingFee: (json['shippingFee'] ?? 0).toDouble(),
      taxAmount: (json['taxAmount'] ?? 0).toDouble(),
      totalAmount: (json['totalAmount'] ?? 0).toDouble(),
      status: json['status'] as String? ?? 'pending',
      expiredAt: json['expiredAt'] as String?,
    );
  }
}

// ── Individual item from the API ──────────────────────────────────────────────

class ApiCheckoutItem {
  final String productId;
  final String? variantId;
  final String? sellerId;
  final String? sellerName;
  final bool sellerVerified;
  final String? storeId;
  final String type; // 'physical' | 'digital'
  final String name;
  final String? image;
  final String? sku;
  final List<VariantOption> options;
  final String? licenseType;
  final int quantity;
  final double price;
  final double totalPrice;

  /// Set only when a subscriber discount was applied server-side — `price`/
  /// `totalPrice` already reflect the discounted amount, these exist for
  /// "you saved $X" display.
  final double? originalPrice;
  final double subscriberDiscountUSD;

  /// The line's own (seller) currency that `price` is denominated in. It can
  /// differ from the checkout's currency.
  final String? currency;

  ApiCheckoutItem({
    required this.productId,
    this.variantId,
    this.sellerId,
    this.sellerName,
    this.sellerVerified = false,
    this.storeId,
    required this.type,
    required this.name,
    this.image,
    this.sku,
    this.options = const [],
    this.licenseType,
    required this.quantity,
    required this.price,
    required this.totalPrice,
    this.originalPrice,
    this.subscriberDiscountUSD = 0,
    this.currency,
  });

  factory ApiCheckoutItem.fromJson(Map<String, dynamic> json) {
    return ApiCheckoutItem(
      productId: json['productId'] as String,
      variantId: json['variantId'] as String?,
      sellerId: json['sellerId'] as String?,
      sellerName: json['sellerName'] as String?,
      sellerVerified: json['sellerVerified'] == true,
      storeId: json['storeId'] as String?,
      type: json['type'] as String? ?? 'physical',
      name: json['name'] as String,
      image: json['image'] as String?,
      sku: json['sku'] as String?,
      options: (json['options'] as List? ?? [])
          .map((o) => VariantOption.fromJson(o as Map<String, dynamic>))
          .toList(),
      licenseType: json['licenseType'] as String?,
      quantity: json['quantity'] as int? ?? 1,
      price: (json['price'] ?? 0).toDouble(),
      totalPrice: (json['totalPrice'] ?? 0).toDouble(),
      originalPrice: json['originalPrice'] != null ? (json['originalPrice'] as num).toDouble() : null,
      subscriberDiscountUSD: (json['subscriberDiscountUSD'] ?? 0).toDouble(),
      currency: json['currency'] as String?,
    );
  }

  /// Convert to the display model used by CheckoutController / view.
  CheckoutItem toCheckoutItem() => CheckoutItem(
        id: productId,
        name: name,
        sellerName: sellerName,
        sellerVerified: sellerVerified,
        options: options,
        image: image ?? '',
        price: price,
        quantity: quantity,
        productType: type,
        originalPrice: originalPrice,
        currency: currency,
      );
}

// ── Summary block ─────────────────────────────────────────────────────────────

class CheckoutSummary {
  final double subtotal;
  final double shippingFee;
  final double taxAmount;
  final double totalAmount;

  /// Total member-benefit savings already baked into `subtotal`/`totalAmount`
  /// (line-item discounts). Display-only — never subtract it again.
  final double subscriberSavingsUSD;

  /// Digital/physical split of `subtotal` — used to show "pay this much
  /// online now" vs "this much COD on delivery" for a mixed cart (see
  /// `allowedPaymentMethods` containing `'split'`).
  final double digitalSubtotal;
  final double physicalSubtotal;

  CheckoutSummary({
    required this.subtotal,
    required this.shippingFee,
    required this.taxAmount,
    required this.totalAmount,
    this.subscriberSavingsUSD = 0,
    this.digitalSubtotal = 0,
    this.physicalSubtotal = 0,
  });

  factory CheckoutSummary.fromJson(Map<String, dynamic> json) {
    return CheckoutSummary(
      subtotal: (json['subtotal'] ?? 0).toDouble(),
      shippingFee: (json['shippingFee'] ?? 0).toDouble(),
      taxAmount: (json['taxAmount'] ?? 0).toDouble(),
      totalAmount: (json['totalAmount'] ?? 0).toDouble(),
      subscriberSavingsUSD: (json['subscriberSavingsUSD'] ?? 0).toDouble(),
      digitalSubtotal: (json['digitalSubtotal'] ?? 0).toDouble(),
      physicalSubtotal: (json['physicalSubtotal'] ?? 0).toDouble(),
    );
  }
}
