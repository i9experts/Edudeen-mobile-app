// ignore_for_file: avoid_print
// iOS-simulator flows for practice, institute / invoice, broken-file refunds and the splash guard. LOCAL API only.
import 'dart:convert';
import 'dart:io';

import 'package:book_store_app/app/bottom_bar/controllers/bottom_navbar_controller.dart';
import 'package:book_store_app/app/modules/auth/controller/auth_controller.dart';
import 'package:book_store_app/app/modules/myorders/widgets/my_order_card.dart';
import 'package:book_store_app/app/modules/seller_products/controllers/seller_products_controller.dart';
import 'package:book_store_app/app/network/api_constaints.dart';
import 'package:book_store_app/app/routes/app_pages.dart';
import 'package:book_store_app/main.dart' as app;
import 'package:book_store_app/shared_prefrences/app_prefrences.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _buyerPassword = String.fromEnvironment('SEED_BUYER_PASSWORD');
const _sellerPassword = String.fromEnvironment('SEED_DEMO_SELLER_PASSWORD');
const _ids = String.fromEnvironment('SEED_IDS_B64');

int failed = 0;
void check(String flow, bool ok, String what) {
  if (!ok) failed++;
  print('[$flow] ${ok ? 'ok' : 'FAIL'}: $what');
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('final gaps flows', (t) async {
    final ids = jsonDecode(utf8.decode(base64Decode(_ids))) as Map<String, dynamic>;
    expect(ApiConstants.baseUrl, 'http://localhost:3099');

    Future<void> pumpFor([int ms = 2000]) async {
      final end = DateTime.now().add(Duration(milliseconds: ms));
      while (DateTime.now().isBefore(end)) {
        await t.pump(const Duration(milliseconds: 100));
        // The one-time "Turn on notifications" dialog can pop up over any screen.
        final notNow = find.byKey(const Key('rationaleNotNow'));
        if (notNow.evaluate().isNotEmpty) await t.tap(notNow, warnIfMissed: false);
      }
    }

    Future<bool> waitFor(Finder f, {int seconds = 20}) async {
      final end = DateTime.now().add(Duration(seconds: seconds));
      while (f.evaluate().isEmpty) {
        if (DateTime.now().isAfter(end)) return false;
        await t.pump(const Duration(milliseconds: 200));
      }
      await t.pump(const Duration(milliseconds: 300));
      return true;
    }

    Finder key(String k) => find.byKey(Key(k));
    Finder keyStarts(String p) => find.byWidgetPredicate((w) => w.key is ValueKey<String> && (w.key as ValueKey<String>).value.startsWith(p));
    bool has(String s) => find.textContaining(s).evaluate().isNotEmpty;
    Future<void> snap(String name) async {
      final c = HttpClient();
      try {
        await (await (await c.getUrl(Uri.parse('http://127.0.0.1:3098/__shot?name=$name'))).close()).drain<void>();
      } finally {
        c.close();
      }
    }

    /// Scrolls the tallest vertical list until [f] is built, then brings it on screen.
    Future<void> scrollTo(Finder f) async {
      if (find.text('Not now').evaluate().isNotEmpty) {
        await t.tap(find.text('Not now').first, warnIfMissed: false);
        await pumpFor(800);
      }
      for (var i = 0; i < 25 && f.evaluate().isEmpty; i++) {
        final v = find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down);
        if (v.evaluate().isEmpty) break;
        var best = v.first;
        for (var j = 1; j < v.evaluate().length; j++) {
          if (t.getSize(v.at(j)).height > t.getSize(best).height) best = v.at(j);
        }
        await t.drag(best, const Offset(0, -300), warnIfMissed: false);
        await pumpFor(500);
      }
      if (f.evaluate().isNotEmpty) await Scrollable.ensureVisible(t.element(f.first), alignment: .5);
      await pumpFor(500);
    }

    Future<void> tap(Finder f, [int after = 2000]) async {
      await scrollTo(f);
      await t.tap(f.first);
      await pumpFor(after);
    }

    Future<void> hideKeyboard() async {
      FocusManager.instance.primaryFocus?.unfocus();
      await pumpFor(1000);
    }

    Future<dynamic> api(String method, String path, [Object? body]) async {
      final c = HttpClient();
      try {
        final req = await c.openUrl(method, Uri.parse('${ApiConstants.baseUrl}$path'));
        req.headers.set('authorization', 'Bearer ${await AppPreferences.getAccessTokenAsync()}');
        if (body != null) {
          req.headers.contentType = ContentType.json;
          req.write(jsonEncode(body));
        }
        final res = await req.close();
        return jsonDecode(await res.transform(utf8.decoder).join());
      } finally {
        c.close();
      }
    }

    /// One screen at a time, as a user would (popping several at once leaves GetX controllers behind).
    Future<void> home() async {
      for (var i = 0; i < 6 && Get.key.currentState!.canPop(); i++) {
        Get.back();
        await pumpFor(1000);
      }
    }

    Future<void> guard(String flow, Future<void> Function() body) async {
      try {
        await body();
      } catch (e, st) {
        check(flow, false, 'exception ${e.toString().split('\n').first}');
        print(st.toString().split('\n').take(12).join('\n'));
        await snap('error-$flow');
      }
      try {
        if (Get.isBottomSheetOpen ?? false) Get.back();
        await pumpFor(800);
        await home(); // start the next flow from the home screen
      } catch (_) {}
    }


    Future<void> signIn(String email, String password, {required bool seller}) async {
      await AppPreferences.saveIntentRole(seller ? 'seller' : 'user');
      await AuthController.to.login(email: email, password: password);
      await pumpFor(5000);
      check('login', await AppPreferences.getAccessTokenAsync() != null, '${seller ? 'seller' : 'buyer'} signed in');
    }

    String texts() => find.byType(Text).evaluate().map((e) => (e.widget as Text).data ?? '').where((s) => s.isNotEmpty).join(' | ');

    Future<void> productsScreenWorks(String flow) async {
      Get.toNamed(Routes.sellerProducts);
      await pumpFor(4000);
      final c = Get.find<SellerProductsController>();
      check(flow, !c.isClosed, 'Products controller is alive');
      await t.enterText(find.byType(EditableText).first, 'Arabic');
      await pumpFor(2500);
      await snap('$flow-products');
      c.searchController.clear();
      c.clearSearch(); // the controller is kept, so an old search would hide products later
      await pumpFor(3000);
      await hideKeyboard();
      await home();
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await prefs.setBool('has_seen_onboarding', true);
    app.main();
    final errors = <String>[];
    final oldOnError = FlutterError.onError;
    FlutterError.onError = (d) {
      errors.add(d.exceptionAsString().split('\n').first);
      print('FLUTTER-ERROR: ${d.exceptionAsString().split('\n').first}');
    };
    await t.pump();
    await waitFor(find.byType(Scaffold), seconds: 45);

    // ══ SPLASH: log in while the splash is still up ══
    await guard('splash-login', () async {
      check('splash-login', Get.currentRoute == Routes.splashScreen, 'still on the splash when login starts (route ${Get.currentRoute})');
      await signIn('demo.seller@edudeen.com', _sellerPassword, seller: true);
      await pumpFor(6000);
      check('splash-login', Get.currentRoute == Routes.sellerHome, 'on seller home after the splash delay (route ${Get.currentRoute})');
      await productsScreenWorks('splash-login');
      check('splash-login', !errors.any((e) => e.contains('disposed')), 'no disposed-controller error');
    });

    // ══ SELLER: practice editor ══
    Finder editor(int i) => key('practiceEditor_$i');
    Finder hint(int i, String h) => find.descendant(of: editor(i), matching: find.byWidgetPredicate((w) => w is TextField && w.decoration?.hintText == h));
    Future<void> openEdit() async {
      Get.toNamed(Routes.sellerProducts);
      await pumpFor(4000);
      final list = Get.find<SellerProductsController>();
      final p = list.filteredProducts.firstWhere((p) => p.id == ids['ui']);
      Get.toNamed(Routes.editSellerProduct, arguments: p);
      await pumpFor(6000);
    }

    Future<void> save() async {
      await hideKeyboard();
      await tap(find.text('Save Changes'), 1500);
      print('AFTER SAVE route=${Get.currentRoute} texts=${texts().split(' | ').where((s) => s.contains('.') || s.contains('plan')).take(8).toList()}');
      await pumpFor(5500);
      await home();
    }

    Future<void> fillFour() async {
      var i = 0;
      Future<void> add(String type, String prompt) async {
        await tap(key('addPractice_$type'), 1200);
        await type_(t, key('practicePrompt_$i'), prompt, scrollTo, pumpFor);
      }

      await add('mcq', 'How many daily prayers are there?');
      await type_(t, hint(0, 'Choice').at(0), 'Three', scrollTo, pumpFor);
      await type_(t, hint(0, 'Choice').at(1), 'Five', scrollTo, pumpFor);
      await hideKeyboard();
      await tap(key('correct_0_1'), 800);
      await type_(t, key('practiceExplain_0'), 'There are five.', scrollTo, pumpFor);
      i = 1;
      await add('short', 'Which prayer is at dawn?');
      await type_(t, hint(1, 'Answer'), 'Fajr', scrollTo, pumpFor);
      await type_(t, key('practiceExplain_1'), 'Fajr is the dawn prayer.', scrollTo, pumpFor);
      i = 2;
      await add('match', 'Match prayer and time.');
      await type_(t, hint(2, 'Left').at(0), 'Fajr', scrollTo, pumpFor);
      await type_(t, hint(2, 'Right').at(0), 'Dawn', scrollTo, pumpFor);
      await type_(t, hint(2, 'Left').at(1), 'Maghrib', scrollTo, pumpFor);
      await type_(t, hint(2, 'Right').at(1), 'Sunset', scrollTo, pumpFor);
      i = 3;
      await add('order', 'Put the prayers in order.');
      await type_(t, hint(3, 'Item').at(0), 'Fajr', scrollTo, pumpFor);
      await type_(t, hint(3, 'Item').at(1), 'Zuhr', scrollTo, pumpFor);
    }

    await guard('seller-practice-add', () async {
      await openEdit();
      await scrollTo(key('addPractice_mcq'));
      check('seller-practice-add', key('addPractice_mcq').evaluate().isNotEmpty, 'editor shown in Edit');
      await fillFour();
      await snap('p01-filled');
      await save();
      await openEdit();
      await scrollTo(editor(0));
      final readOnly = key('practiceReadOnly').evaluate().isNotEmpty;
      print('PREFILL: ${readOnly ? 'count only: ${(t.widget(key('practiceReadOnly')) as Text).data}' : 'editor prefilled'}');
      check('seller-practice-add', !readOnly && has('How many daily prayers'), 'existing questions prefilled on reopen');
      await snap('p02-reopened');
    });

    await guard('seller-practice-edit', () async {
      await openEdit();
      await scrollTo(editor(0));
      await type_(t, key('practicePrompt_0'), 'How many prayers in a day?', scrollTo, pumpFor);
      await save();
      await openEdit();
      await scrollTo(editor(0));
      check('seller-practice-edit', has('How many prayers in a day?') && has('There are five.'), 'edited prompt saved, explanation kept');
      for (var i = 0; i < 4; i++) {
        await tap(key('removePractice_0'), 800);
      }
      await save();
      await openEdit();
      await scrollTo(key('addPractice_mcq'));
      check('seller-practice-edit', editor(0).evaluate().isEmpty && key('practiceReadOnly').evaluate().isEmpty, 'cleared questions stay cleared');
      await snap('p03-cleared');
      await fillFour(); // leave them for the buyer preview
      await save();
    });
    await home();

    // ══ BUYER ══
    await AuthController.to.logout();
    await pumpFor(4000);
    await signIn('buyer@edudeen.test', _buyerPassword, seller: false);

    Future<void> openProduct(String id) async {
      Get.toNamed(Routes.productDetailsView, arguments: {'productId': id});
      await pumpFor(6000);
    }

    Future<void> match(String qid, List<String> picks) async {
      for (var i = 0; i < picks.length; i++) {
        await tap(keyStarts('match_${qid}_').at(i), 1200);
        await t.tap(find.text(picks[i]).last);
        await pumpFor(900);
      }
    }

    String qid(int n) => (keyStarts('practiceQ_').evaluate().elementAt(n).widget.key as ValueKey<String>).value.substring(10);

    Future<void> solve(String flow, {required bool full, required String mcq, required String short, required List<String> picks}) async {
      // The list is lazy: walk it question by question.
      await scrollTo(find.text(mcq));
      final q1 = qid(0);
      await tap(find.text(mcq), 800);
      await scrollTo(keyStarts('short_'));
      final q2 = (keyStarts('short_').evaluate().first.widget.key as ValueKey<String>).value.substring(6);
      await type_(t, key('short_$q2'), short, scrollTo, pumpFor);
      await hideKeyboard();
      await scrollTo(keyStarts('match_'));
      final q3 = (keyStarts('match_').evaluate().first.widget.key as ValueKey<String>).value.split('_')[1];
      await match(q3, picks);
      check(flow, q1.isNotEmpty && q2.isNotEmpty && q3.isNotEmpty, 'mcq, short and match answered');
      await snap('$flow-answered');
      await tap(key('practiceSubmit'), 5000);
      for (var i = 0; i < 6; i++) {
        await t.drag(find.byType(ListView).last, const Offset(0, 600));
        await pumpFor(300);
      }
      await scrollTo(key('practiceScore'));
      check(flow, key('practiceScore').evaluate().isNotEmpty, 'score shown');
      print('$flow SCORE: ${texts()}');
      await snap('$flow-score');
      await scrollTo(key('feedback_$q2'));
      check(flow, key('feedback_$q2').evaluate().isNotEmpty, 'explanation / answer shown under the short question');
      await snap('$flow-feedback');
      if (full) {
        await scrollTo(keyStarts('feedback_').last);
        print('$flow END: ${texts()}');
        await snap('$flow-feedback-order');
      }
    }

    await guard('practice-preview', () async {
      await openProduct('${ids['ui']}');
      await scrollTo(key('practiceButton'));
      check('practice-preview', key('practiceButton').evaluate().isNotEmpty, 'Practice button before buying');
      await snap('b01-product');
      await tap(key('practiceButton'), 4000);
      check('practice-preview', key('practicePreviewBanner').evaluate().isNotEmpty, 'preview banner');
      print('BANNER: ${texts()}');
      await solve('practice-preview', full: false, mcq: 'Five', short: 'Fajr', picks: ['Dawn', 'Sunset']);
      await home();
    });

    await guard('practice-full', () async {
      await openProduct('${ids['owned']}');
      await tap(key('practiceButton'), 4000);
      check('practice-full', key('practicePreviewBanner').evaluate().isEmpty, 'no preview banner after buying');
      // Deliberately wrong short answer to see the correction.
      await solve('practice-full', full: true, mcq: 'Alif', short: 'Jim', picks: ['Alif', 'Ba']);
      await scrollTo(keyStarts('order_'));
      await home();
      await openProduct('${ids['owned']}');
      await tap(key('practiceButton'), 4000);
      check('practice-full', key('practiceBest').evaluate().isNotEmpty, 'attempts and best score kept');
      await snap('b02-best');
      await home();
    });

    // ══ Institute + invoice ══
    Finder inst(String k) => find.descendant(of: key(k), matching: find.byType(EditableText));
    String value(Finder f) => t.widget<EditableText>(f).controller.text;

    await guard('institute', () async {
      Get.find<BottomNavController>().changeTab(4);
      await pumpFor(3000);
      await tap(find.text('School / institute details'), 4000);
      await type_(t, key('instName'), 'City Grammar School', scrollTo, pumpFor);
      await type_(t, key('instCity'), 'Karachi', scrollTo, pumpFor);
      await type_(t, key('instNtn'), '12', scrollTo, pumpFor);
      await hideKeyboard();
      await tap(key('instSave'), 3000);
      check('institute', has('NTN can have letters'), 'short NTN is rejected');
      await snap('i01-ntn-error');
      await type_(t, key('instNtn'), 'AB-12345', scrollTo, pumpFor);
      await hideKeyboard();
      await tap(key('instSave'), 5000);
      Get.back();
      await pumpFor(1500);
      await tap(find.text('School / institute details'), 4000);
      check('institute', value(inst('instName')) == 'City Grammar School' && value(inst('instNtn')) == 'AB-12345', 'saved values load again');
      await snap('i02-saved');
      await tap(key('instRemove'), 5000);
      Get.back();
      await pumpFor(1500);
      await tap(find.text('School / institute details'), 4000);
      check('institute', value(inst('instName')).isEmpty, 'removed details stay removed');
      // Save again so the invoice form has something to prefill from.
      await type_(t, key('instName'), 'City Grammar School', scrollTo, pumpFor);
      await type_(t, key('instCity'), 'Karachi', scrollTo, pumpFor);
      await hideKeyboard();
      await tap(key('instSave'), 5000);
      await home();
    });

    Future<void> openOrders() async {
      Get.toNamed(Routes.myOrdersView);
      await pumpFor(6000);
    }

    Finder card(String number) => find.ancestor(of: find.textContaining(number), matching: find.byType(MyOrderCard));

    await guard('invoice', () async {
      final o = ids['oOwned'] as Map;
      await openOrders();
      await scrollTo(find.textContaining('${o['orderNumber']}'));
      await t.tap(find.textContaining('${o['orderNumber']}').first);
      await pumpFor(4000);
      final tile = key('billTo_${o['orderId']}');
      Finder sheet() => find.descendant(of: find.byType(BottomSheet), matching: find.byType(EditableText));
      Future<Object?> billTo() async => ((await api('GET', '/api/orders/${o['orderId']}'))['data'] as Map)['billTo'];

      await tap(tile, 3000);
      check('invoice', sheet().evaluate().length == 3 && value(sheet().at(0)) == 'City Grammar School', 'form prefilled from the saved institute');
      await snap('i03-invoice-form');
      await t.enterText(sheet().at(0), 'City Grammar School North');
      await pumpFor(500);
      await hideKeyboard();
      await tap(find.descendant(of: find.byType(BottomSheet), matching: find.text('Save')), 5000);
      print('BILLTO saved: ${await billTo()}');
      check('invoice', '${await billTo()}'.contains('North'), 'billed-to saved on the order');
      await tap(tile, 3000);
      print('BILLTO reopen prefill: ${value(sheet().at(0))}');
      await t.enterText(sheet().at(0), '');
      await pumpFor(500);
      await hideKeyboard();
      await tap(find.descendant(of: find.byType(BottomSheet), matching: find.text('Save')), 5000);
      print('BILLTO cleared: ${await billTo()}');
      check('invoice', await billTo() == null, 'empty name removes billed-to');
      await home();
    });

    // ══ Broken-file refunds ══
    Future<void> openRefund(Map o, String flow) async {
      await openOrders();
      final n = '${o['orderNumber']}';
      await scrollTo(find.textContaining(n));
      final btn = find.descendant(of: card(n), matching: find.text('Request Refund'));
      check(flow, btn.evaluate().isNotEmpty, 'Request Refund button on the paid digital order');
      await tap(btn, 5000);
    }

    Finder item(Map o) => key('returnItem_${o['itemId']}');

    await guard('refund-waiting', () async {
      final o = ids['oFresh'] as Map;
      Get.toNamed(Routes.library);
      await pumpFor(6000);
      final report = find.byWidgetPredicate((w) => w is GestureDetector && w.key is ValueKey<String> && (w.key as ValueKey<String>).value.startsWith('fileProblem_') && (w.key as ValueKey<String>).value.contains('${ids['fresh']}'));
      final anyReport = keyStarts('fileProblem_');
      await scrollTo(anyReport);
      print('REPORT KEYS: ${anyReport.evaluate().map((e) => e.widget.key).toList()}');
      // Fall back to the card that shows this order number.
      final onCard = find.descendant(of: find.ancestor(of: find.textContaining('${o['orderNumber']}'), matching: find.byType(Row)).first, matching: anyReport);
      await scrollTo(find.textContaining('${o['orderNumber']}'));
      await tap(report.evaluate().isNotEmpty ? report : onCard, 3000);
      await tap(key('reportReason_file_wont_open'), 800);
      await type_(t, key('reportNote'), 'The poster file will not open at all.', scrollTo, pumpFor);
      await hideKeyboard();
      await tap(key('reportSend'), 5000);
      await snap('r01-reported');
      await home();
      await openRefund(o, 'refund-waiting');
      await scrollTo(item(o));
      final tile = t.widget<CheckboxListTile>(item(o));
      final sub = (tile.subtitle as Text).data ?? '';
      print('WAITING subtitle: $sub');
      check('refund-waiting', tile.onChanged == null, 'item is disabled during the 3 fix days');
      final at = DateTime.now().add(const Duration(days: 3));
      check('refund-waiting', sub.contains('from ${at.day} '), 'shows the date (${at.day})');
      await snap('r02-waiting');
      await home();
    });

    await guard('refund-eligible', () async {
      final o = ids['oOld'] as Map;
      await openRefund(o, 'refund-eligible');
      await scrollTo(item(o));
      final tile = t.widget<CheckboxListTile>(item(o));
      print('ELIGIBLE subtitle: ${(tile.subtitle as Text).data}');
      check('refund-eligible', tile.onChanged != null, 'item can be picked');
      await tap(item(o), 800);
      await tap(key('returnReason'), 1500);
      await t.tap(find.text('Digital file is not working').last);
      await pumpFor(1500);
      await type_(t, key('returnNote'), 'The file has not opened since I bought it and was not fixed.', scrollTo, pumpFor);
      await hideKeyboard();
      await snap('r03-form');
      await tap(key('returnSubmit'), 7000);
      for (var i = 0; i < 5; i++) {
        await t.drag(find.byType(ListView).last, const Offset(0, 600));
        await pumpFor(300);
      }
      check('refund-eligible', keyStarts('edudeenDecides_').evaluate().isNotEmpty, 'request shows "Edudeen decides"');
      await snap('r04-requested');
      await home();
    });

    // ══ Notification tap while the splash is up (simulated by navigating during the splash) ══
    await AuthController.to.logout();
    await pumpFor(4000);
    await signIn('demo.seller@edudeen.com', _sellerPassword, seller: true);

    await guard('seller-returns', () async {
      Get.toNamed(Routes.sellerReturns);
      await pumpFor(6000);
      await scrollTo(key('edudeenDecidesNote'));
      check('seller-returns', key('edudeenDecidesNote').evaluate().length == 1, 'note shown on the broken-file refund');
      check('seller-returns', find.text('Approve').evaluate().isEmpty && find.text('Reject').evaluate().isEmpty, 'no Approve / Reject');
      await snap('r05-seller-returns');
      await home();
    });

    await guard('splash-cold', () async {
      Get.offAllNamed(Routes.splashScreen);
      await pumpFor(9000);
      check('splash-cold', Get.currentRoute == Routes.sellerHome, 'untouched splash still opens seller home (route ${Get.currentRoute})');
    });

    await guard('splash-tap', () async {
      Get.offAllNamed(Routes.splashScreen);
      await pumpFor(1000);
      Get.offAllNamed(Routes.sellerHome);
      await pumpFor(1500);
      Get.toNamed(Routes.sellerProducts);
      await pumpFor(7000);
      check('splash-tap', Get.currentRoute == Routes.sellerProducts, 'splash did not navigate over the opened screen (route ${Get.currentRoute})');
      await home();
      await productsScreenWorks('splash-tap');
    });

    FlutterError.onError = oldOnError;
    print('FLUTTER ERRORS (${errors.length}): ${errors.toSet().toList()}');
    print('RESULT failed=$failed');
    expect(failed, 0);
  }, timeout: const Timeout(Duration(minutes: 20)));
}

Future<void> type_(WidgetTester t, Finder f, String text, Future<void> Function(Finder) scrollTo, Future<void> Function([int]) pumpFor) async {
  await scrollTo(f);
  final field = find.descendant(of: f, matching: find.byType(EditableText));
  final target = field.evaluate().isEmpty ? f.first : field.first;
  await t.tap(target);
  await pumpFor(500);
  await t.enterText(target, text);
  await pumpFor(600);
}
