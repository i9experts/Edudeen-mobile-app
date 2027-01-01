import 'package:book_store_app/app/modules/library/controllers/library_controller.dart';
import 'package:book_store_app/app/modules/library/models/library_models.dart';
import 'package:book_store_app/app/modules/library/views/library_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:intl/date_symbol_data_local.dart';

class _Loaded extends LibraryController {
  _Loaded(this.list);
  final List<LibraryFile> list;

  @override
  // ignore: must_call_super
  void onInit() {
    files.assignAll(list);
    filesState.value = LibraryLoad.ready;
  }
}

LibraryFile _file(String item, {bool paid = true, String? unavailable}) => LibraryFile(
      orderId: 'o1',
      orderNumber: 'ORD-1798786591270-0-1266',
      itemId: item,
      productId: 'p1',
      name: 'Calligraphy Practice Pack (PDF + poster)',
      storeName: 'Edudeen Demo Store',
      purchasedAt: DateTime(2027, 1, 1),
      isPaid: paid,
      unavailable: unavailable,
      fileCount: 2,
    );

void main() {
  setUpAll(() => initializeDateFormatting());
  tearDown(Get.reset);

  // 320 dp wide with large text: the narrowest phone we support.
  Future<void> pump(WidgetTester t, List<LibraryFile> files) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(320, 1400);
    t.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearAllTestValues);
    Get.put<LibraryController>(_Loaded(files));
    await t.pumpWidget(const GetMaterialApp(home: LibraryView()));
    await t.pump(const Duration(milliseconds: 400));
  }

  testWidgets('Study Buddy has its own full-width row, and nothing overflows at 320 dp', (t) async {
    await pump(t, [_file('i1')]);
    expect(t.takeException(), isNull);
    final buddy = t.getSize(find.byKey(const Key('studyBuddy_o1:i1')));
    expect(buddy.height, greaterThanOrEqualTo(44));
    // card = 320 minus the list and card padding
    expect(buddy.width, greaterThan(240));
    expect(t.getTopLeft(find.byKey(const Key('studyBuddy_o1:i1'))).dy, greaterThan(t.getBottomLeft(find.byKey(const Key('fileName_o1:i1'))).dy));
    expect(t.getSize(find.byKey(const Key('fileName_o1:i1'))).width, greaterThan(100));
  });

  testWidgets('status badges do not squeeze the name either', (t) async {
    await pump(t, [_file('i1', unavailable: 'expired'), _file('i2', paid: false)]);
    expect(t.takeException(), isNull);
    expect(find.byKey(const Key('studyBuddy_o1:i1')), findsNothing);
    expect(t.getSize(find.byKey(const Key('fileName_o1:i1'))).width, greaterThan(150));
  });
}
