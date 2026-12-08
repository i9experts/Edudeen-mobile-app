import 'package:book_store_app/app/components/cart_icon_with_count.dart';
import 'package:book_store_app/app/components/report_content_sheet.dart';
import 'package:book_store_app/shared_prefrences/app_prefrences.dart';
import 'package:book_store_app/app/components/common_image_view.dart';
import 'package:book_store_app/app/components/wishlist_heart_button.dart';
import 'package:book_store_app/app/modules/category/models/product_model.dart';
import 'package:book_store_app/app/modules/product_details/controller/product_detail_controller.dart';
import 'package:book_store_app/core/design/luxe.dart';
import 'package:book_store_app/core/design/luxe_commerce.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';

/// Hero image carousel with floating back / cart buttons and a wishlist
/// heart. Stateless: the `PageController` + current-page index live on
/// `ProductDetailController` (disposed in its `onClose`).
class ProductHeroGallery extends StatelessWidget {
  final ProductDetailController controller;
  final ProductModel product;

  const ProductHeroGallery({
    super.key,
    required this.controller,
    required this.product,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final book = product.coverStyle == 'book';
    return Obx(() {
      final images = controller.displayImages;
      return Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 20, 8),
        child: Column(
          children: [
            Row(
              children: [
                _GlassButton(
                  label: 'Back'.tr,
                  icon: Icons.arrow_back_rounded,
                  onTap: () => Get.back(),
                ),
                const Spacer(),
                // Report listing (App Store 1.2). Hidden on the viewer's own products.
                FutureBuilder<String?>(
                  future: AppPreferences.getUserId(),
                  builder: (_, snap) => snap.hasData && snap.data == product.sellerId
                      ? const SizedBox.shrink()
                      : Padding(
                          padding: const EdgeInsetsDirectional.only(end: 10),
                          child: _GlassButton(
                            label: 'Report listing'.tr,
                            icon: Icons.flag_outlined,
                            onTap: () => ReportContentSheet.open(title: 'Report this listing', targetType: 'listing', targetId: product.id),
                          ),
                        ),
                ),
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: cs.surface,
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: cs.outlineVariant),
                  ),
                  child: Center(child: CartIconWithCount(color: cs.primary, size: 20)),
                ),
              ],
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: Get.height / 2.9,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  images.isEmpty
                      ? LuxeProductCover(title: product.name, style: product.coverStyle, radius: 26)
                      : PageView.builder(
                          controller: controller.imagePageController,
                          onPageChanged: (i) => controller.imagePage.value = i,
                          itemCount: images.length,
                          itemBuilder: (_, i) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 36),
                            child: book
                                ? LuxeProductCover(title: product.name, imageUrl: images[i], style: 'book', radius: 18)
                                : DecoratedBox(
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(22),
                                      boxShadow: Luxe.shadowSoft(false),
                                    ),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(22),
                                      child: CommonImageView(url: images[i], fit: BoxFit.cover, width: double.infinity, height: double.infinity),
                                    ),
                                  ),
                          ),
                        ),

                  // Wishlist heart
                  PositionedDirectional(
                    top: 4,
                    end: 4,
                    child: WishlistHeartButton(
                      productId: product.id,
                      variantId: product.variants.isNotEmpty ? product.variants.first.id : '',
                    ),
                  ),

                  // Dot indicator
                  if (images.length > 1)
                    Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: Obx(
                          () => SmoothIndicator(
                            offset: controller.imagePage.value.toDouble(),
                            count: images.length,
                            effect: ExpandingDotsEffect(
                              dotHeight: 6,
                              dotWidth: 6,
                              spacing: 6,
                              activeDotColor: Luxe.gold,
                              dotColor: cs.outlineVariant,
                            ),
                            size: Size(Get.width * 0.18, 20),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      );
    });
  }
}

class _GlassButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final String? label;
  const _GlassButton({required this.icon, this.onTap, this.label});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: label != null,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          // 44 px tap target.
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: cs.surface,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: cs.outlineVariant),
          ),
          alignment: Alignment.center,
          // arrow_back mirrors in RTL.
          child: Icon(icon, size: 22, color: cs.onSurface),
        ),
      ),
    );
  }
}
