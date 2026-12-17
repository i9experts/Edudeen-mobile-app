class OrderItem {
  final String itemId;
  final String productId;
  final String name;
  final String? image;
  final String? sku;
  final String type;
  final int quantity;
  final double price;
  final double totalPrice;
  final String status;
  final String returnStatus;
  final String? returnRejectReason;
  final bool isReviewed;

  /// Server-decided and order-scoped: would a review sent with THIS order's
  /// id be accepted (verified purchase)? Absent only on very old responses.
  final bool canReview;

  // Denormalized from the parent OrderStore at parse time (see
  // OrderStore.fromJson) — the backend attaches seller info per-store, not
  // per-item, but flat item listings (e.g. OrderItems widget) need it too.
  final String? sellerName;
  final bool sellerVerified;

  /// The store this line belongs to (set from the parent OrderStore).
  final String storeId;

  /// The parcel the buyer sent back for an approved return, and whether the
  /// seller already confirmed it (then it can no longer be changed).
  final ReturnShipment? returnShipment;
  final bool returnConfirmed;

  const OrderItem({
    required this.itemId,
    required this.productId,
    required this.name,
    this.image,
    this.sku,
    required this.type,
    required this.quantity,
    required this.price,
    required this.totalPrice,
    required this.status,
    this.returnStatus = 'none',
    this.returnRejectReason,
    this.isReviewed = false,
    this.canReview = false,
    this.sellerName,
    this.sellerVerified = false,
    this.storeId = '',
    this.returnShipment,
    this.returnConfirmed = false,
  });

  /// An approved return of a physical item the buyer can still add tracking to.
  bool get canAddReturnTracking => returnStatus == 'approved' && type != 'digital' && !returnConfirmed;

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    return OrderItem(
      itemId: json['itemId'] as String? ?? '',
      productId: json['productId'] as String? ?? '',
      name: json['name'] as String? ?? '',
      image: json['image'] as String?,
      sku: json['sku'] as String?,
      type: json['type'] as String? ?? 'physical',
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      totalPrice: (json['totalPrice'] as num?)?.toDouble() ?? 0.0,
      status: json['status'] as String? ?? 'pending',
      returnStatus: json['returnStatus'] as String? ?? 'none',
      returnRejectReason: json['returnRejectReason'] as String?,
      isReviewed: json['isReviewed'] as bool? ?? false,
      canReview: json['canReview'] as bool? ?? false,
      returnShipment: ReturnShipment.fromJson(json['returnShipment']),
      returnConfirmed: json['returnFollowUp'] != null,
    );
  }

  OrderItem withSeller({String? sellerName, bool sellerVerified = false, String? storeId}) =>
      OrderItem(
        itemId: itemId,
        productId: productId,
        name: name,
        image: image,
        sku: sku,
        type: type,
        quantity: quantity,
        price: price,
        totalPrice: totalPrice,
        status: status,
        returnStatus: returnStatus,
        returnRejectReason: returnRejectReason,
        isReviewed: isReviewed,
        canReview: canReview,
        sellerName: sellerName,
        sellerVerified: sellerVerified,
        storeId: storeId ?? this.storeId,
        returnShipment: returnShipment,
        returnConfirmed: returnConfirmed,
      );
}

/// Carrier + tracking number of the parcel a buyer sent back.
class ReturnShipment {
  const ReturnShipment({required this.carrier, required this.trackingNumber, this.note});
  final String carrier;
  final String trackingNumber;
  final String? note;

  static ReturnShipment? fromJson(dynamic raw) {
    if (raw is! Map || '${raw['trackingNumber'] ?? ''}'.isEmpty) return null;
    return ReturnShipment(carrier: '${raw['carrier'] ?? ''}', trackingNumber: '${raw['trackingNumber']}', note: raw['note']?.toString());
  }
}

/// Pickup-point handover of one package, as the buyer sees it. [code] is only
/// present while the parcel is waiting at the point.
class PickupHandover {
  const PickupHandover({required this.state, this.readyAt, this.deadlineAt, this.collectedAt, this.code});

  /// none | ready | collected | expired | returned
  final String state;
  final DateTime? readyAt;
  final DateTime? deadlineAt;
  final DateTime? collectedAt;
  final String? code;

  static PickupHandover? fromJson(dynamic raw) {
    if (raw is! Map) return null;
    DateTime? d(String k) => DateTime.tryParse('${raw[k] ?? ''}');
    return PickupHandover(state: '${raw['state'] ?? 'none'}', readyAt: d('readyAt'), deadlineAt: d('deadlineAt'), collectedAt: d('collectedAt'), code: raw['code']?.toString());
  }
}

class OrderTracking {
  final String carrier;
  final String trackingNumber;
  final String? trackingUrl;

  const OrderTracking({
    required this.carrier,
    required this.trackingNumber,
    this.trackingUrl,
  });

  factory OrderTracking.fromJson(Map<String, dynamic> json) {
    return OrderTracking(
      carrier: json['carrier'] as String? ?? '',
      trackingNumber: json['trackingNumber'] as String? ?? '',
      trackingUrl: json['trackingUrl'] as String?,
    );
  }
}

class DeliveryIssue {
  const DeliveryIssue({required this.kind, this.reason, this.rescheduledFor, this.at});

