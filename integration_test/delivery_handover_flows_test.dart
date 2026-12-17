// ignore_for_file: avoid_print
// iOS-simulator flows for the delivery handover work: buyer Received / Not received, pickup code, seller
// mark-ready / returned / delivery-failed, return tracking (refund-request flow and item-return flow),
// Delivered tab, Contact Us redirect, checkout without shipping zones, seller checklist KYC step.
// LOCAL API only (through integration_test/tools/fake_proxy.mjs, used for screenshots). The order states are
// prepared by a local setup script; order numbers below are the local seed data.
import 'dart:convert';
import 'dart:io';

import 'package:book_store_app/app/data/repositories/cart_repository.dart';
import 'package:book_store_app/app/data/repositories/checkout_repository.dart';
import 'package:book_store_app/app/modules/auth/controller/auth_controller.dart';
import 'package:book_store_app/app/modules/checkout/controllers/checkout_controller.dart';
import 'package:book_store_app/app/modules/contact_us/views/contact_us_view.dart';
import 'package:book_store_app/app/modules/myorders/controllers/my_orders_controller.dart';
import 'package:book_store_app/app/modules/myorders/views/order_tracking_view.dart';
import 'package:book_store_app/app/modules/seller_home/controllers/seller_home_controller.dart';
import 'package:book_store_app/app/modules/seller_orders/controllers/seller_orders_controller.dart';
import 'package:book_store_app/app/network/api_constaints.dart';
import 'package:book_store_app/app/routes/app_pages.dart';
import 'package:book_store_app/main.dart' as app;
import 'package:book_store_app/shared_prefrences/app_prefrences.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _buyerEmail = 'buyer@edudeen.test';
const _buyerPassword = String.fromEnvironment('SEED_BUYER_PASSWORD');
const _sellerEmail = 'demo.seller@edudeen.com';
const _sellerPassword = String.fromEnvironment('SEED_DEMO_SELLER_PASSWORD');
const _control = 'http://localhost:3098';

const oReceived = 'ORD-1797502756472-0-9680';
const oNotReceived = 'ORD-1797502756573-0-5383';
const oPickupReady = 'ORD-1797502756658-0-4913';
const oPickupReturned = 'ORD-SEED-001-OVERDUE';
const oDeliveryFailed = 'ORD-SEED-006-SHIPPED';
const oRefundFlow = 'ORD-SEED-010-RETURN';
const oItemFlow = 'ORD-SEED-007-DELIVERED';

int failed = 0;
void note(String flow, String line) {
  if (line.startsWith('FAIL')) failed++;
  print('[$flow] $line');
}

void check(String flow, bool ok, String what) => note(flow, ok ? 'ok: $what' : 'FAIL: $what');

Future<void> guard(String flow, Future<void> Function() body) async {
  try {
    await body();
  } catch (e, st) {
    note(flow, 'FAIL: exception $e');
    print(st.toString().split('\n').take(8).join('\n'));
  }
}

