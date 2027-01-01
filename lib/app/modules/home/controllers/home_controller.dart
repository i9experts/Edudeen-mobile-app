import 'package:book_store_app/config/app_config.dart';
import 'package:book_store_app/core/base/base_controller.dart';
import 'package:book_store_app/app/components/product_filter_bottom_sheet.dart';
import 'package:book_store_app/app/data/repositories/announcements_repository.dart';
import 'package:book_store_app/app/data/repositories/banners_repository.dart';
import 'package:book_store_app/app/data/repositories/cart_repository.dart';
import 'package:book_store_app/app/data/repositories/marketing_repository.dart';
import 'package:book_store_app/app/data/repositories/product_repository.dart';
import 'package:book_store_app/app/data/repositories/promotions_repository.dart';
import 'package:book_store_app/app/data/repositories/stores_repository.dart';
import 'package:book_store_app/app/data/services/auth_gate_service.dart';
import 'package:book_store_app/app/data/models/announcement_model.dart';
import 'package:book_store_app/app/data/models/marketing/public_campaign_model.dart';
import 'package:book_store_app/app/data/models/storefront/store_list_item_model.dart';
import 'package:book_store_app/app/data/models/store/platform_stats_model.dart';
import 'package:book_store_app/app/data/models/store/testimonial_model.dart';
import 'package:book_store_app/app/modules/category/controllers/category_controller.dart';
import 'package:book_store_app/app/modules/category/models/category_model.dart';
import 'package:book_store_app/app/modules/category/models/product_model.dart';
import 'package:book_store_app/app/modules/cart/controllers/cart_controller.dart';
import 'package:book_store_app/app/modules/cart/models/cart_response_model.dart';
import 'package:book_store_app/app/modules/home/models/banner_model.dart';
import 'package:book_store_app/app/modules/address/models/address_model.dart';
import 'package:book_store_app/app/modules/wishlist/controllers/wishlist_controller.dart';
import 'package:book_store_app/shared_prefrences/app_prefrences.dart';
import 'package:book_store_app/utils/toast_util.dart';
import 'package:book_store_app/config/resources/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:book_store_app/app/data/services/network_controller.dart';
import 'package:get/get.dart';

class HomeController extends BaseController {
  HomeController({
    ProductRepository? productRepository,
    BannersRepository? bannersRepository,
    CartRepository? cartRepository,
    StoresRepository? storesRepository,
    MarketingRepository? marketingRepository,
    AnnouncementsRepository? announcementsRepository,
    WishlistController? wishlistController,
    CategoryController? categoryController,
  }) : _productRepository = productRepository ?? ProductRepository(),
       _bannersRepository = bannersRepository ?? BannersRepository(),
       _cartRepository = cartRepository ?? CartRepository(),
       _storesRepository = storesRepository ?? StoresRepository(),
       _marketingRepository = marketingRepository ?? MarketingRepository(),
       _announcementsRepository =
           announcementsRepository ?? AnnouncementsRepository(),
       wishlistController =
           wishlistController ??
           (Get.isRegistered<WishlistController>()
               ? Get.find<WishlistController>()
               : Get.put(WishlistController())),
       categoryController =
           categoryController ??
           (Get.isRegistered<CategoryController>()
               ? Get.find<CategoryController>()
               : Get.put(CategoryController(), permanent: true));

  final ProductRepository _productRepository;
  final BannersRepository _bannersRepository;
  final CartRepository _cartRepository;
  final StoresRepository _storesRepository;
  final MarketingRepository _marketingRepository;
  final AnnouncementsRepository _announcementsRepository;

  // ─── UI State ─────────────────────────────────────────────────────────────
  final RxList<BannerModel> banners = <BannerModel>[].obs;
  final RxInt bannerIndex = 0.obs;
  final RxBool isLoadingBanners = false.obs;
  // Impression beacons are per-banner-id, once per session — a page that
  // scrolls back and forth (or a rebuild replaying index 0) must never
  // double-fire.
  final Set<String> _impressedBannerIds = {};
  final RxBool isFetchingProducts = false.obs;
  final RxInt selectedCategoryIndex = 0.obs;
  final RxInt tabIndex = 0.obs;

  // ─── Pagination ───────────────────────────────────────────────────────────
  final RxInt totalPages = 1.obs;
  final RxBool hasMoreProducts = true.obs;
  final RxInt totalProductsCount = 0.obs;

  // ─── Data ─────────────────────────────────────────────────────────────────
  // New ProductModel — variants-based, no top-level price/stock/ratings
  final RxList<ProductModel> products = <ProductModel>[].obs;
  final RxList<ProductModel> featuredProducts = <ProductModel>[].obs;
  final RxList<ProductModel> filteredProducts = <ProductModel>[].obs;

