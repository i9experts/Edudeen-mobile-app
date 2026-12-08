import 'package:book_store_app/app/data/repositories/seller_orders_repository.dart';
import 'package:book_store_app/app/modules/seller_orders/controllers/seller_orders_controller.dart';
import 'package:book_store_app/app/modules/seller_orders/models/seller_order_extras.dart';
import 'package:book_store_app/app/modules/seller_orders/widgets/order_detail_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

SellerOrder _row({String status = 'pending', bool cod = true}) => SellerOrder.fromApiJson({
      'orderId': 'o1',
      'orderNumber': 'ED-1042',
      'customer': {'name': 'Ayesha', 'email': 'a@x.test'},
      'product': 'Geometry Set',
      'type': 'physical',
      'date': '2026-12-01T08:00:00.000Z',
      'amount': 24,
      'status': status,
      'isPaid': false,
      // 'stripe' = a legacy order placed before Stripe was removed; must still render.
      'paymentType': cod ? 'cash_on_delivery' : 'stripe',
      'fulfillmentMode': 'seller',
    });

final _detail = <String, dynamic>{
  'orderId': 'o1',
  'orderNumber': 'ED-1042',
  'date': '2026-12-01T08:00:00.000Z',
  'currency': 'PKR',
  'amounts': {'buyerPays': 5000, 'pricesHidden': false},
  'isPaid': false,
  'codAmount': 5000,
  'codCollector': 'seller',
  'paymentType': 'cash_on_delivery',
  'customer': {'name': 'Ayesha', 'email': 'a@x.test', 'phone': '+920000000001'},
  'status': 'shipped',
  'type': 'physical',
  'giftMessage': 'Happy birthday!',
  'tracking': {'carrier': 'TCS', 'trackingNumber': 'TCS-1', 'trackingUrl': 'https://track.example/TCS-1'},
  'shippedAt': '2026-12-02T10:00:00.000Z',
  'items': [
    {'name': 'Geometry Set', 'type': 'physical', 'quantity': 2, 'price': 2500, 'totalPrice': 5000},
  ],
};

class _FakeRepo extends SellerOrdersRepository {
  int paidCalls = 0;
  @override
  Future<bool> markOrderPaid(String orderId, {required String storeId, void Function()? onForbidden}) async {
    paidCalls++;
    return true;
  }
}

