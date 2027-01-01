import 'package:book_store_app/app/data/models/learning_streak_model.dart';
import 'package:book_store_app/app/data/repositories/learning_repository.dart';
import 'package:book_store_app/app/modules/library/widgets/streak_card.dart';
import 'package:book_store_app/app/services/product_share.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

Map<String, dynamic> _json({int current = 3, int today = 0, int goal = 2, bool atRisk = true, bool goalMet = false}) => {
      'current': current,
      'best': 7,
      'dailyGoal': goal,
      'todayCount': today,
      'goalMet': goalMet,
      'activeToday': today > 0,
      'atRisk': atRisk,
      'nextMilestone': 7,
      'badges': [3],
      'week': [
        for (var i = 0; i < 7; i++) {'day': '2027-01-0${i + 1}', 'count': i >= 4 ? 1 : 0, 'goalMet': i == 6},
      ],
    };

class _FakeLearning extends LearningRepository {
  _FakeLearning(this.data);
  Map<String, dynamic> data;
  int? savedGoal;
  int loads = 0;

  @override
  Future<LearningStreak> streak() async {
    loads++;
    return LearningStreak.fromJson(data);
  }

  @override
  Future<LearningStreak> setGoal(int goal) async {
    savedGoal = goal;
    data = {...data, 'dailyGoal': goal};
    return LearningStreak.fromJson(data);
  }
}

Widget _app(Widget child) => GetMaterialApp(home: Scaffold(body: SingleChildScrollView(child: child)));

void main() {
  group('streak model', () {
    test('parses a summary', () {
      final s = LearningStreak.fromJson(_json(today: 1));
      expect(s.current, 3);
      expect(s.week.length, 7);
      expect(s.goalProgress, .5);
      expect(s.daysToMilestone, 4);
      expect(s.badges, [3]);
    });
    test('goal progress is capped and safe', () {
      expect(LearningStreak.fromJson(_json(today: 5, goal: 2)).goalProgress, 1);
      expect(LearningStreak.fromJson({'dailyGoal': 0}).goalProgress, 0);
    });
    test('missing fields fall back to zero', () {
      final s = LearningStreak.fromJson({});
      expect(s.current, 0);
      expect(s.nextMilestone, isNull);
      expect(s.daysToMilestone, isNull);
    });
  });

  group('streak card', () {
    testWidgets('shows the streak, the nudge and next badge', (t) async {
      await t.pumpWidget(_app(StreakCard(repository: _FakeLearning(_json()))));
      await t.pump();
      await t.pump();
      expect(find.text('3 day streak'), findsOneWidget);
      expect(find.byKey(const Key('streakMessage')), findsOneWidget);
      expect(find.text('Study a little today to keep your streak.'), findsOneWidget);
      expect(find.byKey(const Key('nextBadge')), findsOneWidget);
      expect(find.byKey(const Key('streakDay_2027-01-07')), findsOneWidget);
    });

    testWidgets('celebrates a finished goal', (t) async {
      await t.pumpWidget(_app(StreakCard(repository: _FakeLearning(_json(today: 2, atRisk: false, goalMet: true)))));
      await t.pump();
      await t.pump();
      expect(find.text('Goal done for today. Well done!'), findsOneWidget);
    });

    testWidgets('changing the goal saves it', (t) async {
      final repo = _FakeLearning(_json());
      await t.pumpWidget(_app(StreakCard(repository: repo)));
      await t.pump();
      await t.pump();
      await t.tap(find.byKey(const Key('goalButton')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('goal_5')));
      await t.pumpAndSettle();
      expect(repo.savedGoal, 5);
      expect(find.text('Goal: 5'), findsOneWidget);
    });

    testWidgets('reloads when activity changes elsewhere', (t) async {
      final repo = _FakeLearning(_json());
      await t.pumpWidget(_app(StreakCard(repository: repo)));
      await t.pump();
      await t.pump();
      final before = repo.loads;
      repo.data = _json(current: 4, today: 1, atRisk: false);
      LearningRepository.notifyChanged();
      await t.pump();
      await t.pump();
      expect(repo.loads, before + 1);
      expect(find.text('4 day streak'), findsOneWidget);
    });

    testWidgets('a failed load shows nothing', (t) async {
      await t.pumpWidget(_app(StreakCard(repository: _Failing())));
      await t.pump();
      await t.pump();
      expect(find.byKey(const Key('streakCard')), findsNothing);
    });
  });

  group('product share', () {
    test('builds the public product link', () {
      expect(ProductShare.url('noorani-qaida'), 'https://www.edudeen.com/product/noorani-qaida');
      expect(ProductShare.url('a b'), 'https://www.edudeen.com/product/a%20b');
    });
    test('message holds the name and link', () {
      final m = ProductShare.message(name: 'Noorani Qaida', slug: 'noorani-qaida');
      expect(m, contains('Noorani Qaida'));
      expect(m, contains('https://www.edudeen.com/product/noorani-qaida'));
    });
    test('WhatsApp uri carries the encoded text', () {
      final u = ProductShare.whatsAppUri('Hi there & welcome');
      expect(u.scheme, 'whatsapp');
      expect(u.queryParameters['text'], 'Hi there & welcome');
    });
    test('whatsApp reports failure so the caller can fall back', () async {
      Uri? seen;
      expect(await ProductShare.whatsApp(name: 'N', slug: 's', launcher: (u) async { seen = u; return true; }), isTrue);
      expect(seen!.scheme, 'whatsapp');
      expect(await ProductShare.whatsApp(name: 'N', slug: 's', launcher: (u) async => false), isFalse);
      expect(await ProductShare.whatsApp(name: 'N', slug: 's', launcher: (u) async => throw Exception('no app')), isFalse);
    });
  });
}

class _Failing extends LearningRepository {
  @override
  Future<LearningStreak> streak() async => throw 'offline';
}
