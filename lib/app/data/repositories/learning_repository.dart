import 'package:book_store_app/app/data/models/learning_streak_model.dart';
import 'package:book_store_app/app/network/api_constaints.dart';
import 'package:book_store_app/app/network/api_error.dart';
import 'package:book_store_app/app/network/base_client.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

/// Study streak and daily goal.
class LearningRepository {
  LearningRepository({BaseClient? client}) : _client = client ?? BaseClient();
  final BaseClient _client;

  /// Bumped after a practice run or a finished lesson so an open streak card reloads.
  static final ValueNotifier<int> changed = ValueNotifier<int>(0);
  static void notifyChanged() => changed.value++;

  /// GET /api/learning/streak. Throws a message to show.
  Future<LearningStreak> streak() async {
    try {
      final r = await _client.get(ApiConstants.learningStreak, requiresAuth: true);
      final d = r.data is Map ? (r.data as Map)['data'] : null;
      if (d is! Map) throw 'Could not load your streak.';
      return LearningStreak.fromJson(d);
    } on DioException catch (e) {
      throw ApiError.fromDio(e) ?? 'Could not load your streak.';
    }
  }

  /// PUT /api/learning/goal (1 to 10 a day). Returns the new summary.
  Future<LearningStreak> setGoal(int goal) async {
    try {
      final r = await _client.put(ApiConstants.learningGoal, data: {'dailyGoal': goal}, requiresAuth: true);
      final d = r.data is Map ? (r.data as Map)['data'] : null;
      if (d is! Map) throw 'Could not save your goal.';
      return LearningStreak.fromJson(d);
    } on DioException catch (e) {
      throw ApiError.fromDio(e) ?? 'Could not save your goal.';
    }
  }
}
