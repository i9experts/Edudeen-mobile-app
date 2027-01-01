import 'package:book_store_app/app/bottom_bar/controllers/bottom_navbar_controller.dart';
import 'package:book_store_app/app/bottom_bar/widget/app_nav_bar.dart';
import 'package:book_store_app/app/modules/library/controllers/library_controller.dart';
import 'package:book_store_app/app/modules/library/models/library_models.dart';
import 'package:book_store_app/app/modules/library/widgets/streak_card.dart';
import 'package:book_store_app/app/services/offline_library_service.dart';
import 'package:book_store_app/app/modules/product_details/widgets/report_sheet.dart';
import 'package:book_store_app/app/routes/app_pages.dart';
import 'package:book_store_app/core/design/luxe.dart';
import 'package:book_store_app/core/design/luxe_commerce.dart';
import 'package:book_store_app/core/design/luxe_widgets.dart';
import 'package:book_store_app/core/theme/base_spacing.dart';
import 'package:book_store_app/core/widgets/base_empty_view.dart';
import 'package:book_store_app/core/widgets/base_error_view.dart';
import 'package:book_store_app/utils/app_format.dart';
import 'package:book_store_app/app/data/services/network_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Library tab (docs §5.9): Files | Courses, each with loading skeleton,
/// error + Retry, empty and signed-out states.
class LibraryView extends StatefulWidget {
  const LibraryView({super.key});

  @override
  State<LibraryView> createState() => _LibraryViewState();
}

class _LibraryViewState extends State<LibraryView> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final c = Get.isRegistered<LibraryController>() ? Get.find<LibraryController>() : Get.put(LibraryController());
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(20, 14, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Library'.tr, style: TextStyle(fontFamily: Luxe.serif, fontSize: 22, height: 1.15, fontWeight: FontWeight.w600, color: cs.onSurface)),
                  const SizedBox(height: 14),
                  LuxeSegmented(items: ['Files'.tr, 'Courses'.tr, 'Offline'.tr], index: _tab, onChanged: (i) => setState(() => _tab = i)),
                ],
              ),
            ),
            const StreakCard(),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: KeyedSubtree(key: ValueKey(_tab), child: switch (_tab) { 0 => _FilesTab(c: c), 1 => _CoursesTab(c: c), _ => _OfflineTab(c: c) }),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Shared pieces ────────────────────────────────────────────────────────

class _GuestState extends StatelessWidget {
  const _GuestState();

  @override
  Widget build(BuildContext context) {
    return BaseEmptyView(
      icon: Icons.lock_outline_rounded,
      title: 'Sign in to see your library'.tr,
      subtitle:
          'Digital files and courses you buy or avail for free appear here.'.tr,
      actionLabel: 'Sign in'.tr,
      onAction: () async {
        await Get.toNamed(Routes.authTabView);
        if (Get.isRegistered<LibraryController>()) {
          Get.find<LibraryController>().loadAll();
        }
      },
    );
  }
}

