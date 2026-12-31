import 'package:book_store_app/app/data/models/practice_models.dart';
import 'package:book_store_app/app/network/api_constaints.dart';
import 'package:book_store_app/app/network/api_error.dart';
import 'package:book_store_app/app/network/base_client.dart';
import 'package:dio/dio.dart';

/// Answers go as: mcq -> choice index (int), short -> text, match -> right text per left (in order),
/// order -> the items in the learner's order.
typedef PracticeAnswers = Map<String, Object>;

class PracticeRepository {
  PracticeRepository({BaseClient? client}) : _client = client ?? BaseClient();
  final BaseClient _client;

  /// GET /api/practice/:idOrSlug (signed in or not: a guest gets the free preview).
  Future<PracticeSet> load(String idOrSlug) async {
    try {
      final r = await _client.get(ApiConstants.practice(idOrSlug), requiresAuth: true);
      final d = r.data is Map ? (r.data as Map)['data'] : null;
      if (d is! Map) throw 'Practice is not available.';
      return PracticeSet.fromJson(d);
    } on DioException catch (e) {
      throw ApiError.fromDio(e) ?? 'Could not load the practice.';
    }
  }

  /// POST /api/practice/:idOrSlug/submit
  Future<PracticeResult> submit(String idOrSlug, PracticeAnswers answers) async {
    try {
      final r = await _client.post(ApiConstants.practiceSubmit(idOrSlug), data: {'answers': answers}, requiresAuth: true);
      final d = r.data is Map ? (r.data as Map)['data'] : null;
      if (d is! Map) throw 'Could not check your answers.';
      return PracticeResult.fromJson(d);
    } on DioException catch (e) {
      throw ApiError.fromDio(e) ?? 'Could not check your answers.';
    }
  }
}
