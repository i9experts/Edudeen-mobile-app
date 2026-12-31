import 'package:book_store_app/app/components/buyer_states.dart';
import 'package:book_store_app/app/data/repositories/course_repository.dart';
import 'package:book_store_app/app/modules/course_player/controllers/course_player_controller.dart';
import 'package:book_store_app/app/routes/app_pages.dart';
import 'package:book_store_app/core/design/luxe.dart';
import 'package:book_store_app/core/design/luxe_commerce.dart';
import 'package:book_store_app/core/design/luxe_widgets.dart';
import 'package:book_store_app/app/modules/course_player/widgets/course_engage_card.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Course player (B1). Buyer screen: .tr strings, RTL-safe (EdgeInsetsDirectional).
class CoursePlayerView extends GetView<CoursePlayerController> {
  const CoursePlayerView({super.key});

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => controller.touched(),
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: 64,
          leadingWidth: 64,
          leading: Center(
            child: Semantics(
              button: true,
              label: 'Back'.tr,
              child: GestureDetector(
                onTap: () => Get.back(),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(
                      color: Theme.of(context).colorScheme.outlineVariant,
                    ),
                  ),
                  child: const Icon(Icons.arrow_back_rounded, size: 22),
                ),
              ),
            ),
          ),
          title: Obx(
            () => Text(
              controller.course.value?.name ?? 'Course'.tr,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: Luxe.serif,
                fontSize: 22,
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ),
        ),
        body: Obx(() {
          if (controller.isLoading.value) {
            return const BuyerSkeleton(rows: 4, rowHeight: 90);
          }
          if (controller.failed.value || controller.course.value == null) {
            return BuyerError(
              message: 'Could not open this course.'.tr,
              onRetry: controller.load,
            );
          }
          if (controller.lessons.isEmpty) {
            return BuyerEmpty(
              icon: Icons.play_lesson_outlined,
              title: 'No lessons yet'.tr,
              body: 'The teacher is still preparing this course.'.tr,
            );
          }
          return Stack(
            children: [
              ListView(
                padding: const EdgeInsets.only(bottom: 24),
                children: [
                  const _Media(),
                  const _LessonActions(),
                  if (controller.currentId.value != null)
                    CourseEngageCard(
                      key: ValueKey('engage_${controller.currentId.value}'),
                      slug: controller.slug,
                      lessonId: controller.currentId.value!,
                      positionSeconds: controller.positionSeconds,
                    ),
                  const _CertificateCard(),
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      20,
                      18,
                      20,
                      4,
                    ),
                    child: Row(
                      children: [
                        LuxeProgressRing(
                          percent: controller.percent.toDouble(),
                          size: 56,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            'Progress'.tr,
                            style: TextStyle(
                              fontFamily: Luxe.serif,
                              fontSize: 22,
                              fontWeight: FontWeight.w600,
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 20, 0),
                    child: Text(
                      'COURSE OUTLINE'.tr,
                      style: const TextStyle(
                        fontSize: 12,
                        letterSpacing: 1.6,
                        fontWeight: FontWeight.w600,
                        color: Luxe.goldDeep,
                      ),
                    ),
                  ),
                  for (final s in controller.course.value!.sections) ...[
                    Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        20,
                        14,
                        20,
                        6,
                      ),
                      child: Text(
                        s.title,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: 20,
                      ),
                      child: LuxeSurface(
                        child: Column(
                          children: [
                            for (var i = 0; i < s.lessons.length; i++) ...[
                              _LessonTile(lesson: s.lessons[i]),
                              if (i < s.lessons.length - 1)
                                Divider(
                                  height: 1,
                                  indent: 62,
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.outlineVariant,
                                ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              if (controller.askingStillThere.value) const _StillThere(),
            ],
          );
        }),
      ),
    );
  }
}

class _Media extends GetView<CoursePlayerController> {
  const _Media();

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final l = controller.lesson.value;
      Widget child;
      if (controller.lessonLoading.value) {
        child = const Center(child: CircularProgressIndicator());
      } else if (controller.lessonFailed.value || l == null) {
        child = BuyerError(
          message: 'Could not load this lesson.'.tr,
          onRetry: () => controller.currentId.value == null
              ? null
              : controller.openLesson(controller.currentId.value!),
        );
      } else if (l.isNativeVideo && controller.video != null) {
        child = _NativeVideo(video: controller.video!);
      } else if (l.isExternalVideo) {
        final embed = LessonContent.embedUrl(l.url!);
        child = embed == null
            ? Center(
                child: TextButton(
                  style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                  onPressed: () => launchUrl(
                    Uri.parse(l.url!),
                    mode: LaunchMode.externalApplication,
                  ),
                  child: Text('Open video'.tr),
                ),
              )
            : _Embed(key: ValueKey(embed), url: embed);
      } else {
        child = _NonVideo(lesson: l);
      }
      return Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(20, 4, 20, 0),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: AspectRatio(
            aspectRatio: 16 / 9,
            child: DecoratedBox(
              decoration: const BoxDecoration(gradient: Luxe.heroGradient),
              child: child,
            ),
          ),
        ),
      );
    });
  }
}

