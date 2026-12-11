import 'package:book_store_app/app/components/custom_app_bar_two.dart';
import 'package:book_store_app/app/data/repositories/seller_students_repository.dart';
import 'package:book_store_app/app/modules/seller/widgets/screen_states.dart';
import 'package:book_store_app/app/modules/seller_course/controllers/students_controller.dart';
import 'package:book_store_app/core/design/luxe.dart';
import 'package:book_store_app/core/design/luxe_commerce.dart';
import 'package:book_store_app/core/design/luxe_seller.dart';
import 'package:book_store_app/core/design/luxe_widgets.dart';
import 'package:book_store_app/core/design/luxe_filter.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

/// Students roster (English, seller panel; checklist #14b).
class StudentsView extends GetView<StudentsController> {
  const StudentsView({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: CustomAppBarTwo(
        title: 'Students',
        actions: [
          Obx(() => IconButton(
                key: const Key('exportStudents'),
                tooltip: 'Export CSV',
                style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
                onPressed: controller.exporting.value || controller.rows.isEmpty ? null : controller.exportCsv,
                icon: controller.exporting.value
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.download_rounded),
              )),
        ],
      ),
      body: Obx(() {
        final p = controller.page.value;
        return RefreshIndicator(
          onRefresh: controller.load,
          child: NotificationListener<ScrollNotification>(
            onNotification: (n) {
              if (n.metrics.extentAfter < 300) controller.loadMore();
              return false;
            },
            child: ListView(padding: const EdgeInsets.only(bottom: 24), children: [
              if (!controller.failed.value)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: IntrinsicHeight(
                    child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Expanded(child: SellerStatCard(label: 'Students', valueText: '${p.totalStudents}')),
                      const SizedBox(width: 8),
                      Expanded(child: SellerStatCard(label: 'Avg. completion', valueText: p.avgCompletionPct == null ? '–' : '${p.avgCompletionPct!.round()}%')),
                      const SizedBox(width: 8),
                      Expanded(child: SellerStatCard(label: 'Active 7 d', valueText: '${p.active7d}')),
                    ]),
                  ),
                ),
              const SizedBox(height: 8),
              LuxeFilterBar<StudentStatus>(
                title: 'Filter students',
                noun: 'students',
                values: StudentStatus.values,
                selected: controller.status.value,
                labelOf: (s) => s.label,
                countOf: (s) => p.counts[s] ?? 0,
                keyOf: (s) => Key('st_${s.name}'),
                onSelected: controller.setStatus,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                child: Row(children: [
                  Expanded(
                    child: TextField(
                      key: const Key('studentSearch'),
                      onChanged: controller.onSearch,
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.search_rounded),
                        hintText: 'Search students',
                        filled: true,
                        fillColor: cs.surfaceContainerHighest,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  PopupMenuButton<StudentSort>(
                    tooltip: 'Sort',
                    style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
                    initialValue: controller.sort.value,
                    onSelected: controller.setSort,
                    icon: const Icon(Icons.sort_rounded),
                    itemBuilder: (_) => [for (final s in StudentSort.values) PopupMenuItem(value: s, child: Text(s.label))],
                  ),
                ]),
              ),
              if (p.products.length > 1)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: DropdownButtonFormField<String?>(
                    initialValue: controller.productId.value,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: 'Product',
                      filled: true,
                      fillColor: cs.surfaceContainerHighest,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                    ),
                    items: [
                      const DropdownMenuItem<String?>(value: null, child: Text('All products')),
                      for (final pr in p.products)
                        DropdownMenuItem<String?>(value: pr.id, child: Text(pr.name, overflow: TextOverflow.ellipsis)),
                    ],
                    onChanged: controller.setProduct,
                  ),
                ),
              const SizedBox(height: 12),
              if (controller.isLoading.value)
                const SizedBox(height: 400, child: ListSkeleton(rows: 5))
              else if (controller.failed.value)
                SizedBox(height: 320, child: ErrorRetry(message: 'Could not load your students.', onRetry: controller.load))
              else if (controller.rows.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 32),
                  child: EmptyMessage(
                    icon: Icons.school_outlined,
                    title: 'No students yet',
                    body: 'Buyers of your digital products and courses show here, with their progress.',
                  ),
                )
              else
                for (final s in controller.rows) _StudentTile(student: s, controller: controller),
              if (controller.isLoadingMore.value)
                const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator())),
            ]),
          ),
        );
      }),
    );
  }
}

LuxeTone _toneOf(StudentStatus s) => switch (s) {
      StudentStatus.completed => LuxeTone.ok,
      StudentStatus.inactive => LuxeTone.warn,
      StudentStatus.notStarted => LuxeTone.muted,
      _ => LuxeTone.gold,
    };

class _StudentTile extends StatelessWidget {
  const _StudentTile({required this.student, required this.controller});
  final StudentRow student;
  final StudentsController controller;

  @override
  Widget build(BuildContext context) {
    final s = student;
    final cs = Theme.of(context).colorScheme;
    final df = DateFormat('d MMM y');
    final meta = [
      if (s.lessonsDone != null) '${s.lessonsDone}${s.lessonsTotal != null ? '/${s.lessonsTotal}' : ''} lessons',
      if (s.downloads != null) '${s.downloads} downloads',
      if (s.isFree) 'Free',
      if (s.enrolledAt != null) 'Joined ${df.format(s.enrolledAt!.toLocal())}',
      if (s.lastActivityAt != null) 'Active ${df.format(s.lastActivityAt!.toLocal())}',
    ].join(' · ');
    return Padding(
      key: Key('student_${s.buyerId}_${s.productId}'),
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: LuxeSurface(
        padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(s.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontFamily: Luxe.serif, fontSize: 16, fontWeight: FontWeight.w600, color: cs.onSurface))),
                if (s.status != null) ...[const SizedBox(width: 8), LuxeBadge(s.status!.label, tone: _toneOf(s.status!))],
              ]),
              if (s.maskedEmail != null) Text(StudentRow.mask(s.maskedEmail!), style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant)),
              if (s.productName != null) Text(s.productName!, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant)),
              if (s.progressPct != null) ...[
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(3), child: LinearProgressIndicator(minHeight: 6, value: (s.progressPct!.clamp(0, 100)) / 100))),
                  const SizedBox(width: 8),
                  Text('${s.progressPct}%', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: cs.onSurface)),
                ]),
              ],
              if (meta.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(meta, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
              ],
            ]),
          ),
          Obx(() => IconButton(
                key: Key('msg_${s.buyerId}'),
                tooltip: 'Message student',
                style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
                onPressed: s.buyerId.isEmpty || controller.opening.contains(s.buyerId) ? null : () => controller.message(s),
                icon: controller.opening.contains(s.buyerId)
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.chat_bubble_outline_rounded),
              )),
        ]),
      ),
    );
  }
}