  // CategoryModel from getAllCategoryTrees — may have nested children
  final RxList<CategoryModel> categories = <CategoryModel>[].obs;

  // Home's "Top Stores" row — shimmer is gated by the shared `isLoading`
  // flag (see initializeHome/refreshHome), same as Banner/Products, so every
  // section's shimmer appears and disappears together instead of each
  // section flickering independently as its own fetch happens to finish.
  final RxList<StoreListItemModel> topStores = <StoreListItemModel>[].obs;

  // ─── Public marketing/homepage content (unauthenticated, additive) ───────
  final RxList<PublicCampaignModel> campaigns = <PublicCampaignModel>[].obs;
  final Rx<PlatformStatsModel?> platformStats = Rx<PlatformStatsModel?>(null);
  final RxList<TestimonialModel> testimonials = <TestimonialModel>[].obs;
  final RxList<AnnouncementModel> announcements = <AnnouncementModel>[].obs;
  // Local-only UI state — dismissal isn't persisted, it just hides the
  // banner until the next time this screen is built.
  final RxBool announcementDismissed = false.obs;

  // ─── Favourite map ────────────────────────────────────────────────────────
  final RxMap<String, bool> favouriteMap = <String, bool>{}.obs;

  // ─── Search & Filter ──────────────────────────────────────────────────────
  final RxString searchQuery = ''.obs;
  final RxString selectedSort = 'newest'.obs;
  final TextEditingController searchTextCtrl = TextEditingController();
  static const double priceBoundMin = 0.0;
  /// PKR upper limit; grows to fit the dearest product seen (see PriceBounds).
  final RxDouble priceMax = PriceBounds.defaultMax.obs;
  double get priceBoundMax => priceMax.value;
  final RxDouble currentMinFilter = priceBoundMin.obs;
  final RxDouble currentMaxFilter = PriceBounds.defaultMax.obs;

  void _growPriceBound(Iterable<ProductModel> list) {
    if (list.isEmpty) return;
    var highest = 0.0;
    for (final e in list) {
      if (e.price > highest) highest = e.price;
    }
    final next = PriceBounds.maxFor(highest);
    if (next <= priceMax.value) return;
    final unbounded = currentMaxFilter.value >= priceMax.value;
    priceMax.value = next;
    if (unbounded) currentMaxFilter.value = next;
  }
  final RxDouble selectedRating = 0.0.obs;

  // ─── Static address (placeholder) ────────────────────────────────────────
  AddressModel get address => AddressModel(
    label: 'home',
    recipientName: 'Jami Raza',
    phoneNumber: '028866372',
    addressLine1: 'flat 1, fb area',
    state: 'sindh',
    city: 'Karachi',
    zipCode: '21092',
  );

  // ─── Tabs ─────────────────────────────────────────────────────────────────
  // "All Products" + one tab per root category name
  List<String> get tabs {
    return ['All Products', ...categories.map((cat) => cat.name)];
  }

  // ─── Lifecycle ────────────────────────────────────────────────────────────

  @override
  void onInit() {
    super.onInit();
    // Home starts in its loading state (BaseController defaults to false).
    isLoading.value = true;
    initializeHome();
    fetchBanners();
    fetchHomeExtras();
    // Wishlist can change from screens other than this one (the Wishlist
    // tab's per-item remove, Clear Wishlist, cart's "move to wishlist") —
    // re-sync heart icons here whenever that happens, not just on fetch.
    ever(wishlistController.wishlistItems, (_) => _updateFavouriteMap(products));
    // Back online after a start (or a drop) without internet: load Home again instead of leaving it empty.
    if (!Get.isRegistered<NetworkController>()) Get.put(NetworkController());
    ever(Get.find<NetworkController>().reconnects, (_) => refreshHome());
  }

  @override
  void onClose() {
    searchTextCtrl.dispose();
    super.onClose();
  }

  // ─── 1. Banners ───────────────────────────────────────────────────────────

  Future<void> fetchBanners() async {
    try {
      isLoadingBanners.value = true;
      final result = await _bannersRepository.fetchBanners();
      banners.assignAll(result);
      debugPrint('✅ Banners loaded: ${banners.length}');
    } catch (e) {
      debugPrint('❌ Error loading banners: $e');
      banners.clear();
    } finally {
      isLoadingBanners.value = false;
    }
  }

