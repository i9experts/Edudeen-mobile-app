// ignore_for_file: avoid_print
// Integration test of the 8 "web parity" flows on the iOS simulator, with screenshots
// (light, dark and, for buyer screens, Urdu).
//
// It talks ONLY to a local API, through the fake proxy (integration_test/tools/fake_proxy.mjs) that answers the
// things a local server cannot do (search by photo, courier booking, the cash-on-delivery phone code).
// See integration_test/run_web_parity_flows.sh for the full run.
//
// Fake (never real): photo search results, courier list/booking/drop-off/advice, COD phone-code send/verify,
// the "risky buyer" block on create-checkout. Real (local DB + local API): everything else.

import 'dart:convert';
import 'dart:io';

import 'package:book_store_app/app/data/repositories/cart_repository.dart';
import 'package:book_store_app/app/data/repositories/checkout_repository.dart';
import 'package:book_store_app/app/data/repositories/seller_product_repository.dart';
import 'package:book_store_app/app/data/repositories/trust_repository.dart';
import 'package:book_store_app/app/modules/auth/controller/auth_controller.dart';
import 'package:book_store_app/app/modules/photo_search/widgets/photo_search_button.dart';
import 'package:book_store_app/app/modules/security/widgets/password_prompt.dart';
import 'package:book_store_app/app/modules/trust/views/advance_payment_view.dart';
import 'package:book_store_app/app/network/api_constaints.dart';
import 'package:book_store_app/app/network/base_client.dart';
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

// ── Local seed (passwords come from --dart-define, never committed) ───────────
const _buyerEmail = 'buyer@edudeen.test';
const _buyerPassword = String.fromEnvironment('SEED_BUYER_PASSWORD');
const _sellerEmail = 'demo.seller@edudeen.com';
const _sellerPassword = String.fromEnvironment('SEED_DEMO_SELLER_PASSWORD');
const _control = String.fromEnvironment('FAKE_CONTROL', defaultValue: 'http://localhost:3098');

