import 'package:book_store_app/app/data/models/practice_models.dart';
import 'package:book_store_app/app/modules/seller/models/practice_draft.dart';
import 'package:flutter/material.dart';

String practiceTypeLabel(PracticeType t) => switch (t) {
      PracticeType.mcq => 'Multiple choice',
      PracticeType.short => 'Short answer',
      PracticeType.match => 'Matching',
      PracticeType.order => 'Put in order',
    };

/// Seller editor for a digital product's online practice questions. Edits [draft] in place and
/// calls [onChanged] after every change (the owner keeps the same object, so it can read it at save time).
class PracticeEditorSection extends StatefulWidget {
  const PracticeEditorSection({super.key, required this.draft, required this.onChanged, this.problem});
  final PracticeDraft draft;
  final VoidCallback onChanged;

  /// First validation problem to show under the list (set by the owner on save).
  final String? problem;

  @override
  State<PracticeEditorSection> createState() => _PracticeEditorSectionState();
}

class _PracticeEditorSectionState extends State<PracticeEditorSection> {
  PracticeDraft get d => widget.draft;

  void _change(VoidCallback fn) {
    setState(fn);
    widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Buyers can practise online: multiple choice, short answer, matching and ordering. They are checked automatically. Optional.', style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant, height: 1.4)),
      const SizedBox(height: 12),
      for (var i = 0; i < d.questions.length; i++) _QuestionEditor(key: ObjectKey(d.questions[i]), index: i, q: d.questions[i], onChanged: widget.onChanged, onRemove: () => _change(() => d.questions.removeAt(i))),
      if (d.questions.length < PracticeLimits.maxQuestions)
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final t in PracticeType.values)
            ActionChip(key: Key('addPractice_${t.name}'), avatar: const Icon(Icons.add, size: 16), label: Text(practiceTypeLabel(t)), onPressed: () => _change(() => d.questions.add(PracticeQuestionDraft(type: t)))),
        ]),
      if (d.questions.isNotEmpty) ...[
        const SizedBox(height: 14),
        Row(children: [
          const Expanded(child: Text('Free preview questions')),
          DropdownButton<int>(
            key: const Key('practicePreviewCount'),
            value: d.previewCount.clamp(0, PracticeLimits.maxPreview),
            items: [for (var n = 0; n <= PracticeLimits.maxPreview; n++) DropdownMenuItem(value: n, child: Text('$n'))],
            onChanged: (v) => _change(() => d.previewCount = v ?? 3),
          ),
        ]),
        Text('${d.questions.length} of ${PracticeLimits.maxQuestions} questions', style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
      ],
      if (widget.problem != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(widget.problem!, key: const Key('practiceProblem'), style: TextStyle(color: cs.error, fontSize: 13))),
    ]);
  }
}

class _QuestionEditor extends StatefulWidget {
  const _QuestionEditor({super.key, required this.index, required this.q, required this.onChanged, required this.onRemove});
  final int index;
  final PracticeQuestionDraft q;
  final VoidCallback onChanged;
  final VoidCallback onRemove;

  @override
  State<_QuestionEditor> createState() => _QuestionEditorState();
}

class _QuestionEditorState extends State<_QuestionEditor> {
  PracticeQuestionDraft get q => widget.q;

  void _change(VoidCallback fn) {
    setState(fn);
    widget.onChanged();
  }

  /// A text box for one string of [list]. Keyed so removing a row does not shift the typed text.
  Widget _field(List<String> list, int i, String hint, {int max = 200, Key? key}) => TextFormField(
        // ValueKey, not ObjectKey: a new string each build would recreate the field and drop the keyboard.
        key: key ?? ValueKey('${hint}_${list.hashCode}_${i}_${list.length}'),
        initialValue: list[i],
        maxLength: max,
        decoration: InputDecoration(hintText: hint, counterText: ''),
        onChanged: (v) {
          list[i] = v;
          widget.onChanged();
        },
      );