class _NativeVideo extends GetView<CoursePlayerController> {
  const _NativeVideo({required this.video});
  final VideoPlayerController video;

  String _fmt(Duration d) =>
      '${d.inMinutes.remainder(60).toString().padLeft(2, '0')}:${d.inSeconds.remainder(60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      controller.videoTick.value; // rebuild on progress
      final v = video.value;
      final total = v.duration.inMilliseconds.toDouble();
      final pos = v.position.inMilliseconds
          .clamp(0, v.duration.inMilliseconds)
          .toDouble();
      final done = controller.isDone(controller.currentId.value ?? '');
      return Stack(
        alignment: Alignment.bottomCenter,
        children: [
          Center(
            child: AspectRatio(
              aspectRatio: v.aspectRatio == 0 ? 16 / 9 : v.aspectRatio,
              child: VideoPlayer(video),
            ),
          ),
          Container(
            color: Colors.black45,
            padding: const EdgeInsetsDirectional.fromSTEB(4, 0, 12, 0),
            child: Row(
              children: [
                IconButton(
                  key: const Key('playPause'),
                  tooltip: v.isPlaying ? 'Pause'.tr : 'Play'.tr,
                  style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
                  color: Colors.white,
                  onPressed: controller.togglePlay,
                  icon: Icon(
                    v.isPlaying
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                  ),
                ),
                Expanded(
                  child: Slider(
                    key: const Key('seekBar'),
                    value: total <= 0 ? 0 : pos,
                    max: total <= 0 ? 1 : total,
                    // Not yet complete: the bar cannot go past what was watched.
                    secondaryTrackValue: done || total <= 0
                        ? null
                        : controller.maxWatched.inMilliseconds
                              .clamp(0, total.toInt())
                              .toDouble(),
                    onChanged: total <= 0 ? null : (_) {},
                    onChangeEnd: (x) =>
                        controller.seek(Duration(milliseconds: x.round())),
                  ),
                ),
                Text(
                  '${_fmt(v.position)} / ${_fmt(v.duration)}',
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      );
    });
  }
}

class _Embed extends StatefulWidget {
  const _Embed({super.key, required this.url});
  final String url;

  @override
  State<_Embed> createState() => _EmbedState();
}

class _EmbedState extends State<_Embed> {
  late final WebViewController _web = WebViewController()
    ..setJavaScriptMode(JavaScriptMode.unrestricted)
    ..setBackgroundColor(Colors.black)
    ..loadRequest(Uri.parse(widget.url));

  @override
  Widget build(BuildContext context) => WebViewWidget(controller: _web);
}

class _NonVideo extends StatelessWidget {
  const _NonVideo({required this.lesson});
  final LessonContent lesson;

  @override
  Widget build(BuildContext context) {
    final white = Theme.of(
      context,
    ).textTheme.bodyMedium?.copyWith(color: Colors.white);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              lesson.type == 'pdf'
                  ? Icons.picture_as_pdf_outlined
                  : lesson.type == 'quiz'
                  ? Icons.quiz_outlined
                  : Icons.article_outlined,
              color: Colors.white,
              size: 40,
            ),
            const SizedBox(height: 8),
            if (lesson.type == 'text' && lesson.text.trim().isNotEmpty)
              Text(lesson.text, style: white),
            if (lesson.type == 'pdf' && lesson.url != null)
              FilledButton.tonal(
                style: FilledButton.styleFrom(minimumSize: const Size(140, 48)),
                onPressed: () => launchUrl(
                  Uri.parse(lesson.url!),
                  mode: LaunchMode.inAppBrowserView,
                ),
                child: Text('Open PDF'.tr),
              ),
            if (lesson.type == 'quiz')
              Text(
                'This quiz opens on the Edudeen website.'.tr,
                style: white,
                textAlign: TextAlign.center,
              ),
          ],
        ),
      ),
    );
  }
}

