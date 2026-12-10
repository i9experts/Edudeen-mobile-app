import 'package:book_store_app/app/data/repositories/trust_repository.dart';
import 'dart:convert';
import 'dart:io';

import 'package:book_store_app/app/data/repositories/order_repository.dart';
import 'package:book_store_app/app/modules/myorders/models/my_order_model.dart';
import 'package:book_store_app/app/modules/payment/controllers/payment_success_controller.dart';
import 'package:book_store_app/app/modules/payment/models/payment_success_args.dart';
import 'package:book_store_app/app/modules/payment/views/payment_success_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

/// Real GET /api/orders/by-checkout/:id shape (taken from the test buyer's
/// existing COD + free-digital orders; address and ids redacted).
List<OrderModel> _fixtureOrders() => OrderRepository.parseOrdersByCheckout(jsonDecode(File('test/fixtures/orders_by_checkout_response.json').readAsStringSync()));

class _Orders extends OrderRepository {
  _Orders(this.result);
  final List<OrderModel>? result; // null = the request fails
  String? askedFor;

  @override
  Future<List<OrderModel>> getOrdersByCheckout(String checkoutId) async {
    askedFor = checkoutId;
    if (result == null) throw Exception('network');
    return result!;
  }
}

class _NoAdvance extends TrustRepository {
  @override
  Future<CodAdvance?> advance(String orderId) async => throw const TrustException('none');
}

Future<void> _open(WidgetTester tester, PaymentSuccessArgs args, _Orders repo) async {
  await tester.pumpWidget(const GetMaterialApp(home: SizedBox()));
  Get.to(() => PaymentSuccessView(controller: PaymentSuccessController(orders: repo, confetti: false), trustRepository: _NoAdvance()), arguments: args);
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  tearDown(Get.reset);

  test('fixture is a real two-package checkout (COD physical + free digital)', () {
    final o = _fixtureOrders();
    expect(o.map((e) => e.paymentType), ['cash_on_delivery', 'free']);
    expect(o.map((e) => e.paymentStatus), ['unpaid', 'paid']);
  });

  testWidgets('shows the order placed message and both actions', (tester) async {
    await _open(tester, const PaymentSuccessArgs(orderIds: ['o1']), _Orders(const []));
    expect(find.text('Order placed!'), findsOneWidget);
    expect(find.text('Track order'), findsOneWidget);
    expect(find.text('Continue Shopping'), findsOneWidget);
    expect(find.textContaining('in cash'), findsNothing);
    expect(find.byKey(const Key('successPackages')), findsNothing);
  });

  testWidgets('per-package payment status and Download for the digital package', (tester) async {
    final repo = _Orders(_fixtureOrders());
    await _open(tester, const PaymentSuccessArgs(checkoutId: 'chk1', orderIds: ['a', 'b']), repo);
    expect(repo.askedFor, 'chk1');
    expect(find.byKey(const Key('successPackages')), findsOneWidget);
    expect(find.text('Cash on delivery'), findsOneWidget);
    expect(find.text('Unpaid'), findsOneWidget);
    expect(find.text('Paid'), findsOneWidget);
    expect(find.byKey(const Key('successDownload')), findsOneWidget);
  });

  testWidgets('physical-only checkout has no Download', (tester) async {
    final physicalOnly = [_fixtureOrders().first];
    await _open(tester, const PaymentSuccessArgs(checkoutId: 'chk1', orderIds: ['a']), _Orders(physicalOnly));
    expect(find.byKey(const Key('successPackages')), findsOneWidget);
    expect(find.byKey(const Key('successDownload')), findsNothing);
  });

  testWidgets('if the orders cannot be read the plain screen stays (nothing faked)', (tester) async {
    await _open(tester, const PaymentSuccessArgs(checkoutId: 'chk1', orderIds: ['a']), _Orders(null));
    expect(find.text('Order placed!'), findsOneWidget);
    expect(find.byKey(const Key('successPackages')), findsNothing);
    expect(find.byKey(const Key('successDownload')), findsNothing);
  });

  testWidgets('COD amount is the server value, and no orders hides Track order', (tester) async {
    await _open(tester, const PaymentSuccessArgs(codAmountDue: 320, currency: 'PKR'), _Orders(const []));
    expect(find.textContaining('in cash'), findsOneWidget);
    expect(find.text('Track order'), findsNothing);
  });

  testWidgets('unpaid cash-on-delivery package says what to pay on delivery (server total, order currency)', (tester) async {
    await _open(tester, const PaymentSuccessArgs(checkoutId: 'chk1', orderIds: ['a', 'b']), _Orders(_fixtureOrders()));
    expect(find.byKey(const Key('codDue_1')), findsOneWidget);
    expect(find.text('Pay Rs 1,140 on delivery'), findsOneWidget);
    // The free, already-paid package has none.
    expect(find.byKey(const Key('codDue_2')), findsNothing);
  });
}
