import 'package:book_store_app/app/modules/photo_search/widgets/photo_search_button.dart';
import 'package:book_store_app/app/components/app_search_field.dart';
import 'package:book_store_app/app/components/common_image_view.dart';
import 'package:book_store_app/app/components/custom_text.dart';
import 'package:book_store_app/app/components/recommended_product_list.dart';
import 'package:book_store_app/app/components/svg_icon.dart';
import 'package:book_store_app/app/modules/category/controllers/category_controller.dart';
import 'package:book_store_app/app/modules/category/controllers/product_controller.dart';
import 'package:book_store_app/app/modules/home/widgets/horizontal_product_card.dart';
import 'package:book_store_app/app/modules/search/controllers/search_controller.dart';
import 'package:book_store_app/app/modules/stores/widgets/store_card.dart';
import 'package:book_store_app/config/resources/app_colors.dart';
import 'package:book_store_app/config/resources/app_icons.dart';
import 'package:book_store_app/core/design/luxe.dart';
import 'package:book_store_app/core/design/luxe_commerce.dart';
import 'package:book_store_app/core/design/luxe_widgets.dart';
import 'package:book_store_app/core/theme/base_spacing.dart';
import 'package:book_store_app/app/bottom_bar/widget/app_nav_bar.dart';
import 'package:book_store_app/utils/app_font_size.dart';
import 'package:book_store_app/app/modules/category/models/product_model.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class SearchView extends StatelessWidget {
  const SearchView({super.key});

  // Was bare `Get.put(...)` field initializers — those only run once, when
  // this widget instance is first constructed (as one of
  // `BottomNavController.screens`), so if GetX's route-based dependency
  // tracking ever disposes these controllers (e.g. across an
  // `Get.offAllNamed` elsewhere in the app), this widget kept holding a
  // reference to the now-disposed instance with nothing to recreate it —
  // the next tap into a `TextField` bound to its (disposed)
  // `TextEditingController` threw "used after being disposed" and crashed
  // the app. Guarded getters (checked fresh on every `build()`, same as
  // `_categoryController` below) recreate them instead.
  SearchBarController get c {
    if (!Get.isRegistered<SearchBarController>()) {
      Get.put(SearchBarController());
    }
    return Get.find<SearchBarController>();
  }

  ProductController get productController {
    if (!Get.isRegistered<ProductController>()) Get.put(ProductController());
    return Get.find<ProductController>();
  }

  CategoryController get _categoryController {
    if (!Get.isRegistered<CategoryController>()) {
      Get.put(CategoryController(), permanent: true);
    }
    return Get.find<CategoryController>();
  }

  @override
  Widget build(BuildContext context) {
    double w = MediaQuery.of(context).size.width;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // A little air under the status bar (edge-to-edge on Android).
              const SizedBox(height: 8),
              Obx(
                () => AppSearchField(
                  controller: c.textController,
                  onChanged: c.onSearchChanged,
                  onFieldSubmitted: (value) {
                    c.performSearch(value);
                    c.performStoreSearch(value);
                  },
                  suffixIcon: c.searchText.isNotEmpty
                      ? SvgIcon(
                          assetName: AppIcons.cross,
                          color: Get.theme.colorScheme.onSurface,
                          onTap: c.clearSearch,
                        )
                      : null,
                  staticHint: 'Search',
                  trailing: const PhotoSearchButton(),
                  rotatingHints: _categoryController.categoryTrees
                      .map((cat) => cat.name)
                      .toList(),
                ),
              ),
              // No Results Message — tab-aware (products vs stores)
              Obx(() {
                final onStoresTab = c.searchTab.value == 1;
                final isEmpty = onStoresTab
                    ? c.storeResults.isEmpty
                    : !c.hasResults;
                if (!(c.showResults.value && !c.loading.value && isEmpty)) {
                  return const SizedBox();
                }
                return Container(
                  padding: EdgeInsets.symmetric(
                    vertical: BaseSpacing.xxl - 2,
                    horizontal: BaseSpacing.xxl - 2,
                  ),
                  child: Center(
                    child: Column(
                      spacing: BaseSpacing.xs,
                      children: [
                        Icon(
                          Icons.search_off,
                          size: 80,
                          color: AppColors.shimmerBase,
                        ),
                        CustomText(
                          text: onStoresTab
                              ? "No Stores Found"
                              : "No Products Found",
                          textAlign: TextAlign.center,
                          color: Get.theme.colorScheme.onSurface,
                          fontSize: AppFontSize.small2,
                          fontWeight: FontWeight.w600,
                        ),
                        CustomText(
                          text:
                              "Try different keywords or check our recommendations",
                          textAlign: TextAlign.center,
                          color: Get.theme.colorScheme.onSurfaceVariant,
                          fontSize: AppFontSize.tiny,
                        ),
                      ],
                    ),
                  ),
                );
              }),

              // Recent Searches Header
              Obx(
                () => c.searchText.value.isEmpty && !c.showResults.value
                    ? _recentHeader()
                    : const SizedBox(),
              ),

              // Recent Searches List OR Suggestions
              Obx(() {
                if (c.searchText.value.isEmpty && !c.showResults.value) {
                  return _recentSearchList();
                }
                if (c.showSuggestions.value && c.suggestions.isNotEmpty) {
                  return suggestionList();
                }
                return const SizedBox();
              }),

              SizedBox(height: BaseSpacing.xxs + 1),

              // See More/Less Button for Recent Searches
              Obx(
                () => c.searchText.value.isEmpty && !c.showResults.value
                    ? _seeMoreButton()
                    : const SizedBox(),
              ),

              // Trending searches (B8)
              Obx(() => c.searchText.value.isEmpty && !c.showResults.value && c.popularSearches.isNotEmpty
                  ? Padding(
                      key: const Key('trendingSearches'),
                      padding: EdgeInsets.only(top: BaseSpacing.sm),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('TRENDING'.tr,
                            style: const TextStyle(fontSize: 12, letterSpacing: 1.6, fontWeight: FontWeight.w600, color: Luxe.goldDeep)),
                        const SizedBox(height: 8),
                        Wrap(spacing: 8, runSpacing: 8, children: [
                          for (final q in c.popularSearches)
                            LuxeChip(label: q, selected: false, icon: Icons.trending_up_rounded, onTap: () => c.searchTerm(q)),
                        ]),
                      ]),
                    )
                  : const SizedBox()),

              SizedBox(height: BaseSpacing.xl),

              // Products / Stores tabs — only once there's something to switch between
              Obx(
                () =>
                    c.showResults.value &&
                        (c.hasResults || c.storeResults.isNotEmpty)
                    ? _searchTypeTabs()
                    : const SizedBox(),
              ),

              // Section Header (Products/Last Seen/Recommended)
              Obx(() {
                if (c.showResults.value &&
                    (c.hasResults || c.storeResults.isNotEmpty)) {
                  final count = c.searchTab.value == 1
                      ? c.storeResults.length
                      : c.resultsCount;
                  final label = c.searchTab.value == 1 ? 'Stores' : 'Products';
                  return _sectionHeader("${label.tr} ($count)");
                } else if (c.searchText.value.isEmpty &&
                    _seenWithImages.isNotEmpty) {
                  return _sectionHeader("Recently Viewed");
                } else if (c.showSuggestions.value && !c.hasResults) {
                  return _sectionHeader("Recommended Products");
                }
                return const SizedBox();
              }),

              SizedBox(height: BaseSpacing.xs),

              // Main Content Area
              Obx(() {
                if (c.showResults.value) {
                  return Expanded(child: _resultsBody(context));
                } else if (c.searchText.value.isEmpty) {
                  return _lastSeenList(w);
                } else if (c.showSuggestions.value) {
                  return RecommendedProductList();
                }
                return const SizedBox();
              }),
            ],
          ),
        ),
      ),
    );
  }

  /// Results body — branches on the Products/Stores tab.
  Widget _resultsBody(BuildContext context) {
    return Obx(() {
      if (c.searchTab.value == 1) {
        return ListView.builder(
          padding: EdgeInsets.only(bottom: AppNavBar.bottomInset(context)),
          itemCount: c.storeResults.length,
          itemBuilder: (_, i) => Padding(
            padding: EdgeInsets.only(bottom: BaseSpacing.sm),
            child: StoreCard(store: c.storeResults[i]),
          ),
        );
      }

      return c.loading.value
          ? Center(
              child: Padding(
                padding: EdgeInsets.all(BaseSpacing.xxl + BaseSpacing.xl),
                child: const CircularProgressIndicator(),
              ),
            )
          : ListView.builder(
              padding: EdgeInsets.only(bottom: AppNavBar.bottomInset(context)),
              itemCount: c.filteredProducts.length,
              itemBuilder: (_, i) {
                final prod = c.filteredProducts[i];
                return Padding(
                  padding: EdgeInsets.only(bottom: BaseSpacing.sm),
                  child: HorizontalProductCard(
                    prod: prod,
                    onTap: () {
                      productController.openProductDetails(
                        c.filteredProducts[i],
                      );
                      // Add to recently viewed
                      c.addToRecentlyViewed(prod.id);
                    },
                  ),
                );
              },
            );
    });
  }

  /// Products / Stores segmented toggle shown above the results list.
  Widget _searchTypeTabs() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Obx(() => LuxeSegmented(
            items: ['Products'.tr, 'Stores'.tr],
            index: c.searchTab.value,
            onChanged: c.switchSearchTab,
          )),
    );
  }

  /// Recent searches header
  Widget _recentHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text('Recent Searches'.tr,
            style: TextStyle(fontFamily: Luxe.serif, fontSize: 20, fontWeight: FontWeight.w600, color: Get.theme.colorScheme.onSurface)),
        if (c.recentSearches.isNotEmpty)
          TextButton(style: TextButton.styleFrom(minimumSize: const Size(44, 44), foregroundColor: Luxe.goldDeep), onPressed: c.clearRecentSearches, child: Text('Clear All'.tr)),
      ],
    );
  }

  /// Recent searches list
  Widget _recentSearchList() {
    if (c.recentSearches.isEmpty) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: BaseSpacing.xl),
        child: Center(
          child: CustomText(
            text: "No recent searches",
            color: Get.theme.colorScheme.onSurfaceVariant,
            fontSize: AppFontSize.extraSmall,
          ),
        ),
      );
    }

    return Column(
      children: c.shownRecentSearches.map((item) {
        return InkWell(
          onTap: () {
            c.textController.text = item;
            c.performSearch(item);
            c.performStoreSearch(item);
          },
          child: Padding(
            padding: EdgeInsets.only(bottom: BaseSpacing.lg - 5),
            child: Row(
              children: [
                Icon(Icons.access_time, size: 20, color: Get.theme.colorScheme.onSurfaceVariant),
                SizedBox(width: BaseSpacing.xs + 2),
                Expanded(
                  child: CustomText(
                    text: item,
                    color: Get.theme.colorScheme.onSurface,
                    fontSize: AppFontSize.extraSmall,
                  ),
                ),
                Semantics(
                  button: true,
                  label: 'Remove "$item" from recent searches',
                  child: GestureDetector(
                    onTap: () => c.deleteRecent(item),
                    child: Container(
                      constraints: const BoxConstraints(
                        minHeight: 40,
                        minWidth: 40,
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.close,
                        size: 22,
                        color: Get.theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  /// See more/less button
  Widget _seeMoreButton() {
    return Obx(
      () => c.recentSearches.length > 4
          ? LuxeButton(
              label: (c.showAll.value ? 'See less' : 'See more').tr,
              style: LuxeButtonStyle.ghost,
              height: 46,
              onPressed: () => c.toggleSeeMore(),
            )
          : const SizedBox(),
    );
  }

  /// Section header
  Widget _sectionHeader(String text) {
    return Text(text.tr,
        style: TextStyle(fontFamily: Luxe.serif, fontSize: 20, fontWeight: FontWeight.w600, color: Get.theme.colorScheme.onSurface));
  }

  /// Last seen/recently viewed list — hidden entirely until there is real
  /// history (no placeholder thumbnails).
  /// Recently viewed products that have a real image: items without one are
  /// hidden instead of showing a grey placeholder.
  List<ProductModel> get _seenWithImages => c.lastSeenProducts.where((p) => p.images.isNotEmpty).toList();

  Widget _lastSeenList(double w) {
    final seen = _seenWithImages;
    if (seen.isEmpty) return const SizedBox();
    final size = (w / 5).clamp(64.0, 96.0);
    return SizedBox(
      height: size,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsetsDirectional.symmetric(horizontal: 20),
        itemCount: seen.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (_, index) {
          final product = seen[index];
          return Semantics(
            button: true,
            label: product.name,
            child: GestureDetector(
              onTap: () => productController.openProductDetails(product),
              child: Container(
                width: size,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: Luxe.shadowSoft(false),
                ),
                child: CommonImageView(
                  url: product.images.first,
                  fit: BoxFit.cover,
                  radius: BorderRadius.circular(18),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  /// Suggestions list
  Widget suggestionList() {
    return Container(
      margin: EdgeInsets.only(top: BaseSpacing.xs),
      decoration: BoxDecoration(
        color: Get.theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        boxShadow: Luxe.shadowSoft(false),
      ),
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: c.suggestions.length,
        separatorBuilder: (_, __) =>
            Divider(height: 1, color: Get.theme.scaffoldBackgroundColor, thickness: 1),
        itemBuilder: (_, i) {
          final item = c.suggestions[i];
          return InkWell(
            onTap: () => c.selectSuggestion(item),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: BaseSpacing.xs + 2,
                vertical: BaseSpacing.sm,
              ),
              child: Row(
                children: [
                  SvgIcon(assetName: AppIcons.searchIcon, size: 20),
                  SizedBox(width: BaseSpacing.xs + 2),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CustomText(
                          text: item.name,
                          color: Get.theme.colorScheme.onSurface,
                          fontSize: AppFontSize.extraSmall,
                          fontWeight: FontWeight.w500,
                        ),
                        if (item.category != null) ...[
                          SizedBox(height: BaseSpacing.xxs / 2),
                          CustomText(
                            text: item.category!.name,
                            color: Get.theme.colorScheme.onSurfaceVariant,
                            fontSize: AppFontSize.tiny,
                          ),
                        ],
                      ],
                    ),
                  ),
                  Icon(
                    Icons.north_west,
                    size: 20,
                    color: Get.theme.colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
