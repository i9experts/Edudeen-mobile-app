import 'package:book_store_app/app/modules/seller_orders/controllers/seller_orders_controller.dart';

/// Courier / tracking of a package (from the seller-order detail call).
class OrderTrackingInfo {
  final String? carrier;
  final String? trackingNumber;
  final String? trackingUrl;
  final DateTime? expectedDelivery;
  final String? note;

  const OrderTrackingInfo({this.carrier, this.trackingNumber, this.trackingUrl, this.expectedDelivery, this.note});

  static OrderTrackingInfo? fromJson(dynamic raw) {
    if (raw is! Map) return null;
    String? s(dynamic v) {
      if (v == null || v is Map || v is List) return null;
      final t = '$v'.trim();
      return t.isEmpty ? null : t;
    }

    final t = OrderTrackingInfo(
      carrier: s(raw['carrier'] ?? raw['courier']),
      trackingNumber: s(raw['trackingNumber']),
      trackingUrl: s(raw['trackingUrl']),
      expectedDelivery: raw['expectedDeliveryDate'] == null ? null : DateTime.tryParse('${raw['expectedDeliveryDate']}')?.toLocal(),
      note: s(raw['note']),
    );
    return t.isEmpty ? null : t;
  }

  bool get isEmpty => carrier == null && trackingNumber == null && trackingUrl == null && expectedDelivery == null && note == null;

  /// The tracking link only when it is a plain http(s) URL.
  Uri? get safeLink => safeHttpUri(trackingUrl);
}

String? _text(dynamic v) {
  if (v == null || v is Map || v is List) return null;
  final t = '$v'.trim();
  return t.isEmpty ? null : t;
}

/// The Edudeen team put the order on hold: `{since, note}`.
class SellerOrderHold {
  final String? note;
  const SellerOrderHold({this.note});

  static SellerOrderHold? fromJson(dynamic raw) => raw is Map ? SellerOrderHold(note: _text(raw['note'])) : null;
}

/// Buyer-risk check: `{level, score, label, reasons[], phoneVerified}`.
class SellerOrderTrust {
  final String level;
  final String label;
  final List<String> reasons;
  final bool phoneVerified;

  const SellerOrderTrust({required this.level, required this.label, this.reasons = const [], this.phoneVerified = false});

  bool get isLow => level == 'low';

  static SellerOrderTrust? fromJson(dynamic raw) {
    if (raw is! Map) return null;
    final level = _text(raw['level']);
    if (level == null) return null;
    return SellerOrderTrust(
      level: level,
      label: _text(raw['label']) ?? level,
      reasons: [for (final r in (raw['reasons'] is List ? raw['reasons'] as List : const [])) if (_text(r) != null) _text(r)!],
      phoneVerified: raw['phoneVerified'] == true,
    );
  }
}

/// A courier booking made through Edudeen (`sellerOrders[].shipment`).
class SellerShipment {
  final String courier;
  final String trackingNumber;
  final String? lastStatus;
  final String? attemptReason;
  final String? advice;
  final String? adviceRemarks;
  final bool cancelled;

  const SellerShipment({
    required this.courier,
    required this.trackingNumber,
    this.lastStatus,
    this.attemptReason,
    this.advice,
    this.adviceRemarks,
    this.cancelled = false,
  });

  bool get isPostex => courier == 'postex';

  /// PostEx reported a failed attempt and nobody has answered it yet.
  bool get needsAdvice => !cancelled && advice == null && (lastStatus ?? '').toLowerCase().contains('attempt');

  bool get waitingForDropOff => !cancelled && RegExp(r'^(un)?booked$', caseSensitive: false).hasMatch(lastStatus ?? 'booked');

  static SellerShipment? fromJson(dynamic raw) {
    if (raw is! Map) return null;
    final courier = _text(raw['courier']);
    final number = _text(raw['trackingNumber']);
    if (courier == null || number == null) return null;
    final attempt = raw['attempt'] is Map ? raw['attempt'] as Map : const {};
    return SellerShipment(
      courier: courier,
      trackingNumber: number,
      lastStatus: _text(raw['lastStatus']),
      attemptReason: _text(attempt['reason']),
      advice: _text(attempt['advice']),
      adviceRemarks: _text(attempt['remarks']),
      cancelled: raw['cancelledAt'] != null,
    );
  }
}

/// Parses [raw] and returns it only for http / https with a host (never
/// javascript:, file:, intent: ...).
Uri? safeHttpUri(String? raw) {
  if (raw == null) return null;
  final u = Uri.tryParse(raw.trim());
  if (u == null || !u.hasAuthority || u.host.isEmpty) return null;
  final scheme = u.scheme.toLowerCase();
  return scheme == 'http' || scheme == 'https' ? u : null;
}

/// One step of the package timeline.
class TimelineStep {
  final String label;
  final DateTime? at;
  final bool done;
  final bool current;
  final bool bad;
  final String? note;
  const TimelineStep(this.label, {this.at, this.done = false, this.current = false, this.bad = false, this.note});
}

/// The package's steps from its status and the dates the server sent. A step
/// with no date from the server shows no date.
List<TimelineStep> buildTimeline(SellerOrder o) {
  final created = o.createdAt;
  if (o.status == OrderStatus.cancelled) {
    return [
      TimelineStep('Order placed', at: created, done: true),
      TimelineStep('Cancelled', at: o.cancelledAt, done: true, current: true, bad: true, note: o.cancelReason),
    ];
  }
  if (o.status == OrderStatus.refunded) {
    return [
      TimelineStep('Order placed', at: created, done: true),
      const TimelineStep('Refunded', done: true, current: true, bad: true),
    ];
  }
  final rank = switch (o.status) {
    OrderStatus.pending => 0,
    OrderStatus.processing => 1,
    OrderStatus.shipped => 2,
    OrderStatus.delivered => 3,
    OrderStatus.completed => 4,
    _ => 0,
  };
  final names = ['Order placed', 'Processing', 'Shipped', 'Delivered', 'Completed'];
  final dates = <int, DateTime?>{0: created, 2: o.shippedAt, 3: o.deliveredAt};
  // Physical orders go through every step; a digital order has no shipping.
  final skip = o.isPhysical ? const <int>{} : const {1, 2, 3};
  return [
    for (var i = 0; i < names.length; i++)
      if (!skip.contains(i)) TimelineStep(names[i], at: dates[i], done: i <= rank, current: i == rank),
  ];
}

/// Confirm text for Mark as Paid: package, amount and order number as the server sent them.
String markPaidMessage({required String amountText, required String orderNumber}) =>
    'Mark $amountText as received for this package of order #$orderNumber?';