class _ListSkeleton extends StatelessWidget {
  const _ListSkeleton();

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context).colorScheme.surfaceContainerHighest;
    Widget bar(double w, double h) => Container(
          width: w,
          height: h,
          decoration: BoxDecoration(
            color: base,
            borderRadius: BorderRadius.circular(BaseRadius.sm),
          ),
        );
    return ListView.separated(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(BaseSpacing.md),
      itemCount: 6,
      separatorBuilder: (_, __) => const SizedBox(height: BaseSpacing.sm),
      itemBuilder: (_, __) => LuxeSurface(
        child: Padding(
          padding: const EdgeInsets.all(BaseSpacing.sm),
          child: Row(
            children: [
              bar(56, 72),
              const SizedBox(width: BaseSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    bar(double.infinity, 14),
                    const SizedBox(height: 8),
                    bar(120, 12),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Widget _thumb(BuildContext context, String? url, IconData fallback, {String title = ''}) {
  return SizedBox(
    width: 58,
    height: 76,
    child: LuxeProductCover(title: title, imageUrl: url, style: 'book', radius: 12),
  );
}

// ── Files ────────────────────────────────────────────────────────────────

class _FilesTab extends StatelessWidget {
  const _FilesTab({required this.c});
  final LibraryController c;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      switch (c.filesState.value) {
        case LibraryLoad.guest:
          return const _GuestState();
        case LibraryLoad.loading:
          return const _ListSkeleton();
        case LibraryLoad.error:
          return BaseErrorView(
            message: (NetworkController.isOffline ? 'No internet connection. Please check your network.' : 'Something went wrong. Please try again.').tr,
            retryLabel: 'Try again'.tr,
            onRetry: c.loadFiles,
          );
        case LibraryLoad.ready:
          break;
      }
      final files = c.visibleFiles;
      return RefreshIndicator(
        onRefresh: c.loadFiles,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(BaseSpacing.md, BaseSpacing.sm,
              BaseSpacing.md, AppNavBar.bottomInset(context)),
          children: [
            Row(
              children: [
                LuxeChip(label: 'Last 30 days'.tr, selected: c.recentOnly.value, onTap: () => c.recentOnly.value = !c.recentOnly.value),
                const Spacer(),
                LuxeBadge('${files.length}', tone: LuxeTone.muted),
              ],
            ),
            const SizedBox(height: BaseSpacing.sm),
            if (files.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: BaseSpacing.xxl),
                child: BaseEmptyView(
                  icon: Icons.folder_open_rounded,
                  title: 'Your library is empty'.tr,
                  subtitle:
                      'Digital files and courses you buy or avail for free appear here.'.tr,
                  actionLabel: 'Browse resources'.tr,
                  onAction: () => Get.find<BottomNavController>()
                      .changeTab(BottomNavController.browse),
                ),
              )
            else
              for (final f in files) ...[
                _FileCard(file: f, c: c),
                const SizedBox(height: BaseSpacing.sm),
              ],
          ],
        ),
      );
    });
  }
}

class _FileCard extends StatelessWidget {
  const _FileCard({required this.file, required this.c});
  final LibraryFile file;
  final LibraryController c;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final date = AppFormat.date('d MMM yyyy', file.purchasedAt);
    return LuxeSurface(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => Get.toNamed(Routes.productDetailsView, arguments: {'productId': file.productId}),
        child: Padding(
          padding: const EdgeInsets.all(12),
          // The name and order number get the row; everything except the download button sits underneath.
          child: Column(children: [
            Row(children: [
              _thumb(context, file.image, Icons.description_outlined, title: file.name),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(file.name, key: Key('fileName_${file.key}'), maxLines: 3, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, height: 1.25, fontWeight: FontWeight.w600, color: cs.onSurface)),
                    const SizedBox(height: 3),
                    Text([if ((file.storeName ?? '').isNotEmpty) file.storeName!, date].join(' · '), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                    // Shrinks rather than breaking the number over two lines on a narrow phone.
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(AppFormat.ltr('#${file.orderNumber}'), key: Key('orderNumber_${file.key}'), style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                    ),
                    if (file.canDownload && !file.isCourse)
                      GestureDetector(
                        key: Key('fileProblem_${file.key}'),
                        behavior: HitTestBehavior.opaque,
                        onTap: () => ReportSheet.open(file.productId, fileProblem: true),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Text('Report a file problem'.tr, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Luxe.goldDeep)),
                        ),
                      ),
                  ],
                ),
              ),
              if (file.canDownload) ...[
                const SizedBox(width: 8),
                Obx(() {
                  final busy = c.downloads.isBusy(file.key);
                  return // 44 px gold download button; the behaviour is unchanged.
                    Semantics(
                      button: true,
                      label: busy ? 'Preparing…'.tr : 'Download'.tr,
                      child: GestureDetector(
                        onTap: busy ? null : () => c.download(file),
                        behavior: HitTestBehavior.opaque,
                        child: SizedBox(
                          width: 48,
                          height: 48,
                          child: Center(
                            child: Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(gradient: Luxe.goldGradient, borderRadius: BorderRadius.circular(15), boxShadow: Luxe.shadowGold),
                              child: busy
                                  ? const Padding(padding: EdgeInsets.all(13), child: CircularProgressIndicator(strokeWidth: 2, valueColor: AlwaysStoppedAnimation(Luxe.onGold)))
                                  : const Icon(Icons.download_rounded, color: Luxe.onGold),
                            ),
                          ),
                        ),
                      ),
                    );
                }),
              ],
            ]),
            if (file.canDownload) ...[
              Obx(() {
                final busy = c.downloads.isBusy(file.key);
                final zipping = c.zipBusy.value == file.key;
                final saved = c.offline.isSaved(file.key); // read here so the Obx updates when it changes
                return SizedBox(
                  width: double.infinity,
                  child: Wrap(alignment: WrapAlignment.end, spacing: 4, children: [
                    // Several files -> one ZIP (B8).
                    if (file.fileCount > 1)
                      TextButton(
                        key: Key('downloadAll_${file.key}'),
                        style: TextButton.styleFrom(minimumSize: const Size(44, 44), foregroundColor: Luxe.goldDeep),
                        onPressed: zipping ? null : () => c.downloadAll(file),
                        child: Text(zipping ? 'Preparing…'.tr : '${'Download all'.tr} (${file.fileCount})', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                      ),
                    // Keep a copy on the phone for use without internet.
                    TextButton.icon(
                      key: Key('saveOffline_${file.key}'),
                      style: TextButton.styleFrom(minimumSize: const Size(44, 44), foregroundColor: Luxe.goldDeep),
                      onPressed: busy ? null : (saved ? () => c.openOffline(file.key) : () => c.saveOffline(file)),
                      icon: Icon(saved ? Icons.offline_pin_rounded : Icons.download_for_offline_outlined, size: 16),
                      label: Text(saved ? 'Open offline'.tr : 'Save offline'.tr, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                    ),
                  ]),
                );
              }),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  key: Key('studyBuddy_${file.key}'),
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(44), foregroundColor: Luxe.goldDeep),
                  onPressed: () => Get.toNamed(Routes.studyBuddy, arguments: {'id': file.productId}),
                  icon: const Icon(Icons.auto_awesome_outlined, size: 16),
                  label: Text('Ask Study Buddy'.tr, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                ),
              ),
            ] else
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: file.unavailable == 'expired'
                        ? LuxeBadge('Download period ended'.tr, tone: LuxeTone.bad)
                        : !file.available
                            ? LuxeBadge('No longer available'.tr, tone: LuxeTone.muted)
                            : LuxeBadge('Awaiting payment'.tr, tone: LuxeTone.warn),
                  ),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}

