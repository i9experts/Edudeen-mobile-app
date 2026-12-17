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

/// Delivery follow-up of one package as the seller sees it: pickup-point
/// handover, failed attempts and the buyer's received / not-received answer.
class SellerDelivery {
  const SellerDelivery({
    this.pickupState = 'none',
    this.pickupReadyAt,
    this.pickupDeadlineAt,
    this.pickupCollectedAt,
    this.canMarkReady = false,
    this.canRecordReturn = false,
    this.attempts = 0,
    this.issues = const [],
    this.buyerConfirmedAt,
    this.notReceivedOpen = false,
    this.notReceivedAt,
    this.notReceivedReason,
    this.autoCompleteAt,
  });

  /// none | ready | collected | expired | returned (only for pickup orders).
  final String pickupState;
  final DateTime? pickupReadyAt;
  final DateTime? pickupDeadlineAt;
  final DateTime? pickupCollectedAt;
  final bool canMarkReady;
  final bool canRecordReturn;
  final int attempts;
  final List<({String kind, String? reason, String? note, DateTime? at})> issues;
  final DateTime? buyerConfirmedAt;

  /// The buyer reported "not received" and it is not resolved. The list row
  /// carries only this flag; the detail adds the date and reason.
  final bool notReceivedOpen;
  final DateTime? notReceivedAt;
  final String? notReceivedReason;
  final DateTime? autoCompleteAt;

  static SellerDelivery fromJson(Map<String, dynamic> j) {
    DateTime? d(dynamic v) => v == null ? null : DateTime.tryParse('$v')?.toLocal();
    final p = j['pickup'] is Map ? j['pickup'] as Map : const {};
    final nr = j['notReceived'] is Map ? j['notReceived'] as Map : const {};
    return SellerDelivery(
      pickupState: '${p['state'] ?? 'none'}',
      pickupReadyAt: d(p['readyAt']),
      pickupDeadlineAt: d(p['deadlineAt']),
      pickupCollectedAt: d(p['collectedAt']),
      canMarkReady: p['canMarkReady'] == true,
      canRecordReturn: p['canRecordReturn'] == true,
      attempts: (j['deliveryAttempts'] as num?)?.toInt() ?? 0,
      issues: [
        for (final i in (j['deliveryIssues'] as List? ?? const []).whereType<Map>())
          (kind: '${i['kind'] ?? ''}', reason: _text(i['reason']), note: _text(i['note']), at: d(i['at'])),
      ],
      buyerConfirmedAt: d(j['buyerConfirmedAt']),
      notReceivedOpen: j['notReceivedOpen'] == true || nr['open'] == true,
      notReceivedAt: d(nr['at']),
      notReceivedReason: _text(nr['reason']),
      autoCompleteAt: d(j['autoCompleteAt']),
    );
  }

  bool get isEmpty => pickupState == 'none' && attempts == 0 && issues.isEmpty && buyerConfirmedAt == null && !notReceivedOpen && autoCompleteAt == null && !canMarkReady;
}
