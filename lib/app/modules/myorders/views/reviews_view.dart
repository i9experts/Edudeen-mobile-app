import 'package:book_store_app/app/components/review_media_strip.dart';
import 'package:book_store_app/app/components/app_image_picker.dart';
import 'package:book_store_app/app/components/buyer_states.dart';
import 'package:book_store_app/app/components/custom_app_bar_two.dart';
import 'package:book_store_app/app/components/custom_rating_bar.dart';
import 'package:book_store_app/app/data/repositories/rating_repository.dart';
import 'package:book_store_app/app/modules/myorders/controllers/reviews_controller.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:book_store_app/core/design/luxe.dart';
import 'package:book_store_app/core/design/luxe_commerce.dart';
import 'package:book_store_app/core/design/luxe_widgets.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Write a review (B7). Reached only from items with `canReview` (order
/// line items / product page). Fields follow AddReviewDto: rating 1-5,
/// comment <= 2000, usedFor home|classroom|school, up to 4 photos.
class ReviewsView extends StatelessWidget {
  ReviewsView({super.key});

  final ReviewsController controller = Get.put(ReviewsController());

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final item = c.item;
    final cs = Theme.of(context).colorScheme;
    OutlineInputBorder b(Color col, [double w = 1]) => OutlineInputBorder(borderRadius: BorderRadius.circular(17), borderSide: BorderSide(color: col, width: w));
    return Scaffold(
      appBar: CustomAppBarTwo(title: 'Write a review'),
      body: item == null
          ? BuyerEmpty(icon: Icons.rate_review_outlined, title: 'This item could not be loaded.'.tr)
          : Obx(() => ListView(padding: const EdgeInsetsDirectional.fromSTEB(20, 4, 20, 40), children: [
                LuxeSurface(
                  padding: const EdgeInsets.all(12),
                  child: Row(children: [
                    SizedBox(width: 54, height: 70, child: LuxeProductCover(title: item.name, imageUrl: item.image, style: 'book', radius: 10)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(item.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w600, color: cs.onSurface)),
                        const SizedBox(height: 4),
                        LuxeBadge('${'Qty'.tr} ${item.quantity}', tone: LuxeTone.muted),
                      ]),
                    ),
                  ]),
                ),
                const SizedBox(height: 22),
                Text('${'Rate this product'.tr} *', style: TextStyle(fontFamily: Luxe.serif, fontSize: 22, fontWeight: FontWeight.w600, color: cs.onSurface)),
                const SizedBox(height: 10),
                Center(child: CustomRatingBar(rating: c.rating.value, itemSize: 44, onRatingUpdate: (v) => c.rating.value = v)),
                const SizedBox(height: 22),
                Text('Where do you use it?'.tr, style: TextStyle(fontWeight: FontWeight.w600, color: cs.onSurface)),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final u in ReviewRules.usedFor)
                    LuxeChip(
                      key: Key('usedFor_$u'),
                      label: ReviewRules.usedForLabel(u).tr,
                      selected: c.usedFor.value == u,
                      onTap: () => c.usedFor.value = c.usedFor.value == u ? null : u,
                    ),
                ]),
                const SizedBox(height: 18),
                TextField(
                  key: const Key('reviewComment'),
                  controller: c.commentController,
                  minLines: 3,
                  maxLines: 6,
                  maxLength: ReviewRules.commentMax,
                  cursorColor: Luxe.gold,
                  decoration: InputDecoration(
                    labelText: 'Message (optional)'.tr,
                    hintText: 'What did you like or dislike about this product?'.tr,
                    filled: true,
                    fillColor: cs.surface,
                    border: b(cs.outlineVariant),
                    enabledBorder: b(cs.outlineVariant),
                    focusedBorder: b(Luxe.gold, 1.6),
                    floatingLabelStyle: const TextStyle(color: Luxe.goldDeep, fontWeight: FontWeight.w600),
                  ),
                ),
                const SizedBox(height: 6),
                Text('${'Photos'.tr} (${c.photos.length}/${ReviewRules.maxPhotos})', style: TextStyle(fontWeight: FontWeight.w600, color: cs.onSurface)),
                const SizedBox(height: 8),
                Wrap(spacing: 10, runSpacing: 10, children: [
                  for (final p in c.photos)
                    Stack(clipBehavior: Clip.none, children: [
                      ClipRRect(borderRadius: BorderRadius.circular(16), child: CachedNetworkImage(imageUrl: p, width: 80, memCacheWidth: 240, height: 80, fit: BoxFit.cover)),
                      PositionedDirectional(
                        top: -10,
                        end: -10,
                        child: Semantics(
                          button: true,
                          label: 'Remove'.tr,
                          child: GestureDetector(
                            onTap: () => c.photos.remove(p),
                            behavior: HitTestBehavior.opaque,
                            child: SizedBox(width: 44, height: 44, child: Center(child: Container(padding: const EdgeInsets.all(4), decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle), child: const Icon(Icons.close, size: 14, color: Colors.white)))),
                          ),
                        ),
                      ),
                    ]),
                  if (c.photos.length < ReviewRules.maxPhotos)
                    InkWell(
                      key: const Key('addReviewPhoto'),
                      borderRadius: BorderRadius.circular(16),
                      onTap: c.uploading.value ? null : () => AppImagePicker.show(onPicked: c.addPhoto),
                      child: Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(color: cs.surface, border: Border.all(color: Luxe.gold.withValues(alpha: .7), width: 1.4), borderRadius: BorderRadius.circular(16)),
                        child: c.uploading.value ? const Padding(padding: EdgeInsets.all(26), child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.add_a_photo_outlined, color: Luxe.goldDeep),
                      ),
                    ),
                ]),
                const SizedBox(height: 16),
                Text('Video (optional, up to 25 MB)'.tr, style: TextStyle(fontWeight: FontWeight.w600, color: cs.onSurface)),
                const SizedBox(height: 8),
                if (c.video.value != null)
                  Row(children: [
                    ReviewMediaStrip(video: c.video.value),
                    const SizedBox(width: 10),
                    TextButton(onPressed: () => c.video.value = null, child: Text('Remove'.tr)),
                  ])
                else
                  LuxeButton(
                    key: const Key('addReviewVideo'),
                    label: 'Add a video'.tr,
                    icon: Icons.videocam_outlined,
                    style: LuxeButtonStyle.ghost,
                    loading: c.uploadingVideo.value,
                    onPressed: c.pickVideo,
                  ),
                const SizedBox(height: 22),
                if (c.rating.value == 0) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text('Choose a star rating to submit.'.tr, style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant))),
                LuxeButton(
                  key: const Key('reviewSubmit'),
                  label: 'Submit'.tr,
                  trailing: Icons.chevron_right_rounded,
                  loading: c.isSubmitting.value,
                  onPressed: c.canSubmit ? c.submit : null,
                ),
              ])),
    );
  }
}