// ── Courses ──────────────────────────────────────────────────────────────

class _CoursesTab extends StatelessWidget {
  const _CoursesTab({required this.c});
  final LibraryController c;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      switch (c.coursesState.value) {
        case LibraryLoad.guest:
          return const _GuestState();
        case LibraryLoad.loading:
          return const _ListSkeleton();
        case LibraryLoad.error:
          return BaseErrorView(
            message: (NetworkController.isOffline ? 'No internet connection. Please check your network.' : 'Something went wrong. Please try again.').tr,
            retryLabel: 'Try again'.tr,
            onRetry: c.loadCourses,
          );
        case LibraryLoad.ready:
          break;
      }
      if (c.courses.isEmpty) {
        return RefreshIndicator(
          onRefresh: c.loadCourses,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              const SizedBox(height: BaseSpacing.xxxl),
              BaseEmptyView(
                icon: Icons.play_lesson_outlined,
                title: 'No courses yet'.tr,
                subtitle: 'Online courses you enrol in appear here.'.tr,
                actionLabel: 'Browse resources'.tr,
                onAction: () => Get.find<BottomNavController>()
                    .changeTab(BottomNavController.browse),
              ),
            ],
          ),
        );
      }
      final resume = c.resumeCourse;
      return RefreshIndicator(
        onRefresh: c.loadCourses,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(BaseSpacing.md, BaseSpacing.sm,
              BaseSpacing.md, AppNavBar.bottomInset(context)),
          children: [
            if (resume != null) ...[
              _ResumeCard(course: resume),
              const SizedBox(height: BaseSpacing.md),
            ],
            for (final course in c.courses) ...[
              _CourseCard(course: course),
              const SizedBox(height: BaseSpacing.sm),
            ],
          ],
        ),
      );
    });
  }
}

/// The in-app course player is a later phase; until then a course opens on
/// edudeen.com in the in-app browser.
Future<void> _openCourse(LibraryCourse course) async {
  final slug = course.slug;
  if (slug == null) return;
  await Get.toNamed(Routes.coursePlayer, arguments: {'slug': slug});
}

class _ResumeCard extends StatelessWidget {
  const _ResumeCard({required this.course});
  final LibraryCourse course;

