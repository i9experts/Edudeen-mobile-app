import 'package:book_store_app/app/data/repositories/learner_engage_repository.dart';
import 'package:book_store_app/core/design/luxe.dart';
import 'package:book_store_app/core/design/luxe_commerce.dart';
import 'package:book_store_app/core/design/luxe_overlays.dart';
import 'package:book_store_app/core/design/luxe_widgets.dart';
import 'package:book_store_app/utils/app_format.dart';
import 'package:book_store_app/utils/toast_util.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Announcements, the learner's private notes and "Ask the teacher" for the open lesson.
class CourseEngageCard extends StatelessWidget {
  const CourseEngageCard({super.key, required this.slug, required this.lessonId, this.positionSeconds, this.repository});
  final String slug;
  final String lessonId;

  /// Where the video / audio is now, in seconds (saved with a note). Null for text and PDF lessons.
  final int? Function()? positionSeconds;
  final LearnerEngageRepository? repository;

  LearnerEngageRepository get _repo => repository ?? LearnerEngageRepository();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(20, 10, 20, 0),
      child: LuxeSurface(
        child: Column(children: [
          _row(cs, Icons.campaign_outlined, 'Announcements', 'courseAnnouncements', () => LuxeSheet.show(title: 'Announcements'.tr, child: _Announcements(slug: slug, repo: _repo))),
          Divider(height: 1, indent: 56, color: cs.outlineVariant),
          _row(cs, Icons.sticky_note_2_outlined, 'My notes', 'courseNotes',
              () => LuxeSheet.show(title: 'My notes'.tr, child: _Notes(slug: slug, lessonId: lessonId, repo: _repo, positionSeconds: positionSeconds))),
          Divider(height: 1, indent: 56, color: cs.outlineVariant),
          _row(cs, Icons.help_outline_rounded, 'Ask the teacher', 'courseAsk', () => LuxeSheet.show(title: 'Ask the teacher'.tr, child: _Questions(slug: slug, lessonId: lessonId, repo: _repo))),
        ]),
      ),
    );
  }

  Widget _row(ColorScheme cs, IconData icon, String label, String key, VoidCallback onTap) => ListTile(
        key: Key(key),
        leading: Icon(icon, color: Luxe.goldDeep),
        title: Text(label.tr, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
        trailing: Icon(Icons.chevron_right_rounded, color: cs.outline),
        onTap: onTap,
      );
}

/// Loads a list once, shows skeleton / error / empty, and lets children reload.
class _Loader<T> extends StatefulWidget {
  const _Loader({required this.load, required this.builder, required this.emptyText});
  final Future<List<T>> Function() load;
  final Widget Function(List<T> items, Future<void> Function() reload) builder;
  final String emptyText;

  @override
  State<_Loader<T>> createState() => _LoaderState<T>();
}

class _LoaderState<T> extends State<_Loader<T>> {
  List<T>? _items;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    try {
      final r = await widget.load();
      if (mounted) {
        setState(() {
          _items = r;
          _failed = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_failed && _items == null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('Could not load this.'.tr),
          TextButton(onPressed: _reload, child: Text('Try again'.tr)),
        ]),
      );
    }
    if (_items == null) {
      return const Padding(padding: EdgeInsets.symmetric(vertical: 32), child: Center(child: CircularProgressIndicator(strokeWidth: 2)));
    }
    return widget.builder(_items!, _reload);
  }
}

Widget _empty(BuildContext context, String text) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Center(child: Text(text.tr, textAlign: TextAlign.center, style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant))),
    );

class _Announcements extends StatelessWidget {
  const _Announcements({required this.slug, required this.repo});
  final String slug;
  final LearnerEngageRepository repo;

  @override
  Widget build(BuildContext context) => _Loader<CourseAnnouncement>(
        load: () => repo.announcements(slug),
        emptyText: 'No announcements yet.',
        builder: (items, _) => items.isEmpty
            ? _empty(context, 'No announcements yet.')
            : Column(mainAxisSize: MainAxisSize.min, children: [
                for (final a in items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: LuxeSurface(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          if (a.createdAt != null) Text(AppFormat.date('d MMM yyyy', a.createdAt!), style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                          const SizedBox(height: 4),
                          Text(a.message, style: const TextStyle(fontSize: 14, height: 1.4)),
                        ]),
                      ),
                    ),
                  ),
              ]),
      );
}

class _Notes extends StatefulWidget {
  const _Notes({required this.slug, required this.lessonId, required this.repo, this.positionSeconds});
  final String slug;
  final String lessonId;
  final LearnerEngageRepository repo;
  final int? Function()? positionSeconds;

  @override
  State<_Notes> createState() => _NotesState();
}

