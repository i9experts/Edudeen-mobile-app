import 'package:book_store_app/app/modules/product_details/widgets/bundle_strip.dart';
import 'package:book_store_app/app/services/product_share.dart';
import 'package:book_store_app/app/components/recommended_product_list.dart';
import 'package:book_store_app/app/modules/product_details/controller/product_detail_controller.dart';
import 'package:book_store_app/app/modules/product_details/widgets/product_details_bottom_bar.dart';
import 'package:book_store_app/app/modules/product_details/widgets/product_detail_shimmer.dart';
import 'package:book_store_app/app/modules/product_details/widgets/product_hero_gallery.dart';
import 'package:book_store_app/app/modules/product_details/widgets/product_price_stock_row.dart';
import 'package:book_store_app/app/modules/product_details/widgets/product_qty_stepper.dart';
import 'package:book_store_app/app/modules/product_details/widgets/product_rating_sold_row.dart';
import 'package:book_store_app/app/modules/product_details/widgets/product_reviews_section.dart';
import 'package:book_store_app/app/modules/product_details/widgets/product_section_title.dart';
import 'package:book_store_app/app/modules/product_details/widgets/product_variant_selector.dart';
import 'package:book_store_app/app/modules/product_details/widgets/seller_store_card.dart';
import 'package:book_store_app/app/modules/profile/controllers/profile_controller.dart';
import 'package:book_store_app/app/routes/app_pages.dart';
import 'package:book_store_app/core/design/luxe.dart';
import 'package:book_store_app/core/design/luxe_widgets.dart';
import 'package:book_store_app/app/modules/premium/views/premium_view.dart';
import 'package:book_store_app/app/modules/product_details/widgets/buyer_extras_widgets.dart';
import 'package:book_store_app/app/modules/product_details/widgets/report_sheet.dart';
import 'package:book_store_app/app/modules/seller/utils/publish_rules.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:book_store_app/app/modules/product_details/widgets/book_versions_section.dart';

class ProductDetailsView extends StatelessWidget {
  ProductDetailsView({super.key});

  final controller = Get.put(ProductDetailController());

