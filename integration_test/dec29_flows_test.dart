// ignore_for_file: avoid_print
// iOS-simulator flows for the Dec-29 work and seller KYC. LOCAL API only.
// Passwords and seeded ids come in as --dart-define values.
import 'dart:convert';
import 'dart:io';

import 'package:book_store_app/app/bottom_bar/controllers/bottom_navbar_controller.dart';
import 'package:book_store_app/app/data/repositories/seller_kyc_repository.dart';
import 'package:book_store_app/app/data/repositories/upload_repository.dart';
import 'package:book_store_app/app/modules/add_seller_product/controllers/add_seller_product_controller.dart';
import 'package:book_store_app/app/modules/auth/controller/auth_controller.dart';
import 'package:book_store_app/app/modules/course_player/controllers/course_player_controller.dart';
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

  testWidgets('dec 29 flows', (t) async {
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

    Future<void> type(Finder f, String text) async {
      await scrollTo(f);
      final field = find.descendant(of: f, matching: find.byType(EditableText));
      final target = field.evaluate().isEmpty ? f.first : field.first;
      await t.tap(target); // after unfocus, enterText alone does not reopen the text connection
      await pumpFor(500);
      await t.enterText(target, text);
      await pumpFor(600);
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
      } catch (_) {}
    }

    Future<void> signIn(String email, String password, {required bool seller}) async {
      await AppPreferences.saveIntentRole(seller ? 'seller' : 'user');
      await AuthController.to.login(email: email, password: password);
      await pumpFor(5000);
      check('login', await AppPreferences.getAccessTokenAsync() != null, '${seller ? 'seller' : 'buyer'} signed in');
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await prefs.setBool('has_seen_onboarding', true);
    app.main();
    await t.pump();
    await waitFor(find.byType(Scaffold), seconds: 45);
    // Log in only after the splash has left: its own delayed navigation would open the seller home a
    // second time, and GetX then disposes the new screen's controllers.
    for (var i = 0; i < 300 && (Get.currentRoute.isEmpty || Get.currentRoute == Routes.splashScreen); i++) {
      await pumpFor(100);
    }
    expect(Get.currentRoute, isNot(Routes.splashScreen), reason: 'splash did not finish');
    await pumpFor(3000);

    final course = '${ids['C']}';
    final sid = '${ids['sid']}';

    // ══ SELLER ══════════════════════════════════════════════
    await signIn('demo.seller@edudeen.com', _sellerPassword, seller: true);

    await guard('seller-announcements', () async {
      Get.toNamed(Routes.sellerCourseBuilder, arguments: {'productId': course});
      check('seller-announcements', await waitFor(key('openAnnouncements')), 'course builder has the Announcements button');
      await snap('s01-course-builder');
      await tap(key('openAnnouncements'), 3000);
      check('seller-announcements', has('You have not posted any announcements'), 'empty state');
      for (final m in ['Live revision class on Friday at 5 pm.', 'This one will be deleted again.']) {
        await type(find.byType(TextField), m);
        await hideKeyboard();
        await tap(key('postAnnouncement'), 4000);
      }
      check('seller-announcements', keyStarts('announcement_').evaluate().length == 2, 'two announcements posted and listed');
      await snap('s02-announcements-posted');
      // Newest first: delete the top one.
      await tap(keyStarts('deleteAnnouncement_'), 3000);
      check('seller-announcements', keyStarts('announcement_').evaluate().length == 1 && !has('will be deleted') && has('Live revision class'), 'delete removes only that one');
      await snap('s03-announcement-deleted');
      await home();
    });

    await guard('seller-edit-product', () async {
      Future<void> openEdit() async {
        Get.toNamed(Routes.sellerProducts);
        await pumpFor(4000);
        final list = Get.find<SellerProductsController>();
        final p = list.filteredProducts.firstWhere((p) => p.id == ids['E']);
        Get.toNamed(Routes.editSellerProduct, arguments: p);
        await pumpFor(5000);
      }

      await openEdit();
      await scrollTo(key('resourceType'));
      check('seller-edit-product', key('resourceType').evaluate().isNotEmpty, 'Kind of resource shown for a digital product');
      await tap(key('resourceType'), 1500);
      await tap(find.text('Past paper').last, 1500);
      await type(key('unitField'), 'Unit 3: Fractions');
      await hideKeyboard();
      await snap('s04-edit-filled');
      await tap(find.text('Save Changes'), 6000);
      await home();
      await openEdit();
      await scrollTo(key('unitField'));
      check('seller-edit-product', has('Past paper') && has('Unit 3: Fractions'), 'edit form shows the saved values when reopened');
      await snap('s05-edit-reopened');
      await home();
    });

    await guard('seller-add-product', () async {
      Get.toNamed(Routes.addSellerProduct);
      await pumpFor(5000);
      final c = Get.find<AddSellerProductController>();
      c.selectType(ProductTypeOption.digital);
      c.goNext();
      await pumpFor(2000);
      // The file picker is a native screen the test cannot drive: upload a small file through the same repository.
      final f = File('${Directory.systemTemp.path}/dec29.pdf')..writeAsStringSync('%PDF-1.4\n1 0 obj<<>>endobj\ntrailer<<>>\n%%EOF');
      final up = (await UploadRepository().uploadPrivateFile(f))!;
      if (c.digitalFiles.isEmpty) c.addDigitalFile();
      final entry = c.digitalFiles.first;
      entry.publicId.value = '${up['publicId']}';
      entry.fileName.value = 'dec29.pdf';
      entry.fileSize.value = (up['fileSize'] as num?)?.toInt() ?? 50;
      entry.mimeType.value = 'application/pdf';
      c.nameCtrl.text = 'Dec29 Fractions Chart';
      c.productName.value = c.nameCtrl.text;
      c.descCtrl.text = 'A local test chart about fractions for the Dec 29 checks.';
      c.description.value = c.descCtrl.text;
      c.priceCtrl.text = '200';
      c.price.value = '200';
      c.setCoverStyle('flat');
      c.setClassFrom('class-1');
      c.setClassTo('class-5');
      await pumpFor(1000);
      await tap(key('resourceType'), 1500);
      await tap(find.text('Chart / poster').last, 1500);
      await type(key('unitField'), 'Chapter 2');
      await hideKeyboard();
      await snap('s06-add-filled');
      // Draft needs neither a sample file nor admin steps; it is opened and published below.
      c.publishMode.value = ProductPublishMode.draft;
      await pumpFor(800);
      await tap(find.text('Save Draft'), 7000);
      await home();
      Get.toNamed(Routes.sellerProducts);
      await pumpFor(5000);
      final list = Get.find<SellerProductsController>();
      await list.refreshData();
      await pumpFor(4000);
      check('seller-add-product', list.filteredProducts.any((p) => p.name == 'Dec29 Fractions Chart'), 'new digital product created');
      final p = list.filteredProducts.firstWhere((p) => p.name == 'Dec29 Fractions Chart');
      Get.toNamed(Routes.editSellerProduct, arguments: p);
      await pumpFor(5000);
      await scrollTo(key('unitField'));
      check('seller-add-product', has('Chart / poster') && has('Chapter 2'), 'kind and chapter saved by Add (seen in Edit)');
      await snap('s07-added-reopened');
      await home();
    });

    await guard('seller-kyc', () async {
      Get.toNamed(Routes.sellerVerification);
      check('seller-kyc', await waitFor(key('kycStatus')), 'verification screen loads');
      check('seller-kyc', has('Verify your identity'), 'not started state');
      await snap('s08-kyc-empty');
      await tap(find.text('Submit for review'), 4000);
      check('seller-kyc', !has('Under review'), 'empty form is not submitted');
      await snap('s09-kyc-still-needed');
      await home();
      // Documents go through the repository (native file picker cannot be driven).
      final png = File('${Directory.systemTemp.path}/id.png')
        ..writeAsBytesSync(base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg=='));
      for (final d in ['id_front', 'id_back', 'bank_proof']) {
        await SellerKycRepository().uploadDocument(d, png);
      }
      Get.toNamed(Routes.sellerVerification);
      await waitFor(key('kycStatus'));
      await tap(find.text('Individual'), 800);
      await tap(find.text('CNIC'), 800);
      Finder input(String hint) => find.byWidgetPredicate((w) => w is TextField && w.decoration?.hintText == hint);
      for (final e in {'Country': 'PK', 'Province / state': 'Sindh', 'City': 'Karachi', 'Street address': '12 Garden Road', 'Full name (as on ID)': 'Demo Seller', 'ID / passport number': '4200012345671', 'Account holder name': 'Demo Seller'}.entries) {
        await type(input(e.key), e.value);
      }
      await hideKeyboard();
      await scrollTo(key('kycUpload_bank_proof'));
      check('seller-kyc', has('Replace'), 'uploaded documents show as Replace');
      await snap('s10-kyc-filled');
      await tap(find.text('Submit for review'), 6000);
      for (var i = 0; i < 6; i++) {
        await t.drag(find.byType(ListView).first, const Offset(0, 500), warnIfMissed: false);
        await pumpFor(300);
      }
      check('seller-kyc', has('Under review') && key('kycSaveBar').evaluate().isEmpty, 'submitted: under review and read-only');
      await snap('s11-kyc-under-review');
      await home();
    });

    // ══ BUYER ═══════════════════════════════════════════════
    await AuthController.to.logout();
    await pumpFor(3000);
    await signIn('buyer@edudeen.test', _buyerPassword, seller: false);

    await guard('following', () async {
      Future<void> openFromProfile() async {
        await home();
        Get.find<BottomNavController>().changeTab(4);
        await pumpFor(2000);
        await tap(find.text('Stores I follow'), 4000);
      }

      await openFromProfile();
      check('following', has('You are not following any store yet'), 'Profile > Stores I follow, empty list');
      await snap('b01-following-empty');
      Get.back();
      await pumpFor(1000);
      for (final s in (ids['followStores'] as List).reversed) {
        await api('POST', '/api/store/$s/follow');
      }
      await openFromProfile();
      check('following', key('followingList').evaluate().isNotEmpty && key('followed_$sid').evaluate().isNotEmpty, 'followed stores listed, newest follow first');
      await snap('b02-following-list');
      final last = key('followed_${(ids['followStores'] as List).last}');
      for (var i = 0; i < 40 && last.evaluate().isEmpty; i++) {
        await t.drag(key('followingList'), const Offset(0, -500));
        await pumpFor(600);
      }
      check('following', last.evaluate().isNotEmpty, 'scrolling loads page 2 up to store ${(ids['followStores'] as List).length}');
      await snap('b03-following-scrolled');
      await home();
      Get.find<BottomNavController>().changeTab(0);
    });

    await guard('report-resource', () async {
      Get.toNamed(Routes.productDetailsView, arguments: {'productId': ids['E']});
      await pumpFor(6000);
      check('badges', await waitFor(key('resourceTypeBadge')), 'resource kind badge on the product page');
      check('badges', key('unitBadge').evaluate().isNotEmpty && has('Unit 3: Fractions') && has('Past paper'), 'chapter badge on the product page');
      await snap('b04-product-badges');
      await tap(key('reportResource'));
      await type(key('reportNote'), 'bad');
      await hideKeyboard();
      await tap(key('reportSend'), 1500);
      check('report-resource', has('at least 10 characters'), 'short note refused');
      await snap('b05-report-short');
      await type(key('reportNote'), 'The answers on page two are wrong.');
      await hideKeyboard();
      await tap(key('reportSend'), 1200);
      await snap('b06-report-sent');
      await pumpFor(3000);
      check('report-resource', key('reportNote').evaluate().isEmpty, 'sheet closes after a successful send');
      await home();
    });

    await guard('report-own', () async {
      Get.toNamed(Routes.productDetailsView, arguments: {'productId': ids['O']});
      await pumpFor(6000);
      await tap(key('reportResource'));
      await type(key('reportNote'), 'Reporting my own product to see the error.');
      await hideKeyboard();
      await tap(key('reportSend'), 4000);
      check('report-own', has('You cannot report your own resource'), 'server error shown in the sheet');
      await snap('b07-report-own');
      Get.back();
      await pumpFor(800);
      await home();
    });

    await guard('file-problem', () async {
      Get.toNamed(Routes.library);
      await pumpFor(5000);
      final link = key('fileProblem_${ids['F']}').evaluate().isNotEmpty ? key('fileProblem_${ids['F']}') : keyStarts('fileProblem_');
      await scrollTo(link);
      check('file-problem', link.evaluate().isNotEmpty, '"Report a file problem" in My Library');
      await snap('b08-library');
      await tap(link);
      await type(key('reportNote'), 'The PDF does not open on my phone.');
      await hideKeyboard();
      await tap(key('reportSend'), 1200);
      await snap('b09-file-problem-sent');
      await pumpFor(3000);
      check('file-problem', key('reportNote').evaluate().isEmpty, 'file problem sent, sheet closed');
      await home();
    });

    await guard('course-player', () async {
      Get.toNamed(Routes.coursePlayer, arguments: {'slug': ids['courseSlug']});
      await pumpFor(8000);
      final c = Get.find<CoursePlayerController>();
      final lessons = (ids['lessonIds'] as List).cast<String>();
      for (var i = 0; i < lessons.length; i++) {
        final n = i + 1;
        await c.openLesson(lessons[i]);
        await pumpFor(3000);
        final isVideo = i == 0;
        if (isVideo) {
          await scrollTo(key('courseNotes'));
          await c.togglePlay();
          await pumpFor(7000);
          check('lesson-$n', (c.positionSeconds() ?? 0) >= 3, 'video plays (position ${c.positionSeconds()} s)');
          await snap('b10-video-playing');
          await c.togglePlay();
          await pumpFor(800);
        }
        await tap(key('courseAnnouncements'), 3000);
        check('lesson-$n', has('Live revision class') && !has('will be deleted'), 'Announcements');
        if (i == 0) await snap('b11-announcements');
        Get.back();
        await pumpFor(1200);
        await tap(key('courseNotes'), 3000);
        final position = c.positionSeconds();
        await type(key('noteField'), 'My note for lesson $n');
        await hideKeyboard();
        await tap(key('noteSave'), 3000);
        check('lesson-$n', has('My note for lesson $n'), 'note added');
        if (isVideo) {
          final m = (position ?? 0) ~/ 60, s = ((position ?? 0) % 60).toString().padLeft(2, '0');
          check('lesson-$n', (position ?? 0) > 0 && has('$m:$s'), 'note keeps the video position $m:$s');
          await snap('b12-note-video');
        }
        await tap(keyStarts('deleteNote_'), 3000);
        check('lesson-$n', !has('My note for lesson $n'), 'note deleted');
        Get.back();
        await pumpFor(1200);
        await tap(key('courseAsk'), 3000);
        await type(key('askField'), 'Why?');
        await hideKeyboard();
        await tap(key('askSend'), 1500);
        check('lesson-$n', has('Write your question in a sentence or two'), 'one-word question refused');
        await type(key('askField'), 'Can you explain lesson $n again?');
        await hideKeyboard();
        await tap(key('askSend'), 4000);
        check('lesson-$n', has('Can you explain lesson $n again?') && has('Waiting for the teacher'), 'question sent and listed');
        if (i == 0) await snap('b13-ask-teacher');
        Get.back();
        await pumpFor(1200);
      }
      await home();
    });

    print('FAILED CHECKS: $failed');
    expect(failed, 0);
  }, timeout: const Timeout(Duration(minutes: 20)));
}
