// ignore_for_file: avoid_print
// iOS-simulator flows for pickup points, wallet payment, review video, tracking, the recommended rail and Urdu.
// Talks ONLY to the local API (through integration_test/tools/fake_proxy.mjs, used here for screenshots only).
// The review video URL in the local DB points at integration media server (127.0.0.1:3097); see run notes.
import 'dart:convert';
import 'dart:io';

import 'package:book_store_app/app/data/repositories/cart_repository.dart';
import 'package:book_store_app/app/data/repositories/checkout_repository.dart';
import 'package:book_store_app/app/data/repositories/upload_repository.dart';
import 'package:book_store_app/app/modules/auth/controller/auth_controller.dart';
import 'package:book_store_app/app/modules/checkout/controllers/checkout_controller.dart';
import 'package:book_store_app/app/modules/myorders/controllers/my_orders_controller.dart';
import 'package:book_store_app/app/modules/myorders/views/order_tracking_view.dart';
import 'package:book_store_app/app/network/api_constaints.dart';
import 'package:book_store_app/app/routes/app_pages.dart';
import 'package:book_store_app/core/i18n/locale_service.dart';
import 'package:book_store_app/core/theme/base_theme.dart';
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
const _video = String.fromEnvironment('REVIEW_MP4');

int failed = 0;
void note(String flow, String line) {
  if (line.startsWith('FAIL')) failed++;
  print('[$flow] $line');
}

void check(String flow, bool ok, String what) =>
    note(flow, ok ? 'ok: $what' : 'FAIL: $what');

Future<void> guard(String flow, Future<void> Function() body) async {
  try {
    await body();
  } catch (e, st) {
    note(flow, 'FAIL: exception $e');
    print(st.toString().split('\n').take(8).join('\n'));
  }
}

