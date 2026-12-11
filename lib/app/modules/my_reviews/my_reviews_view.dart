import 'package:book_store_app/app/components/review_media_strip.dart';
import 'package:book_store_app/app/components/buyer_states.dart';
import 'package:book_store_app/app/components/custom_app_bar_two.dart';
import 'package:book_store_app/core/design/luxe.dart';
import 'package:book_store_app/core/design/luxe_commerce.dart';
import 'package:book_store_app/core/design/luxe_widgets.dart';
import 'package:book_store_app/app/data/models/rating/review_model.dart';
import 'package:book_store_app/app/data/repositories/rating_repository.dart';
import 'package:book_store_app/utils/toast_util.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// My reviews (/account/reviews, B7): GET /api/rating/my-reviews, delete.
class MyReviewsView extends StatefulWidget {
  const MyReviewsView({super.key, this.repo});
  final RatingRepository? repo;

  @override
  State<MyReviewsView> createState() => _MyReviewsViewState();
}

class _MyReviewsViewState extends State<MyReviewsView> {
  late final RatingRepository _repo = widget.repo ?? RatingRepository();
  List<ReviewModel>? _items;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _items = null;
      _failed = false;
    });
    try {
      final r = await _repo.fetchMyReviews();
      if (mounted) setState(() => _items = r);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _delete(ReviewModel r) async {
    final context = this.context;
    final cs = Theme.of(context).colorScheme;
    final ok = await Get.dialog<bool>(Dialog(
      backgroundColor: cs.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(color: const Color(0xFFDE4560).withValues(alpha: .12), borderRadius: BorderRadius.circular(16)),
            child: const Icon(Icons.delete_outline_rounded, color: Color(0xFFDE4560)),
          ),
          const SizedBox(height: 14),
          Text('Delete this review?'.tr, style: TextStyle(fontFamily: Luxe.serif, fontSize: 17, fontWeight: FontWeight.w600, color: cs.onSurface)),
          const SizedBox(height: 18),
          Row(children: [
            Expanded(child: LuxeButton(label: 'Cancel'.tr, style: LuxeButtonStyle.ghost, height: 46, onPressed: () => Get.back(result: false))),
            const SizedBox(width: 10),
            Expanded(child: LuxeButton(label: 'Delete'.tr, style: LuxeButtonStyle.danger, height: 46, onPressed: () => Get.back(result: true))),
          ]),
        ]),
      ),
    ));
    if (ok != true) return;
    if (await _repo.deleteReview(r.reviewId)) {
      setState(() => _items?.removeWhere((x) => x.reviewId == r.reviewId));
      ToastUtil.showToast('Review deleted'.tr);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    Widget body;
    if (_failed) {
      body = BuyerError(message: 'Could not load your reviews.'.tr, onRetry: _load);
    } else if (_items == null) {
      body = const BuyerSkeleton(rows: 3, rowHeight: 120);
    } else if (_items!.isEmpty) {
      body = BuyerEmpty(icon: Icons.rate_review_outlined, title: 'No reviews yet'.tr, body: 'You can review items from your orders after they arrive.'.tr);
    } else {
      body = RefreshIndicator(
        color: Luxe.goldDeep,
        onRefresh: _load,
        child: ListView.separated(
          padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 20, 28),
          itemCount: _items!.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (_, i) {
            final r = _items![i];
            return LuxeRise(
              order: i > 5 ? 5 : i,
              child: LuxeSurface(
                key: Key('myReview_${r.reviewId}'),
                padding: const EdgeInsets.all(14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(color: Luxe.gold.withValues(alpha: .16), borderRadius: BorderRadius.circular(14)),
                      clipBehavior: Clip.antiAlias,
                      child: (r.product?.image ?? '').isNotEmpty
                          ? CachedNetworkImage(imageUrl: r.product!.image!, width: 48, height: 48, memCacheWidth: 144, fit: BoxFit.cover)
                          : const Icon(Icons.rate_review_outlined, size: 22, color: Luxe.goldDeep),
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: Text(r.product?.name ?? '', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: cs.onSurface), maxLines: 2, overflow: TextOverflow.ellipsis)),
                    IconButton(
                      tooltip: 'Delete'.tr,
                      style: IconButton.styleFrom(minimumSize: const Size(44, 44)),
                      onPressed: () => _delete(r),
                      icon: Icon(Icons.delete_outline_rounded, color: cs.onSurfaceVariant),
                    ),
                  ]),
                  if (r.rating != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Row(children: [for (var k = 1; k <= 5; k++) Icon(k <= r.rating!.round() ? Icons.star_rounded : Icons.star_border_rounded, size: 18, color: Luxe.gold)]),
                    ),
                  if (r.commentText.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text(r.commentText, style: TextStyle(fontSize: 14, height: 1.4, color: cs.onSurface))),
                  if (r.usedFor != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: LuxeBadge('${'Used'.tr}: ${ReviewRules.usedForLabel(r.usedFor!).tr}', key: Key('myReviewUsedFor_${r.reviewId}')),
                      ),
                    ),
                  if (r.media.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Wrap(spacing: 8, runSpacing: 8, key: Key('myReviewPhotos_${r.reviewId}'), children: [
                        for (final url in r.media.take(ReviewRules.maxPhotos))
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: CachedNetworkImage(imageUrl: url, width: 56, height: 56, memCacheWidth: 168, fit: BoxFit.cover,
                                errorWidget: (_, __, ___) => const SizedBox(width: 56, height: 56, child: Icon(Icons.broken_image_outlined))),
                          ),
                      ]),
                    ),
                  if (r.video != null) ReviewMediaStrip(video: r.video),
                  if (r.sellerReply != null)
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(top: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: cs.surfaceContainerHighest.withValues(alpha: .5), borderRadius: BorderRadius.circular(14)),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('Seller response'.tr, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Luxe.goldDeep)),
                        const SizedBox(height: 2),
                        Text(r.sellerReply!.text, style: TextStyle(fontSize: 14, height: 1.4, color: cs.onSurface)),
                      ]),
                    ),
                ]),
              ),
            );
          },
        ),
      );
    }
    return Scaffold(appBar: CustomAppBarTwo(title: 'My reviews'.tr), body: body);
  }
}