  Widget _rows(List<String> list, String hint, int min, int max, int maxLen, {Widget Function(int)? lead}) => Column(children: [
        for (var i = 0; i < list.length; i++)
          Row(children: [
            if (lead != null) lead(i),
            Expanded(child: _field(list, i, hint, max: maxLen)),
            if (list.length > min) IconButton(tooltip: 'Remove', icon: const Icon(Icons.close, size: 18), onPressed: () => _change(() => list.removeAt(i))),
          ]),
        if (list.length < max) Align(alignment: AlignmentDirectional.centerStart, child: TextButton.icon(onPressed: () => _change(() => list.add('')), icon: const Icon(Icons.add, size: 16), label: const Text('Add'))),
      ]);

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        key: Key('practiceEditor_${widget.index}'),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(border: Border.all(color: cs.outlineVariant), borderRadius: BorderRadius.circular(12)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text('Question ${widget.index + 1} · ${practiceTypeLabel(q.type)}', style: const TextStyle(fontWeight: FontWeight.w600))),
            IconButton(key: Key('removePractice_${widget.index}'), tooltip: 'Remove question', icon: const Icon(Icons.delete_outline), onPressed: widget.onRemove),
          ]),
          TextFormField(key: Key('practicePrompt_${widget.index}'), initialValue: q.prompt, maxLines: 3, minLines: 1, maxLength: PracticeLimits.prompt, decoration: const InputDecoration(hintText: 'Question'), onChanged: (v) {
            q.prompt = v;
            widget.onChanged();
          }),
          const SizedBox(height: 6),
          switch (q.type) {
            PracticeType.mcq => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Choices (select the correct one)', style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                RadioGroup<int>(
                  groupValue: q.answerIndex,
                  onChanged: (v) => _change(() => q.answerIndex = v ?? 0),
                  child: _rows(q.choices, 'Choice', PracticeLimits.minChoices, PracticeLimits.maxChoices, PracticeLimits.choice, lead: (i) => Radio<int>(key: Key('correct_${widget.index}_$i'), value: i)),
                ),
              ]),
            PracticeType.short => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Accepted answers (any one is correct, case ignored)', style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                _rows(q.accepted, 'Answer', 1, PracticeLimits.maxAccepted, PracticeLimits.accepted),
              ]),
            PracticeType.match => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Pairs (left matches right)', style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                for (var i = 0; i < q.lefts.length; i++)
                  Row(children: [
                    Expanded(child: _field(q.lefts, i, 'Left', max: PracticeLimits.pairText)),
                    const SizedBox(width: 8),
                    Expanded(child: _field(q.rights, i, 'Right', max: PracticeLimits.pairText)),
                    if (q.lefts.length > PracticeLimits.minPairs)
                      IconButton(tooltip: 'Remove', icon: const Icon(Icons.close, size: 18), onPressed: () => _change(() {
                            q.lefts.removeAt(i);
                            q.rights.removeAt(i);
                          })),
                  ]),
                if (q.lefts.length < PracticeLimits.maxPairs)
                  Align(alignment: AlignmentDirectional.centerStart, child: TextButton.icon(onPressed: () => _change(() {
                        q.lefts.add('');
                        q.rights.add('');
                      }), icon: const Icon(Icons.add, size: 16), label: const Text('Add pair'))),
              ]),
            PracticeType.order => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Items in the correct order (buyers see them shuffled)', style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                _rows(q.items, 'Item', PracticeLimits.minItems, PracticeLimits.maxItems, PracticeLimits.item),
              ]),
          },
          TextFormField(key: Key('practiceExplain_${widget.index}'), initialValue: q.explanation, maxLength: PracticeLimits.explanation, decoration: const InputDecoration(hintText: 'Explanation shown after answering (optional)'), onChanged: (v) {
            q.explanation = v;
            widget.onChanged();
          }),
        ]),
      ),
    );
  }
}