  ProfileController get profileController {
    if (!Get.isRegistered<ProfileController>()) Get.put(ProfileController(), permanent: true);
    return Get.find<ProfileController>();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      // Theme background (ivory in light mode).
      // Bottom bar only shown once the product is loaded.
      bottomNavigationBar: Obx(
        () => controller.isLoading.value || controller.product.value == null
            ? const SizedBox.shrink()
            : ProductDetailsBottomBar(
                controller: controller,
                profileController: profileController,
                size: size,
              ),
      ),
      body: SafeArea(
        bottom: false,
        child: Obx(() {
          // Loading state
          if (controller.isLoading.value) {
            return ProductDetailShimmer();
          }

          final product = controller.product.value;

          // Error / not found state, with Retry
          if (product == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.error_outline_rounded, size: 44, color: cs.onSurfaceVariant),
                    const SizedBox(height: 12),
                    Text('Product not found'.tr, style: TextStyle(fontSize: 16, color: cs.onSurfaceVariant)),
                    const SizedBox(height: 18),
                    LuxeButton(
                      label: 'Retry'.tr,
                      icon: Icons.refresh_rounded,
                      expand: false,
                      onPressed: controller.fetchProductDetails,
                    ),
                    TextButton(
                      style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
                      onPressed: () => Get.back(),
                      child: Text('Back'.tr),
                    ),
                  ],
                ),
              ),
            );
          }

          // Product loaded
          return SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(parent: ClampingScrollPhysics()),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Hero gallery + floating back / cart / heart
                LuxeRise(child: ProductHeroGallery(controller: controller, product: product)),

                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 20, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Badges: sale % (server campaign), type, COD
                      LuxeRise(
                        order: 1,
                        child: Obx(() {
                          final p = controller.product.value ?? product;
                          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Wrap(spacing: 8, runSpacing: 6, children: [
                            if (p.isOnSale) LuxeBadge(p.activeCampaign!.badgeLabel),
                            LuxeBadge((p.isDigital ? 'Digital' : 'Physical').tr, tone: LuxeTone.blue),
                            if (p.isDigital && kResourceTypes.containsKey(p.resourceType))
                              LuxeBadge(kResourceTypes[p.resourceType]!.tr, key: const Key('resourceTypeBadge'), tone: LuxeTone.gold),
                            if (p.isDigital && p.unit != null) LuxeBadge(p.unit!, key: const Key('unitBadge'), tone: LuxeTone.muted),
                            ]),
                            if (p.isDigital)
                              Padding(
                                padding: const EdgeInsets.only(top: 10),
                                child: OutlinedButton.icon(
                                  key: const Key('studyBuddyButton'),
                                  style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
                                  onPressed: () => Get.toNamed(Routes.studyBuddy, arguments: {'id': p.id, 'name': p.name}),
                                  icon: const Icon(Icons.auto_awesome_outlined, size: 18),
                                  label: Text('Ask Study Buddy'.tr),
                                ),
                              ),
                            if (p.isDigital && p.hasPractice)
                              Padding(
                                padding: const EdgeInsets.only(top: 10),
                                child: OutlinedButton.icon(
                                  key: const Key('practiceButton'),
                                  style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
                                  onPressed: () => Get.toNamed(Routes.practice, arguments: {'id': p.id}),
                                  icon: const Icon(Icons.quiz_outlined, size: 18),
                                  label: Text('${'Practice questions'.tr} (${p.practiceCount})'),
                                ),
                              ),
                          ]);
                        }),
                      ),
                      const SizedBox(height: 10),

                      // Name (serif)
                      LuxeRise(
                        order: 1,
                        child: Text(
                          product.name,
                          style: TextStyle(fontFamily: Luxe.serif, fontSize: 22, height: 1.18, fontWeight: FontWeight.w600, color: cs.onSurface),
                        ),
                      ),
                      const SizedBox(height: 10),

                      // Rating + sold (hidden without reviews)
                      ProductRatingSoldRow(controller: controller, product: product),
                      const SizedBox(height: 12),

                      // Price + stock
                      LuxeRise(order: 2, child: ProductPriceStockRow(controller: controller)),
                      const SizedBox(height: 12),

                      // Member price (server value only) / early access
                      Obx(() => MemberPriceChips(
                            premiumPrice: controller.selectedVariant.value?.premiumPrice,
                            currency: controller.selectedVariant.value?.currency,
                            earlyAccess: product.activeCampaign?.earlyAccess ?? false,
                          )),

                      // Delivery / COD (GET /api/checkout/delivery-info)
                      Obx(() => DeliveryInfoRow(
                            productId: product.id,
                            variantId: controller.selectedVariant.value?.id,
                            currency: controller.selectedVariant.value?.currency,
                          )),

                      // Preview before you buy (digital products only)
                      if (product.isDigital && product.previewAvailable)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: LuxeButton(
                            label: 'Preview before you buy'.tr,
                            icon: Icons.visibility_outlined,
                            style: LuxeButtonStyle.ghost,
                            onPressed: () => Get.toNamed(Routes.productPreviewView, arguments: {'productId': product.id}),
                          ),
                        ),

                      if (product.slug.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Row(children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                key: const Key('shareWhatsApp'),
                                style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
                                onPressed: () async {
                                  final ok = await ProductShare.whatsApp(name: product.name, slug: product.slug);
                                  if (!ok) await ProductShare.system(name: product.name, slug: product.slug);
                                },
                                icon: const Icon(Icons.chat_outlined, size: 18),
                                label: Text('Share on WhatsApp'.tr),
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton.outlined(
                              key: const Key('shareSystem'),
                              tooltip: 'Share'.tr,
                              style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
                              onPressed: () => ProductShare.system(name: product.name, slug: product.slug),
                              icon: const Icon(Icons.share_outlined, size: 18),
                            ),
                          ]),
                        ),

                      BundleStrip(productId: product.id),

                      const SizedBox(height: 16),

                      // Store trust card
                      if (product.sellerId.isNotEmpty) LuxeRise(order: 3, child: SellerStoreCard(product: product)),
                      const SizedBox(height: 18),

                      // Variants + quantity
                      ProductVariantSelector(controller: controller, product: product),
                      const SizedBox(height: 12),
                      ProductQtyStepper(controller: controller),

                      const SizedBox(height: 22),
                      const ProductSectionTitle('Description'),
                      const SizedBox(height: 8),
                      Text(product.description, style: TextStyle(fontSize: 14, height: 1.55, color: cs.onSurface)),


                      // Original / translations / sharh of the same book
                      BookVersionsSection(productId: product.id, onOpen: controller.openVersion),
                      const SizedBox(height: 18),

                      // Reviews
                      Container(
                        decoration: BoxDecoration(
                          color: cs.surface,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: cs.outlineVariant.withValues(alpha: .7)),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: ProductReviewsSection(controller: controller, profileController: profileController),
                      ),

                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TextButton.icon(
                          key: const Key('reportResource'),
                          style: TextButton.styleFrom(minimumSize: const Size(48, 48), foregroundColor: cs.onSurfaceVariant),
                          onPressed: () => ReportSheet.open(product.id),
                          icon: const Icon(Icons.flag_outlined, size: 18),
                          label: Text('Report this resource'.tr, style: const TextStyle(fontSize: 13)),
                        ),
                      ),

                      const SizedBox(height: 14),
                      const ProductSectionTitle('Related Products'),
                      const SizedBox(height: 8),
                      RecommendedProductList(),
                    ],
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}
