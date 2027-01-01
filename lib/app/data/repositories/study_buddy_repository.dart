import 'package:book_store_app/app/network/api_constaints.dart';
import 'package:book_store_app/app/network/api_error.dart';
import 'package:book_store_app/app/network/base_client.dart';
import 'package:dio/dio.dart';

/// One message in a Study Buddy chat.
class StudyTurn {
  const StudyTurn(this.role, this.content);
  final String role; // 'user' or 'assistant'
  final String content;
  bool get isUser => role == 'user';
  Map<String, String> toJson() => {'role': role, 'content': content};
}

/// Chat with the Study Buddy about a resource the learner owns.
class StudyBuddyRepository {
  StudyBuddyRepository({BaseClient? client}) : _client = client ?? BaseClient();
  final BaseClient _client;

  /// The most turns sent to the server (it trims to 12 as well).
  static const int maxTurns = 12;

  /// POST /api/ai/study-buddy/:idOrSlug. Returns the reply text; throws a message to show.
  Future<String> ask(String idOrSlug, List<StudyTurn> history) async {
    final turns = history.length > maxTurns ? history.sublist(history.length - maxTurns) : history;
    try {
      final r = await _client.post(
        ApiConstants.studyBuddy(idOrSlug),
        data: {'messages': turns.map((t) => t.toJson()).toList()},
        requiresAuth: true,
        receiveTimeout: const Duration(seconds: 60),
      );
      final d = r.data is Map ? (r.data as Map)['data'] : null;
      final reply = d is Map ? '${d['reply'] ?? ''}'.trim() : '';
      if (reply.isEmpty) throw 'The Study Buddy had no answer. Please try again.';
      return reply;
    } on DioException catch (e) {
      throw friendlyError(e);
    }
  }

  /// A message for the learner from a failed call.
  static String friendlyError(DioException e) {
    final code = e.response?.statusCode;
    final fromServer = ApiError.fromDio(e);
    if (code == 403) return fromServer ?? 'The Study Buddy is available once you have bought this resource.';
    if (code == 429) {
      // Our own limits send an errorCode and a readable message; the per-minute throttle sends "ThrottlerException: ...".
      final body = e.response?.data;
      final ours = body is Map && body['errorCode'] != null;
      return (ours ? fromServer : null) ?? 'Too many messages. Please wait a moment and try again.';
    }
    if (code == 503) return 'The Study Buddy is resting right now. Please try again later.';
    return fromServer ?? 'Could not reach the Study Buddy. Check your internet and try again.';
  }
}