class _LessonActions extends GetView<CoursePlayerController> {
  const _LessonActions();

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final cur = controller.current;
      if (cur == null) return const SizedBox.shrink();
      final done = controller.isDone(cur.id);
      final l = controller.lesson.value;
      String? hint;
      if (!done && l != null) {
        if (l.isNativeVideo) {
          hint = 'Watch to the end to unlock the next lesson.'.tr;
        }
        if (l.isExternalVideo && controller.externalWait.value > 0) {
          hint =
              '${'You can mark this lesson as watched in'.tr} ${controller.externalWait.value}s';
        }
      }
      final cs = Theme.of(context).colorScheme;
      return Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(20, 14, 20, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              cur.title,
              style: TextStyle(
                fontFamily: Luxe.serif,
                fontSize: 22,
                height: 1.2,
                fontWeight: FontWeight.w600,
                color: cs.onSurface,
              ),
            ),
            if (hint != null) ...[
              const SizedBox(height: 8),
              // The watch rules are unchanged: the hint explains what unlocks Next.
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Luxe.gold.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Luxe.gold.withValues(alpha: .4)),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.lock_outline_rounded,
                      size: 18,
                      color: Luxe.goldDeep,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        hint,
                        style: TextStyle(fontSize: 13, color: cs.onSurface),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                if (!done && (l?.isNativeVideo != true))
                  Expanded(
                    child: LuxeButton(
                      key: const Key('markComplete'),
                      style: LuxeButtonStyle.ghost,
                      height: 50,
                      icon: Icons.check_rounded,
                      label:
                          ((l?.isExternalVideo ?? false)
                                  ? 'Mark as watched'
                                  : 'Mark complete')
                              .tr,
                      onPressed: controller.canMarkComplete
                          ? controller.markComplete
                          : null,
                    ),
                  ),
                if (done)
                  Expanded(
                    child: Row(
                      children: [
                        const Icon(
                          Icons.check_circle_rounded,
                          color: Color(0xFF17A07A),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Completed'.tr,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: cs.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(width: 10),
                if (controller.next != null)
                  SizedBox(
                    width: 140,
                    child: LuxeButton(
                      key: const Key('nextLesson'),
                      height: 50,
                      icon: controller.canGoNext
                          ? Icons.skip_next_rounded
                          : Icons.lock_outline_rounded,
                      label: 'Next'.tr,
                      onPressed: controller.canGoNext
                          ? controller.goNext
                          : null,
                    ),
                  ),
              ],
            ),
          ],
        ),
      );
    });
  }
}

