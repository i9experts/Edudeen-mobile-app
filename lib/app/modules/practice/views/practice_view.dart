import 'package:book_store_app/app/components/custom_app_bar_two.dart';
import 'package:book_store_app/app/data/models/practice_models.dart';
import 'package:book_store_app/app/data/repositories/learning_repository.dart';
import 'package:book_store_app/app/data/repositories/practice_repository.dart';
import 'package:book_store_app/core/design/luxe_commerce.dart';
import 'package:book_store_app/core/design/luxe_widgets.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Online practice for a digital product: multiple choice, short answer, matching and ordering.
/// Opened with `Get.toNamed(Routes.practice, arguments: {'id': slugOrId})`.
class PracticeView extends StatefulWidget {
  const PracticeView({super.key, this.idOrSlug, this.repository});
  final String? idOrSlug;
  final PracticeRepository? repository;

  @override
  State<PracticeView> createState() => _PracticeViewState();
}

class _PracticeViewState extends State<PracticeView> {
  late final PracticeRepository _repo = widget.repository ?? PracticeRepository();
  late final String _id = widget.idOrSlug ?? (Get.arguments is Map ? '${(Get.arguments as Map)['id'] ?? ''}' : '');

  PracticeSet? _set;
  PracticeResult? _result;
  String? _error;
  bool _loading = true;
  bool _submitting = false;