  /// Fires the platform-banner impression beacon at most once per banner id
  /// per session — call from the carousel for whichever page is currently
  /// visible (index 0 on load, then again on every `onPageChanged`).
  void maybeTrackBannerImpression(String bannerId) {
    if (bannerId.isEmpty) return;
    if (_impressedBannerIds.add(bannerId)) {
      PromotionsRepository().trackImpression(entityType: 'banner', entityId: bannerId);
    }
  }

  // ─── 1b. Top Stores ───────────────────────────────────────────────────────

  Future<void> fetchTopStores() async {
    try {
      final result = await _storesRepository.getTopStores(limit: 10);
      if (result != null) topStores.assignAll(result);
      debugPrint('✅ Top stores loaded: ${topStores.length}');
    } catch (e) {
      debugPrint('❌ Error loading top stores: $e');
      topStores.clear();
    }
  }

  // ─── 1c. Public marketing/homepage content (unauthenticated, additive) ────
  // Each fetch swallows its own errors (repository-level) and simply leaves
  // its list/value empty on failure — the corresponding widget renders
  // nothing in that case, never a broken section or an error toast.

  Future<void> fetchCampaigns() async {
    final result = await _marketingRepository.getActiveCampaigns();
    campaigns.assignAll(result);
  }

  Future<void> fetchPlatformStats() async {
    platformStats.value = await _storesRepository.getPlatformStats();
  }

  Future<void> fetchTestimonials() async {
    final result = await _storesRepository.getTestimonials(limit: 6);
    testimonials.assignAll(result);
  }

  Future<void> fetchAnnouncements() async {
    final result = await _announcementsRepository.getActive('buyers');
    announcements.assignAll(result);
  }

  void dismissAnnouncement() => announcementDismissed.value = true;

  /// Runs all 4 non-critical homepage fetches in parallel — called from
  /// [onInit] and again on pull-to-refresh, alongside (not blocking) the
  /// core [initializeHome]/banners fetches.
  Future<void> fetchHomeExtras() => Future.wait([
    fetchCampaigns(),
    fetchPlatformStats(),
    fetchTestimonials(),
    fetchAnnouncements(),
  ]);

  // ─── 2. Initialize ────────────────────────────────────────────────────────

  Future<void> initializeHome() async {
    isLoading.value = true;
    try {
      await fetchCategories();
      await fetchFeaturedProducts();
      await fetchProducts();
      await fetchTopStores();
    } catch (e) {
      debugPrint('❌ Error initializing home: $e');
    } finally {
      isLoading.value = false;
    }
  }

  // ─── 3. Categories ────────────────────────────────────────────────────────
  // Uses getAllCategoryTrees() — same source as CategoryController — so the
  // tab list and CategoryView always show the same categories.

  Future<void> fetchCategories() async {
    try {
      // Shares CategoryController's request (no second call at start).
      if (categoryController.categoryTrees.isEmpty) await categoryController.fetchAllCategories();
      final trees = categoryController.categoryTrees;
      categories.assignAll(trees);
      debugPrint('✅ Fetched ${trees.length} category trees for home');
    } catch (e) {
      debugPrint('❌ Error fetching categories: $e');
      ToastUtil.showToast('Failed to load categories');
    }
  }

  // ─── 4. Featured Products ─────────────────────────────────────────────────

  Future<void> fetchFeaturedProducts() async {
    // try {
    //   // final fetched = await _productRepository.getFeaturedProducts();
    //   // if (fetched != null) {
    //   //   featuredProducts.assignAll(fetched);
    //   //   _updateFavouriteMap(fetched);
    //   //   debugPrint('✅ Featured products: ${fetched.length}');
    //   // }
    // } catch (e) {
    //   debugPrint('❌ Error fetching featured products: $e');
    // }
  }

  // ─── 5. Products ──────────────────────────────────────────────────────────
  // Uses getProductsByCategory() — same endpoint as SubCategoryController.
  // When tab is "All Products" no categoryId is sent and the backend returns
  // everything. When a tab is selected the root category ID is passed.