/// Shown when every lesson is complete and the course gives a certificate.
class _CertificateCard extends GetView<CoursePlayerController> {
  const _CertificateCard();

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final c = controller.course.value;
      final finished =
          controller.lessons.isNotEmpty &&
          controller.lessons.every((l) => controller.isDone(l.id));
      if (c == null || !c.certificateEnabled || !finished) {
        return const SizedBox.shrink();
      }
      final code = controller.certificateCode.value;
      return Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(20, 16, 20, 0),
        child: GestureDetector(
          key: const Key('certificateCard'),
          behavior: HitTestBehavior.opaque,
          onTap: () async {
            if (code != null) {
              Get.toNamed(Routes.certificateView, arguments: {'code': code});
            } else {
              final issued = await Get.toNamed(
                Routes.certificateDetails,
                arguments: {'slug': controller.slug},
              );
              if (issued is String && issued.isNotEmpty) {
                controller.certificateCode.value = issued;
              }
            }
          },
          child: LuxeHeroCard(
            radius: 22,
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    gradient: Luxe.goldGradient,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: const Icon(
                    Icons.workspace_premium_rounded,
                    color: Luxe.onGold,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        (code == null
                                ? 'Get your certificate'
                                : 'Your certificate')
                            .tr,
                        style: const TextStyle(
                          fontFamily: Luxe.serif,
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        code ?? 'Add the name to print on it.'.tr,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Luxe.mutedOnDark,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: Colors.white),
              ],
            ),
          ),
        ),
      );
    });
  }
}

class _LessonTile extends GetView<CoursePlayerController> {
  const _LessonTile({required this.lesson});
  final CourseLessonRef lesson;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final done = controller.isDone(lesson.id);
      final open = controller.isUnlocked(lesson.id);
      final active = controller.currentId.value == lesson.id;
      final cs = Theme.of(context).colorScheme;
      // done = green check, now = gold play, locked = lock (rules unchanged).
      final (icon, color) = done
          ? (Icons.check_rounded, const Color(0xFF17A07A))
          : active
          ? (Icons.play_arrow_rounded, Luxe.goldDeep)
          : open
          ? (
              lesson.type == 'video'
                  ? Icons.play_circle_outline_rounded
                  : Icons.article_outlined,
              cs.onSurfaceVariant,
            )
          : (
              Icons.lock_outline_rounded,
              cs.onSurfaceVariant.withValues(alpha: .6),
            );
      return Semantics(
        button: open && !active,
        label: lesson.title,
        child: InkWell(
          key: Key('lesson_${lesson.id}'),
          onTap: open && !active
              ? () => controller.openLesson(lesson.id)
              : null,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 60),
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(14, 8, 14, 8),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: .14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, size: 20, color: color),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          lesson.title,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: active
                                ? FontWeight.w600
                                : FontWeight.w600,
                            color: open ? cs.onSurface : cs.onSurfaceVariant,
                          ),
                        ),
                        Text(
                          [
                            if (lesson.durationMinutes != null)
                              '${lesson.durationMinutes} ${'min'.tr}',
                            (done
                                    ? 'Completed'
                                    : active
                                    ? 'Playing'
                                    : open
                                    ? ''
                                    : 'Locked')
                                .tr,
                          ].where((e) => e.isNotEmpty).join(' · '),
                          style: TextStyle(
                            fontSize: 12,
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    });
  }
}

class _StillThere extends GetView<CoursePlayerController> {
  const _StillThere();

  @override
  Widget build(BuildContext context) => Positioned.fill(
    child: ColoredBox(
      color: Colors.black54,
      child: Center(
        child: Container(
          margin: const EdgeInsets.all(32),
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(26),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Are you still there?'.tr,
                style: TextStyle(
                  fontFamily: Luxe.serif,
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'The video paused because there was no activity for a minute.'
                    .tr,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 18),
              LuxeButton(
                key: const Key('stillHere'),
                label: "I'm here, continue".tr,
                onPressed: controller.resumeAfterIdle,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