Future<dynamic> api(String path) async {
  final client = HttpClient();
  try {
    final req = await client.openUrl('GET', Uri.parse('${ApiConstants.baseUrl}$path'));
    req.headers.set('authorization', 'Bearer ${await AppPreferences.getAccessTokenAsync()}');
    return jsonDecode(await (await req.close()).transform(utf8.decoder).join());
  } finally {
    client.close();
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  late WidgetTester tester0;

  Future<void> pumpFor(Duration total) async {
    final end = DateTime.now().add(total);
    while (DateTime.now().isBefore(end)) {
      await tester0.pump(const Duration(milliseconds: 150));
    }
  }

  Future<bool> waitFor(Finder f, {Duration timeout = const Duration(seconds: 25)}) async {
    final end = DateTime.now().add(timeout);
    while (f.evaluate().isEmpty) {
      if (DateTime.now().isAfter(end)) return false;
      await tester0.pump(const Duration(milliseconds: 200));
    }
    await tester0.pump(const Duration(milliseconds: 300));
    return true;
  }

  /// The home screen may show a "Turn on notifications" prompt that blocks taps; local-run noise, not under test.
  Future<void> dismissPrompt() async {
    final notNow = find.text('Not now');
    if (notNow.evaluate().isNotEmpty) {
      await tester0.tap(notNow.first, warnIfMissed: false);
      await pumpFor(const Duration(milliseconds: 800));
    }
  }

  Future<void> snap(String name) async {
    final c = HttpClient();
    try {
      final r = await (await c.getUrl(Uri.parse('$_control/__fake/screenshot?name=$name'))).close();
      await r.drain();
    } finally {
      c.close();
    }
  }

  Future<void> scrollTo(Finder f) async {
    final t = tester0;
    await dismissPrompt();
    if (f.evaluate().isEmpty) {
      try {
        final v = find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down);
        Finder? best;
        var h = -1.0;
        for (var i = 0; i < v.evaluate().length; i++) {
          final s = t.getSize(v.at(i)).height;
          if (s > h) {
            h = s;
            best = v.at(i);
          }
        }
        await t.dragUntilVisible(f, best!, const Offset(0, -300), maxIteration: 60);
      } catch (_) {}
    }
    if (f.evaluate().isNotEmpty) await t.ensureVisible(f.first);
    await t.pump(const Duration(milliseconds: 400));
  }

  Future<void> tap(Finder f, {Duration after = const Duration(seconds: 2)}) async {
    await scrollTo(f);
    await tester0.tap(f.first, warnIfMissed: false);
    await pumpFor(after);
  }

  List<String> texts() => [
        for (final t in tester0.widgetList<Text>(find.byType(Text)))
          if ((t.data ?? '').isNotEmpty) t.data!,
      ];

  bool hasText(String s) => find.textContaining(s).evaluate().isNotEmpty;

  Future<void> signIn(String email, String password, {required bool seller}) async {
    await AppPreferences.saveIntentRole(seller ? 'seller' : 'user');
    await AuthController.to.login(email: email, password: password);
    await pumpFor(const Duration(seconds: 3));
  }

  /// Types into the n-th text box of the open form sheet.
  Future<void> typeIn(String fieldId, String text) async {
    final box = find.descendant(of: find.byKey(Key('formField_$fieldId')), matching: find.byType(TextField));
    await tester0.enterText(box.first, text);
    await pumpFor(const Duration(milliseconds: 400));
  }

  Future<void> submitSheet() async {
    await tester0.tap(find.byKey(const Key('formSheetSubmit')), warnIfMissed: false);
    await pumpFor(const Duration(seconds: 3));
  }

  Future<MyOrdersController> buyerOrders() async {
    final oc = Get.isRegistered<MyOrdersController>() ? Get.find<MyOrdersController>() : Get.put(MyOrdersController(), permanent: true);
    oc.changeTab(0);
    await oc.fetchOrders();
    final end = DateTime.now().add(const Duration(seconds: 20));
    while (oc.filteredOrders.isEmpty && DateTime.now().isBefore(end)) {
      await pumpFor(const Duration(milliseconds: 500));
    }
    await pumpFor(const Duration(seconds: 1));
    return oc;
  }

  Future<void> openTracking(MyOrdersController oc, String orderNo) async {
    final i = oc.filteredOrders.indexWhere((o) => o.orderNumber == orderNo);
    if (i < 0) throw 'order $orderNo not in my orders';
    await dismissPrompt();
    print('[debug] open $orderNo idx=$i filtered=${oc.filteredOrders.length} orders=${oc.orders.length} sameCtrl=${identical(oc, Get.find<MyOrdersController>())} tab=${oc.selectedTab.value} q="${oc.searchQuery.value}"');
    Get.to(() => OrderTrackingView(index: i));
    await pumpFor(const Duration(seconds: 3));
    await dismissPrompt();
  }

  Future<void> closeScreen() async {
    Get.back();
    await pumpFor(const Duration(seconds: 1));
  }

  /// Seller: orders list (All tab) -> open the order -> detail.
  Future<void> openSellerOrder(String orderNo) async {
    Get.toNamed(Routes.sellerOrders);
    await pumpFor(const Duration(seconds: 4));
    final c = Get.find<SellerOrdersController>();
    c.setTab(OrdersTab.all);
    await pumpFor(const Duration(seconds: 4));
    var row = find.textContaining(orderNo);
    if (row.evaluate().isEmpty) row = find.textContaining(orderNo.split('-').last);
    await scrollTo(row);
    if (row.evaluate().isEmpty) throw 'order $orderNo not on the seller list; texts: ${texts().take(15).join(' | ')}';
    await tester0.tap(row.first, warnIfMissed: false);
    await pumpFor(const Duration(seconds: 4));
  }

  testWidgets('delivery handover flows', (tester) async {
    tester0 = tester;
    expect(ApiConstants.isProduction, isFalse);
    expect(ApiConstants.baseUrl.contains('localhost'), isTrue);
    expect(_buyerPassword.isNotEmpty && _sellerPassword.isNotEmpty, isTrue);
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await prefs.setBool('has_seen_onboarding', true);
    app.main();
    await tester.pump();
    await waitFor(find.byType(Scaffold), timeout: const Duration(seconds: 45));
    await pumpFor(const Duration(seconds: 3));

    // ══ BUYER ════════════════════════════════════════════════════════════
    await guard('login', () async {
      await signIn(_buyerEmail, _buyerPassword, seller: false);
      check('login', await AppPreferences.getAccessTokenAsync() != null, 'buyer signed in against the local API');
    });

    await guard('buyer-received', () async {
      final oc = await buyerOrders();
      await openTracking(oc, oReceived);
      final btn = find.byKey(const Key('confirmReceived'));
      check('buyer-received', await waitFor(btn), '"I received it" button on a delivered package');
      check('buyer-received', find.byKey(const Key('reportNotReceived')).evaluate().isNotEmpty, '"Not received" button next to it');
      await snap('d01-received-before');
      await tap(btn, after: const Duration(seconds: 4));
      check('buyer-received', hasText('You confirmed you received this'), 'card says the buyer confirmed');
      check('buyer-received', find.byKey(const Key('confirmReceived')).evaluate().isEmpty, 'buttons are gone after confirming');
      await snap('d02-received-after');
      await closeScreen();
    });

    await guard('buyer-not-received', () async {
      final oc = await buyerOrders();
      await openTracking(oc, oNotReceived);
      final btn = find.byKey(const Key('reportNotReceived'));
      check('buyer-not-received', await waitFor(btn), '"Not received" button');
      await tap(btn, after: const Duration(seconds: 2));
      await snap('d03-not-received-sheet');
      await tester.tap(find.byKey(const Key('formSheetSubmit')), warnIfMissed: false);
      await pumpFor(const Duration(seconds: 1));
      check('buyer-not-received', hasText('At least 10'), 'empty reason is refused with the minimum-length message');
      await typeIn('reason', 'short');
      await submitSheet();
      check('buyer-not-received', hasText('At least 10'), 'a 5 character reason is still refused');
      await typeIn('reason', 'Marked delivered but nothing came to my door');
      await submitSheet();
      check('buyer-not-received', find.byKey(const Key('notReceivedOpen')).evaluate().isNotEmpty, 'order shows the open not-received report');
      check('buyer-not-received', find.byKey(const Key('reportNotReceived')).evaluate().isEmpty, 'report button is gone (one open report)');
      await snap('d04-not-received-after');
      await closeScreen();
    });

    // Delivered tab in My orders (buyer).
    await guard('buyer-delivered-tab', () async {
      final oc = await buyerOrders();
      final idx = oc.tabs.indexOf('Delivered');
      check('buyer-delivered-tab', idx >= 0, '"Delivered" is one of the buyer order tabs');
      Get.toNamed(Routes.myOrdersView);
      await pumpFor(const Duration(seconds: 3));
      await snap('d05a-buyer-orders-all');
      oc.changeTab(idx);
      await pumpFor(const Duration(seconds: 2));
      final rows = oc.filteredOrders;
      print('[buyer-delivered-tab] statuses of my orders: ${oc.orders.map((o) => '${o.orderNumber}=${o.orderStatus}').join(', ')}');
      check('buyer-delivered-tab', rows.isNotEmpty && rows.every((o) => o.orderStatus == 'delivered'), 'Delivered tab lists only delivered orders (${rows.length})');
      check('buyer-delivered-tab', !rows.any((o) => o.orderStatus == 'completed'), 'completed orders are not in the Delivered tab');
      await snap('d05-buyer-delivered-tab');
      oc.changeTab(0);
      await closeScreen();
    });

    // Return tracking, refund-request flow.
    await guard('return-refund-flow', () async {
      final oc = await buyerOrders();
      final order = oc.orders.firstWhere((o) => o.orderNumber == oRefundFlow);
      await dismissPrompt();
      Get.toNamed(Routes.refundRequestView, arguments: order);
      await pumpFor(const Duration(seconds: 4));
      final btn = find.byWidgetPredicate((w) => w.key is Key && '${w.key}'.contains('addReturnTracking_'));
      check('return-refund-flow', await waitFor(btn), '"I sent it back" on an approved refund request');
      await snap('d06-return-refund-before');
      await tap(btn, after: const Duration(seconds: 2));
      await typeIn('carrier', 'TCS');
      await typeIn('tracking', 'TRK-REFUND-001');
      await snap('d07-return-refund-sheet');
      await submitSheet();
      final saved = find.byWidgetPredicate((w) => w.key is Key && '${w.key}'.contains('returnShipment_'));
      check('return-refund-flow', saved.evaluate().isNotEmpty && hasText('TCS'), 'saved carrier + tracking line is shown');
      check('return-refund-flow', hasText('Change tracking'), 'button turned into "Change tracking" (seller has not confirmed yet)');
      await snap('d08-return-refund-after');
      await closeScreen();
    });

    // Return tracking, item-return flow.
    await guard('return-item-flow', () async {
      final oc = await buyerOrders();
      final order = oc.orders.firstWhere((o) => o.orderNumber == oItemFlow);
      await dismissPrompt();
      Get.toNamed(Routes.refundRequestView, arguments: order);
      await pumpFor(const Duration(seconds: 4));
      final btn = find.byWidgetPredicate((w) => w.key is Key && '${w.key}'.contains('addReturnTracking_'));
      check('return-item-flow', await waitFor(btn), '"I sent it back" on an approved item return');
      await snap('d09-return-item-before');
      await tap(btn, after: const Duration(seconds: 2));
      await typeIn('carrier', 'Leopards');
      await typeIn('tracking', 'TRK-ITEM-002');
      await submitSheet();
      check('return-item-flow', hasText('Leopards'), 'saved carrier + tracking line is shown');
      await snap('d10-return-item-after');
      await closeScreen();
    });

    // Contact Us redirect: the old support-chat route.
    await guard('contact-us', () async {
      Get.toNamed(Routes.supportChat);
      await pumpFor(const Duration(seconds: 3));
      check('contact-us', find.byType(ContactUsView).evaluate().isNotEmpty, 'the old support-chat route opens Contact Us');
      await snap('d11-contact-us');
      await closeScreen();
    });

    // Checkout without any active shipping zone (zones were switched off in the local DB before the run).
    await guard('checkout-no-zone', () async {
      final zones = (await api('/api/checkout/getShippingZones'))['data'] as List? ?? [];
      check('checkout-no-zone', zones.isEmpty, 'server returns no active shipping zones (${zones.length})');
      final list = ((await api('/api/products/products-by-category?page=1&limit=40'))['data']['products'] as List).cast<Map>();
      Map? prod;
      Map? variant;
      for (final p in list) {
        if (p['productType'] != 'physical') continue;
        for (final v in (p['variants'] as List).cast<Map>()) {
          if ((v['price'] as num) >= 1000 && (v['unlimitedStock'] == true || (v['stock'] as num? ?? 0) > 3)) {
            prod ??= p;
            variant ??= v;
          }
        }
        if (prod != null) break;
      }
      final cart = CartRepository();
      await cart.clearCart();
      await cart.addToCart(productId: '${prod!['_id']}', productVariantId: '${variant!['_id']}');
      final addrs = (await api('/api/address/getMyAddresses'))['data'];
      final addrList = (addrs is Map ? addrs['addresses'] : addrs) as List;
      final addressId = '${(addrList.firstWhere((a) => a['isDefault'] == true, orElse: () => addrList.first))['_id']}';
      final co = await CheckoutRepository().createCheckout(addressId: addressId, items: [
        {'productId': '${prod['_id']}', 'variantId': '${variant['_id']}'},
      ]);
      check('checkout-no-zone', co.success && co.data != null, 'create-checkout works without a zone (${co.message ?? 'ok'})');
      Get.toNamed(Routes.checkoutView, arguments: co.data);
      await pumpFor(const Duration(seconds: 5));
      final c = Get.find<CheckoutController>();
      check('checkout-no-zone', c.noShippingZones, 'controller knows there are no zones');
      check('checkout-no-zone', !hasText('Select Delivery') && !hasText('Delivery Zone') && !hasText('Shipping Zone'), 'no zone picker on the screen');
      print('[checkout-no-zone] screen texts: ${texts().take(30).join(' | ')}');
      await snap('d12-checkout-no-zone');
      Get.delete<CheckoutController>(force: true);
      await closeScreen();
      await cart.clearCart();
    });

    await AuthController.to.logout();
    await pumpFor(const Duration(seconds: 2));

    // ══ SELLER ═══════════════════════════════════════════════════════════
    await guard('seller-login', () async {
      await signIn(_sellerEmail, _sellerPassword, seller: true);
      check('seller-login', await AppPreferences.getAccessTokenAsync() != null, 'seller signed in against the local API');
    });

    await guard('seller-not-received', () async {
      await openSellerOrder(oNotReceived);
      final alert = find.byKey(const Key('notReceivedAlert'));
      check('seller-not-received', await waitFor(alert), 'detail shows "The buyer says this was not received"');
      check('seller-not-received', hasText('nothing came to my door'), "the buyer's reason is shown");
      await snap('d13-seller-not-received');
      await closeScreen();
      final badge = find.byWidgetPredicate((w) => w.key is Key && '${w.key}'.startsWith("[<'notReceivedBadge_"));
      check('seller-not-received', badge.evaluate().isNotEmpty, '"Not received" badge on the list row');
      await snap('d14-seller-list-badge');
      await closeScreen();
    });

    await guard('seller-confirmed', () async {
      await openSellerOrder(oReceived);
      check('seller-confirmed', await waitFor(find.byKey(const Key('sellerDeliveryCard'))) && hasText('The buyer confirmed receiving this'), 'detail shows the buyer confirmation');
      await snap('d15-seller-confirmed');
      await closeScreen();
      await closeScreen();
    });

    await guard('seller-pickup-ready', () async {
      await openSellerOrder(oPickupReady);
      final btn = find.byKey(const Key('markPickupReady'));
      check('seller-pickup-ready', await waitFor(btn), '"Parcel reached the pickup point" button');
      await tap(btn, after: const Duration(seconds: 2));
      await snap('d16-mark-ready-dialog');
      final yes = find.byKey(const Key('dialogConfirm'));
      await tester.tap(yes.first, warnIfMissed: false);
      await pumpFor(const Duration(seconds: 4));
      check('seller-pickup-ready', hasText('Waiting for the buyer'), 'badge changes to "Waiting for the buyer"');
      check('seller-pickup-ready', find.byKey(const Key('markPickupReady')).evaluate().isEmpty, 'mark-ready button is gone');
      await snap('d17-pickup-ready-after');
      await closeScreen();
      await closeScreen();
    });

    await guard('seller-pickup-returned', () async {
      await openSellerOrder(oPickupReturned);
      final btn = find.byKey(const Key('markPickupReturned'));
      check('seller-pickup-returned', await waitFor(btn), '"Parcel came back to me" button after the deadline');
      check('seller-pickup-returned', hasText('Not collected in time'), 'badge says "Not collected in time"');
      await snap('d18-returned-before');
      await tap(btn, after: const Duration(seconds: 2));
      await tester.tap(find.byKey(const Key('dialogConfirm')).first, warnIfMissed: false);
      await pumpFor(const Duration(seconds: 4));
      check('seller-pickup-returned', hasText('Returned to you'), 'badge changes to "Returned to you"');
      await snap('d19-returned-after');
      await closeScreen();
      await closeScreen();
    });

    await guard('seller-delivery-failed', () async {
      await openSellerOrder(oDeliveryFailed);
      final btn = find.byKey(const Key('reportDeliveryFailed'));
      check('seller-delivery-failed', await waitFor(btn), '"Delivery failed" button on an own delivery on its way');
      await tap(btn, after: const Duration(seconds: 2));
      await tester.tap(find.byKey(const Key('formSheetSubmit')), warnIfMissed: false);
      await pumpFor(const Duration(seconds: 1));
      check('seller-delivery-failed', hasText('Required') || hasText('At least 3'), 'empty reason is refused');
      await typeIn('reason', 'Nobody home');
      await typeIn('note', 'Tried at 4pm');
      await snap('d20-delivery-failed-sheet');
      await submitSheet();
      check('seller-delivery-failed', hasText('Delivery attempt failed') && hasText('Nobody home'), 'the attempt is listed in the follow-up card');
      await snap('d21-delivery-failed-after');
      await closeScreen();
      await closeScreen();
    });

    await guard('seller-delivered-tab', () async {
      Get.toNamed(Routes.sellerOrders);
      await pumpFor(const Duration(seconds: 4));
      final c = Get.find<SellerOrdersController>();
      c.setTab(OrdersTab.delivered);
      await pumpFor(const Duration(seconds: 4));
      await snap('d22-seller-delivered-tab');
      check('seller-delivered-tab', c.selectedTab.value == OrdersTab.delivered && !c.loadFailed.value, 'seller "Delivered" tab loads (${c.counts['delivered']} on the server count)');
      await closeScreen();
    });

    await guard('seller-checklist-kyc', () async {
      Get.offAllNamed(Routes.sellerHome);
      await pumpFor(const Duration(seconds: 5));
      final h = Get.find<SellerHomeController>();
      await h.loadSummary();
      await pumpFor(const Duration(seconds: 3));
      final s = h.summary.value;
      final kyc = s?.steps.where((x) => x.key == 'kyc').toList() ?? [];
      check('seller-checklist-kyc', kyc.isNotEmpty, 'checklist has a KYC step (${kyc.isEmpty ? 'missing' : '${kyc.first.label} / done=${kyc.first.done} / detail=${kyc.first.detail}'})');
      final card = find.byKey(const Key('dashboardChecklist'));
      await scrollTo(card);
      check('seller-checklist-kyc', card.evaluate().isNotEmpty, 'checklist card is on the dashboard');
      check('seller-checklist-kyc', hasText('Verify your identity'), 'KYC step label is rendered');
      await snap('d23-seller-checklist');
    });

    // ══ BUYER AGAIN: the pickup code the seller's "ready" created ═══════════
    await guard('buyer-pickup-code', () async {
      await AuthController.to.logout();
      await pumpFor(const Duration(seconds: 2));
      await signIn(_buyerEmail, _buyerPassword, seller: false);
      final oc = await buyerOrders();
      await openTracking(oc, oPickupReady);
      final code = find.byKey(const Key('pickupCode'));
      check('buyer-pickup-code', await waitFor(code), 'collection code card shows on the pickup order');
      final digits = code.evaluate().isEmpty ? '' : tester.widget<Text>(find.descendant(of: code, matching: find.byType(Text)).first).data ?? '';
      check('buyer-pickup-code', RegExp(r'^\d{6}$').hasMatch(digits.replaceAll(RegExp(r'[^0-9]'), '')), 'the code has 6 digits');
      check('buyer-pickup-code', hasText('Your parcel is ready to collect') && hasText('Collect before'), 'ready text and collect-before date');
      check('buyer-pickup-code', find.byKey(const Key('confirmReceived')).evaluate().isEmpty, 'no "I received it" for a pickup order');
      await snap('d24-buyer-pickup-code');
      await closeScreen();
      await openTracking(oc, oPickupReturned);
      check('buyer-pickup-code', hasText('This parcel went back to the seller'), 'returned pickup parcel says it went back to the seller');
      await snap('d25-buyer-pickup-returned');
    });

    expect(failed, 0, reason: '$failed checks failed');
  });
}
