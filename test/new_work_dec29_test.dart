import 'package:book_store_app/app/data/repositories/buyer_reports_repository.dart';
import 'package:book_store_app/app/data/repositories/following_repository.dart';
import 'package:book_store_app/app/data/repositories/learner_engage_repository.dart';
import 'package:book_store_app/app/modules/course_player/widgets/course_engage_card.dart';
import 'package:book_store_app/app/modules/following/views/following_view.dart';
import 'package:book_store_app/app/modules/product_details/widgets/report_sheet.dart';
import 'package:book_store_app/app/modules/seller_course/views/course_announcements_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

class _Engage extends LearnerEngageRepository {
  final notesList = <CourseNote>[];
  final asked = <String>[];
  int? lastAt;

  @override
  Future<List<CourseAnnouncement>> announcements(String slug) async => [CourseAnnouncement(id: 'a1', message: 'Exam moved to Friday')];

  @override
  Future<List<CourseNote>> notes(String slug, String lessonId) async => List.of(notesList);

  @override
  Future<CourseNote> addNote(String slug, String lessonId, String text, {int? atSeconds}) async {
    lastAt = atSeconds;
    final n = CourseNote(id: 'n${notesList.length}', text: text, atSeconds: atSeconds);
    notesList.add(n);
    return n;
  }

  @override
  Future<void> deleteNote(String slug, String noteId) async => notesList.removeWhere((n) => n.id == noteId);

  @override
  Future<List<LessonQuestion>> questions(String slug, String lessonId) async => [
        const LessonQuestion(id: 'q1', question: 'Why is the sky blue?', answer: 'Rayleigh scattering'),
        LessonQuestion(id: 'q2', question: 'Is there a quiz tomorrow?', isMine: true),
      ];

  @override
  Future<String> ask(String slug, String lessonId, String question) async {
    asked.add(question);
    return 'Question sent';
  }
}

class _Reports extends BuyerReportsRepository {
  String? reason, note, kind;
  @override
  Future<String> reportProduct(String productId, {required String reason, required String note}) async {
    this.reason = reason;
    this.note = note;
    kind = 'product';
    return 'Thanks';
  }

  @override
  Future<String> reportFileProblem(String productId, {required String reason, required String note}) async {
    this.reason = reason;
    this.note = note;
    kind = 'file';
    return 'Thanks';
  }
}

class _Following extends FollowingRepository {
  _Following(this.pages);
  final List<FollowingPage> pages;
  @override
  Future<FollowingPage> page(int page, {int limit = 20}) async => pages[page - 1];
}

/// The gold button's sheen repeats forever, so pumpAndSettle would never settle.
Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 10; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

/// Lets a toast's 2 s timer finish before the test ends.
Future<void> _drainToast(WidgetTester t) => t.pump(const Duration(seconds: 3));

Future<void> _pumpApp(WidgetTester t, Widget home) async {
  await t.pumpWidget(GetMaterialApp(home: Scaffold(body: SingleChildScrollView(child: home))));
  await t.pump();
}