  final Map<String, int> _mcq = {};
  final Map<String, TextEditingController> _short = {};
  final Map<String, Map<int, String>> _match = {};
  final Map<String, List<String>> _order = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in _short.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
      _result = null;
    });
    try {
      final s = await _repo.load(_id);
      for (final c in _short.values) {
        c.dispose();
      }
      _mcq.clear();
      _short.clear();
      _match.clear();
      _order.clear();
      for (final q in s.questions) {
        if (q.type == PracticeType.short) _short[q.id] = TextEditingController();
        if (q.type == PracticeType.order) _order[q.id] = List.of(q.items);
      }
      if (mounted) {
        setState(() {
          _set = s;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = e is String ? e : 'Could not load the practice.'.tr;
        });
      }
    }
  }

  bool _answered(PracticeQuestion q) => switch (q.type) {
        PracticeType.mcq => _mcq.containsKey(q.id),
        PracticeType.short => (_short[q.id]?.text.trim() ?? '').isNotEmpty,
        PracticeType.match => (_match[q.id]?.length ?? 0) == q.lefts.length,
        PracticeType.order => true,
      };

  PracticeAnswers _collect() {
    final a = <String, Object>{};
    for (final q in _set!.questions) {
      if (!_answered(q)) continue;
      switch (q.type) {
        case PracticeType.mcq:
          a[q.id] = _mcq[q.id]!;
        case PracticeType.short:
          a[q.id] = _short[q.id]!.text.trim();
        case PracticeType.match:
          a[q.id] = [for (var i = 0; i < q.lefts.length; i++) _match[q.id]![i]!];
        case PracticeType.order:
          a[q.id] = List<String>.of(_order[q.id]!);
      }
    }
    return a;
  }

  Future<void> _submit() async {
    setState(() => _submitting = true);
    try {
      final r = await _repo.submit(_id, _collect());
      if (r.saved) LearningRepository.notifyChanged(); // the study streak may have moved
      if (mounted) setState(() => _result = r);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e is String ? e : 'Could not check your answers.'.tr)));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _set;
    return Scaffold(
      appBar: CustomAppBarTwo(title: 'Practice'.tr),
      body: _loading
          ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
          : _error != null
              ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [Text(_error!), TextButton(onPressed: _load, child: Text('Try again'.tr))]))
              : s == null || !s.canStart
                  ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text('Practice is available once you buy this resource.'.tr, textAlign: TextAlign.center)))
                  : _body(s),
    );
  }

  Widget _body(PracticeSet s) {
    final cs = Theme.of(context).colorScheme;
    final r = _result;
    final allAnswered = s.questions.every(_answered);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        Text(s.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        if (s.isPreview)
          LuxeSurface(
            key: const Key('practicePreviewBanner'),
            padding: const EdgeInsets.all(12),
            child: Text('${'Free preview'.tr}: ${s.questions.length} ${'of'.tr} ${s.total} ${'questions'.tr}. ${'Buy this resource for all of them and to save your score.'.tr}', style: TextStyle(color: cs.onSurfaceVariant)),
          )
        else if (s.attempts > 0)
          Text('${'Attempts'.tr}: ${s.attempts}${s.bestPercent != null ? '  ·  ${'Best'.tr}: ${s.bestPercent}%' : ''}', key: const Key('practiceBest'), style: TextStyle(color: cs.onSurfaceVariant)),
        if (r != null) ...[
          const SizedBox(height: 12),
          LuxeSurface(
            key: const Key('practiceScore'),
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              Text('${r.percent}%', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700)),
              const SizedBox(width: 12),
              Expanded(child: Text('${r.correct} ${'of'.tr} ${r.total} ${'correct'.tr}${r.saved ? '. ${'Score saved.'.tr}' : ''}')),
            ]),
          ),
        ],
        for (var n = 0; n < s.questions.length; n++) _questionCard(n, s.questions[n]),
        const SizedBox(height: 12),
        if (r == null)
          LuxeButton(key: const Key('practiceSubmit'), label: 'Check my answers'.tr, loading: _submitting, onPressed: (_submitting || !allAnswered) ? null : _submit)
        else
          LuxeButton(key: const Key('practiceRetry'), label: 'Try again'.tr, onPressed: _load),
        if (r == null && !allAnswered) Padding(padding: const EdgeInsets.only(top: 8), child: Text('Answer every question to check.'.tr, textAlign: TextAlign.center, style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12))),
      ],
    );
  }

  Widget _questionCard(int n, PracticeQuestion q) {
    final res = _result?.resultFor(q.id);
    final locked = _result != null;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: LuxeSurface(
        key: Key('practiceQ_${q.id}'),
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: Text('${n + 1}. ${q.prompt}', style: const TextStyle(fontWeight: FontWeight.w600, height: 1.35))),
            if (res != null) LuxeBadge(res.correct ? 'Correct'.tr : 'Not quite'.tr, tone: res.correct ? LuxeTone.ok : LuxeTone.bad),
          ]),
          const SizedBox(height: 8),
          switch (q.type) {
            PracticeType.mcq => _mcqInput(q, locked),
            PracticeType.short => TextField(key: Key('short_${q.id}'), controller: _short[q.id], enabled: !locked, maxLength: 100, onChanged: (_) => setState(() {}), decoration: InputDecoration(hintText: 'Your answer'.tr)),
            PracticeType.match => _matchInput(q, locked),
            PracticeType.order => _orderInput(q, locked),
          },
          if (res != null) _feedback(res),
        ]),
      ),
    );
  }

  Widget _mcqInput(PracticeQuestion q, bool locked) => RadioGroup<int>(
        groupValue: _mcq[q.id],
        onChanged: (v) {
          if (!locked && v != null) setState(() => _mcq[q.id] = v);
        },
        child: Column(children: [
          for (var i = 0; i < q.choices.length; i++)
            RadioListTile<int>(key: Key('mcq_${q.id}_$i'), value: i, enabled: !locked, dense: true, contentPadding: EdgeInsets.zero, title: Text(q.choices[i])),
        ]),
      );

  Widget _matchInput(PracticeQuestion q, bool locked) => Column(children: [
        for (var i = 0; i < q.lefts.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(children: [
              Expanded(child: Text(q.lefts[i])),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButton<String>(
                  key: Key('match_${q.id}_$i'),
                  isExpanded: true,
                  value: _match[q.id]?[i],
                  hint: Text('Choose'.tr),
                  items: [for (final o in q.rights) DropdownMenuItem(value: o, child: Text(o, overflow: TextOverflow.ellipsis))],
                  onChanged: locked ? null : (v) => setState(() => (_match[q.id] ??= {})[i] = v!),
                ),
              ),
            ]),
          ),
      ]);

  Widget _orderInput(PracticeQuestion q, bool locked) {
    final list = _order[q.id]!;
    return Column(children: [
      for (var i = 0; i < list.length; i++)
        ListTile(
          key: Key('order_${q.id}_$i'),
          dense: true,
          contentPadding: EdgeInsets.zero,
          leading: CircleAvatar(radius: 12, child: Text('${i + 1}', style: const TextStyle(fontSize: 12))),
          title: Text(list[i]),
          trailing: locked
              ? null
              : Row(mainAxisSize: MainAxisSize.min, children: [
                  IconButton(key: Key('orderUp_${q.id}_$i'), tooltip: 'Move up'.tr, icon: const Icon(Icons.keyboard_arrow_up), onPressed: i == 0 ? null : () => setState(() => list.insert(i - 1, list.removeAt(i)))),
                  IconButton(key: Key('orderDown_${q.id}_$i'), tooltip: 'Move down'.tr, icon: const Icon(Icons.keyboard_arrow_down), onPressed: i == list.length - 1 ? null : () => setState(() => list.insert(i + 1, list.removeAt(i)))),
                ]),
        ),
    ]);
  }

  Widget _feedback(PracticeQuestionResult r) {
    final cs = Theme.of(context).colorScheme;
    final lines = <String>[
      if (!r.correct && r.correctAnswer != null) '${'Answer'.tr}: ${r.correctAnswer}',
      if (!r.correct) ...r.correctPairs,
      if (!r.correct && r.correctOrder.isNotEmpty) '${'Correct order'.tr}: ${r.correctOrder.join('  →  ')}',
      if (r.explanation != null) r.explanation!,
    ];
    if (lines.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(lines.join('\n'), key: Key('feedback_${r.id}'), style: TextStyle(color: cs.onSurfaceVariant, height: 1.4)),
    );
  }
}