  @override
  Widget build(BuildContext context) {
    return LuxeRise(
      child: LuxeHeroCard(
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('CONTINUE LEARNING'.tr, style: const TextStyle(fontSize: 12, letterSpacing: 1.4, fontWeight: FontWeight.w600, color: Luxe.goldLight)),
                  const SizedBox(height: 6),
                  Text(course.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontFamily: Luxe.serif, fontSize: 22, height: 1.2, fontWeight: FontWeight.w600, color: Colors.white)),
                  const SizedBox(height: 14),
                  if (course.slug != null)
                    LuxeButton(label: 'Continue learning'.tr, icon: Icons.play_arrow_rounded, expand: false, height: 46, onPressed: () => _openCourse(course)),
                ],
              ),
            ),
            if (course.progress != null) ...[
              const SizedBox(width: 12),
              // Real progress only; the ring is on a dark card so it is drawn white-labelled.
              Theme(
                data: Theme.of(context).copyWith(colorScheme: Theme.of(context).colorScheme.copyWith(onSurface: Colors.white, outlineVariant: Colors.white24)),
                child: LuxeProgressRing(percent: course.progress!, size: 64, stroke: 6),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CourseCard extends StatelessWidget {
  const _CourseCard({required this.course});
  final LibraryCourse course;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return LuxeSurface(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: course.slug == null || course.accessExpired ? null : () => _openCourse(course),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              _thumb(context, course.image, Icons.play_lesson_outlined, title: course.title),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(course.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, height: 1.25, fontWeight: FontWeight.w600, color: cs.onSurface)),
                    const SizedBox(height: 6),
                    if (course.accessExpired)
                      LuxeBadge('Access ended'.tr, tone: LuxeTone.bad)
                    else if (course.progress != null)
                      Text('${course.progress!.round()}% ${'complete'.tr}', style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (course.accessExpired)
                Icon(Icons.lock_clock_outlined, size: 30, color: cs.onSurfaceVariant)
              else if (course.progress != null)
                LuxeProgressRing(percent: course.progress!, size: 52)
              else
                Icon(course.started ? Icons.play_circle_fill_rounded : Icons.play_circle_outline_rounded, size: 34, color: Luxe.goldDeep),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Offline ──────────────────────────────────────────────────────────────

/// Files kept on this phone. Works without internet and without loading the library first.
class _OfflineTab extends StatelessWidget {
  const _OfflineTab({required this.c});
  final LibraryController c;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Obx(() {
      final byKey = <String, List<OfflineFile>>{};
      for (final f in c.offline.items) {
        byKey.putIfAbsent(f.key, () => []).add(f);
      }
      if (byKey.isEmpty) {
        return Padding(
          padding: const EdgeInsets.only(top: BaseSpacing.xxl),
          child: BaseEmptyView(
            icon: Icons.download_for_offline_outlined,
            title: 'Nothing saved on this phone'.tr,
            subtitle: 'Tap "Save offline" on a file to read it without internet.'.tr,
          ),
        );
      }
      return ListView(
        padding: EdgeInsets.fromLTRB(BaseSpacing.md, BaseSpacing.sm, BaseSpacing.md, AppNavBar.bottomInset(context)),
        children: [
          Text('${'Using'.tr} ${OfflineLibraryService.sizeLabel(c.offline.totalBytes)} ${'on this phone'.tr}', key: const Key('offlineTotal'), style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
          const SizedBox(height: BaseSpacing.sm),
          for (final e in byKey.entries) ...[
            LuxeSurface(
              key: Key('offline_${e.key}'),
              child: ListTile(
                contentPadding: const EdgeInsetsDirectional.only(start: 12, end: 4),
                leading: const Icon(Icons.offline_pin_rounded, color: Luxe.goldDeep),
                title: Text(e.value.first.productName, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text('${e.value.length} ${e.value.length == 1 ? 'file'.tr : 'files'.tr} · ${OfflineLibraryService.sizeLabel(e.value.fold(0, (a, f) => a + f.size))} · ${AppFormat.date('d MMM yyyy', e.value.first.savedAt)}'),
                onTap: () => c.openOffline(e.key),
                trailing: IconButton(key: Key('removeOffline_${e.key}'), tooltip: 'Remove from this phone'.tr, icon: const Icon(Icons.delete_outline_rounded), onPressed: () => c.removeOffline(e.key)),
              ),
            ),
            const SizedBox(height: BaseSpacing.sm),
          ],
        ],
      );
    });
  }
}