/// Report a review (buyer): POST /api/rating/:reviewId/report-by-buyer
/// (backend fix #6). Goes to the Edudeen moderation queue.
class ReportReviewSheet extends StatefulWidget {
  const ReportReviewSheet({super.key, required this.review, this.repo});
  final ReviewModel review;
  final RatingRepository? repo;

  static Future<void> open(ReviewModel r) =>
      Get.bottomSheet(ReportReviewSheet(review: r), isScrollControlled: true, backgroundColor: Get.theme.colorScheme.surface);

  @override
  State<ReportReviewSheet> createState() => _ReportReviewSheetState();
}

class _ReportReviewSheetState extends State<ReportReviewSheet> {
  late final RatingRepository _repo = widget.repo ?? RatingRepository();
  final _details = TextEditingController();
  String? _reason;
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_reason == null) return setState(() => _error = 'Choose a reason.'.tr);
    if (_reason == 'other' && _details.text.trim().length < ReportReasons.otherMin) {
      return setState(() => _error = 'Please tell us more (at least 5 characters).'.tr);
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final r = await _repo.reportReview(reviewId: widget.review.reviewId, reasonCode: _reason!, text: _details.text);
    if (!mounted) return;
    setState(() => _busy = false);
    if (r.ok) {
      Get.back();
      ToastUtil.showToast('Thanks. Our team will check this review.'.tr);
    } else if (r.alreadyReported) {
      Get.back();
      ToastUtil.showToast('You already reported this review.'.tr);
    } else {
      setState(() => _error = r.message ?? 'Could not send your report. Please try again.'.tr);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 12, 20, MediaQuery.of(context).viewInsets.bottom + 16),
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: cs.outlineVariant, borderRadius: BorderRadius.circular(2)))),
          const SizedBox(height: 16),
          Text('Report this review'.tr, style: TextStyle(fontFamily: Luxe.serif, fontSize: 17, fontWeight: FontWeight.w600, color: cs.onSurface)),
          const SizedBox(height: 14),
          for (final code in ReportReasons.codes)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: LuxeOptionCard(
                key: Key('reportReason_$code'),
                selected: _reason == code,
                onTap: () => setState(() => _reason = code),
                child: Text(ReportReasons.label(code).tr, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: cs.onSurface)),
              ),
            ),
          const SizedBox(height: 4),
          LuxeField(label: 'Details (optional)'.tr, controller: _details, maxLines: 3, maxLength: ReportReasons.textMax),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_error!, key: const Key('reportError'), style: TextStyle(fontSize: 12, color: cs.error)),
            ),
          const SizedBox(height: 14),
          LuxeButton(key: const Key('reportSend'), label: 'Send report'.tr, onPressed: _busy ? null : _send),
        ]),
      ),
    );
  }
}
