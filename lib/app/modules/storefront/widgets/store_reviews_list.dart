import 'package:book_store_app/app/components/review_media_strip.dart';
import 'package:book_store_app/app/data/models/storefront/store_review_model.dart';
import 'package:book_store_app/app/data/repositories/storefront_repository.dart';
import 'package:book_store_app/core/design/luxe.dart';
import 'package:book_store_app/core/design/luxe_widgets.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Store page "Reviews" tab: GET /api/rating/store/:id/reviews, paged with
/// "Load more". Loading, error + Retry and the empty state are all handled.
class StoreReviewsList extends StatefulWidget {
  const StoreReviewsList({super.key, required this.storeId, this.repository});
  final String storeId;
  final StorefrontRepository? repository;

  @override
  State<StoreReviewsList> createState() => _StoreReviewsListState();
}

class _StoreReviewsListState extends State<StoreReviewsList> {
  final List<StoreReview> _reviews = [];
  StoreReviewsPage? _last;
  bool _loading = true, _failed = false, _more = false;

  StorefrontRepository get _repo => widget.repository ?? StorefrontRepository();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final page = await _repo.getStoreReviews(widget.storeId);
      if (!mounted) return;
      setState(() {
        _reviews
          ..clear()
          ..addAll(page.reviews);
        _last = page;
        _loading = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _failed = true;
        });
      }
    }
  }

  Future<void> _loadMore() async {
    final last = _last;
    if (last == null || !last.hasMore || _more) return;
    setState(() => _more = true);
    try {
      final page = await _repo.getStoreReviews(widget.storeId, page: last.page + 1);
      if (!mounted) return;
      setState(() {
        _reviews.addAll(page.reviews);
        _last = page;
        _more = false;
      });
    } catch (_) {
      if (mounted) setState(() => _more = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    if (_loading) {
      return const Padding(padding: EdgeInsets.symmetric(vertical: 48), child: Center(child: CircularProgressIndicator()));
    }
    if (_failed) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Column(children: [
          Text('Could not load reviews'.tr, style: TextStyle(color: cs.onSurfaceVariant)),
          const SizedBox(height: 12),
          LuxeButton(key: const Key('storeReviewsRetry'), label: 'Retry'.tr, icon: Icons.refresh_rounded, expand: false, onPressed: _load),
        ]),
      );
    }
    if (_reviews.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 48),
        child: Center(child: Text('No reviews yet'.tr, key: const Key('storeReviewsEmpty'), style: TextStyle(color: cs.onSurfaceVariant))),
      );
    }
    final last = _last!;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(20, 18, 20, 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Text(last.averageRating.toStringAsFixed(1), style: TextStyle(fontFamily: Luxe.serif, fontSize: 22, fontWeight: FontWeight.w600, color: cs.onSurface)),
            const SizedBox(width: 8),
            const Icon(Icons.star_rounded, color: Luxe.gold, size: 26),
            const SizedBox(width: 8),
            Text('${last.totalReviews} ${'reviews'.tr}', style: TextStyle(color: cs.onSurfaceVariant)),
          ]),
          const SizedBox(height: 14),
          for (final r in _reviews) _ReviewCard(review: r),
          if (last.hasMore)
            Center(
              child: LuxeButton(
                key: const Key('storeReviewsMore'),
                label: 'Load More'.tr,
                style: LuxeButtonStyle.ghost,
                expand: false,
                loading: _more,
                onPressed: _more ? null : _loadMore,
              ),
            ),
        ],
      ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({required this.review});
  final StoreReview review;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: .7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            for (var i = 1; i <= 5; i++) Icon(i <= review.rating ? Icons.star_rounded : Icons.star_outline_rounded, size: 18, color: Luxe.gold),
            const Spacer(),
            if (review.verified) LuxeBadge('Verified purchase'.tr, tone: LuxeTone.ok, icon: Icons.verified_rounded),
          ]),
          const SizedBox(height: 6),
          Text(review.customerName, style: TextStyle(fontWeight: FontWeight.w600, color: cs.onSurface)),
          if (review.productTitle != null) Text(review.productTitle!, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
          if (review.comment.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(review.comment, style: TextStyle(fontSize: 14, height: 1.5, color: cs.onSurface)),
          ],
          ReviewMediaStrip(photos: review.media, video: review.video),
          if (review.sellerReply != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: cs.surfaceContainerHighest.withValues(alpha: .5), borderRadius: BorderRadius.circular(14)),
              child: Text('${'Seller reply'.tr}: ${review.sellerReply}', style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant)),
            ),
          ],
        ],
      ),
    );
  }
}
