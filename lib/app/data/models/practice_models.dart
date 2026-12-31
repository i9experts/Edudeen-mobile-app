/// Online practice for a digital product (GET /api/practice/:idOrSlug, POST .../submit).
enum PracticeType { mcq, short, match, order }

PracticeType? practiceTypeFrom(dynamic v) {
  for (final t in PracticeType.values) {
    if (t.name == '$v') return t;
  }
  return null;
}

List<String> _strings(dynamic v) => v is List ? v.map((e) => '$e').toList() : <String>[];

/// One question as the learner sees it. The server shuffles `rights` and `items`.
class PracticeQuestion {
  const PracticeQuestion({required this.id, required this.type, required this.prompt, this.choices = const [], this.lefts = const [], this.rights = const [], this.items = const []});
  final String id;
  final PracticeType type;
  final String prompt;
  final List<String> choices;
  final List<String> lefts;
  final List<String> rights;
  final List<String> items;

  static PracticeQuestion? fromJson(dynamic j) {
    if (j is! Map) return null;
    final t = practiceTypeFrom(j['type']);
    if (t == null) return null;
    return PracticeQuestion(
      id: '${j['id'] ?? j['_id'] ?? ''}',
      type: t,
      prompt: '${j['prompt'] ?? ''}',
      choices: _strings(j['choices']),
      lefts: _strings(j['lefts']),
      rights: _strings(j['rights']),
      items: _strings(j['items']),
    );
  }
}

/// `full` = bought it, `preview` = the first few free questions, `none` = nothing to show.
enum PracticeAccess { full, preview, none }

class PracticeSet {
  const PracticeSet({required this.productId, required this.name, required this.access, required this.total, required this.previewCount, required this.questions, this.bestPercent, this.attempts = 0});
  final String productId;
  final String name;
  final PracticeAccess access;
  final int total;
  final int previewCount;
  final List<PracticeQuestion> questions;
  final int? bestPercent;
  final int attempts;

  bool get isPreview => access == PracticeAccess.preview;
  bool get canStart => access != PracticeAccess.none && questions.isNotEmpty;

  factory PracticeSet.fromJson(Map j) {
    final a = '${j['access']}';
    return PracticeSet(
      productId: '${j['productId'] ?? ''}',
      name: '${j['name'] ?? ''}',
      access: a == 'full' ? PracticeAccess.full : (a == 'preview' ? PracticeAccess.preview : PracticeAccess.none),
      total: int.tryParse('${j['total']}') ?? 0,
      previewCount: int.tryParse('${j['previewCount']}') ?? 0,
      questions: (j['questions'] as List? ?? []).map(PracticeQuestion.fromJson).whereType<PracticeQuestion>().toList(),
      bestPercent: j['bestPercent'] == null ? null : int.tryParse('${j['bestPercent']}'),
      attempts: int.tryParse('${j['attempts']}') ?? 0,
    );
  }
}

class PracticeQuestionResult {
  const PracticeQuestionResult({required this.id, required this.correct, this.correctAnswer, this.explanation, this.correctPairs = const [], this.correctOrder = const []});
  final String id;
  final bool correct;

  /// mcq: the right choice text/index; short: the accepted answer. Shown as text.
  final String? correctAnswer;
  final String? explanation;
  final List<String> correctPairs;
  final List<String> correctOrder;

  factory PracticeQuestionResult.fromJson(Map j) {
    final pairs = j['correctPairs'];
    return PracticeQuestionResult(
      id: '${j['id'] ?? ''}',
      correct: j['correct'] == true,
      correctAnswer: j['correctAnswer'] == null ? null : '${j['correctAnswer']}',
      explanation: (j['explanation'] == null || '${j['explanation']}'.isEmpty) ? null : '${j['explanation']}',
      correctPairs: pairs is List ? [for (final p in pairs) p is Map ? '${p['left']}  →  ${p['right']}' : '$p'] : const [],
      correctOrder: _strings(j['correctOrder']),
    );
  }
}

class PracticeResult {
  const PracticeResult({required this.correct, required this.total, required this.percent, required this.results, required this.saved});
  final int correct;
  final int total;
  final int percent;
  final List<PracticeQuestionResult> results;

  /// Only a buyer who owns the product has the attempt saved (a preview or a seller's try is not).
  final bool saved;

  PracticeQuestionResult? resultFor(String id) => results.where((r) => r.id == id).firstOrNull;

  factory PracticeResult.fromJson(Map j) => PracticeResult(
        correct: int.tryParse('${j['correct']}') ?? 0,
        total: int.tryParse('${j['total']}') ?? 0,
        percent: int.tryParse('${j['percent']}') ?? 0,
        results: [for (final r in (j['results'] as List? ?? [])) if (r is Map) PracticeQuestionResult.fromJson(r)],
        saved: j['saved'] == true,
      );
}
