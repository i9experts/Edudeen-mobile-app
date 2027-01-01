import 'package:book_store_app/app/components/custom_app_bar_two.dart';
import 'package:book_store_app/app/data/repositories/study_buddy_repository.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Chat with the Study Buddy about a resource the learner owns.
/// Opened with `Get.toNamed(Routes.studyBuddy, arguments: {'id': productIdOrSlug, 'name': optionalTitle})`.
class StudyBuddyView extends StatefulWidget {
  const StudyBuddyView({super.key, this.idOrSlug, this.title, this.repository});
  final String? idOrSlug;
  final String? title;
  final StudyBuddyRepository? repository;

  @override
  State<StudyBuddyView> createState() => _StudyBuddyViewState();
}

class _StudyBuddyViewState extends State<StudyBuddyView> {
  late final StudyBuddyRepository _repo = widget.repository ?? StudyBuddyRepository();
  late final String _id = widget.idOrSlug ?? (Get.arguments is Map ? '${(Get.arguments as Map)['id'] ?? ''}' : '');
  late final String? _title = widget.title ?? (Get.arguments is Map ? (Get.arguments as Map)['name'] as String? : null);

  final List<StudyTurn> _turns = [];
  final TextEditingController _input = TextEditingController();
  final ScrollController _scroll = ScrollController();
  bool _busy = false;
  String? _error;

  static const List<String> _chips = [
    'Summarize this resource in 5 points',
    'Quiz me with 3 questions, one at a time',
    'Explain the hardest part in simple words',
  ];

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send(String raw) async {
    final text = raw.trim();
    if (text.isEmpty || _busy || _id.isEmpty) return;
    _input.clear();
    setState(() {
      _turns.add(StudyTurn('user', text));
      _busy = true;
      _error = null;
    });
    _toEnd();
    try {
      final reply = await _repo.ask(_id, List.of(_turns));
      if (!mounted) return;
      setState(() => _turns.add(StudyTurn('assistant', reply)));
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e is String ? e : 'Could not reach the Study Buddy. Check your internet and try again.'.tr);
    } finally {
      if (mounted) setState(() => _busy = false);
      _toEnd();
    }
  }

  /// Sends the last question again after a failure (it is still in the list).
  Future<void> _retry() async {
    if (_busy || _turns.isEmpty || !_turns.last.isUser) return;
    final last = _turns.removeLast().content;
    await _send(last);
  }

  void _toEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
    });
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: CustomAppBarTwo(title: 'Study Buddy'.tr),
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: _turns.isEmpty
                ? _Intro(title: _title, chips: _chips, onChip: (c) => _send(c.tr))
                : ListView.builder(
                    key: const Key('studyMessages'),
                    controller: _scroll,
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                    itemCount: _turns.length + (_busy ? 1 : 0) + (_error != null ? 1 : 0),
                    itemBuilder: (_, i) {
                      if (i < _turns.length) return _Bubble(turn: _turns[i]);
                      if (_busy && i == _turns.length) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Row(children: [
                            const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                            const SizedBox(width: 10),
                            Text('Thinking…'.tr, style: TextStyle(color: cs.onSurfaceVariant)),
                          ]),
                        );
                      }
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(_error!, key: const Key('studyError'), style: TextStyle(color: cs.error)),
                          TextButton(key: const Key('studyRetry'), onPressed: _retry, child: Text('Try again'.tr)),
                        ]),
                      );
                    },
                  ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
            child: Text('Answers may not always be right. Check with your teacher.'.tr, textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
            child: Row(children: [
              Expanded(
                child: TextField(
                  key: const Key('studyInput'),
                  controller: _input,
                  minLines: 1,
                  maxLines: 4,
                  maxLength: 1500,
                  textInputAction: TextInputAction.send,
                  onSubmitted: _send,
                  decoration: InputDecoration(hintText: 'Type your question'.tr, counterText: '', border: const OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(24))), contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10)),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                key: const Key('studySend'),
                style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
                onPressed: _busy ? null : () => _send(_input.text),
                icon: const Icon(Icons.send_rounded, size: 20),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _Intro extends StatelessWidget {
  const _Intro({required this.title, required this.chips, required this.onChip});
  final String? title;
  final List<String> chips;
  final void Function(String) onChip;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ListView(padding: const EdgeInsets.all(20), children: [
      const SizedBox(height: 12),
      Icon(Icons.auto_awesome_rounded, size: 40, color: cs.primary),
      const SizedBox(height: 12),
      if (title != null && title!.trim().isNotEmpty)
        Text(title!, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
      const SizedBox(height: 6),
      Text('Ask anything about this resource. I will explain step by step.'.tr, textAlign: TextAlign.center, style: TextStyle(color: cs.onSurfaceVariant)),
      const SizedBox(height: 18),
      for (final c in chips)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: OutlinedButton(
            key: Key('studyChip_${chips.indexOf(c)}'),
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            onPressed: () => onChip(c),
            child: Text(c.tr, textAlign: TextAlign.center),
          ),
        ),
    ]);
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.turn});
  final StudyTurn turn;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final me = turn.isUser;
    return Align(
      alignment: me ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.82),
        decoration: BoxDecoration(color: me ? cs.primary : cs.surfaceContainerHighest, borderRadius: BorderRadius.circular(16)),
        child: SelectableText(turn.content, style: TextStyle(height: 1.35, color: me ? cs.onPrimary : cs.onSurface)),
      ),
    );
  }
}
