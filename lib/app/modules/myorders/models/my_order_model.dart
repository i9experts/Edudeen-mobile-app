import 'package:book_store_app/app/data/repositories/pickup_points_repository.dart';
import 'package:book_store_app/utils/app_format.dart';
import 'package:get/get.dart';
import 'package:book_store_app/app/modules/myorders/models/order_item_model.dart';
import 'package:book_store_app/app/modules/myorders/models/shipping_address_model.dart';
import 'package:book_store_app/utils/money.dart';
import 'package:flutter/material.dart';

class OrderModel {
  final String orderId;
  final String orderNumber;
  final String orderStatus;
  final String paymentType;
  final String paymentStatus;
  final bool isPaid;
  final double subtotal;
  final double shippingFee;
  final double taxAmount;
  final double totalAmount;
  final String currency;
  final ShippingAddress shippingAddress;
  final List<OrderStore> stores;
  final DateTime createdAt;
  final DateTime? paidAt;

  /// Set when the buyer collects the order instead of home delivery.
  final PickupPoint? pickupPoint;

  const OrderModel({
    required this.orderId,
    required this.orderNumber,
    required this.orderStatus,
    required this.paymentType,
    required this.paymentStatus,
    required this.isPaid,
    required this.subtotal,
    required this.shippingFee,
    required this.taxAmount,
    required this.totalAmount,
    required this.currency,
    required this.shippingAddress,
    required this.stores,
    required this.createdAt,
    this.paidAt,
    this.pickupPoint,
  });

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    try {
      return OrderModel(
        orderId: json['orderId'] as String? ?? '',
        orderNumber: json['orderNumber'] as String? ?? '',
        orderStatus: json['orderStatus'] as String? ?? 'pending',
        paymentType: json['paymentType'] as String? ?? '',
        paymentStatus: json['paymentStatus'] as String? ?? 'unpaid',
        isPaid: json['isPaid'] as bool? ?? false,
        subtotal: (json['subtotal'] as num?)?.toDouble() ?? 0.0,
        shippingFee: (json['shippingFee'] as num?)?.toDouble() ?? 0.0,
        taxAmount: (json['taxAmount'] as num?)?.toDouble() ?? 0.0,
        totalAmount: (json['totalAmount'] as num?)?.toDouble() ?? 0.0,
        currency: json['currency'] as String? ?? 'USD',
        shippingAddress: ShippingAddress.fromJson(
          json['shippingAddress'] as Map<String, dynamic>? ?? {},
        ),
        stores: (json['stores'] as List? ?? [])
            .map((e) => OrderStore.fromJson(e as Map<String, dynamic>))
            .toList(),
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
            DateTime.now(),
        paidAt: json['paidAt'] != null
            ? DateTime.tryParse(json['paidAt'] as String)
            : null,
        pickupPoint: json['deliveryType'] == 'pickup' ? PickupPoint.fromJson(json['pickupPoint']) : null,
      );
    } catch (e) {
      debugPrint('❌ OrderModel.fromJson error: $e');
      debugPrint('JSON: $json');
      rethrow;
    }
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  /// Flat list of all items across all stores
  List<OrderItem> get allItems =>
      stores.expand((s) => s.items).toList();

  /// Items the buyer can review from this order. `canReview` is decided by
  /// the server (same verified-purchase rule `add-review` enforces) and is
  /// scoped to this order, so reviewing one of these must send this orderId.
  /// A rating can only be given once per product, so reviewed items are out.
  List<OrderItem> get unreviewedItems =>
      allItems.where((i) => !i.isReviewed && i.canReview).toList();

  bool get canReview => unreviewedItems.isNotEmpty;

  /// First item's image, used as the order thumbnail
  String? get thumbnailImage {
    for (final store in stores) {
      for (final item in store.items) {
        if (item.image != null && item.image!.isNotEmpty) return item.image;
      }
    }
    return null;
  }

  int get totalItemCount => stores.fold(0, (s, store) => s + store.itemCount);

  // The amount actually charged, in the currency it was actually charged in
  // — historical orders are never re-converted to today's display currency
  // (see CurrencyController), only correctly *labeled* with their own.
  String get formattedTotal => Money.format(totalAmount, currency);

  /// "25 Nov 2026" in the app language (bidi-safe in Urdu).
  String get formattedDate => AppFormat.date('d MMM y', createdAt);

  String get statusDisplay {
    switch (orderStatus) {
      case 'pending':           return 'Pending';
      case 'processing':        return 'Processing';
      case 'shipped':           return 'Shipped';
      case 'partially_shipped': return 'Part. Shipped';
      case 'delivered':         return 'Delivered';
      case 'completed':         return 'Completed';
      case 'cancelled':         return 'Cancelled';
      default:                  return orderStatus;
    }
  }

  Color get statusColor {
    switch (orderStatus) {
      case 'delivered':
      case 'completed':         return const Color(0xFF22C55E);
      case 'shipped':
      case 'partially_shipped': return const Color(0xFF3B82F6);
      case 'processing':        return const Color(0xFFF59E0B);
      case 'cancelled':         return const Color(0xFFEF4444);
      default:                  return const Color(0xFF6B7280);
    }
  }

  bool get isCompleted => orderStatus == 'completed';
  bool get isCancelled => orderStatus == 'cancelled';
  bool get canCancel => orderStatus == 'pending';

  /// True for a Pakistan manual-bank-transfer order awaiting an admin to
  /// review the buyer's uploaded proof — see the `manual_transfer` module.
  bool get isPendingVerification => paymentStatus == 'pending_verification';

  String get paymentStatusDisplay {
    switch (paymentStatus) {
      case 'pending_verification': return 'Verifying Payment';
      case 'paid':                 return 'Paid';
      // Multi-seller COD: some packages confirmed paid (docs Part B 2.3).
      case 'partially_paid':       return 'Partly paid'.tr;
      case 'failed':                return 'Payment Failed';
      case 'refunded':              return 'Refunded';
      case 'unpaid':
      default:                      return 'Unpaid';
    }
  }

  Color get paymentStatusColor {
    switch (paymentStatus) {
      case 'pending_verification': return const Color(0xFFF59E0B);
      case 'paid':                 return const Color(0xFF22C55E);
      case 'partially_paid':       return const Color(0xFF3B82F6);
      case 'failed':                return const Color(0xFFEF4444);
      case 'refunded':              return const Color(0xFF6B7280);
      case 'unpaid':
      default:                      return const Color(0xFFDE8147);
    }
  }

  /// Mirrors `orders.service.ts#returnRequest`'s eligibility rules (one delivered, physical,
  /// not-already-requested line) or a paid digital line, which the refund-request API accepts
  /// without a delivery step (a digital package stays 'pending').
  bool get canRequestReturn =>
      hasRefundableDigital ||
      stores.any(
        (s) =>
            (s.status == 'delivered' || s.status == 'completed') &&
            s.items.any((i) => i.type == 'physical' && i.returnStatus == 'none'),
      );

  bool isRefundableDigital(OrderItem i) =>
      isPaid && i.type == 'digital' && i.totalPrice > 0 && i.returnStatus == 'none' && i.status != 'refunded' && i.status != 'cancelled';

  bool get hasRefundableDigital => allItems.any(isRefundableDigital);

  /// Order-number or any line-item name match, for the Orders search box.
  bool matchesQuery(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    if (orderNumber.toLowerCase().contains(q)) return true;
    return allItems.any((i) => i.name.toLowerCase().contains(q));
  }
}