  Future<void> fetchProducts({bool loadMore = false}) async {
    if (isFetchingProducts.value) return;

    if (loadMore) {
      if (!hasMoreProducts.value) return;
      currentPage.value++;
    } else {
      currentPage.value = 1;
    }

    isFetchingProducts.value = true;

    try {
      // Resolve category ID from the selected tab
      final String? categoryId = _categoryIdForCurrentTab();

      final response = await _productRepository.getProductsByCategory(
        categoryId: categoryId,
        page: currentPage.value,
        limit: 10,
        minPrice: currentMinFilter.value > priceBoundMin ? currentMinFilter.value : null,
        maxPrice: currentMaxFilter.value < priceBoundMax ? currentMaxFilter.value : null,
        minRating: selectedRating.value > 0 ? selectedRating.value : null,
        sortBy: selectedSort.value == 'newest' ? null : selectedSort.value,
      );

      if (response != null) {
        if (loadMore) {
          products.addAll(response.products);
        } else {
          products.assignAll(response.products);
        }

        _growPriceBound(products);
        totalPages.value = response.pages;
        totalProductsCount.value = response.total;
        hasMoreProducts.value = currentPage.value < totalPages.value;

        _updateFavouriteMap(response.products);
        _applyLocalFilters(); // search / sort filtering done client-side

        debugPrint(
          '✅ Fetched ${response.products.length} products '
          '(Page ${currentPage.value}/${totalPages.value})',
        );
      }
    } catch (e) {
      debugPrint('❌ Error fetching products: $e');
      ToastUtil.showToast('Failed to load products');
      if (loadMore) currentPage.value--;
    } finally {
      isFetchingProducts.value = false;
    }
  }

  /// Returns the category ID for the active tab, or null for "All Products".
  String? _categoryIdForCurrentTab() {
    final index = tabIndex.value;
    if (index == 0) return null; // "All Products"

    // Tab index maps to categories list with offset of 1
    final catIndex = index - 1;
    if (catIndex < categories.length) {
      return categories[catIndex].id;
    }
    return null;
  }

  // ─── 6. Local filtering (search only) ─────────────────────────────────────
  // Applied after every fetch so the displayed list is always up to date.
  // Price/rating/sort are handled server-side (see fetchProducts) — this
  // only narrows the already-fetched, already-sorted page by search text.

  void _applyLocalFilters() {
    final query = searchQuery.value.trim().toLowerCase();
    if (query.isEmpty) {
      filteredProducts.assignAll(products);
      return;
    }

    filteredProducts.assignAll(
      products.where(
        (p) =>
            p.name.toLowerCase().contains(query) ||
            p.description.toLowerCase().contains(query),
      ),
    );
    debugPrint('🔍 Filtered to ${filteredProducts.length} products');
  }

  // ─── 7. Public actions ────────────────────────────────────────────────────

  /// Change tab — re-fetches products for the selected category
  void onTabChanged(int index) {
    tabIndex.value = index;
    fetchProducts();
  }

  final WishlistController wishlistController;

  // Guards against a rapid second tap firing a second add/remove request
  // before the first one's response comes back (was producing duplicate
  // wishlist entries and contradictory toasts).
  final Set<String> _wishlistTogglesInFlight = {};

  bool isFavourite(String productId) => favouriteMap[productId] ?? false;

  Future<void> addorRemoveWishList(
    String productId,
    String productVariantId,
  ) async {
    if (_wishlistTogglesInFlight.contains(productId)) return;
    final allowed = await AuthGateService.instance.requireAuth(
      message: 'Login to save items to your wishlist.',
    );
    if (!allowed) return;
    _wishlistTogglesInFlight.add(productId);
    try {
      if (isFavourite(productId)) {
        await wishlistController.removeFromWishlist(
          productVariantId: productVariantId,
        );
        favouriteMap[productId] = false;
      } else {
        await wishlistController.addToWishlist(
          productId: productId,
          productVariantId: productVariantId,
        );
        favouriteMap[productId] = true;
      }
    } catch (e) {
      ToastUtil.showToast("$e");
    } finally {
      _wishlistTogglesInFlight.remove(productId);
    }
  }

  /// Quick add-to-cart from a product card (no variant picker available
  /// there) — always uses the first variant and quantity 1, same fallback
  /// the wishlist heart already relies on.
  Future<void> quickAddToCart(ProductModel product) async {
    if (AppFeatures.blocksPurchase(product.type)) {
      ToastUtil.showToast(AppFeatures.digitalUnavailableMessage.tr);
      return;
    }
    if (product.variants.isEmpty) {
      ToastUtil.showToast('Product is not available');
      return;
    }
    if (!product.inStock) {
      ToastUtil.showToast('Product is out of stock');
      return;
    }
    final variant = product.variants.first;
    if (!Get.isRegistered<CartController>()) Get.put(CartController());
    final cartController = Get.find<CartController>();

    if (!await AppPreferences.isLoggedIn()) {
      await cartController.addLocalItem(
        CartItem(
          productId: product.id,
          productVariantId: variant.id,
          name: product.name,
          sellerName: product.sellerName,
          sellerVerified: product.sellerVerified,
          price: variant.price,
          quantity: 1,
          images: variant.images.isNotEmpty ? variant.images : product.images,
          productType: product.type,
          options: variant.options,
          currency: variant.currency,
        ),
      );
      ToastUtil.showToast('${product.name} added to cart');
      return;
    }

    try {
      final cart = await _cartRepository.addToCart(
        productId: product.id,
        productVariantId: variant.id,
        quantity: 1,
      );
      cartController.addToCartBackend(cart: cart);
      ToastUtil.showToast('${product.name} added to cart');
    } catch (e) {
      ToastUtil.showToast('Failed to add to cart');
    }
  }