class _NotesState extends State<_Notes> {
  final _text = TextEditingController();
  List<CourseNote>? _notes;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final n = await widget.repo.notes(widget.slug, widget.lessonId);
      if (mounted) setState(() => _notes = n);
    } catch (_) {
      if (mounted) setState(() => _notes = const []);
    }
  }

  Future<void> _add() async {
    final t = _text.text.trim();
    if (t.isEmpty) {
      ToastUtil.showToast('Write your note first'.tr);
      return;
    }
    setState(() => _busy = true);
    try {
      final n = await widget.repo.addNote(widget.slug, widget.lessonId, t, atSeconds: widget.positionSeconds?.call());
      _text.clear();
      if (mounted) setState(() => _notes = [...?_notes, n]);
    } catch (e) {
      ToastUtil.showToast(e is String ? e : 'Could not save your note.'.tr);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete(CourseNote n) async {
    try {
      await widget.repo.deleteNote(widget.slug, n.id);
      if (mounted) setState(() => _notes = _notes?.where((e) => e.id != n.id).toList());
    } catch (e) {
      ToastUtil.showToast(e is String ? e : 'Could not delete the note.'.tr);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Only you can see your notes.'.tr, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
          const SizedBox(height: 10),
          if (_notes == null)
            const Padding(padding: EdgeInsets.symmetric(vertical: 24), child: Center(child: CircularProgressIndicator(strokeWidth: 2)))
          else if (_notes!.isEmpty)
            _empty(context, 'No notes on this lesson yet.')
          else
            for (final n in _notes!)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: LuxeSurface(
                  child: ListTile(
                    key: Key('note_${n.id}'),
                    title: Text(n.text, style: const TextStyle(fontSize: 14, height: 1.35)),
                    subtitle: n.atSeconds == null ? null : Text(CourseNote.clock(n.atSeconds!), style: const TextStyle(color: Luxe.goldDeep, fontWeight: FontWeight.w600)),
                    trailing: IconButton(key: Key('deleteNote_${n.id}'), tooltip: 'Delete'.tr, icon: const Icon(Icons.delete_outline_rounded), onPressed: () => _delete(n)),
                  ),
                ),
              ),
          const SizedBox(height: 8),
          LuxeField(key: const Key('noteField'), label: 'Add a note'.tr, controller: _text, maxLines: 3, maxLength: 1000, enabled: !_busy),
          const SizedBox(height: 8),
          LuxeButton(key: const Key('noteSave'), label: 'Save note'.tr, loading: _busy, onPressed: _busy ? null : _add),
          const SizedBox(height: 8),
        ]),
      ),
    );
  }
}

class _Questions extends StatefulWidget {
  const _Questions({required this.slug, required this.lessonId, required this.repo});
  final String slug;
  final String lessonId;
  final LearnerEngageRepository repo;

  @override
  State<_Questions> createState() => _QuestionsState();
}

class _QuestionsState extends State<_Questions> {
  final _q = TextEditingController();
  List<LessonQuestion>? _items;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final r = await widget.repo.questions(widget.slug, widget.lessonId);
      if (mounted) setState(() => _items = r);
    } catch (_) {
      if (mounted) setState(() => _items = const []);
    }
  }

  Future<void> _ask() async {
    final t = _q.text.trim();
    if (t.length < 8) {
      setState(() => _error = 'Write your question in a sentence or two'.tr);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final msg = await widget.repo.ask(widget.slug, widget.lessonId, t);
      _q.clear();
      ToastUtil.showToast(msg);
      await _load();
    } catch (e) {
      if (mounted) setState(() => _error = e is String ? e : 'Could not send your question.'.tr);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (_items == null)
            const Padding(padding: EdgeInsets.symmetric(vertical: 24), child: Center(child: CircularProgressIndicator(strokeWidth: 2)))
          else if (_items!.isEmpty)
            _empty(context, 'No questions on this lesson yet.')
          else
            for (final q in _items!)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: LuxeSurface(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${q.isMine ? 'You'.tr : q.askerName}: ${q.question}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, height: 1.35)),
                      const SizedBox(height: 6),
                      if (q.answered)
                        Text(q.answer!, style: TextStyle(fontSize: 14, height: 1.4, color: cs.onSurface))
                      else
                        LuxeBadge('Waiting for the teacher'.tr, tone: LuxeTone.warn),
                    ]),
                  ),
                ),
              ),
          const SizedBox(height: 6),
          LuxeField(key: const Key('askField'), label: 'Your question'.tr, controller: _q, maxLines: 3, maxLength: 500, errorText: _error, enabled: !_busy),
          const SizedBox(height: 8),
          LuxeButton(key: const Key('askSend'), label: 'Send question'.tr, loading: _busy, onPressed: _busy ? null : _ask),
          const SizedBox(height: 8),
        ]),
      ),
    );
  }
}
