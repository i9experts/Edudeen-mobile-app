import 'package:book_store_app/app/data/models/refund_request_model.dart';
import 'package:book_store_app/app/modules/myorders/models/order_item_model.dart';
import 'package:book_store_app/app/modules/seller_orders/controllers/seller_orders_controller.dart';
import 'package:book_store_app/app/modules/seller_orders/models/seller_order_extras.dart';
import 'package:book_store_app/core/design/luxe_form_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

Map<String, dynamic> _store(Map<String, dynamic> extra) => {
      'storeId': 's1',
      'sellerOrderId': 'so1',
      'fulfillmentType': 'physical',
      'status': 'delivered',
      'items': [
        {'itemId': 'i1', 'productId': 'p1', 'name': 'Book', 'type': 'physical', 'returnStatus': 'approved', 'returnShipment': {'carrier': 'TCS', 'trackingNumber': 'TCS123'}},
      ],
      ...extra,
    };

void main() {
  test('buyer package reads the received buttons, pickup code and return tracking', () {
    final s = OrderStore.fromJson(_store({
      'canConfirmReceived': true,
      'canReportNotReceived': true,
      'autoCompleteAt': '2026-12-20T00:00:00Z',
      'pickup': {'state': 'ready', 'deadlineAt': '2026-12-25T00:00:00Z', 'code': '482913'},
    }));
    expect(s.canConfirmReceived, isTrue);
    expect(s.canReportNotReceived, isTrue);
    expect(s.autoCompleteAt, isNotNull);
    expect(s.pickup!.state, 'ready');
    expect(s.pickup!.code, '482913');
    final item = s.items.single;
    expect(item.storeId, 's1');
    expect(item.returnShipment!.trackingNumber, 'TCS123');
    // A tracking number is saved but the seller has not confirmed yet: still editable.
    expect(item.canAddReturnTracking, isTrue);
  });

  test('a return the seller already confirmed cannot get new tracking', () {
    final item = OrderItem.fromJson({'itemId': 'i', 'productId': 'p', 'name': 'B', 'type': 'physical', 'returnStatus': 'approved', 'returnFollowUp': 'item_received'});
    expect(item.canAddReturnTracking, isFalse);
    final digital = OrderItem.fromJson({'itemId': 'i', 'productId': 'p', 'name': 'B', 'type': 'digital', 'returnStatus': 'approved'});
    expect(digital.canAddReturnTracking, isFalse);
  });

  test('refund request carries the return parcel', () {
    final r = RefundRequestModel.fromJson({'_id': 'r1', 'status': 'approved', 'returnShipment': {'carrier': 'Leopards', 'trackingNumber': 'L9'}, 'createdAt': '2026-12-01T00:00:00Z'});
    expect(r.returnShipment!.carrier, 'Leopards');
    expect(r.canAddReturnTracking, isTrue);
    final done = RefundRequestModel.fromJson({'_id': 'r2', 'status': 'approved', 'followUp': 'item_received', 'createdAt': '2026-12-01T00:00:00Z'});
    expect(done.canAddReturnTracking, isFalse);
  });

  test('seller delivery: pickup handover, attempts and the buyer answer', () {
    final d = SellerDelivery.fromJson({
      'pickup': {'state': 'ready', 'readyAt': '2026-12-10T00:00:00Z', 'deadlineAt': '2026-12-17T00:00:00Z', 'canMarkReady': false, 'canRecordReturn': true},
      'deliveryAttempts': 2,
      'deliveryIssues': [
        {'kind': 'failed_attempt', 'reason': 'Nobody home', 'at': '2026-12-02T00:00:00Z'}
      ],
      'notReceived': {'at': '2026-12-12T00:00:00Z', 'reason': 'Marked delivered but nothing came', 'open': true},
    });
    expect(d.pickupState, 'ready');
    expect(d.canRecordReturn, isTrue);
    expect(d.attempts, 2);
    expect(d.issues.single.reason, 'Nobody home');
    expect(d.notReceivedOpen, isTrue);
    expect(d.isEmpty, isFalse);
    expect(SellerDelivery.fromJson({}).isEmpty, isTrue);
  });

  test('the seller list row only knows the open not-received flag', () {
    final o = SellerOrder.fromApiJson({'orderId': 'o', 'orderNumber': 'ED-1', 'customer': {'name': 'A'}, 'status': 'delivered', 'notReceivedOpen': true});
    expect(o.delivery.notReceivedOpen, isTrue);
  });

  testWidgets('form sheet checks the minimum length, then sends the trimmed text', (t) async {
    Map<String, String>? sent;
    await t.pumpWidget(GetMaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () => LuxeFormSheet.show(
                title: 'Not received',
                submitLabel: 'Send report',
                fields: const [FormSheetField(id: 'reason', label: 'What happened?', minLength: 10, lines: 3)],
                onSubmit: (v) async {
                  sent = v;
                  return true;
                },
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ));
    await t.tap(find.text('open'));
    // The gold button's sheen repeats forever, so pumpAndSettle would never settle.
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.byKey(const Key('formSheetSubmit')));
    await t.pump();
    expect(sent, isNull);
    expect(find.textContaining('At least 10'), findsOneWidget);
    await t.enterText(find.byType(TextField), '  Nothing came to my door  ');
    await t.pump();
    await t.tap(find.byKey(const Key('formSheetSubmit')));
    await t.pump(const Duration(seconds: 1));
    expect(sent, {'reason': 'Nothing came to my door'});
    await t.pump(const Duration(seconds: 1)); // let the closing sheet finish
  });
}