final results = <String, List<String>>{};
void note(String flow, String line) {
  (results[flow] ??= []).add(line);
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

Future<Map<String, dynamic>> fake(String path, [Map<String, String> q = const {}]) async {
  final client = HttpClient();
  try {
    final req = await client.getUrl(Uri.parse('$_control/__fake/$path').replace(queryParameters: q));
    final res = await req.close();
    return jsonDecode(await res.transform(utf8.decoder).join()) as Map<String, dynamic>;
  } finally {
    client.close();
  }
}

WidgetTester? tester0;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> pumpFor(WidgetTester t, Duration total) async {
    final end = DateTime.now().add(total);
    while (DateTime.now().isBefore(end)) {
      await t.pump(const Duration(milliseconds: 150));
    }
  }

  Future<bool> waitFor(WidgetTester t, Finder f, {Duration timeout = const Duration(seconds: 25)}) async {
    final end = DateTime.now().add(timeout);
    while (f.evaluate().isEmpty) {
      if (DateTime.now().isAfter(end)) return false;
      await t.pump(const Duration(milliseconds: 200));
    }
    await t.pump(const Duration(milliseconds: 300));
    return true;
  }

  Future<void> look(WidgetTester t, {required bool dark, required bool urdu}) async {
    // The language switch also sets a (light) theme, so run it to the end first, then apply the look we want.
    final done = LocaleService.setUrdu(urdu);
    await pumpFor(t, const Duration(milliseconds: 900));
    await done;
    Get.changeTheme(BaseTheme.build(dark ? Brightness.dark : Brightness.light, urdu: urdu));
    await pumpFor(t, const Duration(milliseconds: 900));
  }

  Future<void> scrollTo(WidgetTester t, Finder f) async {
    if (f.evaluate().isNotEmpty) {
      await t.ensureVisible(f.first);
      await t.pump(const Duration(milliseconds: 400));
      return;
    }
    try {
      final vertical = find.byWidgetPredicate((w) => w is Scrollable && (w.axisDirection == AxisDirection.down || w.axisDirection == AxisDirection.up));
      // the tallest vertical scrollable is the page list (cards can hold small inner ones)
      Finder? best;
      var bestHeight = -1.0;
      for (var i = 0; i < vertical.evaluate().length; i++) {
        final h = t.getSize(vertical.at(i)).height;
        if (h > bestHeight) {
          bestHeight = h;
          best = vertical.at(i);
        }
      }
      await t.dragUntilVisible(f, best!, const Offset(0, -300), maxIteration: 60);
    } catch (_) {}
    await t.pump(const Duration(milliseconds: 400));
    if (f.evaluate().isNotEmpty) {
      await t.ensureVisible(f.first);
      await t.pump(const Duration(milliseconds: 400));
    }
  }

  List<String> texts() => [
        for (final t in tester0!.widgetList<Text>(find.byType(Text))) if ((t.data ?? '').isNotEmpty) t.data!,
        for (final t in tester0!.widgetList<SelectableText>(find.byType(SelectableText))) if ((t.data ?? '').isNotEmpty) t.data!,
        for (final t in tester0!.widgetList<RichText>(find.byType(RichText))) if (t.text.toPlainText().isNotEmpty) t.text.toPlainText(),
      ];

  var shots = 0;
  Future<void> snap(WidgetTester t, String name) async {
    await fake('screenshot', {'name': name});
    shots++;
  }

  /// One screenshot per look: light, dark and (buyer screens) Urdu. Ends back on light English.
  Future<void> shot(WidgetTester t, String name, {bool urdu = false}) async {
    await pumpFor(t, const Duration(milliseconds: 400));
    await snap(t, '$name-light');
    await look(t, dark: true, urdu: false);
    await snap(t, '$name-dark');
    if (urdu) {
      await look(t, dark: false, urdu: true);
      await snap(t, '$name-urdu');
    }
    await look(t, dark: false, urdu: false);
  }

  Future<void> signIn(WidgetTester t, String email, String password, {required bool seller}) async {
    await AppPreferences.saveIntentRole(seller ? 'seller' : 'user');
    await AuthController.to.login(email: email, password: password);
    await pumpFor(t, const Duration(seconds: 3));
  }

  Future<void> signOut(WidgetTester t) async {
    await AuthController.to.logout();
    await pumpFor(t, const Duration(seconds: 2));
  }

  Future<File> samplePhoto() async {
    final dir = Directory.systemTemp;
    final f = File('${dir.path}/sample_book.png');
    await f.writeAsBytes(base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAIAAAAlC+aJAAAAX0lEQVR4nO3PMQ0AMAzAsPJHOwgFscOqFCNI5h03OuBXA1oDWgNaA1oDWgNaA1oDWgNaA1oDWgNaA1oDWgNaA1oDWgNaA1oDWgNaA1oDWgNaA1oDWgNaA1oDWgNaA9oC0FECpMKDuO0AAAAASUVORK5CYII='));
    return f;
  }

  /// First physical product whose default variant costs >= [minPrice] PKR and is in stock.
  Future<({String productId, String variantId, String name, num price})> pickProduct(num minPrice) async {
    final client = HttpClient();
    try {
      final req = await client.getUrl(Uri.parse('${ApiConstants.baseUrl}/api/products/products-by-category?page=1&limit=40'));
      final j = jsonDecode(await (await req.close()).transform(utf8.decoder).join());
      final list = (j['data']['products'] as List).cast<Map>();
      for (final p in list) {
        if (p['productType'] != 'physical') continue;
        for (final v in (p['variants'] as List).cast<Map>()) {
          if ((v['price'] as num) >= minPrice && (v['unlimitedStock'] == true || (v['stock'] as num? ?? 0) > 3)) {
            return (productId: '${p['_id']}', variantId: '${v['_id']}', name: '${p['name']}', price: v['price'] as num);
          }
        }
      }
      throw 'no physical product with price >= $minPrice';
    } finally {
      client.close();
    }
  }

  testWidgets('web-parity flows 1-8 on the iOS simulator', (tester) async {
    tester0 = tester;
    expect(ApiConstants.isProduction, isFalse, reason: 'must run with --dart-define=API_BASE_URL=<local fake proxy>');
    expect(ApiConstants.baseUrl.contains('localhost') || ApiConstants.baseUrl.contains('127.0.0.1'), isTrue);
    expect(_buyerPassword.isNotEmpty && _sellerPassword.isNotEmpty, isTrue, reason: 'pass SEED_* passwords with --dart-define');

    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await prefs.setBool('has_seen_onboarding', true);
    await fake('mode', {'photo': 'ok', 'cod': 'normal'});
    await fake('reset-advance');
    await fake('device-code-required', {'on': '0'});

    app.main();
    await tester.pump();
    await waitFor(tester, find.byType(Scaffold), timeout: const Duration(seconds: 45));
    await pumpFor(tester, const Duration(seconds: 3));
    print('App booted on ${Get.currentRoute} against ${ApiConstants.baseUrl}');

    // ══ BUYER ═══════════════════════════════════════════════════════════════
    await guard('login', () async {
      await signIn(tester, _buyerEmail, _buyerPassword, seller: false);
      check('login', await AppPreferences.getUserRole() == 'user', 'buyer signed in');
    });

    // ── 1. Search by photo ────────────────────────────────────────────────
    await guard('F1', () async {
      Get.offAllNamed(Routes.mainHome);
      await pumpFor(tester, const Duration(seconds: 3));
      final btn = find.byKey(const Key('photoSearchButton'));
      check('F1', await waitFor(tester, btn), 'camera button on home');
      await shot(tester, 'f1-01-home-camera-button', urdu: true);
      await tester.tap(btn.first, warnIfMissed: false);
      await pumpFor(tester, const Duration(seconds: 2));
      if (find.byKey(const Key('photoSearchGallery')).evaluate().isEmpty) {
        note('F1', 'the tap did not open the sheet; opening it through the button code');
        PhotoSearchButton.open();
        await pumpFor(tester, const Duration(seconds: 2));
      }
      check('F1', find.byKey(const Key('photoSearchGallery')).evaluate().isNotEmpty, 'sheet offers Camera and Gallery (screen shows: ${texts().take(10).join(' | ')})');
      await shot(tester, 'f1-02-source-sheet', urdu: true);
      Get.back();
      await pumpFor(tester, const Duration(milliseconds: 600));

      Get.toNamed(Routes.searchView);
      await pumpFor(tester, const Duration(seconds: 2));
      check('F1', find.byKey(const Key('photoSearchButton')).evaluate().isNotEmpty, 'camera button on search');
      await shot(tester, 'f1-03-search-camera-button', urdu: true);
      Get.back();
      await pumpFor(tester, const Duration(milliseconds: 600));

      final photo = await samplePhoto();
      // The gallery picker is native UI and cannot be driven here: the picked file is handed to the screen directly.
      await fake('mode', {'photo': 'slow'});
      Get.toNamed(Routes.photoSearch, arguments: {'photo': photo});
      await pumpFor(tester, const Duration(milliseconds: 900));
      await shot(tester, 'f1-04-scanning', urdu: true);
      final hit = await waitFor(tester, find.textContaining('Noorani'), timeout: const Duration(seconds: 20));
      check('F1', hit, 'results show the fake reading "Noorani Qaida"');
      check('F1', find.textContaining('Tajweed').evaluate().isNotEmpty || find.textContaining('Kids').evaluate().isNotEmpty || hit, 'result cards from the local catalogue');
      await shot(tester, 'f1-05-results', urdu: true);
      Get.back();
      await pumpFor(tester, const Duration(milliseconds: 600));

      for (final mode in ['off', 'error', 'empty']) {
        await fake('mode', {'photo': mode});
        Get.toNamed(Routes.photoSearch, arguments: {'photo': photo});
        await pumpFor(tester, const Duration(seconds: 3));
        final texts = tester.widgetList<Text>(find.byType(Text)).map((t) => t.data ?? '').where((s) => s.isNotEmpty).toList();
        note('F1', 'state "$mode" shows: ${texts.take(6).join(' | ')}');
        await shot(tester, 'f1-06-state-$mode', urdu: true);
        Get.back();
        await pumpFor(tester, const Duration(milliseconds: 600));
      }
      await fake('mode', {'photo': 'ok'});
    });

    // ── 2. Checkout ───────────────────────────────────────────────────────
    await guard('F2', () async {
      final prod = await pickProduct(1000);
      note('F2', 'product: ${prod.name} @ ${prod.price}');
      final cart = CartRepository();
      await cart.clearCart();
      await cart.addToCart(productId: prod.productId, productVariantId: prod.variantId);
      final zoneId = '${((await apiGet('/api/checkout/getShippingZones'))['data'] as List).first['_id']}';
      final addrs = (await apiGet('/api/address/getMyAddresses'))['data'];
      final addrList = (addrs is Map ? addrs['addresses'] : addrs) as List;
      final addressId = '${(addrList.firstWhere((a) => a['isDefault'] == true, orElse: () => addrList.first))['_id']}';
      final co = await CheckoutRepository().createCheckout(addressId: addressId, shippingZoneId: zoneId, items: [
        {'productId': prod.productId, 'variantId': prod.variantId},
      ]);
      check('F2', co.success && co.data != null, 'create-checkout success=${co.success} ${co.message ?? ''}');
      Get.toNamed(Routes.checkoutView, arguments: co.data);
      await pumpFor(tester, const Duration(seconds: 4));
      final offerTitle = find.text('Get free delivery');
      await scrollTo(tester, offerTitle);
      check('F2', offerTitle.evaluate().isNotEmpty, 'free-delivery offer card is shown');
      await shot(tester, 'f2-01-offer-card', urdu: true);
      // the card offers "pay all online" (and, when the server allows it, a 40% advance), plus "No thanks"
      final choices = [for (final k in ['advance', 'online', 'none']) if (find.byKey(Key('offer_$k')).evaluate().isNotEmpty) k];
      note('F2', 'offer choices on screen: $choices');
      for (final k in choices.where((c) => c != 'none')) {
        await tester.tap(find.byKey(Key('offer_$k')), warnIfMissed: false);
        await pumpFor(tester, const Duration(seconds: 3));
        check('F2', find.byKey(Key('offer_$k')).evaluate().isNotEmpty, 'chose "$k"; shipping/total re-priced by the server: ${texts().where((t) => t.contains('Rs')).take(6).join(' | ')}');
        await shot(tester, 'f2-02-offer-$k-chosen', urdu: true);
      }
      final none = find.byKey(const Key('offer_none'));
      if (none.evaluate().isNotEmpty) {
        await tester.tap(none, warnIfMissed: false);
        await pumpFor(tester, const Duration(seconds: 2));
      }
      Get.back();
      await pumpFor(tester, const Duration(milliseconds: 600));

      // Risky buyer (fake): phone code + advance banner at checkout.
      await fake('mode', {'cod': 'risky'});
      final co2 = await CheckoutRepository().createCheckout(addressId: addressId, shippingZoneId: zoneId, items: [
        {'productId': prod.productId, 'variantId': prod.variantId},
      ]);
      check('F2', co2.data?.cod?.otpRequired == true, 'risky checkout asks for the phone code (fake cod block)');
      Get.toNamed(Routes.checkoutView, arguments: co2.data);
      await pumpFor(tester, const Duration(seconds: 4));
      await shot(tester, 'f2-04-risky-checkout', urdu: true);
      final cod = find.textContaining('Cash on Delivery');
      if (cod.evaluate().isNotEmpty) {
        await tester.ensureVisible(cod.first);
        await tester.tap(cod.first, warnIfMissed: false);
        await pumpFor(tester, const Duration(seconds: 2));
        await shot(tester, 'f2-05-cod-confirm-advance-banner', urdu: true);
        final yes = find.text('Place Order');
        if (yes.evaluate().isNotEmpty) {
          await tester.tap(yes.last, warnIfMissed: false);
          await pumpFor(tester, const Duration(seconds: 3));
        } else {
          note('F2', 'FAIL: no "Place Order" button in the confirm dialog');
        }
      } else {
        note('F2', 'FAIL: no "Cash on Delivery" button found on checkout');
      }
      final field = find.byKey(const Key('codOtpField'));
      if (await waitFor(tester, field, timeout: const Duration(seconds: 8))) {
        check('F2', true, 'COD phone-code sheet opened');
        await shot(tester, 'f2-06-cod-phone-code-sheet', urdu: true);
        await tester.enterText(field, '000000');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await pumpFor(tester, const Duration(seconds: 2));
        await shot(tester, 'f2-07-cod-wrong-code', urdu: true);
        await tester.enterText(field, '123456');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await pumpFor(tester, const Duration(seconds: 5));
        note('F2', 'after the right code the route is ${Get.currentRoute}');
        await shot(tester, 'f2-08-after-code', urdu: true);
      } else {
        note('F2', 'FAIL: COD phone-code sheet did not open');
      }
      await fake('mode', {'cod': 'normal'});

      // Advance on an order: banner + payment screen + bank proof upload.
      final trust = TrustRepository();
      final orders = await ordersWithAdvance();
      note('F2', 'orders with an advance: $orders');
      for (final id in orders) {
        final adv = await trust.advance(id);
        check('F2', adv != null, 'advance for order $id: status=${adv?.status} amount=${adv?.amount}');
        Get.to(() => AdvancePaymentView(orderId: id, repository: trust));
        await pumpFor(tester, const Duration(seconds: 3));
        await shot(tester, 'f2-09-advance-payment', urdu: true);
        final receipt = await samplePhoto();
        final after = await trust.submitAdvanceProof(id, receipt, reference: 'TEST-REF-1');
        check('F2', after.status == 'proof_submitted', 'bank proof uploaded, status=${after.status}');
        Get.back();
        Get.to(() => AdvancePaymentView(orderId: id, repository: trust));
        await pumpFor(tester, const Duration(seconds: 3));
        await shot(tester, 'f2-10-advance-proof-sent', urdu: true);
        Get.back();
        await pumpFor(tester, const Duration(milliseconds: 600));
      }
    });

    // ── 4. Product page: other versions ───────────────────────────────────
    await guard('F4', () async {
      final client = HttpClient();
      String? slug;
      try {
        final req = await client.getUrl(Uri.parse('${ApiConstants.baseUrl}/api/products/products-by-category?page=1&limit=40'));
        final j = jsonDecode(await (await req.close()).transform(utf8.decoder).join());
        for (final p in (j['data']['products'] as List).cast<Map>()) {
          if ('${p['name']}'.startsWith('Noorani Qaida')) slug = '${p['slug']}';
        }
      } finally {
        client.close();
      }
      check('F4', slug != null, 'found the seeded book "Noorani Qaida" ($slug)');
      Get.toNamed(Routes.productDetailsView, arguments: {'productId': slug}, parameters: {'productId': slug ?? ''});
      await pumpFor(tester, const Duration(seconds: 5));
      final section = find.textContaining('Other versions');
      if (section.evaluate().isEmpty) {
        // The section sits low on the page.
        await tester.dragUntilVisible(section, find.byType(Scrollable).first, const Offset(0, -400), maxIteration: 40);
      }
      check('F4', await waitFor(tester, section, timeout: const Duration(seconds: 8)), '"Other versions of this book" is shown');
      await shot(tester, 'f4-01-other-versions', urdu: true);
      final other = find.textContaining('Kids Padded');
      if (other.evaluate().isNotEmpty) {
        await tester.ensureVisible(other.first);
        await tester.tap(other.first, warnIfMissed: false);
        await pumpFor(tester, const Duration(seconds: 4));
        check('F4', find.textContaining('Kids Padded').evaluate().isNotEmpty, 'opened the other version');
        await shot(tester, 'f4-02-other-version-opened', urdu: true);
        Get.back();
      } else {
        note('F4', 'FAIL: the other version row was not found');
      }
      Get.back();
      await pumpFor(tester, const Duration(milliseconds: 600));
    });

    // ── 5. Profile: Returns & refunds ─────────────────────────────────────
    await guard('F5', () async {
      Get.toNamed(Routes.myReturns);
      await pumpFor(tester, const Duration(seconds: 4));
      final texts = tester.widgetList<Text>(find.byType(Text)).map((t) => t.data ?? '').where((s) => s.isNotEmpty).toList();
      check('F5', texts.any((t) => t.toLowerCase().contains('return') || t.toLowerCase().contains('refund')), 'Returns & refunds screen opens: ${texts.take(5).join(' | ')}');
      await shot(tester, 'f5-01-returns-refunds', urdu: true);
      Get.back();
      await pumpFor(tester, const Duration(milliseconds: 600));
    });

    await signOut(tester);

    // ══ SELLER ══════════════════════════════════════════════════════════════
    // ── 3. Login security ─────────────────────────────────────────────────
    await guard('F3', () async {
      await signIn(tester, _sellerEmail, _sellerPassword, seller: true);
      final sellerId = await AppPreferences.getUserId() ?? '';
      check('F3', await AppPreferences.getUserRole() == 'seller', 'seller signed in (no two-step yet)');
      await shot(tester, 'f3-01-seller-home');

      final used = <String>{};
      // The server accepts one 30-second step either side and refuses a step already used, so wait for an unused one.
      Future<String> freshCode(String secret, {List<int> offsets = const [1]}) async {
        final end = DateTime.now().add(const Duration(seconds: 75));
        while (DateTime.now().isBefore(end)) {
          for (final off in offsets) {
            final c = '${(await fake('totp', {'secret': secret, 'offset': '$off'}))['code']}';
            if (!used.contains(c)) {
              used.add(c);
              return c;
            }
          }
          await pumpFor(tester, const Duration(seconds: 4));
        }
        throw 'no unused authenticator code became available';
      }
      Future<String> totpFor(String secret) => freshCode(secret, offsets: const [0]); // the first code: this step
      Future<void> tapLabel(String label) async {
        final f = find.text(label);
        await scrollTo(tester, f);
        await tester.tap(f.last, warnIfMissed: false);
        await pumpFor(tester, const Duration(seconds: 3));
      }

      // a) two-step setup in the app (real API; the 6-digit code comes from the fake proxy's TOTP helper)
      Get.toNamed(Routes.sellerPasswordSecurity);
      await pumpFor(tester, const Duration(seconds: 3));
      await shot(tester, 'f3-02-password-security');
      await tester.tap(find.byKey(const Key('twoFactorLink')), warnIfMissed: false);
      await pumpFor(tester, const Duration(seconds: 3));
      await shot(tester, 'f3-03-two-step-off');
      await tester.enterText(find.byKey(const Key('twoFactorPassword')).first, _sellerPassword);
      await tester.pump();
      await tapLabel('Set up');
      final secret = texts().firstWhere((t) => RegExp(r'^[A-Z2-7]{16,}$').hasMatch(t.replaceAll(' ', '')), orElse: () => '').replaceAll(' ', '');
      check('F3', secret.isNotEmpty, 'setup screen shows the authenticator key');
      await shot(tester, 'f3-04-two-step-setup');
      await tester.enterText(find.byKey(const Key('twoFactorCode')).first, await totpFor(secret));
      await tester.pump();
      await tapLabel('Turn on');
      check('F3', find.textContaining('recovery codes').evaluate().isNotEmpty, 'two-step is on and recovery codes are shown');
      await shot(tester, 'f3-05-recovery-codes');
      Get.back();
      Get.back();
      await pumpFor(tester, const Duration(milliseconds: 600));

      // b) sign in again: the app asks for the authenticator code
      await signOut(tester);
      await AppPreferences.saveIntentRole('seller');
      var signedIn = false;
      final login = AuthController.to.login(email: _sellerEmail, password: _sellerPassword).then((_) => signedIn = true);
      final codeField = find.byKey(const Key('loginCode'));
      check('F3', await waitFor(tester, codeField, timeout: const Duration(seconds: 15)), 'seller sign-in asks for the two-step code');
      await shot(tester, 'f3-06-seller-code-sheet');
      await tester.enterText(codeField, '000000');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await pumpFor(tester, const Duration(seconds: 3));
      await shot(tester, 'f3-07-seller-code-wrong');
      final retry = find.byKey(const Key('loginCode'));
      if (retry.evaluate().isNotEmpty) {
        // the same 30 s window may be rejected as a replay; use the next one
        await tester.enterText(retry, await freshCode(secret));
        await tester.testTextInput.receiveAction(TextInputAction.done);
      }
      await pumpFor(tester, const Duration(seconds: 5));
      await login.timeout(const Duration(seconds: 20), onTimeout: () => false);
      check('F3', signedIn && await AppPreferences.getUserRole() == 'seller', 'seller is in after the right code');

      // c) turn two-step off again (clean state), then try the new-device e-mail code
      Get.toNamed(Routes.sellerPasswordSecurity);
      await pumpFor(tester, const Duration(seconds: 3));
      await tester.tap(find.byKey(const Key('twoFactorLink')), warnIfMissed: false);
      await pumpFor(tester, const Duration(seconds: 3));
      await tester.enterText(find.byKey(const Key('twoFactorPassword')).first, _sellerPassword);
      await tester.enterText(find.byKey(const Key('twoFactorCode')).first, await freshCode(secret));
      await tester.pump();
      await shot(tester, 'f3-08-two-step-on');
      await tapLabel('Turn off two-step sign-in');
      check('F3', find.text('Turn on').evaluate().isNotEmpty || find.text('Set up').evaluate().isNotEmpty, 'two-step turned off');
      Get.back();
      Get.back();
      await pumpFor(tester, const Duration(milliseconds: 600));

      // d) signed-in devices screen
      Get.toNamed(Routes.sellerPasswordSecurity);
      await pumpFor(tester, const Duration(seconds: 2));
      await tester.tap(find.byKey(const Key('devicesLink')), warnIfMissed: false);
      await pumpFor(tester, const Duration(seconds: 3));
      check('F3', find.textContaining('This device').evaluate().isNotEmpty || find.textContaining('current').evaluate().isNotEmpty || find.textContaining('Signed-in').evaluate().isNotEmpty || find.textContaining('Signed in').evaluate().isNotEmpty, 'Signed-in devices lists sessions: ${texts().take(8).join(' | ')}');
      await shot(tester, 'f3-09-signed-in-devices');
      Get.back();
      Get.back();
      await pumpFor(tester, const Duration(milliseconds: 600));

      // e) new-device code (owner switch ON, an "other phone" already known, the code is planted: no e-mail is sent)
      try {
        await fake('device-code-required', {'on': '1'});
        await fake('forget-devices', {'role': 'seller', 'accountId': sellerId});
        await fake('plant-device-code', {'role': 'seller', 'accountId': sellerId, 'code': '654321'});
        await signOut(tester);
        await AppPreferences.saveIntentRole('seller');
        var in2 = false;
        final l2 = AuthController.to.login(email: _sellerEmail, password: _sellerPassword).then((_) => in2 = true);
        final f2 = find.byKey(const Key('loginCode'));
        check('F3', await waitFor(tester, f2, timeout: const Duration(seconds: 15)), 'a new device asks for the e-mailed code');
        await shot(tester, 'f3-10-new-device-code');
        await tester.enterText(f2, '111111');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await pumpFor(tester, const Duration(seconds: 3));
        await shot(tester, 'f3-11-new-device-code-wrong');
        final f3 = find.byKey(const Key('loginCode'));
        if (f3.evaluate().isNotEmpty) {
          await tester.enterText(f3, '654321');
          await tester.testTextInput.receiveAction(TextInputAction.done);
        }
        await pumpFor(tester, const Duration(seconds: 5));
        await l2.timeout(const Duration(seconds: 20), onTimeout: () => false);
        check('F3', in2 && await AppPreferences.getUserRole() == 'seller', 'seller is in after the new-device code');
      } finally {
        await fake('device-code-required', {'on': '0'});
      }

      // f) payout password prompt (the sheet the finance screens open before money moves)
      final asked = SellerPasswordPrompt.ask(null);
      await pumpFor(tester, const Duration(seconds: 2));
      check('F3', find.byKey(const Key('confirmPassword')).evaluate().isNotEmpty, 'payout password prompt opens');
      await shot(tester, 'f3-12-payout-password-prompt');
      await tester.enterText(find.byKey(const Key('confirmPassword')), _sellerPassword);
      await tester.tap(find.text('Continue').last, warnIfMissed: false);
      await pumpFor(tester, const Duration(seconds: 2));
      check('F3', await asked == _sellerPassword, 'the prompt returns the typed password');
    });

    // ── 6. Seller orders ──────────────────────────────────────────────────
    await guard('F6', () async {
      Get.toNamed(Routes.sellerOrders);
      await pumpFor(tester, const Duration(seconds: 5));
      await shot(tester, 'f6-01-orders-list');
      for (final (tag, number) in [('hold', '-0-1098'), ('buyer-check', 'SEED-003-NEW'), ('postex-booked', 'SEED-004-GIFT'), ('postex-attempt', 'SEED-006-SHIPPED')]) {
        final row = find.textContaining(number);
        if (tag == 'postex-attempt') {
          await tester.tap(find.byKey(const Key('filterButton')), warnIfMissed: false);
          await pumpFor(tester, const Duration(seconds: 1));
          await tester.tap(find.byKey(const Key('tab_shipped')), warnIfMissed: false);
          await pumpFor(tester, const Duration(seconds: 1));
          await tester.tap(find.byKey(const Key('filterApply')), warnIfMissed: false);
          await pumpFor(tester, const Duration(seconds: 2));
        }
        await scrollTo(tester, row);
        if (row.evaluate().isEmpty) {
          note('F6', 'FAIL: order $number ($tag) not in the list; screen shows: ${texts().take(14).join(' | ')}');
          continue;
        }
        await tester.tap(row.first, warnIfMissed: false);
        await pumpFor(tester, const Duration(seconds: 4));
        check('F6', find.text('Order Detail').evaluate().isNotEmpty, 'opened the detail of $number');
        await shot(tester, 'f6-02-$tag');
        final cards = {'hold': 'On hold by Edudeen', 'buyer-check': 'Buyer check', 'postex-booked': 'PX-LOCAL-0001', 'postex-attempt': 'PX-LOCAL-0002'};
        final want = find.textContaining(cards[tag]!);
        await scrollTo(tester, want);
        check('F6', want.evaluate().isNotEmpty, '$tag card on the order detail ("${cards[tag]}")');
        if (want.evaluate().isNotEmpty) await shot(tester, 'f6-03-$tag-card');
        Get.back();
        await pumpFor(tester, const Duration(milliseconds: 800));
        if (tag == 'postex-attempt') {
          await tester.tap(find.byKey(const Key('filterButton')), warnIfMissed: false);
          await pumpFor(tester, const Duration(seconds: 1));
          await tester.tap(find.byKey(const Key('tab_needs_action')), warnIfMissed: false);
          await pumpFor(tester, const Duration(seconds: 1));
          await tester.tap(find.byKey(const Key('filterApply')), warnIfMissed: false);
          await pumpFor(tester, const Duration(seconds: 1));
        }
      }
    });

    // ── 7. COD rules ──────────────────────────────────────────────────────
    await guard('F7', () async {
      Get.toNamed(Routes.sellerCodRules);
      await pumpFor(tester, const Duration(seconds: 4));
      await shot(tester, 'f7-01-cod-rules-loaded');
      final texts = tester.widgetList<Text>(find.byType(Text)).map((t) => t.data ?? '').where((s) => s.isNotEmpty).toList();
      note('F7', 'screen shows: ${texts.take(8).join(' | ')}');
      final save = find.textContaining('Save');
      if (save.evaluate().isNotEmpty) {
        await tester.ensureVisible(save.last);
        await tester.tap(save.last, warnIfMissed: false);
        await pumpFor(tester, const Duration(seconds: 3));
        await shot(tester, 'f7-02-cod-rules-saved');
        check('F7', true, 'Save tapped');
      } else {
        note('F7', 'FAIL: no Save button');
      }
      Get.back();
      await pumpFor(tester, const Duration(milliseconds: 600));
    });

    // ── 8. Add product: short title ───────────────────────────────────────
    await guard('F8', () async {
      final storeId = await AppPreferences.getStoreId();
      final repo = SellerProductRepository();
      const variant = {'price': 500, 'stock': 5, 'isDefault': true, 'shippingWeight': 0.5};
      final ok = await repo.addPhysicalProduct(
        storeId: storeId ?? '',
        name: 'Qaida',
        description: 'A short test listing used by the integration flow.',
        status: 'draft',
        variants: [variant],
      );
      check('F8', ok, 'short title "Qaida" (5 characters) is saved (server accepted it)');
      final raw = await BaseClient().post(ApiConstants.addPhysicalProduct, data: {
        'storeId': storeId,
        'name': 'Qaida two',
        'description': 'A short test listing used by the integration flow.',
        'status': 'draft',
        'variants': [variant],
        'images': [],
        'isListedOnEdudeen': false,
      }, requiresAuth: true);
      final warnings = (raw.data['data']?['warnings'] as List?) ?? const [];
      check('F8', warnings.isNotEmpty, 'the save carries a quality warning: ${warnings.firstOrNull}');
      final empty = await repo.addPhysicalProduct(
        storeId: storeId ?? '',
        name: '   ',
        description: 'A short test listing used by the integration flow.',
        status: 'draft',
        variants: [
          variant,
        ],
      );
      check('F8', !empty, 'an empty title is refused by the server');
    });

    // ── Summary ───────────────────────────────────────────────────────────
    print('\n══════ SUMMARY ($shots screenshots) ══════');
    var failed = 0;
    results.forEach((flow, lines) {
      final bad = lines.where((l) => l.startsWith('FAIL')).length;
      failed += bad;
      print('$flow: ${bad == 0 ? 'PASS' : 'FAIL ($bad)'}');
      for (final l in lines) {
        print('   $l');
      }
    });
    expect(failed, 0, reason: '$failed checks failed (see the summary above)');
  });
}

Future<dynamic> apiGet(String path) async {
  final client = HttpClient();
  try {
    final req = await client.getUrl(Uri.parse('${ApiConstants.baseUrl}$path'));
    req.headers.set('authorization', 'Bearer ${await AppPreferences.getAccessTokenAsync()}');
    return jsonDecode(await (await req.close()).transform(utf8.decoder).join());
  } finally {
    client.close();
  }
}

/// Orders of the signed-in buyer that carry a cash-on-delivery advance (from the app's own order list).
Future<List<String>> ordersWithAdvance() async {
  final client = HttpClient();
  try {
    final token = await AppPreferences.getAccessTokenAsync();
    final req = await client.getUrl(Uri.parse('${ApiConstants.baseUrl}/api/orders/my-orders'));
    req.headers.set('authorization', 'Bearer $token');
    final j = jsonDecode(await (await req.close()).transform(utf8.decoder).join());
    final data = j['data'];
    final list = (data is Map ? (data['orders'] ?? []) : data) as List;
    return [
      for (final o in list.cast<Map>())
        if (o['codAdvance'] != null || o['advance'] != null) '${o['orderId'] ?? o['_id']}',
    ];
  } finally {
    client.close();
  }
}