Future<dynamic> api(String path, {String method = 'GET'}) async {
  final client = HttpClient();
  try {
    final req = await client.openUrl(
      method,
      Uri.parse('${ApiConstants.baseUrl}$path'),
    );
    req.headers.set(
      'authorization',
      'Bearer ${await AppPreferences.getAccessTokenAsync()}',
    );
    return jsonDecode(await (await req.close()).transform(utf8.decoder).join());
  } finally {
    client.close();
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  late WidgetTester tester0;

  Future<void> pumpFor(WidgetTester t, Duration total) async {
    final end = DateTime.now().add(total);
    while (DateTime.now().isBefore(end)) {
      await t.pump(const Duration(milliseconds: 150));
    }
  }

  Future<bool> waitFor(
    WidgetTester t,
    Finder f, {
    Duration timeout = const Duration(seconds: 25),
  }) async {
    final end = DateTime.now().add(timeout);
    while (f.evaluate().isEmpty) {
      if (DateTime.now().isAfter(end)) return false;
      await t.pump(const Duration(milliseconds: 200));
    }
    await t.pump(const Duration(milliseconds: 300));
    return true;
  }

  Future<void> look({required bool dark, required bool urdu}) async {
    final done = LocaleService.setUrdu(urdu);
    await pumpFor(tester0, const Duration(milliseconds: 900));
    await done;
    Get.changeTheme(
      BaseTheme.build(dark ? Brightness.dark : Brightness.light, urdu: urdu),
    );
    await pumpFor(tester0, const Duration(milliseconds: 900));
  }

  Future<void> snap(String name) async {
    final c = HttpClient();
    try {
      final r = await (await c.getUrl(
        Uri.parse('$_control/__fake/screenshot?name=$name'),
      )).close();
      await r.drain();
    } finally {
      c.close();
    }
  }

  /// Light, dark and Urdu shots of the current screen; ends on light English.
  Future<void> shot(String name, {bool urdu = true, bool dark = true}) async {
    await pumpFor(tester0, const Duration(milliseconds: 400));
    await snap('$name-light');
    if (dark) {
      await look(dark: true, urdu: false);
      await snap('$name-dark');
    }
    if (urdu) {
      await look(dark: false, urdu: true);
      await snap('$name-urdu');
    }
    await look(dark: false, urdu: false);
  }

  Future<void> scrollTo(Finder f) async {
    final t = tester0;
    if (f.evaluate().isEmpty) {
      try {
        final v = find.byWidgetPredicate(
          (w) => w is Scrollable && (w.axisDirection == AxisDirection.down),
        );
        Finder? best;
        var h = -1.0;
        for (var i = 0; i < v.evaluate().length; i++) {
          final s = t.getSize(v.at(i)).height;
          if (s > h) {
            h = s;
            best = v.at(i);
          }
        }
        await t.dragUntilVisible(
          f,
          best!,
          const Offset(0, -300),
          maxIteration: 60,
        );
      } catch (_) {}
    }
    if (f.evaluate().isNotEmpty) await t.ensureVisible(f.first);
    await t.pump(const Duration(milliseconds: 400));
  }

  List<String> texts() => [
    for (final t in tester0.widgetList<Text>(find.byType(Text)))
      if ((t.data ?? '').isNotEmpty) t.data!,
  ];

  Future<void> tap(Finder f) async {
    await scrollTo(f);
    await tester0.tap(f.first, warnIfMissed: false);
    await pumpFor(tester0, const Duration(seconds: 2));
  }

  Future<void> signIn(
    String email,
    String password, {
    required bool seller,
  }) async {
    await AppPreferences.saveIntentRole(seller ? 'seller' : 'user');
    await AuthController.to.login(email: email, password: password);
    await pumpFor(tester0, const Duration(seconds: 3));
  }

  /// Makes a checkout for the first physical product >= 1000 PKR and opens it. Returns the checkout controller.
  Future<CheckoutController> openCheckout() async {
    final list =
        ((await api(
                  '/api/products/products-by-category?page=1&limit=40',
                ))['data']['products']
                as List)
            .cast<Map>();
    Map? prod;
    Map? variant;
    for (final p in list) {
      if (p['productType'] != 'physical') continue;
      for (final v in (p['variants'] as List).cast<Map>()) {
        if ((v['price'] as num) >= 1000 &&
            (v['unlimitedStock'] == true || (v['stock'] as num? ?? 0) > 3)) {
          prod ??= p;
          variant ??= v;
        }
      }
      if (prod != null) break;
    }
    final cart = CartRepository();
    await cart.clearCart();
    await cart.addToCart(
      productId: '${prod!['_id']}',
      productVariantId: '${variant!['_id']}',
    );
    final zoneId =
        '${((await api('/api/checkout/getShippingZones'))['data'] as List).first['_id']}';
    final addrs = (await api('/api/address/getMyAddresses'))['data'];
    final addrList = (addrs is Map ? addrs['addresses'] : addrs) as List;
    final addressId =
        '${(addrList.firstWhere((a) => a['isDefault'] == true, orElse: () => addrList.first))['_id']}';
    final co = await CheckoutRepository().createCheckout(
      addressId: addressId,
      shippingZoneId: zoneId,
      items: [
        {'productId': '${prod['_id']}', 'variantId': '${variant['_id']}'},
      ],
    );
    check(
      'checkout',
      co.success && co.data != null,
      'create-checkout ok for ${prod['name']} @ ${variant['price']}',
    );
    Get.toNamed(Routes.checkoutView, arguments: co.data);
    await pumpFor(tester0, const Duration(seconds: 4));
    return Get.find<CheckoutController>();
  }

  Future<void> sheetOrDialogConfirm() async {
    final yes = find.text('Place Order');
    if (await waitFor(tester0, yes, timeout: const Duration(seconds: 6))) {
      await tester0.tap(yes.last, warnIfMissed: false);
      await pumpFor(tester0, const Duration(seconds: 4));
    } else {
      note(
        'confirm',
        'FAIL: no "Place Order" confirm button; screen: ${texts().take(12).join(' | ')}',
      );
    }
  }

  testWidgets('pickup / wallet / review video flows', (tester) async {
    tester0 = tester;
    expect(ApiConstants.isProduction, isFalse);
    expect(ApiConstants.baseUrl.contains('localhost'), isTrue);
    expect(_buyerPassword.isNotEmpty && _sellerPassword.isNotEmpty, isTrue);
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await prefs.setBool('has_seen_onboarding', true);
    app.main();
    await tester.pump();
    await waitFor(
      tester,
      find.byType(Scaffold),
      timeout: const Duration(seconds: 45),
    );
    await pumpFor(tester, const Duration(seconds: 3));

    await guard('login', () async {
      await signIn(_buyerEmail, _buyerPassword, seller: false);
      check(
        'login',
        await AppPreferences.getUserRole() == 'user',
        'buyer signed in',
      );
    });

    // ── Recommended rail on home ─────────────────────────────────────────
    await guard('rail', () async {
      Get.offAllNamed(Routes.mainHome);
      await pumpFor(tester, const Duration(seconds: 4));
      final rail = find.byKey(const Key('recommendedRail'));
      await scrollTo(rail);
      check('rail', rail.evaluate().isNotEmpty, 'recommended rail is on home');
      await shot('p01-home-recommended');
    });

    // ── Wallet screen ────────────────────────────────────────────────────
    await guard('wallet', () async {
      Get.toNamed(Routes.wallet);
      await pumpFor(tester, const Duration(seconds: 4));
      final bal = find.byKey(const Key('walletBalance'));
      check(
        'wallet',
        bal.evaluate().isNotEmpty,
        'wallet balance shown: ${bal.evaluate().isEmpty ? '-' : (bal.evaluate().first.widget as Text).data}',
      );
      check(
        'wallet',
        texts().any((t) => t.contains('Credit from Edudeen')),
        'history shows "Credit from Edudeen"',
      );
      await shot('p02-wallet');
      Get.back();
      await pumpFor(tester, const Duration(milliseconds: 600));
    });

    // ── Pay with wallet (home delivery) ─────────────────────────────────
    String? walletOrderNo;
    await guard('wallet-pay', () async {
      final before =
          ((await api('/api/wallet'))['data']['balances'] as List).firstWhere(
                (b) => b['currency'] == 'PKR',
              )['balance']
              as num;
      final c = await openCheckout();
      check('wallet-pay', c.canPayWallet, 'checkout offers Pay with Wallet');
      final btn = find.byKey(const Key('payWallet'));
      await scrollTo(btn);
      await shot('p03-checkout-wallet-button');
      await tester.tap(btn, warnIfMissed: false);
      await pumpFor(tester, const Duration(seconds: 2));
      await shot('p04-wallet-confirm-dialog', dark: false);
      await sheetOrDialogConfirm();
      final after =
          ((await api('/api/wallet'))['data']['balances'] as List).firstWhere(
                (b) => b['currency'] == 'PKR',
              )['balance']
              as num;
      check(
        'wallet-pay',
        after < before,
        'wallet balance dropped $before -> $after',
      );
      final orders =
          (((await api('/api/orders/my-orders'))['data'] as Map)['orders']
                  as List)
              .cast<Map>();
      final w = orders.where((o) => o['paymentType'] == 'wallet').toList();
      check(
        'wallet-pay',
        w.isNotEmpty,
        'an order with paymentType=wallet exists (${w.map((o) => o['orderNumber']).join(', ')})',
      );
      if (w.isNotEmpty) walletOrderNo = '${w.first['orderNumber']}';
      await shot('p05-after-wallet-payment', dark: false);
    });

    // ── Pickup checkout, coupon, back to home delivery ──────────────────
    String? pickupOrderNo;
    await guard('pickup', () async {
      Get.offAllNamed(Routes.mainHome);
      await pumpFor(tester, const Duration(seconds: 2));
      final c = await openCheckout();
      check(
        'pickup',
        c.canOfferPickup,
        'pickup choice offered (${c.pickupCities.join(', ')})',
      );
      final homeShip = c.shippingCost.value;
      final homeTotal = c.total;
      await tap(find.text('Pickup point'));
      check(
        'pickup',
        find.byKey(const Key('choosePickup')).evaluate().isNotEmpty,
        '"Choose a pickup point" button shows',
      );
      await shot('p06-pickup-chooser-button');
      await tap(find.byKey(const Key('choosePickup')));
      check(
        'pickup',
        find.textContaining('Clifton').evaluate().isNotEmpty ||
            find.textContaining('TCS').evaluate().isNotEmpty,
        'picker lists points: ${texts().take(14).join(' | ')}',
      );
      await shot('p07-pickup-picker');
      final points =
          (await api('/api/pickup-points?city=Karachi'))['data'] as List;
      final id =
          '${points.firstWhere((p) => '${p['name']}'.contains('Clifton'))['_id'] ?? points.first['_id']}';
      await tester.tap(find.byKey(Key('pickup_$id')), warnIfMissed: false);
      await pumpFor(tester, const Duration(seconds: 4));
      check(
        'pickup',
        c.pickupPoint.value != null,
        'a point is chosen: ${c.pickupPoint.value?.name}',
      );
      note(
        'pickup',
        'home total=$homeTotal shipping=$homeShip -> pickup total=${c.total} shipping=${c.shippingCost.value} (fee 100 PKR expected)',
      );
      await shot('p08-pickup-selected');
      // coupon on the pickup checkout
      c.voucherController.text = 'SCHOOL10';
      // applyCouponCode closes the voucher sheet with Get.back(); give it a stand-in sheet to close.
      Get.to(() => const Scaffold(body: SizedBox()));
      await pumpFor(tester, const Duration(milliseconds: 600));
      await c.applyCouponCode();
      await pumpFor(tester, const Duration(seconds: 2));
      check(
        'pickup',
        c.hasCouponApplied && c.couponDiscountUSD.value > 0,
        'coupon SCHOOL10 applied on pickup checkout, discount=${c.couponDiscountUSD.value}',
      );
      final pickupCouponTotal = c.total;
      await shot('p09-pickup-with-coupon', dark: false);
      // back to home delivery: coupon must carry over, point cleared, delivery fee back
      await tap(find.text('Home delivery'));
      await pumpFor(tester, const Duration(seconds: 3));
      check(
        'pickup',
        c.pickupPoint.value == null,
        'pickup cleared after switching to home delivery',
      );
      check(
        'pickup',
        c.hasCouponApplied,
        'coupon still applied after switching back (${c.appliedCouponCode.value})',
      );
      note(
        'pickup',
        'pickup+coupon total=$pickupCouponTotal -> home+coupon total=${c.total}, shipping=${c.shippingCost.value}',
      );
      await shot('p10-back-to-home-delivery', dark: false);
      // place a pickup order (wallet)
      await tap(find.text('Pickup point'));
      await tap(find.byKey(const Key('choosePickup')));
      await tester.tap(find.byKey(Key('pickup_$id')), warnIfMissed: false);
      await pumpFor(tester, const Duration(seconds: 4));
      final btn = find.byKey(const Key('payWallet'));
      check(
        'pickup',
        btn.evaluate().isNotEmpty ||
            (await waitFor(tester, btn, timeout: const Duration(seconds: 3))),
        'wallet payment offered for the pickup order',
      );
      await scrollTo(btn);
      await tester.tap(btn, warnIfMissed: false);
      await pumpFor(tester, const Duration(seconds: 2));
      await sheetOrDialogConfirm();
      final orders =
          (((await api('/api/orders/my-orders'))['data'] as Map)['orders']
                  as List)
              .cast<Map>();
      final p = orders.where((o) => o['pickupPoint'] != null).toList();
      check(
        'pickup',
        p.isNotEmpty,
        'pickup order placed: ${p.map((o) => o['orderNumber']).join(', ')}',
      );
      if (p.isNotEmpty) pickupOrderNo = '${p.first['orderNumber']}';
    });

    // ── Tracking of the pickup order ────────────────────────────────────
    await guard('tracking', () async {
      final oc = Get.put(MyOrdersController());
      await oc.fetchOrders();
      final i = oc.orders.indexWhere((o) => o.orderNumber == pickupOrderNo);
      check('tracking', i >= 0, 'pickup order is in my orders');
      if (i >= 0) {
        Get.to(() => OrderTrackingView(index: i));
        await pumpFor(tester, const Duration(seconds: 3));
        final card = find.byKey(const Key('orderPickupPoint'));
        await scrollTo(card);
        check(
          'tracking',
          card.evaluate().isNotEmpty,
          '"Collect from" pickup card on tracking',
        );
        await shot('p11-tracking-pickup');
        Get.back();
        await pumpFor(tester, const Duration(milliseconds: 600));
      }
    });

    // ── Review video: upload through the real local endpoint, form, playback ──
    await guard('review', () async {
      final oc = Get.isRegistered<MyOrdersController>()
          ? Get.find<MyOrdersController>()
          : Get.put(MyOrdersController());
      await oc.fetchOrders();
      final order = oc.orders.firstWhere(
        (o) => o.orderNumber.endsWith('-0-6793'),
      );
      final item = order.allItems.firstWhere((i) => i.canReview);
      Get.toNamed(
        Routes.reviewsView,
        arguments: {'orderId': order.orderId, 'item': item},
      );
      await pumpFor(tester, const Duration(seconds: 3));
      final add = find.byKey(const Key('addReviewVideo'));
      await scrollTo(add);
      check(
        'review',
        add.evaluate().isNotEmpty,
        '"Add a video" button on the review form',
      );
      await shot('p12-review-form');
      // the native gallery picker cannot be driven; the file goes through the same upload call it would
      final up = await UploadRepository().uploadReviewVideo(File(_video));
      check(
        'review',
        up != null && up.url.isNotEmpty,
        'POST /api/upload/review-video accepted the mp4: ${up?.url}',
      );
      Get.back();
      await pumpFor(tester, const Duration(milliseconds: 600));

      // playback of a review that carries a video (seeded in the local DB, file on the local media server)
      final prod = '6b1be481c9a1a9c87c7106fb';
      Get.toNamed(
        Routes.productDetailsView,
        arguments: {'productId': prod},
        parameters: {'productId': prod},
      );
      await pumpFor(tester, const Duration(seconds: 5));
      await tap(find.text('Reviews'));
      await pumpFor(tester, const Duration(seconds: 3));
      final play = find.byIcon(Icons.play_circle_fill_rounded);
      await scrollTo(play);
      check(
        'review',
        play.evaluate().isNotEmpty,
        'review shows a video tile with play icon',
      );
      await shot('p13-review-video-tile');
      await tester.tap(play.first, warnIfMissed: false);
      await pumpFor(tester, const Duration(seconds: 5));
      check(
        'review',
        find.byIcon(Icons.videocam_off_outlined).evaluate().isEmpty,
        'video page did not fail',
      );
      await snap('p14-video-playing-a');
      await pumpFor(tester, const Duration(seconds: 2));
      await snap('p14-video-playing-b');
      Navigator.of(Get.context!).pop();
      await pumpFor(tester, const Duration(seconds: 1));
    });

    // ── Urdu pass over the pickup checkout ──────────────────────────────
    await guard('urdu', () async {
      Get.offAllNamed(Routes.mainHome);
      await pumpFor(tester, const Duration(seconds: 2));
      final c = await openCheckout();
      await tap(find.text('Pickup point'));
      await tap(find.byKey(const Key('choosePickup')));
      await look(dark: false, urdu: true);
      await snap('p15-urdu-picker');
      final texts0 = texts();
      note(
        'urdu',
        'picker screen texts (urdu): ${texts0.take(10).join(' | ')}',
      );
      await look(dark: false, urdu: false);
      Get.back();
      await pumpFor(tester, const Duration(seconds: 1));
      Get.delete<CheckoutController>(force: true);
      c.onClose();
    });

    await AuthController.to.logout();
    await pumpFor(tester, const Duration(seconds: 2));

    // ══ SELLER ═══════════════════════════════════════════════════════════
    await guard('seller', () async {
      await signIn(_sellerEmail, _sellerPassword, seller: true);
      Get.toNamed(Routes.sellerOrders);
      await pumpFor(tester, const Duration(seconds: 5));
      final badge = find.textContaining('Pickup ·');
      await scrollTo(badge);
      check(
        'seller',
        badge.evaluate().isNotEmpty,
        'pickup badge on the order card',
      );
      await shot('p16-seller-orders', urdu: false);
      final row = find.textContaining(pickupOrderNo!.split('-').last);
      await tester.tap(row.first, warnIfMissed: false);
      await pumpFor(tester, const Duration(seconds: 4));
      final card = find.text('Pickup point');
      await scrollTo(card);
      check(
        'seller',
        card.evaluate().isNotEmpty &&
            find.text('Parcel label').evaluate().isNotEmpty,
        'order detail shows "Pickup point" + "Parcel label" cards',
      );
      await shot('p17-seller-order-detail', urdu: false);
    });
    print('walletOrder=$walletOrderNo pickupOrder=$pickupOrderNo');
    expect(failed, 0, reason: '$failed checks failed');
  });
}
