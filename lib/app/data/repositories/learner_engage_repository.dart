import 'package:book_store_app/app/network/api_constaints.dart';
import 'package:book_store_app/app/network/api_error.dart';
import 'package:book_store_app/app/network/base_client.dart';
import 'package:dio/dio.dart';

DateTime? _time(dynamic v) => v == null ? null : DateTime.tryParse('$v')?.toLocal();

/// A teacher announcement to the enrolled learners.
class CourseAnnouncement {
  const CourseAnnouncement({required this.id, required this.message, this.createdAt, this.notified = false});
  final String id;
  final String message;
  final DateTime? createdAt;

  /// Seller list only: learners were told by notification.
  final bool notified;

  factory CourseAnnouncement.fromJson(Map j) =>
      CourseAnnouncement(id: '${j['_id'] ?? ''}', message: '${j['message'] ?? ''}', createdAt: _time(j['createdAt']), notified: j['notified'] == true);
}

/// A learner's private note on a lesson; [atSeconds] is the video / audio position, if any.
class CourseNote {
  const CourseNote({required this.id, required this.text, this.atSeconds, this.createdAt});
  final String id;
  final String text;
  final int? atSeconds;
  final DateTime? createdAt;

  factory CourseNote.fromJson(Map j) => CourseNote(
        id: '${j['_id'] ?? ''}',
        text: '${j['text'] ?? ''}',
        atSeconds: j['atSeconds'] is num ? (j['atSeconds'] as num).round() : null,
        createdAt: _time(j['createdAt']),
      );

  /// 83 -> 1:23, 3725 -> 1:02:05.
  static String clock(int s) {
    final h = s ~/ 3600, m = (s % 3600) ~/ 60, sec = s % 60;
    final two = sec.toString().padLeft(2, '0');
    return h > 0 ? '$h:${m.toString().padLeft(2, '0')}:$two' : '$m:$two';
  }
}

/// A question on one lesson: answered ones are public, unanswered ones only for the asker.
class LessonQuestion {
  const LessonQuestion({required this.id, required this.question, this.answer, this.askerName = 'A learner', this.isMine = false, this.createdAt});
  final String id;
  final String question;
  final String? answer;
  final String askerName;
  final bool isMine;
  final DateTime? createdAt;

  bool get answered => (answer ?? '').trim().isNotEmpty;

  factory LessonQuestion.fromJson(Map j) {
    final a = j['answer']?.toString().trim();
    return LessonQuestion(
      id: '${j['_id'] ?? ''}',
      question: '${j['question'] ?? ''}',
      answer: (a == null || a.isEmpty) ? null : a,
      askerName: (j['askerName']?.toString().trim().isNotEmpty ?? false) ? '${j['askerName']}' : 'A learner',
      isMine: j['isMine'] == true,
      createdAt: _time(j['createdAt']),
    );
  }
}

/// Learner side of a course (docs: announcements, notes, ask the teacher). Writes throw a message to show.
class LearnerEngageRepository {
  LearnerEngageRepository({BaseClient? client}) : _client = client ?? BaseClient();
  final BaseClient _client;

  List<Map> _rows(Response r) {
    final d = (r.data as Map)['data'];
    return d is List ? [for (final e in d) if (e is Map) e] : const [];
  }

  Future<List<CourseAnnouncement>> announcements(String slug) async =>
      [for (final j in _rows(await _client.get(ApiConstants.courseAnnouncements(slug), requiresAuth: true))) CourseAnnouncement.fromJson(j)];

  Future<List<CourseNote>> notes(String slug, String lessonId) async =>
      [for (final j in _rows(await _client.get(ApiConstants.courseLessonNotes(slug, lessonId), requiresAuth: true))) CourseNote.fromJson(j)];

  Future<CourseNote> addNote(String slug, String lessonId, String text, {int? atSeconds}) async {
    try {
      final r = await _client.post(
        ApiConstants.courseLessonNotes(slug, lessonId),
        data: {'text': text, if (atSeconds != null) 'atSeconds': atSeconds},
        requiresAuth: true,
      );
      return CourseNote.fromJson((r.data as Map)['data'] as Map);
    } on DioException catch (e) {
      throw ApiError.fromDio(e) ?? 'Could not save your note.';
    }
  }

  Future<void> deleteNote(String slug, String noteId) async {
    try {
      await _client.delete(ApiConstants.courseNote(slug, noteId), requiresAuth: true);
    } on DioException catch (e) {
      throw ApiError.fromDio(e) ?? 'Could not delete the note.';
    }
  }

  Future<List<LessonQuestion>> questions(String slug, String lessonId) async =>
      [for (final j in _rows(await _client.get(ApiConstants.courseLessonQuestions(slug, lessonId), requiresAuth: true))) LessonQuestion.fromJson(j)];

  /// Returns the server's thank-you line.
  Future<String> ask(String slug, String lessonId, String question) async {
    try {
      final r = await _client.post(ApiConstants.courseLessonQuestions(slug, lessonId), data: {'question': question}, requiresAuth: true);
      return (r.data is Map ? (r.data as Map)['message']?.toString() : null) ?? 'Question sent';
    } on DioException catch (e) {
      throw ApiError.fromDio(e) ?? 'Could not send your question.';
    }
  }
}

/// Seller side: the course's announcements (3 a day per course).
class CourseAnnouncementsRepository {
  CourseAnnouncementsRepository({BaseClient? client}) : _client = client ?? BaseClient();
  final BaseClient _client;

  Future<List<CourseAnnouncement>> list(String storeId, String productId) async {
    final r = await _client.get(ApiConstants.sellerCourseAnnouncements(storeId, productId), requiresAuth: true);
    final d = (r.data as Map)['data'];
    return d is List ? [for (final e in d) if (e is Map) CourseAnnouncement.fromJson(e)] : const [];
  }

  /// Returns the server's line ("Announcement posted - 12 learners notified").
  Future<String> post(String storeId, String productId, String message) async {
    try {
      final r = await _client.post(ApiConstants.sellerCourseAnnouncements(storeId, productId), data: {'message': message}, requiresAuth: true);
      return (r.data is Map ? (r.data as Map)['message']?.toString() : null) ?? 'Announcement posted';
    } on DioException catch (e) {
      throw ApiError.fromDio(e) ?? 'Could not post the announcement.';
    }
  }

  Future<void> remove(String storeId, String productId, String id) async {
    try {
      await _client.delete(ApiConstants.sellerCourseAnnouncement(storeId, productId, id), requiresAuth: true);
    } on DioException catch (e) {
      throw ApiError.fromDio(e) ?? 'Could not delete the announcement.';
    }
  }
}
