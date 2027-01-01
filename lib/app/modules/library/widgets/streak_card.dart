import 'package:book_store_app/app/data/models/learning_streak_model.dart';
import 'package:book_store_app/app/data/repositories/learning_repository.dart';
import 'package:book_store_app/shared_prefrences/app_prefrences.dart';
import 'package:book_store_app/core/design/luxe.dart';
import 'package:book_store_app/core/design/luxe_commerce.dart';
import 'package:book_store_app/core/design/luxe_overlays.dart';
import 'package:book_store_app/core/design/luxe_widgets.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Study streak, today's goal and the last 7 days. Sits at the top of My Library for signed-in learners.
/// A failed load shows nothing (the library itself still works).
class StreakCard extends StatefulWidget {
  const StreakCard({super.key, this.repository});
  final LearningRepository? repository;

  @override
  State<StreakCard> createState() => _StreakCardState();
}

class _StreakCardState extends State<StreakCard> {
  late final LearningRepository _repo = widget.repository ?? LearningRepository();
  LearningStreak? _s;

  @override
  void initState() {
    super.initState();
    LearningRepository.changed.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    LearningRepository.changed.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    try {
      if (widget.repository == null && !await AppPreferences.isLoggedIn()) return; // guests have no streak
      final s = await _repo.streak();
      if (mounted) setState(() => _s = s);
    } catch (_) {
      // Keep the last value (or nothing).
    }
  }

  Future<void> _pickGoal() async {
    final s = _s;
    if (s == null) return;
    final chosen = await LuxeSheet.show<int>(
      title: 'Daily goal'.tr,
      child: _GoalPicker(current: s.dailyGoal),
    );
    if (chosen == null || chosen == s.dailyGoal) return;
    try {
      final n = await _repo.setGoal(chosen);
      if (mounted) setState(() => _s = n);
    } catch (e) {
      Get.snackbar('', e is String ? e : 'Could not save your goal.'.tr);
    }
  }

  String _message(LearningStreak s) {
    if (s.goalMet) return "Goal done for today. Well done!".tr;
    if (s.atRisk) return 'Study a little today to keep your streak.'.tr;
    if (s.current == 0) return 'Finish a practice or a lesson to start your streak.'.tr;
    return "${s.todayCount} / ${s.dailyGoal} ${'today'.tr}";
  }

  @override
  Widget build(BuildContext context) {
    final s = _s;
    if (s == null) return const SizedBox.shrink();
    final cs = Theme.of(context).colorScheme;
    final toNext = s.daysToMilestone;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(20, 0, 20, 12),
      child: LuxeSurface(
        key: const Key('streakCard'),
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(Icons.local_fire_department_rounded, color: s.current > 0 ? Luxe.gold : cs.onSurfaceVariant, size: 30),
            const SizedBox(width: 8),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${s.current} ${'day streak'.tr}', key: const Key('streakCount'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                Text(_message(s), key: const Key('streakMessage'), style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
              ]),
            ),
            TextButton(key: const Key('goalButton'), style: TextButton.styleFrom(minimumSize: const Size(48, 48)), onPressed: _pickGoal, child: Text('${'Goal'.tr}: ${s.dailyGoal}')),
          ]),
          const SizedBox(height: 8),
          LinearProgressIndicator(value: s.goalProgress, minHeight: 6, borderRadius: BorderRadius.circular(6), backgroundColor: cs.surfaceContainerHighest, color: Luxe.gold),
          const SizedBox(height: 10),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [for (final d in s.week) _Dot(day: d)]),
          if (toNext != null && toNext > 0)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text('$toNext ${'more days to your'.tr} ${s.nextMilestone}-${'day badge'.tr}', key: const Key('nextBadge'), style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
            ),
          if (s.badges.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Wrap(spacing: 6, runSpacing: 4, children: [for (final b in s.badges) LuxeBadge('$b ${'days'.tr}', tone: LuxeTone.gold, icon: Icons.emoji_events_outlined)]),
            ),
        ]),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.day});
  final StreakDay day;

  static const _letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final date = DateTime.tryParse(day.day);
    final active = day.count > 0;
    return Column(children: [
      Container(
        key: Key('streakDay_${day.day}'),
        width: 26,
        height: 26,
        decoration: BoxDecoration(shape: BoxShape.circle, color: day.goalMet ? Luxe.gold : (active ? Luxe.gold.withValues(alpha: .35) : cs.surfaceContainerHighest)),
        child: active ? const Icon(Icons.check_rounded, size: 16, color: Colors.white) : null,
      ),
      const SizedBox(height: 3),
      Text(date == null ? '' : _letters[date.weekday - 1], style: TextStyle(fontSize: 10, color: cs.onSurfaceVariant)),
    ]);
  }
}

class _GoalPicker extends StatelessWidget {
  const _GoalPicker({required this.current});
  final int current;

  @override
  Widget build(BuildContext context) {
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('How many practice runs or lessons do you want to finish each day?'.tr),
      const SizedBox(height: 12),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final n in [1, 2, 3, 4, 5, 7, 10]) LuxeChip(key: Key('goal_$n'), label: '$n', selected: n == current, onTap: () => Get.back(result: n)),
      ]),
      const SizedBox(height: 12),
    ]);
  }
}
