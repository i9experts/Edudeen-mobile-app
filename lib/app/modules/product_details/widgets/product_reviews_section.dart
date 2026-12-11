import 'package:book_store_app/app/components/review_media_strip.dart';
import 'package:book_store_app/app/components/custom_rating_bar.dart';
import 'package:book_store_app/app/components/custom_text.dart';
import 'package:book_store_app/app/data/models/rating/review_model.dart';
import 'package:book_store_app/app/modules/product_details/controller/product_detail_controller.dart';
import 'package:book_store_app/app/modules/product_details/widgets/product_section_title.dart';
import 'package:book_store_app/app/modules/profile/controllers/profile_controller.dart';
import 'package:book_store_app/app/modules/myorders/models/order_item_model.dart';
import 'package:book_store_app/app/routes/app_pages.dart';
import 'package:book_store_app/core/theme/base_spacing.dart';
import 'package:book_store_app/utils/app_font_size.dart';
import 'package:book_store_app/app/modules/my_reviews/my_reviews_view.dart';
import 'package:book_store_app/core/design/luxe.dart';
import 'package:book_store_app/core/design/luxe_commerce.dart';
import 'package:book_store_app/core/design/luxe_widgets.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// "Reviews" expansion tile: sort chips + review list, with loading/empty
/// states for both the initial fetch and re-sorting.
class ProductReviewsSection extends StatelessWidget {
  final ProductDetailController controller;
  final ProfileController profileController;
  final RxBool expanded = false.obs;

  ProductReviewsSection({
    super.key,
    required this.controller,
    required this.profileController,
  });

  static const _sortLabels = <String, String>{
    'newest': 'Newest',
    'most_helpful': 'Most Helpful',
    'highest_rating': 'Highest Rated',
    'lowest_rating': 'Lowest Rated',
    'oldest': 'Oldest',
  };

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => ExpansionTile(
        collapsedShape: const Border(top: BorderSide.none),
        shape: const Border(top: BorderSide.none),
        title: const ProductSectionTitle('Reviews'),
        initiallyExpanded: expanded.value,
        onExpansionChanged: (v) => expanded.value = v,
        children: [
          Padding(
            padding: EdgeInsets.all(BaseSpacing.sm),
            child: _content(),
          ),
        ],
      ),
    );
  }

  /// "Write a review" for a buyer who qualifies and hasn't reviewed yet; a note
  /// once they have. Nothing for guests or non-purchasers (flags are absent or
  /// false). The server still enforces the rule (403 fallback on submit).
  Widget _writeReviewEntry() {
    return Obx(() {
      final product = controller.product.value;
      if (product == null) return const SizedBox.shrink();
      if (controller.hasReviewed.value == true) {
        return Padding(
          padding: EdgeInsets.only(bottom: BaseSpacing.sm),
          child: CustomText(
            text: "You've reviewed this product.",
            color: Get.theme.colorScheme.onSurfaceVariant,
            fontSize: AppFontSize.tiny,
          ),
        );
      }
      if (controller.canReview.value != true) return const SizedBox.shrink();
      return Padding(
        padding: EdgeInsets.only(bottom: BaseSpacing.sm),
        child: LuxeButton(
          label: 'Write a review'.tr,
          icon: Icons.edit_outlined,
          style: LuxeButtonStyle.ghost,
          height: 46,
          expand: false,
          onPressed: () => Get.toNamed(
            Routes.reviewsView,
            arguments: {
              // Product-detail eligibility is any-order, so no orderId is sent.
              'orderId': '',
              'item': OrderItem(
                itemId: '',
                productId: product.id,
                name: product.name,
                image: product.images.isNotEmpty ? product.images.first : null,
                type: product.type,
                quantity: 1,
                price: 0,
                totalPrice: 0,
                status: '',
              ),
            },
          )?.then((_) => controller.reloadReviewState()),
        ),
      );
    });
  }

  Widget _content() {
    return Obx(() {
      if (controller.isLoadingReviews.value && controller.reviews.isEmpty) {
        return const _CenteredSpinner();
      }
      final entry = _writeReviewEntry();

      if (controller.reviews.isEmpty && controller.reviewSort.value == 'newest') {
        return Column(
          children: [
            entry,
            Padding(
              padding: EdgeInsets.symmetric(vertical: BaseSpacing.md),
              child: CustomText(
                text: 'No reviews yet. Be the first to review this product!',
                textAlign: TextAlign.center,
                color: Get.theme.colorScheme.onSurfaceVariant,
                fontSize: AppFontSize.tiny,
              ),
            ),
          ],
        );
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          entry,
          _sortChips(),
          SizedBox(height: BaseSpacing.sm),
          if (controller.isLoadingReviews.value)
            const _CenteredSpinner()
          else
            ...controller.reviews.map((r) => _ReviewTile(review: r, controller: controller, profileController: profileController)),
        ],
      );
    });
  }

  Widget _sortChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: ProductDetailController.reviewSortOptions.map((sort) {
          return Padding(
            padding: const EdgeInsetsDirectional.only(end: 8),
            child: LuxeChip(
              label: (_sortLabels[sort] ?? sort).tr,
              selected: controller.reviewSort.value == sort,
              onTap: () => controller.changeReviewSort(sort),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _CenteredSpinner extends StatelessWidget {
  const _CenteredSpinner();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: BaseSpacing.xl),
      child: Center(
        child: SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2, valueColor: AlwaysStoppedAnimation(Luxe.gold)),
        ),
      ),
    );
  }
}

