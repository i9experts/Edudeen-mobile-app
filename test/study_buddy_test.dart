import 'package:book_store_app/app/data/repositories/study_buddy_repository.dart';
import 'package:book_store_app/app/modules/study_buddy/views/study_buddy_view.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide Response;

class _FakeRepo extends StudyBuddyRepository {
  _FakeRepo(this.answers);
  final List<Object> answers; // String = reply, anything else = thrown message
  final List<List<StudyTurn>> calls = [];

  @override
  Future<String> ask(String idOrSlug, List<StudyTurn> history) async {
    calls.add(List.of(history));
    final a = answers.removeAt(0);
    if (a is String) return a;
    throw 'Network down';
  }
}

Widget _host(_FakeRepo r) => GetMaterialApp(home: StudyBuddyView(idOrSlug: 'p1', title: 'Class 5 Science', repository: r));

void main() {
  testWidgets('shows the intro, a chip sends a question and the reply appears', (t) async {
    final r = _FakeRepo(['Plants make food from sunlight.']);
    await t.pumpWidget(_host(r));
    expect(find.text('Class 5 Science'), findsOneWidget);
    await t.tap(find.byKey(const Key('studyChip_0')));
    await t.pumpAndSettle();
    expect(r.calls.single.single.content, 'Summarize this resource in 5 points');
    expect(find.text('Plants make food from sunlight.'), findsOneWidget);
  });

  testWidgets('typed messages send the whole conversation so far', (t) async {
    final r = _FakeRepo(['A', 'B']);
    await t.pumpWidget(_host(r));
    await t.enterText(find.byKey(const Key('studyInput')), 'What is a cell?');
    await t.tap(find.byKey(const Key('studySend')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('studyInput')), 'Give an example');
    await t.tap(find.byKey(const Key('studySend')));
    await t.pumpAndSettle();
    expect(r.calls.last.map((x) => x.role).toList(), ['user', 'assistant', 'user']);
    expect(find.text('B'), findsOneWidget);
  });

  testWidgets('a failure shows the message and Try again resends the same question once', (t) async {
    final r = _FakeRepo([Object(), 'Second try worked']);
    await t.pumpWidget(_host(r));
    await t.enterText(find.byKey(const Key('studyInput')), 'Hello');
    await t.tap(find.byKey(const Key('studySend')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('studyError')), findsOneWidget);
    await t.tap(find.byKey(const Key('studyRetry')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('studyError')), findsNothing);
    expect(find.text('Second try worked'), findsOneWidget);
    expect(r.calls.last.where((x) => x.isUser).length, 1);
  });

  test('a throttle reply never shows the raw exception text, our daily limit does show', () {
    DioException fail(int code, Map body) {
      final o = RequestOptions(path: '/x');
      return DioException(requestOptions: o, response: Response(requestOptions: o, statusCode: code, data: body));
    }

    expect(StudyBuddyRepository.friendlyError(fail(429, {'statusCode': 429, 'message': 'ThrottlerException: Too Many Requests'})), 'Too many messages. Please wait a moment and try again.');
    expect(StudyBuddyRepository.friendlyError(fail(429, {'errorCode': 'STUDY_DAILY_LIMIT', 'message': 'Come back tomorrow.'})), 'Come back tomorrow.');
  });

  test('history sent to the server is capped', () {
    final turns = List.generate(30, (i) => StudyTurn(i.isEven ? 'user' : 'assistant', 'm$i'));
    final cut = turns.sublist(turns.length - StudyBuddyRepository.maxTurns);
    expect(cut.length, 12);
    expect(StudyTurn('user', 'x').toJson(), {'role': 'user', 'content': 'x'});
  });
}
