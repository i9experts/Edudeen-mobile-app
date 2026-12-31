import 'package:book_store_app/app/data/models/practice_models.dart';

/// Limits that mirror the API (src/classroom/practice.util.ts PRACTICE_LIMITS).
class PracticeLimits {
  static const maxQuestions = 30;
  static const prompt = 600;
  static const explanation = 300;
  static const minChoices = 2, maxChoices = 6, choice = 200;
  static const maxAccepted = 5, accepted = 100;
  static const minPairs = 2, maxPairs = 6, pairText = 100;
  static const minItems = 2, maxItems = 6, item = 150;
  static const maxPreview = 5;
}

/// One question being written by a seller. Lists hold what the seller typed (blank rows are dropped on save).
class PracticeQuestionDraft {
  PracticeQuestionDraft({this.id, this.type = PracticeType.mcq, this.prompt = '', this.explanation = '', List<String>? choices, this.answerIndex = 0, List<String>? accepted, List<String>? lefts, List<String>? rights, List<String>? items})
      : choices = choices ?? ['', ''],
        accepted = accepted ?? [''],
        lefts = lefts ?? ['', ''],
        rights = rights ?? ['', ''],
        items = items ?? ['', ''];

  String? id;
  PracticeType type;
  String prompt;
  String explanation;
  List<String> choices;
  int answerIndex;
  List<String> accepted;
  List<String> lefts;
  List<String> rights;
  List<String> items;

  static List<String> _list(dynamic v, {int min = 0}) {
    final l = v is List ? v.map((e) => '$e').toList() : <String>[];
    while (l.length < min) {
      l.add('');
    }
    return l;
  }

  static PracticeQuestionDraft? fromJson(dynamic j) {
    if (j is! Map) return null;
    final t = practiceTypeFrom(j['type']);
    if (t == null) return null;
    final pairs = j['pairs'] is List ? (j['pairs'] as List).whereType<Map>().toList() : <Map>[];
    return PracticeQuestionDraft(
      id: j['_id'] == null ? null : '${j['_id']}',
      type: t,
      prompt: '${j['prompt'] ?? ''}',
      explanation: '${j['explanation'] ?? ''}',
      choices: _list(j['choices'], min: 2),
      answerIndex: int.tryParse('${j['answerIndex']}') ?? 0,
      accepted: _list(j['acceptedAnswers'], min: 1),
      lefts: pairs.isEmpty ? ['', ''] : [for (final p in pairs) '${p['left']}'],
      rights: pairs.isEmpty ? ['', ''] : [for (final p in pairs) '${p['right']}'],
      items: _list(j['items'], min: 2),
    );
  }

  static List<String> _filled(List<String> l) => [for (final s in l) if (s.trim().isNotEmpty) s.trim()];

  /// First problem with this question, or null when it can be saved.
  String? validate(int n) {
    final p = prompt.trim();
    if (p.isEmpty) return 'Question $n: write the question';
    if (p.length > PracticeLimits.prompt) return 'Question $n: the question is too long (max ${PracticeLimits.prompt} characters)';
    if (explanation.trim().length > PracticeLimits.explanation) return 'Question $n: the explanation is too long (max ${PracticeLimits.explanation} characters)';
    switch (type) {
      case PracticeType.mcq:
        final c = _filled(choices);
        if (c.length < PracticeLimits.minChoices) return 'Question $n: give at least ${PracticeLimits.minChoices} choices';
        if (c.map((e) => e.toLowerCase()).toSet().length != c.length) return 'Question $n: choices must be different from each other';
        if (answerIndex >= choices.length || choices[answerIndex].trim().isEmpty) return 'Question $n: mark the correct choice';
      case PracticeType.short:
        if (_filled(accepted).isEmpty) return 'Question $n: give at least one accepted answer';
      case PracticeType.match:
        final pairs = _pairs();
        if (pairs.length < PracticeLimits.minPairs) return 'Question $n: give at least ${PracticeLimits.minPairs} complete pairs';
        if (pairs.map((e) => e.$1.toLowerCase()).toSet().length != pairs.length) return 'Question $n: left sides must be different from each other';
        if (pairs.map((e) => e.$2.toLowerCase()).toSet().length != pairs.length) return 'Question $n: right sides must be different from each other';
      case PracticeType.order:
        final i = _filled(items);
        if (i.length < PracticeLimits.minItems) return 'Question $n: give at least ${PracticeLimits.minItems} items';
        if (i.map((e) => e.toLowerCase()).toSet().length != i.length) return 'Question $n: items must be different from each other';
    }
    return null;
  }

  List<(String, String)> _pairs() => [
        for (var i = 0; i < lefts.length && i < rights.length; i++)
          if (lefts[i].trim().isNotEmpty && rights[i].trim().isNotEmpty) (lefts[i].trim(), rights[i].trim()),
      ];

  Map<String, dynamic> toJson() {
    final m = <String, dynamic>{
      if (id != null) '_id': id,
      'type': type.name,
      'prompt': prompt.trim(),
      if (explanation.trim().isNotEmpty) 'explanation': explanation.trim(),
    };
    switch (type) {
      case PracticeType.mcq:
        // The correct choice's index must follow the blank rows being dropped.
        final kept = <String>[];
        var idx = 0;
        for (var i = 0; i < choices.length; i++) {
          if (choices[i].trim().isEmpty) continue;
          if (i == answerIndex) idx = kept.length;
          kept.add(choices[i].trim());
        }
        m['choices'] = kept;
        m['answerIndex'] = idx;
      case PracticeType.short:
        m['acceptedAnswers'] = _filled(accepted);
      case PracticeType.match:
        m['pairs'] = [for (final p in _pairs()) {'left': p.$1, 'right': p.$2}];
      case PracticeType.order:
        m['items'] = _filled(items);
    }
    return m;
  }
}

/// All the practice questions of a digital product, plus how many are free to try before buying.
class PracticeDraft {
  PracticeDraft({List<PracticeQuestionDraft>? questions, this.previewCount = 3}) : questions = questions ?? [];
  final List<PracticeQuestionDraft> questions;
  int previewCount;

  bool get isEmpty => questions.isEmpty;

  /// From the seller's product document. Null when the product has none, or the API sent only the counts.
  static PracticeDraft? fromProduct(dynamic practice) {
    if (practice is! Map || practice['questions'] is! List) return null;
    return PracticeDraft(
      questions: (practice['questions'] as List).map(PracticeQuestionDraft.fromJson).whereType<PracticeQuestionDraft>().toList(),
      previewCount: (int.tryParse('${practice['previewCount']}') ?? 3).clamp(0, PracticeLimits.maxPreview),
    );
  }

  String? validate() {
    if (questions.length > PracticeLimits.maxQuestions) return 'You can add up to ${PracticeLimits.maxQuestions} questions';
    for (var i = 0; i < questions.length; i++) {
      final p = questions[i].validate(i + 1);
      if (p != null) return p;
    }
    return null;
  }

  /// The `practice` value for the product body, or null to remove all questions.
  Map<String, dynamic>? toJson() => questions.isEmpty
      ? null
      : {'questions': [for (final q in questions) q.toJson()], 'previewCount': previewCount.clamp(0, PracticeLimits.maxPreview)};
}