class _ReviewTile extends StatelessWidget {
  final ReviewModel review;
  final ProductDetailController controller;
  final ProfileController profileController;

  const _ReviewTile({
    required this.review,
    required this.controller,
    required this.profileController,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final name = review.customerName.isEmpty ? 'Anonymous'.tr : review.customerName;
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
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(gradient: Luxe.goldGradient, borderRadius: BorderRadius.circular(13)),
                alignment: Alignment.center,
                child: Text(name.characters.first.toUpperCase(), style: const TextStyle(fontFamily: Luxe.serif, fontWeight: FontWeight.w600, fontSize: 17, color: Luxe.onGold)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w600, color: cs.onSurface)),
                    if (review.rating != null) CustomRatingBar(rating: review.rating!, itemSize: 15, ignoreGestures: true),
                  ],
                ),
              ),
              if (review.isVerifiedPurchase) LuxeBadge('Verified Purchase'.tr, tone: LuxeTone.ok, icon: Icons.verified_rounded),
            ],
          ),
          if (review.commentText.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(review.commentText, style: TextStyle(fontSize: 14, height: 1.5, color: cs.onSurface)),
          ],
          ReviewMediaStrip(photos: review.media, video: review.video),
          const SizedBox(height: 4),
          Row(
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  if (profileController.user.value.isNull) {
                    Get.toNamed(Routes.authTabView);
                    return;
                  }
                  controller.toggleReviewHelpful(review);
                },
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 44),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(review.helpfulByMe ? Icons.thumb_up_alt : Icons.thumb_up_alt_outlined, size: 17, color: review.helpfulByMe ? Luxe.goldDeep : cs.onSurfaceVariant),
                      const SizedBox(width: 6),
                      Text(review.helpfulCount > 0 ? '${'Helpful'.tr} (${review.helpfulCount})' : 'Helpful'.tr,
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: review.helpfulByMe ? Luxe.goldDeep : cs.onSurfaceVariant)),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              if (!review.isOwn)
                TextButton.icon(
                  key: Key('reportReview_${review.reviewId}'),
                  style: TextButton.styleFrom(minimumSize: const Size(44, 44), foregroundColor: cs.onSurfaceVariant),
                  onPressed: () {
                    if (profileController.user.value.isNull) {
                      Get.toNamed(Routes.authTabView);
                      return;
                    }
                    ReportReviewSheet.open(review);
                  },
                  icon: const Icon(Icons.flag_outlined, size: 16),
                  label: Text('Report'.tr),
                ),
            ],
          ),
          if (review.sellerReply != null)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(top: 4),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: cs.surfaceContainerHighest.withValues(alpha: .5), borderRadius: BorderRadius.circular(14)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Seller response'.tr, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Luxe.goldDeep)),
                  const SizedBox(height: 2),
                  Text(review.sellerReply!.text, style: TextStyle(fontSize: 14, height: 1.45, color: cs.onSurface)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
