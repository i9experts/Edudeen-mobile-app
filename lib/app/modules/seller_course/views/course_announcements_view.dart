import 'package:book_store_app/app/components/custom_app_bar_two.dart';
import 'package:book_store_app/app/data/repositories/learner_engage_repository.dart';
import 'package:book_store_app/app/modules/seller/widgets/screen_states.dart';
import 'package:book_store_app/core/design/luxe_commerce.dart';
import 'package:book_store_app/core/design/luxe_seller.dart';
import 'package:book_store_app/core/design/luxe_widgets.dart';
import 'package:book_store_app/shared_prefrences/app_prefrences.dart';
import 'package:book_store_app/utils/app_format.dart';
import 'package:book_store_app/utils/toast_util.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// A course's announcements to its enrolled learners (English, seller panel).
/// Arguments: `{productId, name}`. At most 3 announcements a day per course.
class CourseAnnouncementsView extends StatefulWidget {
  const CourseAnnouncementsView({super.key, this.productId, this.storeId, this.repository});
  final String? productId;
  final String? storeId;
  final CourseAnnouncementsRepository? repository;

  @override
  State<CourseAnnouncementsView> createState() => _CourseAnnouncementsViewState();
}

class _CourseAnnouncementsViewState extends State<CourseAnnouncementsView> {
  late final CourseAnnouncementsRepository _repo = widget.repository ?? CourseAnnouncementsRepository();
  final _text = TextEditingController();
  late final String _productId;
  String _storeId = '';
  List<CourseAnnouncement>? _items;
  bool _failed = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final a = Get.arguments;
    _productId = widget.productId ?? (a is Map ? '${a['productId'] ?? ''}' : '');
    _load();
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _failed = false);
    try {
      _storeId = widget.storeId ?? await AppPreferences.getStoreId() ?? '';
      final r = await _repo.list(_storeId, _productId);
      if (mounted) setState(() => _items = r);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _post() async {
    final t = _text.text.trim();
    if (t.length < 5) {
      ToastUtil.showToast('Write the announcement first (at least a short sentence)');
      return;
    }
    setState(() => _busy = true);
    try {
      final msg = await _repo.post(_storeId, _productId, t);
      _text.clear();
      ToastUtil.showToast(msg);
      await _load();
    } catch (e) {
      ToastUtil.showToast(e is String ? e : 'Could not post the announcement.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _remove(CourseAnnouncement a) async {
    try {
      await _repo.remove(_storeId, _productId, a.id);
      if (mounted) setState(() => _items = _items?.where((e) => e.id != a.id).toList());
    } catch (e) {
      ToastUtil.showToast(e is String ? e : 'Could not delete the announcement.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    return Scaffold(
      appBar: const CustomAppBarTwo(title: 'Announcements'),
      body: _failed
          ? ErrorRetry(message: 'Could not load announcements.', onRetry: _load)
          : items == null
              ? const ListSkeleton(rows: 3, rowHeight: 90)
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                  children: [
                    SellerFormSection(
                      title: 'New announcement',
                      hint: 'Enrolled learners get a notification and an email. You can post 3 a day for one course.',
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        SellerInput(controller: _text, hintText: 'Write your message', maxLines: 4, maxLength: 1000, enabled: !_busy),
                        const SizedBox(height: 10),
                        LuxeButton(key: const Key('postAnnouncement'), label: 'Post announcement', loading: _busy, onPressed: _busy ? null : _post),
                      ]),
                    ),
                    const SizedBox(height: 16),
                    if (items.isEmpty)
                      const SellerNoteCard(text: 'You have not posted any announcements for this course yet.')
                    else
                      for (final a in items)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: LuxeSurface(
                            child: ListTile(
                              key: Key('announcement_${a.id}'),
                              title: Text(a.message, style: const TextStyle(fontSize: 14, height: 1.4)),
                              subtitle: Text([if (a.createdAt != null) AppFormat.date('d MMM yyyy', a.createdAt!), if (a.notified) 'Learners notified'].join(' · ')),
                              trailing: IconButton(key: Key('deleteAnnouncement_${a.id}'), tooltip: 'Delete', icon: const Icon(Icons.delete_outline_rounded), onPressed: () => _remove(a)),
                            ),
                          ),
                        ),
                  ],
                ),
    );
  }
}
