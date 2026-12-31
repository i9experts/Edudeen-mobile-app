import 'package:book_store_app/app/data/models/practice_models.dart';
import 'package:book_store_app/app/data/models/refund_request_model.dart';
import 'package:book_store_app/app/data/repositories/institute_repository.dart';
import 'package:book_store_app/app/data/repositories/practice_repository.dart';
import 'package:book_store_app/app/modules/category/models/product_model.dart';
import 'package:book_store_app/app/modules/institute/views/institute_view.dart';
import 'package:book_store_app/app/modules/myorders/models/my_order_model.dart';
import 'package:book_store_app/app/modules/practice/views/practice_view.dart';
import 'package:book_store_app/app/modules/seller/models/practice_draft.dart';
import 'package:book_store_app/app/modules/seller/widgets/practice_editor_section.dart';
import 'package:book_store_app/app/modules/seller_returns/models/seller_return_item.dart';
import 'package:book_store_app/core/design/luxe_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

Map<String, dynamic> _set({String access = 'full'}) => {
      'productId': 'p1',
      'name': 'Class 5 Science',
      'access': access,
      'total': 4,
      'previewCount': 3,
      'bestPercent': 75,
      'attempts': 2,
      'questions': [
        {'id': 'q1', 'type': 'mcq', 'prompt': 'Water is?', 'choices': ['Solid', 'Liquid']},
        {'id': 'q2', 'type': 'short', 'prompt': 'Symbol of water'},
        {'id': 'q3', 'type': 'match', 'prompt': 'Match', 'lefts': ['Water', 'Salt'], 'rights': ['NaCl', 'H2O']},
        {'id': 'q4', 'type': 'order', 'prompt': 'Order', 'items': ['B', 'A']},
      ],
    };

class _FakePractice extends PracticeRepository {
  _FakePractice(this.set);
  final Map<String, dynamic> set;
  PracticeAnswers? sent;

  @override
  Future<PracticeSet> load(String idOrSlug) async => PracticeSet.fromJson(set);

  @override
  Future<PracticeResult> submit(String idOrSlug, PracticeAnswers answers) async {
    sent = answers;
    return PracticeResult.fromJson({
      'correct': 1,
      'total': 4,
      'percent': 25,
      'saved': true,
      'results': [
        {'id': 'q1', 'correct': true, 'correctAnswer': 'Liquid'},
        {'id': 'q2', 'correct': false, 'correctAnswer': 'H2O', 'explanation': 'Two hydrogen, one oxygen'},
      ],
    });
  }
}

class _FakeInstitute extends InstituteRepository {
  InstituteInfo? saved;
  bool removed = false;
  @override
  Future<InstituteInfo?> load() async => const InstituteInfo(name: 'City School', city: 'Karachi', ntn: '1234567');
  @override
  Future<void> save(InstituteInfo? info) async {
    if (info == null) removed = true;
    saved = info;
  }
}

Widget _app(Widget home) => GetMaterialApp(home: home);

