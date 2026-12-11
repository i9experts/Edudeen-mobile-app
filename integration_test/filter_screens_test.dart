// ignore_for_file: avoid_print
// Visits every screen that uses the new LuxeFilterBar (buyer + seller) on the iOS simulator against the LOCAL API
// and takes screenshots: light, dark and Urdu, with the filter sheet closed and open. Collects Flutter errors
// (overflows, exceptions) per screen. Run it with integration_test/run_filter_screens.sh.

import 'dart:io';

import 'package:book_store_app/app/modules/auth/controller/auth_controller.dart';
import 'package:book_store_app/app/routes/app_pages.dart';
import 'package:book_store_app/core/i18n/locale_service.dart';
import 'package:book_store_app/core/theme/base_theme.dart';
import 'package:book_store_app/main.dart' as app;
import 'package:book_store_app/app/network/api_constaints.dart';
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
const _control = String.fromEnvironment(
  'FAKE_CONTROL',
  defaultValue: 'http://localhost:3098',
);

final problems = <String>[];
String current = '-';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  FlutterError.onError = (d) {
    final msg = d.exceptionAsString().split('\n').first;
    problems.add('[$current] $msg');
    print('FLUTTER-ERROR [$current] $msg');
  };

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

  Future<void> look(
    WidgetTester t, {
    required bool dark,
    required bool urdu,
  }) async {
    final done = LocaleService.setUrdu(urdu);
    await pumpFor(t, const Duration(milliseconds: 900));
    await done;
    Get.changeTheme(
      BaseTheme.build(dark ? Brightness.dark : Brightness.light, urdu: urdu),
    );
    await pumpFor(t, const Duration(milliseconds: 900));
  }

  Future<void> snap(String name) async {
    final client = HttpClient();
    try {
      final req = await client.getUrl(
        Uri.parse(
          '$_control/__fake/screenshot',
        ).replace(queryParameters: {'name': name}),
      );
      await (await req.close()).drain<void>();
    } finally {
      client.close();
    }
  }

  Future<void> threeLooks(WidgetTester t, String name) async {
    await pumpFor(t, const Duration(milliseconds: 400));
    await snap('$name-light');
    await look(t, dark: true, urdu: false);
    await snap('$name-dark');
    await look(t, dark: false, urdu: true);
    await snap('$name-urdu');
    await look(t, dark: false, urdu: false);
  }

  Future<void> visit(
    WidgetTester t,
    String route,
    String name, {
    Object? arguments,
  }) async {
    current = name;
    final before = problems.length;
    try {
      Get.offAllNamed(Routes.mainHome);
      await pumpFor(t, const Duration(seconds: 1));
      Get.toNamed(route, arguments: arguments);
      await pumpFor(t, const Duration(seconds: 4));
      var hasFilter = await waitFor(
        t,
        find.byKey(const Key('filterButton')),
        timeout: const Duration(seconds: 6),
      );
      if (!hasFilter) {
        // the bar can sit below the fold of a lazy list: scroll the page until it is built
        try {
          await t.dragUntilVisible(
            find.byKey(const Key('filterButton')),
            find.byType(Scrollable).first,
            const Offset(0, -300),
            maxIteration: 40,
          );
        } catch (_) {}
        await pumpFor(t, const Duration(milliseconds: 500));
        hasFilter = find.byKey(const Key('filterButton')).evaluate().isNotEmpty;
      }
      print('[$name] filter button present: $hasFilter');
      await threeLooks(t, '$name-1-screen');
      if (hasFilter) {
        await t.tap(
          find.byKey(const Key('filterButton')).first,
          warnIfMissed: false,
        );
        await pumpFor(t, const Duration(seconds: 1));
        final open = find.byKey(const Key('filterApply')).evaluate().isNotEmpty;
        print('[$name] sheet opened: $open');
        if (!open) problems.add('[$name] filter sheet did not open');
        await threeLooks(t, '$name-2-sheet');
        if (open) {
          Get.back();
          await pumpFor(t, const Duration(milliseconds: 800));
        }
      } else {
        problems.add('[$name] no filterButton found');
      }
    } catch (e) {
      problems.add('[$name] exception $e');
      print('[$name] exception $e');
    }
    print('[$name] ${problems.length - before} problem(s)');
  }

  testWidgets('every filter screen: light, dark, Urdu, sheet open', (
    tester,
  ) async {
    expect(
      ApiConstants.isProduction,
      isFalse,
      reason: 'run with --dart-define=API_BASE_URL=<local API>',
    );
    expect(
      ApiConstants.baseUrl.contains('localhost') ||
          ApiConstants.baseUrl.contains('127.0.0.1'),
      isTrue,
    );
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

    // ── Buyer ──
    await AppPreferences.saveIntentRole('user');
    await AuthController.to.login(email: _buyerEmail, password: _buyerPassword);
    await pumpFor(tester, const Duration(seconds: 3));
    await visit(tester, Routes.storesView, 'buyer-stores');
    await visit(tester, Routes.faqListView, 'buyer-faq');
    await visit(tester, Routes.notifications, 'buyer-notifications');
    await visit(tester, Routes.myOrdersView, 'buyer-my-orders');
    await visit(tester, Routes.messagesView, 'buyer-messages');
    await AuthController.to.logout();
    await pumpFor(tester, const Duration(seconds: 2));

    // ── Seller ──
    await AppPreferences.saveIntentRole('seller');
    await AuthController.to.login(
      email: _sellerEmail,
      password: _sellerPassword,
    );
    await pumpFor(tester, const Duration(seconds: 3));
    await visit(tester, Routes.sellerOrders, 'seller-orders');
    await visit(tester, Routes.sellerProducts, 'seller-products');
    await visit(tester, Routes.sellerAnalytics, 'seller-analytics');
    await visit(tester, Routes.sellerFinance, 'seller-finance');
    await visit(tester, Routes.sellerReturns, 'seller-returns');
    await visit(tester, Routes.sellerActivityLog, 'seller-activity-log');
    await visit(tester, Routes.sellerCoupons, 'seller-coupons');
    await visit(tester, Routes.sellerLoyalty, 'seller-loyalty');
    await visit(tester, Routes.sellerStudents, 'seller-students');
    await visit(tester, Routes.sellerMessages, 'seller-messages');
    await visit(tester, Routes.aiStudioHistory, 'seller-ai-studio-history');

    print('\n===== SUMMARY =====');
    if (problems.isEmpty) print('no problems');
    for (final p in problems) {
      print('PROBLEM $p');
    }
  });
}