  /// Search — filters the already-loaded list instantly;
  /// fetches fresh results from the server after a tab reset
  void searchProducts(String query) {
    searchQuery.value = query;
    if (query.isEmpty) {
      fetchProducts();
    } else {
      _applyLocalFilters();
    }
  }

  void clearSearch() {
    searchQuery.value = '';
    searchTextCtrl.clear();
    fetchProducts();
  }

  /// Applies price/rating/sort from the shared filter sheet and re-fetches
  /// page 1 from the server (see `fetchProducts`, which forwards them).
  void applyFilters(ProductFilterResult filters) {
    currentMinFilter.value = filters.minPrice;
    currentMaxFilter.value = filters.maxPrice;
    selectedRating.value = filters.rating;
    selectedSort.value = filters.sort;
    fetchProducts();
  }

  void resetFilters() {
    currentMinFilter.value = priceBoundMin;
    currentMaxFilter.value = priceBoundMax;
    selectedRating.value = 0;
    selectedSort.value = 'newest';
    fetchProducts();
  }

  /// Load more (pagination)
  Future<void> loadMoreProducts() => fetchProducts(loadMore: true);

  /// Full refresh
  final CategoryController categoryController;

  // ─── Replace refreshHome in HomeController ────────────────────────────────
  // Both home data and category data reset at the same time so
  // isLoading fires once for both, showing shimmer for all sections together.

  Future<void> refreshHome() async {
    // Set both loading states true simultaneously before any await
    isLoading.value = true;
    categoryController.isLoading.value = true;

    try {
      // Run both refreshes in parallel — initializeHome() already chains
      // fetchTopStores() internally, so it isn't listed again here.
      await Future.wait([
        initializeHome(),
        categoryController.refresh(),
        fetchHomeExtras(),
      ]);
    } finally {
      // Both will set their own loading to false inside their methods,
      // but guard here just in case
      isLoading.value = false;
      categoryController.isLoading.value = false;
    }
  }

  /// Fetch single product by ID
  Future<ProductModel?> getProductById(String productId) async {
    try {
      final product = await _productRepository.getProductById(productId);
      if (product != null) {
        debugPrint('✅ Fetched product: ${product.name}');
      }
      return product;
    } catch (e) {
      debugPrint('❌ Error fetching product: $e');
      ToastUtil.showToast('Failed to load product details');
      return null;
    }
  }

  /// Product count per category tab (uses filteredProducts)
  int getProductCount(String categoryName) {
    if (categoryName == 'All Products') return filteredProducts.length;
    // category?.name may be null on the new model when not populated,
    // so fall back to matching categoryId via the categories list
    final cat = categories.firstWhereOrNull((c) => c.name == categoryName);
    if (cat == null) return 0;
    return filteredProducts.where((p) => p.categoryId == cat.id).length;
  }

  // ─── Helpers ──────────────────────────────────────────────────────────────

  void _updateFavouriteMap(List<ProductModel> list) {
    for (final p in list) {
      final variantId = p.variants.isNotEmpty ? p.variants.first.id : '';
      favouriteMap[p.id] = variantId.isNotEmpty && wishlistController.isWishlisted(variantId);
    }
  }

  // ─── Static items (home quick-links) ─────────────────────────────────────

  final items = [
    {
      'title': 'Sheet Sets',
      'price': '\$3.99',
      'image': 'https://www.pngall.com/wp-content/uploads/2/Pillow.png',
      'color': AppColors.categoryBg1,
    },
    {
      'title': 'Laundry Bags',
      'price': '\$4.99',
      'image':
          'https://www.pngall.com/wp-content/uploads/4/Leather-Bag-PNG.png',
      'color': AppColors.categoryBg2,
    },
    {
      'title': 'Towel Sets',
      'price': '\$14.99',
      'image': 'https://pngimg.com/uploads/towel/towel_PNG20.png',
      'color': AppColors.categoryBg3,
    },
    {
      'title': 'Floor Lamps',
      'price': '\$7.99',
      'image':
          'https://static.vecteezy.com/system/resources/previews/052/648/828/non_2x/gold-floor-lamp-with-pleated-shade-png.png',
      'color': AppColors.categoryBg4,
    },
  ];
}