void main() {
  group('detail answer', () {
    test('real quantity, gift note, courier and dates come from the detail call', () {
      final o = SellerOrder.fromDetailJson(_detail, _row());
      expect(o.items.single.quantity, 2);
      expect(o.giftNote, 'Happy birthday!');
      expect(o.tracking?.carrier, 'TCS');
      expect(o.shippedAt, isNotNull);
      expect(o.currency, 'PKR');
      expect(o.cashDue, 5000);
      expect(o.orderNumber, 'ED-1042');
    });

    test('what only the list row knows is kept', () {
      final prev = SellerOrder.fromApiJson({..._detail, 'orderId': 'o1', 'fulfillmentMode': 'platform', 'paymentStatus': 'partially_paid', 'amount': 1});
      final o = SellerOrder.fromDetailJson(_detail, prev);
      expect(o.fulfillmentMode, 'platform');
      expect(o.paymentStatus, 'partially_paid');
    });
  });

  group('tracking links', () {
    test('only http and https open', () {
      expect(safeHttpUri('https://track.example/x'), isNotNull);
      expect(safeHttpUri('http://track.example/x'), isNotNull);
      expect(safeHttpUri('javascript:alert(1)'), isNull);
      expect(safeHttpUri('file:///etc/passwd'), isNull);
      expect(safeHttpUri('intent://x#Intent;scheme=a;end'), isNull);
      expect(safeHttpUri('track.example/x'), isNull);
      expect(safeHttpUri(null), isNull);
    });

    test('an empty tracking object is no tracking', () {
      expect(OrderTrackingInfo.fromJson({'carrier': null, 'trackingNumber': ''}), isNull);
      expect(OrderTrackingInfo.fromJson(null), isNull);
    });
  });

  group('timeline', () {
    test('a shipped physical order: placed, processing, shipped are done; delivered is not', () {
      final o = SellerOrder.fromDetailJson(_detail, _row());
      final steps = buildTimeline(o);
      expect(steps.map((s) => s.label), ['Order placed', 'Processing', 'Shipped', 'Delivered', 'Completed']);
      expect(steps.map((s) => s.done), [true, true, true, false, false]);
      expect(steps[2].current, isTrue);
      expect(steps[2].at, isNotNull);
      expect(steps[3].at, isNull);
    });

    test('a cancelled order shows the buyer reason', () {
      final o = SellerOrder.fromApiJson({..._detail, 'status': 'cancelled', 'cancelReason': 'Ordered by mistake', 'cancelledAt': '2026-12-02T09:00:00.000Z'});
      final steps = buildTimeline(o);
      expect(steps.map((s) => s.label), ['Order placed', 'Cancelled']);
      expect(steps.last.bad, isTrue);
      expect(steps.last.note, 'Ordered by mistake');
    });

    test('a digital order has no shipping steps', () {
      final o = SellerOrder.fromApiJson({..._detail, 'type': 'digital', 'status': 'completed', 'items': [{'name': 'PDF', 'type': 'digital', 'quantity': 1, 'price': 5}]});
      expect(buildTimeline(o).map((s) => s.label), ['Order placed', 'Completed']);
    });
  });

  test('confirm text states the amount and the order, from the server', () {
    final o = SellerOrder.fromDetailJson(_detail, _row());
    expect(markPaidMessage(amountText: o.money(o.cashDue), orderNumber: o.orderNumber), 'Mark Rs 5,000 as received for this package of order #ED-1042?');
  });

  group('Mark as paid confirm', () {
    Future<_FakeRepo> open(WidgetTester t, {required bool confirm}) async {
      SharedPreferences.setMockInitialValues({'store_id': 's1'});
      final repo = _FakeRepo();
      final c = SellerOrdersController(repo: repo);
      final order = SellerOrder.fromDetailJson(_detail, _row());
      await t.pumpWidget(GetMaterialApp(home: Scaffold(body: Builder(builder: (ctx) => TextButton(key: const Key('go'), onPressed: () => c.confirmAndMarkPaid(order), child: const Text('go'))))));
      await t.tap(find.byKey(const Key('go')));
      await t.pump(const Duration(milliseconds: 600));
      expect(find.text('Mark Rs 5,000 as received for this package of order #ED-1042?'), findsOneWidget);
      expect(repo.paidCalls, 0, reason: 'nothing is sent before the seller confirms');
      if (confirm) {
        await t.tap(find.byKey(const Key('confirmMarkPaid')));
      } else {
        await t.tap(find.text('Cancel'));
      }
      await t.pump(const Duration(milliseconds: 600));
      await t.pump(const Duration(seconds: 3));
      return repo;
    }

    testWidgets('confirm runs the existing call once', (t) async {
      final repo = await open(t, confirm: true);
      expect(repo.paidCalls, 1);
    });

    testWidgets('cancel sends nothing', (t) async {
      final repo = await open(t, confirm: false);
      expect(repo.paidCalls, 0);
    });
  });

  testWidgets('timeline, tracking and copy row render at 1.3 and 360 px without overflow', (t) async {
    final o = SellerOrder.fromDetailJson(_detail, _row());
    for (final (w, sc) in [(360.0, 1.3), (390.0, 1.0)]) {
      await t.pumpWidget(MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(size: Size(w, 800), textScaler: TextScaler.linear(sc)),
          child: Scaffold(body: SingleChildScrollView(child: Column(children: [
            OrderTimeline(steps: buildTimeline(o)),
            TrackingBlock(tracking: o.tracking!),
            CopyRow(label: 'Order #', value: o.orderNumber, copyLabel: 'Order number'),
          ]))),
        ),
      ));
      expect(t.takeException(), isNull);
      expect(t.getSize(find.byKey(const Key('copy_Order number'))).height, greaterThanOrEqualTo(44));
    }
    expect(find.byKey(const Key('openTracking')), findsOneWidget);
  });

  test('a list row of a PKR order in a USD store shows rupees, not dollars (the real list answer)', () {
    final pkr = SellerOrder.fromApiJson({'orderId': 'o1', 'orderNumber': 'ORD-1', 'customer': {'name': 'B'}, 'amount': 6642, 'currency': 'PKR', 'status': 'pending'});
    expect(pkr.currency, 'PKR');
    expect(pkr.money(pkr.amount), 'Rs 6,642');
    final usd = SellerOrder.fromApiJson({'orderId': 'o2', 'orderNumber': 'ORD-2', 'customer': {'name': 'B'}, 'amount': 12, 'currency': 'USD', 'status': 'pending'});
    expect(usd.money(usd.amount), '\$12.00');
  });
}
