/// The learner's study streak (GET /api/learning/streak).
class StreakDay {
  const StreakDay({required this.day, required this.count, required this.goalMet});
  final String day; // YYYY-MM-DD
  final int count;
  final bool goalMet;

  factory StreakDay.fromJson(Map j) => StreakDay(day: '${j['day']}', count: int.tryParse('${j['count']}') ?? 0, goalMet: j['goalMet'] == true);
}

class LearningStreak {
  const LearningStreak({
    required this.current,
    required this.best,
    required this.dailyGoal,
    required this.todayCount,
    required this.goalMet,
    required this.activeToday,
    required this.atRisk,
    required this.nextMilestone,
    required this.badges,
    required this.week,
  });

  final int current;
  final int best;
  final int dailyGoal;
  final int todayCount;
  final bool goalMet;
  final bool activeToday;

  /// A streak is running but nothing is done yet today.
  final bool atRisk;
  final int? nextMilestone;
  final List<int> badges;
  final List<StreakDay> week;

  /// How far today's goal is done, 0..1.
  double get goalProgress => dailyGoal <= 0 ? 0 : (todayCount / dailyGoal).clamp(0, 1).toDouble();

  /// Days still needed for the next badge (null after the last one).
  int? get daysToMilestone => nextMilestone == null ? null : nextMilestone! - current;

  factory LearningStreak.fromJson(Map j) => LearningStreak(
        current: int.tryParse('${j['current']}') ?? 0,
        best: int.tryParse('${j['best']}') ?? 0,
        dailyGoal: int.tryParse('${j['dailyGoal']}') ?? 1,
        todayCount: int.tryParse('${j['todayCount']}') ?? 0,
        goalMet: j['goalMet'] == true,
        activeToday: j['activeToday'] == true,
        atRisk: j['atRisk'] == true,
        nextMilestone: j['nextMilestone'] == null ? null : int.tryParse('${j['nextMilestone']}'),
        badges: j['badges'] is List ? (j['badges'] as List).map((e) => int.tryParse('$e') ?? 0).toList() : const [],
        week: j['week'] is List ? [for (final d in (j['week'] as List)) if (d is Map) StreakDay.fromJson(d)] : const [],
      );
}