void main() {
  test('learner models parse the API rows', () {
    final n = CourseNote.fromJson({'_id': 'n', 'text': 'Remember', 'atSeconds': 83.4});
    expect(n.atSeconds, 83);
    expect(CourseNote.clock(83), '1:23');
    expect(CourseNote.clock(3725), '1:02:05');
    final q = LessonQuestion.fromJson({'_id': 'q', 'question': 'Why?', 'answer': '  ', 'askerName': '', 'isMine': true});
    expect(q.answered, isFalse);
    expect(q.askerName, 'A learner');
    expect(q.isMine, isTrue);
  });

  test('a followed store reads its newest listing', () {
    final s = FollowedStore.fromJson({
      'storeId': 's1',
      'name': 'Aqsa Books',
      'slug': 'aqsa',
      'productCount': 12,
      'latestProduct': {'name': 'Grade 5 Maths', 'createdAt': '2026-12-20T00:00:00Z'},
    });
    expect(s.productCount, 12);
    expect(s.latestProduct, 'Grade 5 Maths');
    expect(s.latestProductAt, isNotNull);
    expect(FollowedStore.fromJson({'storeId': 's2', 'name': 'X'}).latestProduct, isNull);
  });

  testWidgets('notes are saved with the playback position and can be deleted', (t) async {
    final repo = _Engage();
    await _pumpApp(t, CourseEngageCard(slug: 'c', lessonId: 'l1', repository: repo, positionSeconds: () => 95));
    await t.tap(find.byKey(const Key('courseNotes')));
    await _settle(t);
    await t.enterText(find.byKey(const Key('noteField')), 'Check the formula');
    await t.tap(find.byKey(const Key('noteSave')));
    await _settle(t);
    expect(repo.lastAt, 95);
    expect(find.text('Check the formula'), findsOneWidget);
    expect(find.text('1:35'), findsOneWidget);
    await t.tap(find.byKey(const Key('deleteNote_n0')));
    await _settle(t);
    expect(find.text('Check the formula'), findsNothing);
  });

  testWidgets('ask the teacher refuses a one-word question and sends a real one', (t) async {
    final repo = _Engage();
    await _pumpApp(t, CourseEngageCard(slug: 'c', lessonId: 'l1', repository: repo));
    await t.tap(find.byKey(const Key('courseAsk')));
    await _settle(t);
    expect(find.text('Rayleigh scattering'), findsOneWidget);
    expect(find.text('Waiting for the teacher'), findsOneWidget);
    await t.enterText(find.byKey(const Key('askField')), 'Why?');
    await t.tap(find.byKey(const Key('askSend')));
    await t.pump();
    expect(repo.asked, isEmpty);
    await t.enterText(find.byKey(const Key('askField')), 'Can you explain step two?');
    await t.tap(find.byKey(const Key('askSend')));
    await _settle(t);
    expect(repo.asked, ['Can you explain step two?']);
    await _drainToast(t);
  });

  testWidgets('report sheet needs 10 characters, then sends the chosen reason', (t) async {
    final repo = _Reports();
    await _pumpApp(t, ReportSheet(productId: 'p1', repository: repo));
    await t.tap(find.byKey(const Key('reportReason_wrong_content')));
    await t.pump();
    await t.enterText(find.byKey(const Key('reportNote')), 'too short');
    await t.tap(find.byKey(const Key('reportSend')));
    await t.pump();
    expect(repo.kind, isNull);
    await t.enterText(find.byKey(const Key('reportNote')), '  The answers   are wrong on page 3  ');
    await t.tap(find.byKey(const Key('reportSend')));
    await t.pump(const Duration(milliseconds: 200));
    expect(repo.kind, 'product');
    expect(repo.reason, 'wrong_content');
    expect(repo.note, 'The answers are wrong on page 3');
    await _drainToast(t);
  });

  testWidgets('file problem uses the file reasons', (t) async {
    final repo = _Reports();
    await _pumpApp(t, ReportSheet(productId: 'p1', fileProblem: true, repository: repo));
    await t.enterText(find.byKey(const Key('reportNote')), 'The PDF will not open at all');
    await t.tap(find.byKey(const Key('reportSend')));
    await t.pump(const Duration(milliseconds: 200));
    expect(repo.kind, 'file');
    expect(repo.reason, 'file_wont_open');
    await _drainToast(t);
  });

  testWidgets('following list shows stores and says so when there are none', (t) async {
    final one = FollowingPage(items: const [FollowedStore(storeId: 's1', name: 'Aqsa Books', productCount: 3)], page: 1, totalPages: 1);
    await t.pumpWidget(GetMaterialApp(home: FollowingView(repository: _Following([one]))));
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const Key('followed_s1')), findsOneWidget);
    await t.pumpWidget(GetMaterialApp(home: FollowingView(key: UniqueKey(), repository: _Following([const FollowingPage(items: [], page: 1, totalPages: 1)]))));
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
    expect(find.text('You are not following any store yet'), findsOneWidget);
  });

  testWidgets('seller posts and deletes an announcement', (t) async {
    final repo = _Ann();
    await t.pumpWidget(GetMaterialApp(home: CourseAnnouncementsView(productId: 'p1', storeId: 's1', repository: repo)));
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const Key('announcement_a1')), findsOneWidget);
    await t.tap(find.byKey(const Key('deleteAnnouncement_a1')));
    await t.pump(const Duration(milliseconds: 100));
    expect(repo.removed, ['a1']);
    expect(find.byKey(const Key('announcement_a1')), findsNothing);
  });
}

class _Ann extends CourseAnnouncementsRepository {
  final removed = <String>[];
  @override
  Future<List<CourseAnnouncement>> list(String storeId, String productId) async => [CourseAnnouncement(id: 'a1', message: 'Hello class', notified: true)];
  @override
  Future<void> remove(String storeId, String productId, String id) async => removed.add(id);
}