  /// failed_attempt | rescheduled | returned_to_sender
  final String kind;
  final String? reason;
  final DateTime? rescheduledFor;
  final DateTime? at;

  factory DeliveryIssue.fromJson(Map raw) => DeliveryIssue(
        kind: '${raw['kind'] ?? ''}',
        reason: raw['reason']?.toString(),
        rescheduledFor: DateTime.tryParse('${raw['rescheduledFor'] ?? ''}'),
        at: DateTime.tryParse('${raw['at'] ?? ''}'),
      );
}

class OrderStore {
  final String storeId;
  // The SellerOrder subdocument's own _id — distinct from storeId (the
  // Store document's _id) — required by the refund-request API, which
  // scopes each request to exactly one sellerOrder.
  final String sellerOrderId;
  final String? sellerName;
  final bool sellerVerified;
  final String fulfillmentType;

  /// Who ships this sub-order: 'seller' or 'platform' (Edudeen). Defaults to
  /// 'seller' like the API does for older orders.
  final String fulfillmentMode;

  /// This store's own shipping line, in the order's currency (0 when digital).
  final double shippingFee;
  final String status;
  final double subtotal;
  final int itemCount;
  final List<OrderItem> items;
  final OrderTracking? tracking;
  final DateTime? shippedAt;
  final DateTime? deliveredAt;
  final DateTime? cancelledAt;

  /// Failed attempts, reschedules and returns reported by the courier/seller.
  final List<DeliveryIssue> deliveryIssues;

  /// "I received it" / "Not received" (the server decides when each applies).
  final bool canConfirmReceived;
  final bool canReportNotReceived;
  final bool notReceivedOpen;
  final DateTime? buyerConfirmedAt;

  /// When a delivered, paid package completes by itself (null = never).
  final DateTime? autoCompleteAt;
  final PickupHandover? pickup;

  const OrderStore({
    required this.storeId,
    required this.sellerOrderId,
    this.sellerName,
    this.sellerVerified = false,
    required this.fulfillmentType,
    this.fulfillmentMode = 'seller',
    this.shippingFee = 0,
    required this.status,
    required this.subtotal,
    required this.itemCount,
    required this.items,
    this.tracking,
    this.shippedAt,
    this.deliveredAt,
    this.cancelledAt,
    this.deliveryIssues = const [],
    this.canConfirmReceived = false,
    this.canReportNotReceived = false,
    this.notReceivedOpen = false,
    this.buyerConfirmedAt,
    this.autoCompleteAt,
    this.pickup,
    this.rawTrackingEvents = const [],
  });

  /// `stores[].trackingEvents` as sent (shape read in OrderStatusHistory).
  final List<dynamic> rawTrackingEvents;

  factory OrderStore.fromJson(Map<String, dynamic> json) {
    final sellerName = json['sellerName'] as String?;
    final sellerVerified = json['sellerVerified'] == true;
    return OrderStore(
      storeId: json['storeId'] as String? ?? '',
      sellerOrderId: json['sellerOrderId'] as String? ?? '',
      sellerName: sellerName,
      sellerVerified: sellerVerified,
      fulfillmentType: json['fulfillmentType'] as String? ?? 'physical',
      fulfillmentMode: json['fulfillmentMode'] as String? ?? 'seller',
      shippingFee: (json['shippingFee'] as num?)?.toDouble() ?? 0.0,
      status: json['status'] as String? ?? 'pending',
      subtotal: (json['subtotal'] as num?)?.toDouble() ?? 0.0,
      itemCount: (json['itemCount'] as num?)?.toInt() ?? 0,
      items: (json['items'] as List? ?? [])
          .map((e) => OrderItem.fromJson(e as Map<String, dynamic>)
              .withSeller(sellerName: sellerName, sellerVerified: sellerVerified, storeId: json['storeId'] as String? ?? ''))
          .toList(),
      tracking: json['tracking'] != null
          ? OrderTracking.fromJson(json['tracking'] as Map<String, dynamic>)
          : null,
      shippedAt: json['shippedAt'] != null
          ? DateTime.tryParse(json['shippedAt'] as String)
          : null,
      deliveredAt: json['deliveredAt'] != null
          ? DateTime.tryParse(json['deliveredAt'] as String)
          : null,
      cancelledAt: DateTime.tryParse('${json['cancelledAt'] ?? ''}'),
      deliveryIssues: (json['deliveryIssues'] as List? ?? []).whereType<Map>().map(DeliveryIssue.fromJson).toList(),
      canConfirmReceived: json['canConfirmReceived'] == true,
      canReportNotReceived: json['canReportNotReceived'] == true,
      notReceivedOpen: json['notReceivedOpen'] == true,
      buyerConfirmedAt: DateTime.tryParse('${json['buyerConfirmedAt'] ?? ''}'),
      autoCompleteAt: DateTime.tryParse('${json['autoCompleteAt'] ?? ''}'),
      pickup: PickupHandover.fromJson(json['pickup']),
      rawTrackingEvents: json['trackingEvents'] is List ? json['trackingEvents'] as List : const [],
    );
  }

  bool get isPlatformFulfilled => fulfillmentMode == 'platform';

  List<OrderItem> get allItems => items;
}