/// Tall phone screen so the whole (lazy) list is built and every button can be tapped.
void _tall(WidgetTester t) {
  t.view.physicalSize = const Size(800, 2400);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

/// Let a toast finish so its timer and animation do not leak into the next test.
Future<void> _drainToast(WidgetTester t) async {
  for (var i = 0; i < 12; i++) {
    await t.pump(const Duration(milliseconds: 500));
  }
}

void main() {
  group('practice models', () {
    test('set parses access, questions and best score', () {
      final s = PracticeSet.fromJson(_set());
      expect(s.access, PracticeAccess.full);
      expect(s.questions.map((q) => q.type), [PracticeType.mcq, PracticeType.short, PracticeType.match, PracticeType.order]);
      expect(s.bestPercent, 75);
      expect(s.canStart, isTrue);
    });
    test('preview and none access', () {
      expect(PracticeSet.fromJson(_set(access: 'preview')).isPreview, isTrue);
      final none = PracticeSet.fromJson({..._set(access: 'none'), 'questions': []});
      expect(none.canStart, isFalse);
    });
    test('unknown question types are skipped', () {
      final s = PracticeSet.fromJson({..._set(), 'questions': [{'id': 'x', 'type': 'essay', 'prompt': '?'}]});
      expect(s.questions, isEmpty);
    });
    test('result lookup and pairs text', () {
      final r = PracticeResult.fromJson({'correct': 0, 'total': 1, 'percent': 0, 'results': [{'id': 'q', 'correct': false, 'correctPairs': [{'left': 'a', 'right': 'b'}]}]});
      expect(r.resultFor('q')!.correctPairs.single, contains('b'));
      expect(r.resultFor('zzz'), isNull);
    });
    test('product reads the practice summary', () {
      final base = <String, dynamic>{'_id': 'p', 'name': 'n', 'slug': 's'};
      expect(ProductModel.fromJson({...base, 'practice': {'count': 5, 'previewCount': 2}}).practiceCount, 5);
      expect(ProductModel.fromJson(base).hasPractice, isFalse);
    });
  });

  group('institute rules', () {
    test('requires a name and checks the NTN', () {
      expect(InstituteRules.validate(name: 'A'), isNotNull);
      expect(InstituteRules.validate(name: 'City School'), isNull);
      expect(InstituteRules.validate(name: 'City School', ntn: '12'), isNotNull);
      expect(InstituteRules.validate(name: 'City School', ntn: '1234567-8'), isNull);
      expect(InstituteRules.validate(name: 'City <b>'), isNotNull);
    });
  });

  group('refund file problem', () {
    test('options parse eligibility and date', () {
      final o = FileRefundOption.fromJson({'itemId': 'i', 'sellerOrderId': 's', 'eligible': false, 'availableAt': '2026-12-31T10:00:00Z'});
      expect(o.eligible, isFalse);
      expect(o.availableAt, isNotNull);
    });
    test('seller list row knows Edudeen decides', () {
      final base = {'requestId': 'r', 'source': 'refund', 'status': 'pending'};
      expect(SellerReturnItem.fromJson({...base, 'edudeenDecides': true}).edudeenDecides, isTrue);
      expect(SellerReturnItem.fromJson(base).edudeenDecides, isFalse);
    });
  });

  group('seller practice draft', () {
    test('mcq keeps the right answer when blank rows are dropped', () {
      final q = PracticeQuestionDraft(type: PracticeType.mcq, prompt: 'Q', choices: ['', 'A', '', 'B'], answerIndex: 3);
      final j = q.toJson();
      expect(j['choices'], ['A', 'B']);
      expect(j['answerIndex'], 1);
      expect(q.validate(1), isNull);
    });
    test('validation messages', () {
      expect(PracticeQuestionDraft(prompt: '').validate(1), contains('write the question'));
      expect(PracticeQuestionDraft(prompt: 'Q', choices: ['A', 'a']).validate(1), contains('different'));
      expect(PracticeQuestionDraft(type: PracticeType.short, prompt: 'Q', accepted: ['']).validate(2), contains('accepted'));
      expect(PracticeQuestionDraft(type: PracticeType.match, prompt: 'Q', lefts: ['a', 'b'], rights: ['x', '']).validate(1), contains('pairs'));
      expect(PracticeQuestionDraft(type: PracticeType.order, prompt: 'Q', items: ['a', '']).validate(1), contains('items'));
    });
    test('empty draft clears, filled draft keeps preview count within 0-5', () {
      expect(PracticeDraft().toJson(), isNull);
      final d = PracticeDraft(questions: [PracticeQuestionDraft(type: PracticeType.short, prompt: 'Q', accepted: ['x'])], previewCount: 9);
      expect(d.toJson()!['previewCount'], 5);
      expect(d.validate(), isNull);
    });
    test('draft loads from the seller product and ignores count-only summaries', () {
      expect(PracticeDraft.fromProduct({'count': 3, 'previewCount': 2}), isNull);
      final d = PracticeDraft.fromProduct({'previewCount': 2, 'questions': [{'_id': 'a', 'type': 'order', 'prompt': 'P', 'items': ['1', '2', '3']}]})!;
      expect(d.questions.single.items, ['1', '2', '3']);
      expect(d.questions.single.id, 'a');
    });
    test('31 questions are refused', () {
      final d = PracticeDraft(questions: List.generate(31, (_) => PracticeQuestionDraft(prompt: 'Q', choices: ['A', 'B'])));
      expect(d.validate(), contains('30'));
    });
  });

  group('digital refund entry', () {
    OrderModel order({bool paid = true, String type = 'digital', double price = 300, String itemStatus = 'pending'}) => OrderModel.fromJson({
          'orderId': 'o1',
          'isPaid': paid,
          'stores': [
            {
              'storeId': 's1',
              'status': 'pending',
              'items': [
                {'itemId': 'i1', 'type': type, 'totalPrice': price, 'status': itemStatus}
              ],
            }
          ],
        });

    test('a paid digital order can ask for a refund although its package stays pending', () {
      expect(order().canRequestReturn, isTrue);
    });

    test('unpaid, free, refunded and undelivered physical lines cannot', () {
      expect(order(paid: false).canRequestReturn, isFalse);
      expect(order(price: 0).canRequestReturn, isFalse);
      expect(order(itemStatus: 'refunded').canRequestReturn, isFalse);
      expect(order(type: 'physical').canRequestReturn, isFalse);
    });
  });

  group('practice screen', () {
    testWidgets('answers all four kinds and shows the result', (t) async {
      _tall(t);
      final repo = _FakePractice(_set());
      await t.pumpWidget(_app(PracticeView(idOrSlug: 'p1', repository: repo)));
      await t.pump();
      await t.pump();
      expect(find.byKey(const Key('practiceBest')), findsOneWidget);
      final submit = find.byKey(const Key('practiceSubmit'));
      await t.ensureVisible(submit);
      expect(t.widget<LuxeButton>(submit).onPressed, isNull);

      await t.tap(find.byKey(const Key('mcq_q1_1')));
      await t.enterText(find.byKey(const Key('short_q2')), 'H2O');
      for (final k in ['match_q3_0', 'match_q3_1']) {
        await t.ensureVisible(find.byKey(Key(k)));
        await t.tap(find.byKey(Key(k)));
        await t.pump();
        await t.tap(find.text(k.endsWith('0') ? 'H2O' : 'NaCl').last);
        await t.pump();
      }
      await t.ensureVisible(find.byKey(const Key('orderDown_q4_0')));
      await t.tap(find.byKey(const Key('orderDown_q4_0')));
      await t.pump();

      await t.ensureVisible(submit);
      await t.tap(submit);
      await t.pump();
      await t.pump();
      expect(repo.sent!['q1'], 1);
      expect(repo.sent!['q2'], 'H2O');
      expect(repo.sent!['q3'], ['H2O', 'NaCl']);
      expect(repo.sent!['q4'], ['A', 'B']);
      expect(find.byKey(const Key('practiceScore')), findsOneWidget);
      expect(find.byKey(const Key('feedback_q2')), findsOneWidget);
      expect(find.byKey(const Key('practiceRetry'), skipOffstage: false), findsOneWidget);
    });

    testWidgets('preview banner for a visitor who has not bought it', (t) async {
      await t.pumpWidget(_app(PracticeView(idOrSlug: 'p1', repository: _FakePractice(_set(access: 'preview')))));
      await t.pump();
      await t.pump();
      expect(find.byKey(const Key('practicePreviewBanner')), findsOneWidget);
      expect(find.byKey(const Key('practiceBest')), findsNothing);
    });
  });

  group('institute screen', () {
    testWidgets('loads saved details, validates and removes', (t) async {
      _tall(t);
      final repo = _FakeInstitute();
      await t.pumpWidget(_app(InstituteView(repository: repo)));
      await t.pump();
      await t.pump();
      expect(find.text('City School'), findsOneWidget);

      await t.enterText(find.byKey(const Key('instNtn')), '12');
      await t.tap(find.byKey(const Key('instSave')));
      await t.pump();
      expect(repo.saved, isNull);

      await t.enterText(find.byKey(const Key('instNtn')), 'AB-12345');
      await t.tap(find.byKey(const Key('instSave')));
      await t.pump();
      await t.pump();
      expect(repo.saved!.name, 'City School');
      expect(repo.saved!.ntn, 'AB-12345');
      await _drainToast(t);

      await t.tap(find.byKey(const Key('instRemove')));
      await t.pump();
      await t.pump();
      expect(repo.removed, isTrue);
      await _drainToast(t);
    });
  });

  group('seller editor', () {
    testWidgets('a choice field keeps focus when the screen rebuilds', (t) async {
      final d = PracticeDraft(questions: [PracticeQuestionDraft()]);
      late StateSetter rebuild;
      await t.pumpWidget(_app(Scaffold(body: SingleChildScrollView(child: StatefulBuilder(builder: (c, s) {
        rebuild = s;
        return PracticeEditorSection(draft: d, onChanged: () {});
      })))));
      final choice = find.byType(EditableText).at(1);
      await t.tap(choice);
      await t.pump();
      rebuild(() {});
      await t.pump();
      expect(t.widget<EditableText>(choice).focusNode.hasFocus, isTrue);
    });

    testWidgets('adds a question and marks the correct choice', (t) async {
      final d = PracticeDraft();
      var changes = 0;
      await t.pumpWidget(_app(Scaffold(body: SingleChildScrollView(child: PracticeEditorSection(draft: d, onChanged: () => changes++)))));
      await t.tap(find.byKey(const Key('addPractice_mcq')));
      await t.pump();
      expect(d.questions.length, 1);
      await t.enterText(find.byKey(const Key('practicePrompt_0')), 'What is 2+2?');
      expect(d.questions.first.prompt, 'What is 2+2?');
      await t.tap(find.byKey(const Key('correct_0_1')));
      await t.pump();
      expect(d.questions.first.answerIndex, 1);
      await t.tap(find.byKey(const Key('removePractice_0')));
      await t.pump();
      expect(d.questions, isEmpty);
      expect(changes, greaterThan(2));
    });
  });
}
