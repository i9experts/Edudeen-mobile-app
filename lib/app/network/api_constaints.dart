import 'package:flutter/foundation.dart';

class ApiConstants {
  // Backend URL. Release builds use production unless API_BASE_URL is given.
  // Debug and profile builds NEVER fall back to production: with no define
  // they use the local API on this machine. Point them elsewhere with:
  //   iOS simulator / macOS / web : flutter run --dart-define=API_BASE_URL=http://localhost:3009
  //   Android emulator            : flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3009
  //   real phone (same Wi-Fi)     : flutter run --dart-define=API_BASE_URL=http://<your-LAN-IP>:3009
  // The REST routes live under `<baseUrl>/api`; sockets connect to `<baseUrl>/messaging`
  // and `<baseUrl>/notifications`, so no trailing slash and no `/api` in the define.
  static const String productionUrl = 'https://api.edudeen.com';
  static const String localUrl = 'http://localhost:3009';
  static const String _define = String.fromEnvironment('API_BASE_URL');

  /// The URL a build talks to: the define if given; otherwise production for
  /// release builds only and the local API for debug/profile builds.
  static String resolveBaseUrl({
    required String define,
    required bool release,
  }) => define.isNotEmpty ? define : (release ? productionUrl : localUrl);

  static const String baseUrl = _define != ''
      ? _define
      : (kReleaseMode ? productionUrl : localUrl);
  static const String apiPrefix = "$baseUrl/api";

  /// True when the build still points at the production API.
  static bool get isProduction => baseUrl.contains('api.edudeen.com');

  /// True when a debug/profile build was started without API_BASE_URL.
  static bool get usesLocalDefault => _define.isEmpty && !kReleaseMode;

  /// Non-release builds must not exercise flows against production. Called once
  /// from `main()`; only prints, never blocks the app.
  static void warnIfDebugBuildUsesProduction() {
    if (!kReleaseMode && isProduction) {
      debugPrint(
        '\n⚠️⚠️⚠️  NON-RELEASE BUILD IS POINTING AT PRODUCTION ($baseUrl)  ⚠️⚠️⚠️\n'
        '    Pass --dart-define=API_BASE_URL=http://10.0.2.2:3009 (Android emulator)\n'
        '    or  --dart-define=API_BASE_URL=http://localhost:3009 (iOS simulator).\n',
      );
    }
  }

  // Timeouts
  static const int connectTimeout = 30000; // 30 seconds
  static const int receiveTimeout = 30000;

  // OTP
  // static const String sendOtp = "$apiPrefix/auth/send";
  static const String verifyOtp = "$apiPrefix/auth/verifyOtp";
  static const String resendOtp = "$apiPrefix/auth/resend-otp";

  // ============ Auth Endpoints ============
  static const String register = "$apiPrefix/auth/register";
  static const String socialLogin = '$apiPrefix/auth/social-login';
  static const String login = "$apiPrefix/auth/login";
  static const String refreshToken = "$apiPrefix/auth/refresh";
  static const String getMe = "$apiPrefix/auth/getprofile";
  // Account switching (docs Part B 5.1 #6). Each returns a full session for
  // the other role: {success, message, data:{user, token}} (verified live).
  static const String becomeSeller = "$apiPrefix/auth/become-seller";
  static const String switchToBuyer = "$apiPrefix/auth/switch-to-buyer";
  static const String createBuyerAccount =
      "$apiPrefix/auth/create-buyer-account";
  static const String freeTrialEligibility =
      "$apiPrefix/platform-plans/free-trial-eligibility";
  static const String logout = "$apiPrefix/auth/logout";
  // static const String verifyEmail = "$apiPrefix/auth/verify-email";
  // static const String resendVerification =
  //     "$apiPrefix/auth/resend-verification";
  static const String forgotPassword = "$apiPrefix/auth/forgot-password";
  static const String resetPassword = "$apiPrefix/auth/reset-password";

  static const String faqs = '$apiPrefix/faqs';
  static const String contactUs = '$apiPrefix/contact';

  // ============ User Profile Endpoints ============
  static const String getUserProfile = "$apiPrefix/auth/getprofile";
  static const String editProfile = "$apiPrefix/auth/edit-profile";
  static const String updateUserProfile = "$apiPrefix/users/profile";
  static const String deleteUserAccount = "$apiPrefix/users/profile";
  static const String changePassword = "$apiPrefix/users/change-password";
  static const String banners = "$apiPrefix/banners";

  // ============ Onboarding Slides (public) ============
  static const String onboardingSlides = "$apiPrefix/onboarding-slides";

  // ── Platform config (public, never blocked by maintenance) ─────────────
  static const String platformConfigPublic =
      "$apiPrefix/platform-config/public";
  static const String maintenanceStatus =
      "$apiPrefix/platform-config/maintenance";

  // ── Library / courses (docs §5.9, §5.10) ───────────────────────────────
  static const String myCourses = "$apiPrefix/courses/mine";
  // Buyer course player + certificates (B1/B2, backend 5adba44).
  static String courseLearn(String idOrSlug) =>
      "$apiPrefix/courses/learn/$idOrSlug";
  static String courseLesson(String idOrSlug, String lessonId) =>
      "$apiPrefix/courses/learn/$idOrSlug/lessons/$lessonId";
  static String courseLessonComplete(String idOrSlug, String lessonId) =>
      "$apiPrefix/courses/learn/$idOrSlug/lessons/$lessonId/complete";
  static String courseCertificateDetails(String idOrSlug) =>
      "$apiPrefix/courses/learn/$idOrSlug/certificate-details";
  static String courseCertificate(String code) =>
      "$apiPrefix/courses/certificates/${Uri.encodeComponent(code)}";
  // Edudeen Premium (B3).
  static const String premiumPlans = "$apiPrefix/premium/plans";
  // My children (B4): GET / POST, PATCH / DELETE :id.
  static const String children = "$apiPrefix/children";
  // Wishlist share + referrals (B6, src/retention).
  static String wishlistShare(String path) => path.isEmpty
      ? "$apiPrefix/wishlist-share"
      : "$apiPrefix/wishlist-share/$path";
  static const String referralsMe = "$apiPrefix/referrals/me";
  static const String referralsApply = "$apiPrefix/referrals/apply";
  static String child(String id) => "$apiPrefix/children/$id";
  static const String premiumMe = "$apiPrefix/premium/me";
  static const String premiumBankDetails = "$apiPrefix/premium/bank-details";
  static const String premiumSubscribe = "$apiPrefix/premium/subscribe";
  static String premiumProof(String paymentId) =>
      "$apiPrefix/premium/payments/$paymentId/proof";
  static const String premiumCancel = "$apiPrefix/premium/cancel";
  static const String premiumResume = "$apiPrefix/premium/resume";
  // Deep-linked shelves (R2)
  static String bundleBySlug(String slug) =>
      "$apiPrefix/bundles/public/${Uri.encodeComponent(slug)}";
  static String bundlesForProduct(String productId) =>
      "$apiPrefix/bundles/for-product/${Uri.encodeComponent(productId)}";
  static String curatedCollection(String slug) =>
      "$apiPrefix/curated-collections/${Uri.encodeComponent(slug)}";
  static const String learningPaths = "$apiPrefix/learning-paths";
  static String learningPath(String slug) =>
      "$apiPrefix/learning-paths/${Uri.encodeComponent(slug)}";
  // Buyer extras (B8)
  static const String buyNow = "$apiPrefix/cart/buy-now";
  static const String deliveryInfo = "$apiPrefix/checkout/delivery-info";
  static const String searchTrending = "$apiPrefix/search/trending";
  static const String freeCheckout = "$apiPrefix/payment/free-checkout";
  static String downloadZipLink(String orderId, String productId) =>
      "$apiPrefix/orders/download-zip-link/$orderId/$productId";
  static String premiumDeals(int limit) =>
      "$apiPrefix/products/premium-deals?limit=$limit";
  // Every purchased digital item, one row per product (backend 5adba44).
  static const String myLibrary = "$apiPrefix/orders/my-library";
  // Seller course builder + students (docs 6.3 / 6.9; checklist #14).
  static String sellerCourse(String storeId, String productId) =>
      "$apiPrefix/courses/seller/$storeId/$productId";
  static String sellerCourseStudents(String storeId, String productId) =>
      "$apiPrefix/courses/seller/$storeId/$productId/students";
  static String sellerStudentsRoster(String storeId) =>
      "$apiPrefix/courses/seller/$storeId/roster";
  static String sellerStudentsExport(String storeId) =>
      "$apiPrefix/courses/seller/$storeId/roster/export";
  static const String sellerStartConversation =
      "$apiPrefix/messaging/seller/start";

  // ============ Category Endpoints ============
  static const String categories = "$apiPrefix/categories/category-tree";
  static const String addCategory = "$apiPrefix/categories/add-category";
  static String getCategoryTree(String id) =>
      "$apiPrefix/categories/category-tree?id=$id";
  static String getCategoryById(String id) =>
      "$apiPrefix/categories/category/$id";
  // static String updateCategory(String id) => "$apiPrefix/categories/$id";
  // static String deleteCategory(String id) => "$apiPrefix/categories/$id";

  // ============ Product Endpoints ============
  static const String products = "$apiPrefix/products";
  static const String featuredProducts = "$apiPrefix/products/featured";
  static String getProductById(String id) =>
      '$apiPrefix/products/getProductById/$id';
  static String getVariantById(String id) =>
      '$apiPrefix/products/getVariantById/$id';
  // Public digital-product preview — watermarked/trimmed derivative only,
  // never the original file (see solvexo-api ProductsService.getProductPreview).
  static String getProductPreview(String productId) =>
      '$apiPrefix/products/preview/$productId';
  // ============ Product by Category Endpoint ============
  static String getProductsByCategory({
    String? categoryId,
    int page = 1,
    int limit = 10,
    String? productType,
    double? minPrice,
    double? maxPrice,
    double? minRating,
    String? sortBy,
    String? classLevel,
    String? campaignId,
  }) {
    String url = '$apiPrefix/products/products-by-category';
    List<String> queryParams = [];
    // `class` = a class slug (class-3, o-level, ...): products covering it.
    if (classLevel != null && classLevel.isNotEmpty)
      queryParams.add('class=$classLevel');

    if (categoryId != null && categoryId.isNotEmpty) {
      queryParams.add('id=$categoryId');
    }
    // Products that joined a platform sale (docs §5.3).
    if (campaignId != null && campaignId.isNotEmpty)
      queryParams.add('campaignId=$campaignId');
    queryParams.add('page=$page');
    queryParams.add('limit=$limit');
    if (productType != null && productType.isNotEmpty) {
      queryParams.add('productType=$productType');
    }
    if (minPrice != null) {
      queryParams.add('minPrice=$minPrice');
    }
    if (maxPrice != null) {
      queryParams.add('maxPrice=$maxPrice');
    }
    if (minRating != null) {
      queryParams.add('minRating=$minRating');
    }
    if (sortBy != null && sortBy.isNotEmpty) {
      queryParams.add('sortBy=$sortBy');
    }

    return '$url?${queryParams.join('&')}';
  }

  /// Public, read-only: a store's latest reviews, paged (store page Reviews tab).
  static String publicStoreReviews(
    String storeId, {
    int page = 1,
    int limit = 10,
  }) => '$apiPrefix/rating/store/$storeId/reviews?page=$page&limit=$limit';

  /// Public home shelf: best sellers by units on paid orders.
  // Buyer wallet, pickup points, recommendations, review video.
  static const String wallet = '$apiPrefix/wallet';
  static const String walletTransactions = '$apiPrefix/wallet/transactions';
  static const String walletPayment = '$apiPrefix/payment/wallet';
  static const String pickupPoints = '$apiPrefix/pickup-points';
  static const String pickupPointCities = '$apiPrefix/pickup-points/cities';
  static String recommended({int limit = 12}) => '$apiPrefix/products/recommended?limit=$limit';
  static const String uploadReviewVideo = '$apiPrefix/upload/review-video';

  static String bestsellers({int limit = 10}) =>
      '$apiPrefix/products/bestsellers?limit=$limit';

  // ============ Address Endpoints ============
  static const String addAdresses = "$baseUrl/address/add-address";
  static const String getAdresses = "$baseUrl/address/getMyAddresses";
  static const String updateAddress = "$baseUrl/address/update-address";
  static String deleteAddress(String id) =>
      "$baseUrl/address/delete-address/$id";
  static String getAddressById(String id) =>
      "$baseUrl/address/get-address-by-id/$id";
  static String setDefaultAddress(String id) =>
      "$baseUrl/address/setDefaultAddress/$id";

  // ============ Order Endpoints ============
  static const String orders = "$apiPrefix/orders";
  static const String myOrders = "$apiPrefix/orders/my-orders";
  static String ordersByCheckout(String checkoutId) =>
      "$apiPrefix/orders/by-checkout/$checkoutId";
  static String getOrderById(String id) => "$apiPrefix/orders/$id";
  static String confirmReceived(String id) => "$apiPrefix/orders/confirm-received/$id";
  static String notReceived(String id) => "$apiPrefix/orders/not-received/$id";
  static String returnShipment(String id) => "$apiPrefix/orders/return-shipment/$id";
  static String refundReturnShipment(String requestId) => "$apiPrefix/refund-request/$requestId/return-shipment";
  // Seller delivery handover (record only).
  static String deliveryFailed(String id) => "$apiPrefix/orders/delivery-failed/$id";
  static String pickupReady(String id) => "$apiPrefix/orders/pickup-ready/$id";
  static String pickupReturned(String id) => "$apiPrefix/orders/pickup-returned/$id";
  static String sellerOrdersExport(String storeId) => "$apiPrefix/orders/seller-orders/$storeId/export";
  static String cancelOrder(String id) => "$apiPrefix/orders/cancel/$id";
  static String returnRequest(String orderId) =>
      "$apiPrefix/orders/return-request/$orderId";

  // ============ Refund Request Endpoints (item-level, supersedes return-request) ============
  static const String myRefundRequests = '$apiPrefix/refund-request/mine';

  // ============ Couriers / PostEx (seller) ============
  static const String couriers = '$apiPrefix/couriers';
  static const String courierShipments = '$apiPrefix/couriers/shipments';
  static const String postexDropOff = '$apiPrefix/couriers/postex/drop-off';
  static const String postexAirwayBill = '$apiPrefix/couriers/postex/airway-bill';
  static const String postexAdvice = '$apiPrefix/couriers/postex/advice';

  // ============ Learner engagement (announcements, notes, ask the teacher) ============
  static String courseAnnouncements(String idOrSlug) => '$apiPrefix/courses/learn/$idOrSlug/announcements';
  static String courseLessonNotes(String idOrSlug, String lessonId) => '$apiPrefix/courses/learn/$idOrSlug/lessons/$lessonId/notes';
  static String courseNote(String idOrSlug, String noteId) => '$apiPrefix/courses/learn/$idOrSlug/notes/$noteId';
  static String courseLessonQuestions(String idOrSlug, String lessonId) => '$apiPrefix/courses/learn/$idOrSlug/lessons/$lessonId/questions';
  static String sellerCourseAnnouncements(String storeId, String productId) => '$apiPrefix/courses/seller/$storeId/$productId/announcements';
  static String sellerCourseAnnouncement(String storeId, String productId, String id) => '$apiPrefix/courses/seller/$storeId/$productId/announcements/$id';

  // ============ Buyer reports and followed stores ============
  static String productReport(String productId) => '$apiPrefix/products/$productId/report';
  static String productFileProblem(String productId) => '$apiPrefix/products/$productId/file-problem';
  static const String followingStores = '$apiPrefix/store/following';

  // ============ Study streak and daily goal ============
  static const String learningStreak = '$apiPrefix/learning/streak';
  static const String learningGoal = '$apiPrefix/learning/goal';

  // ============ Study Buddy (AI chat about an owned resource) ============
  static String studyBuddy(String idOrSlug) => '$apiPrefix/ai/study-buddy/${Uri.encodeComponent(idOrSlug)}';

  // ============ Refund for a broken file, school / institute ============
  static String refundFileProblem(String orderId) => '$apiPrefix/refund-request/order/$orderId/file-problem';
  static String orderBillTo(String orderId) => '$apiPrefix/orders/bill-to/$orderId';

  // ============ Practice (online MCQ / short answer for digital products) ============
  static String practice(String idOrSlug) => '$apiPrefix/practice/$idOrSlug';
  static String practiceSubmit(String idOrSlug) => '$apiPrefix/practice/$idOrSlug/submit';
  static const String practiceFromQuiz = '$apiPrefix/practice/from-quiz';

  // ============ Seller identity verification (KYC) ============
  static const String sellerKyc = '$apiPrefix/seller/kyc';
  static String sellerKycDocument(String type) => '$apiPrefix/seller/kyc/documents/$type';
  static const String sellerKycSubmit = '$apiPrefix/seller/kyc/submit';

  // ============ Seller cash-on-delivery rules ============
  static String storeCodRules(String storeId) => '$apiPrefix/store/$storeId/cod-rules';
  static const String createRefundRequest = "$apiPrefix/refund-request";
  static String refundRequestsForOrder(String orderId) =>
      "$apiPrefix/refund-request/order/$orderId";
  static String refundRequestsForSeller(String storeId) =>
      "$apiPrefix/refund-request/seller/$storeId";
  static String approveRefundRequest(String id) =>
      "$apiPrefix/refund-request/$id/approve";
  static String rejectRefundRequest(String id) =>
      "$apiPrefix/refund-request/$id/reject";

  // Digital product delivery — signed, short-lived download tokens.
  // `endpoint` in each returned file is relative (e.g. "/api/orders/download-file"),
  // so it's joined with `baseUrl` (not `apiPrefix`, it already includes "/api").
  static const String ordersDownloadUrl = "$apiPrefix/orders/download-url";

  // ============ Rating / Review Endpoints ============
  static const String addReview = "$apiPrefix/rating/add-review";
  static const String myReviews = "$apiPrefix/rating/my-reviews";
  static String editReview(String reviewId) => "$apiPrefix/rating/$reviewId";
  static String deleteReview(String reviewId) => "$apiPrefix/rating/$reviewId";

  /// Buyer report of a review (backend fix #6): POST {reasonCode, text?}.
  static String reportReviewByBuyer(String reviewId) =>
      "$apiPrefix/rating/$reviewId/report-by-buyer";
  static String productReviews(String productId) =>
      "$apiPrefix/rating/product/$productId";
  static String reviewHelpful(String reviewId) =>
      "$apiPrefix/rating/$reviewId/helpful";
  static String storeReviews(String storeId) =>
      "$apiPrefix/rating/store-reviews/$storeId";
  static String replyToReview(String reviewId) =>
      "$apiPrefix/rating/reply/$reviewId";
  static String editReviewReply(String reviewId) =>
      "$apiPrefix/rating/edit-reply/$reviewId";

  // ============ Search Endpoints ============
  // Keyword product search + per-user recent searches / recently viewed
  // (`solvexo-api`'s `api/search/*`, SearchController).
  static const String searchProducts = '$apiPrefix/search/products';

  /// Search by photo (multipart field `image`, guests allowed).
  static const String searchByImage = '$apiPrefix/search/by-image';
  static const String recentSearches = '$apiPrefix/search/recent';
  static String deleteRecentSearch(String searchId) =>
      '$apiPrefix/search/recent/$searchId';
  static const String recentlyViewed = '$apiPrefix/search/recently-viewed';

  // Cart endpoints
  static const String getCart = '$apiPrefix/cart/get-cart';
  static const String clearCart = '$apiPrefix/cart/clear-cart';
  // Unified (all stores) cart: flat lines, per-store subtotals, `totalItems`,
  // `grandTotal`. Replaces the removed `cart/count`.
  static const String cartUnified = '$apiPrefix/cart/unified';
  static const String clearAllCarts = '$apiPrefix/cart/clear-all';
  static const String addToCart = '$apiPrefix/cart/add-to-cart';
  static const String removeCartItem = '$apiPrefix/cart/remove-cart-item';
  static const String updateCartQuantity =
      '$apiPrefix/cart/update-cart-quantity';
  static const String clearWishList = '$apiPrefix/cart/clear-wishlist';
  static const String addToWishlist = '$apiPrefix/cart/add-to-wishlist';
  static const String getWishlist = '$apiPrefix/cart/get-wishlist';
  static const String getWishlistItem = '$apiPrefix/cart/get-wishlist-item';
  static const String removeFromWishlist =
      '$apiPrefix/cart/remove-from-wishlist';
  // ============ Checkout / Shipping Endpoints ============
  static const String createCheckout = "$apiPrefix/checkout/create-checkout";
  static const String addShippingInCheckout =
      "$apiPrefix/checkout/addShippingInCheckout";
  static const String applyCoupon = "$apiPrefix/checkout/apply-coupon";
  static String removeCoupon(String checkoutId) =>
      "$apiPrefix/checkout/remove-coupon/$checkoutId";
  static const String codPayment = "$apiPrefix/payment/cod-payment";

  /// Seller two-step sign-in (authenticator app).
  static const String twoFactorStatus = "$apiPrefix/auth/2fa/status";
  static const String twoFactorSetup = "$apiPrefix/auth/2fa/setup";
  static const String twoFactorEnable = "$apiPrefix/auth/2fa/enable";
  static const String twoFactorDisable = "$apiPrefix/auth/2fa/disable";

  /// Devices this account is signed in on.
  static const String sessions = "$apiPrefix/users/sessions";
  static String session(String id) => "$apiPrefix/users/sessions/$id";
  static const String logoutOthers = "$apiPrefix/users/logout-others";

  /// Free delivery offer of one checkout (GET to read, POST `{choice}`).
  static String deliveryOffer(String checkoutId) => "$apiPrefix/checkout/$checkoutId/delivery-offer";

  /// Phone code before a risky cash-on-delivery order.
  static const String codOtpSend = "$apiPrefix/trust/cod-otp/send";
  static const String codOtpVerify = "$apiPrefix/trust/cod-otp/verify";

  /// Advance payment on a cash-on-delivery order.
  static String codAdvance(String orderId) => "$apiPrefix/trust/advance/$orderId";
  static String codAdvanceBank(String orderId) => "$apiPrefix/trust/advance/$orderId/bank";
  static const String paymentStatus = "$apiPrefix/payment/status";
  static const String getShippingZones = "$apiPrefix/checkout/getShippingZones";

  // ============ Manual Bank Transfer Endpoints (Pakistan) ============
  // The buyer's "pay into the platform's own bank account, upload proof"
  // method — same {success, message, data} envelope as the
  // other `api/payment/*` routes above.
  static const String manualTransferBankDetails =
      "$apiPrefix/payment/manual-transfer/bank-details";
  static const String manualTransferSubmit =
      "$apiPrefix/payment/manual-transfer/submit";
  static const String manualTransferMyProofs =
      "$apiPrefix/payment/manual-transfer";
  static String manualTransferProofById(String proofId) =>
      "$apiPrefix/payment/manual-transfer/$proofId";
  static String manualTransferReupload(String proofId) =>
      "$apiPrefix/payment/manual-transfer/$proofId/reupload";
  // ============ Seller / Store Endpoints ============
  static const String createStore = "$apiPrefix/store/create-store";
  static const String updateStore = "$apiPrefix/store/update-store";
  static const String myStores = "$apiPrefix/store/my-stores";
  // Seller onboarding wizard: resume (GET) / save (PATCH) the draft.
  static const String onboardingProgress =
      "$apiPrefix/platform-plans/onboarding/progress";
  static const String onboardingDraft =
      "$apiPrefix/platform-plans/onboarding/draft";
  static String getStoreById(String id) => "$apiPrefix/store/getStoreById/$id";
  // KPIs (PKT), today block, action counts, setup checklist (docs 6.2).
  static String storeDashboardSummary(String storeId) =>
      "$apiPrefix/store/$storeId/dashboard-summary";

  // ============ Public Storefront Endpoints ============
  static String publicStoreBySlug(String slug) =>
      "$apiPrefix/store/public/$slug";
  static String publicStoreProducts(String storeId) =>
      "$apiPrefix/store/public/$storeId/products";
  static String publicStoreFilters(String storeId) =>
      "$apiPrefix/store/public/$storeId/filters";
  static String followStore(String storeId) =>
      "$apiPrefix/store/$storeId/follow";
  static String storeFollowStatus(String storeId) =>
      "$apiPrefix/store/$storeId/follow-status";

  // ============ Stores Browse / Search Endpoints ============
  // Buyer-facing store discovery — browse/sort (?page&limit&sort&category&q),
  // home-row top stores, and keyword search under api/search/* (SearchController).
  static const String publicStores = '$apiPrefix/store/public';
  static const String topStores = '$apiPrefix/store/public/top';
  static const String searchStores = '$apiPrefix/search/stores';

  // ============ Seller / Product Endpoints ============
  static const String addPhysicalProduct =
      "$apiPrefix/products/add-physical-product";
  static const String addDigitalProduct =
      "$apiPrefix/products/add-digital-product";
  static const String editProduct = "$apiPrefix/products/edit-product";
  static String duplicateProduct(String productId) =>
      "$apiPrefix/products/duplicate/$productId";
  static const String productsBulkStatus = "$apiPrefix/products/bulk-status";
  static const String productsBulkOffers = '$apiPrefix/products/bulk-offers';
  static const String productsStockBulk = "$apiPrefix/products/stock/bulk";
  static String deleteProduct(String productId) =>
      "$apiPrefix/products/delete-product/$productId";
  static String getMyProduct(String productId) =>
      "$apiPrefix/products/get-my-product/$productId";
  static String productVariants(String productId) =>
      "$apiPrefix/products/$productId/variants";
  static String productVariant(String productId, String variantId) =>
      "$apiPrefix/products/$productId/variants/$variantId";
  static String getStoreInventory(String storeId) =>
      "$apiPrefix/inventory/getStoreInventory/$storeId";
  static String lowStockSummary(String storeId) =>
      "$apiPrefix/inventory/low-stock-summary/$storeId";
  static String lowStockThreshold(String storeId, String productId) =>
      "$apiPrefix/inventory/low-stock-threshold/$storeId/$productId";
  static String stockHistory(String storeId, String productId) =>
      "$apiPrefix/inventory/stock-history/$storeId/$productId";
  static String sellerOrders(String storeId) =>
      "$apiPrefix/orders/seller-orders/$storeId";
  static String sellerOrderDetail(String storeId, String orderId) =>
      "$apiPrefix/orders/seller-orders/$storeId/$orderId";
  static String sellerFreeClaims(String storeId) =>
      "$apiPrefix/orders/seller-free-claims/$storeId";
  static String markOrderPaid(String orderId) =>
      "$apiPrefix/orders/mark-paid/$orderId";
  static const String updateOrderStatus = "$apiPrefix/orders/update-status";
  static const String sellerReturns = "$apiPrefix/orders/returns";
  static String returnAction(String orderId) =>
      "$apiPrefix/orders/return-action/$orderId";
  // One list: item returns + refund requests (docs 6.6).
  static String sellerReturnsAll(String storeId) =>
      "$apiPrefix/orders/seller-returns-all/$storeId";
  // One return/refund with server actions (requestId of a return is
  // "<orderId>:<itemId>", so it is URL-encoded).
  static String sellerReturnDetail(
    String storeId,
    String source,
    String requestId,
  ) =>
      "$apiPrefix/orders/seller-returns-all/$storeId/$source/${Uri.encodeComponent(requestId)}";
  static String refundRequestFollowUp(String id) =>
      "$apiPrefix/refund-request/$id/follow-up";
  // PATCH {storeId, itemId, step}: item_received -> replacement_sent.
  static String returnFollowUp(String orderId) =>
      "$apiPrefix/orders/return-follow-up/$orderId";

  // ============ Activity Log Endpoints (store-wide, seller-only) ============
  static String activityLog(String storeId) =>
      '$apiPrefix/activity-log/$storeId';
  static String activityLogStats(String storeId) =>
      '$apiPrefix/activity-log/$storeId/stats';
  static String activityLogExport(String storeId) =>
      '$apiPrefix/activity-log/$storeId/export';

  // ============ Messaging Endpoints ============
  static const String startConversation = '$apiPrefix/messaging/conversations';
  static const String conversations = '$apiPrefix/messaging/conversations';
  static const String searchConversations =
      '$apiPrefix/messaging/conversations/search';
  static String conversationById(String id) =>
      '$apiPrefix/messaging/conversations/$id';
  static String archiveConversation(String id) =>
      '$apiPrefix/messaging/conversations/$id/archive';
  static String restoreConversation(String id) =>
      '$apiPrefix/messaging/conversations/$id/restore';
  static String pinConversation(String id) =>
      '$apiPrefix/messaging/conversations/$id/pin';
  static String muteConversation(String id) =>
      '$apiPrefix/messaging/conversations/$id/mute';
  static String deleteConversation(String id) =>
      '$apiPrefix/messaging/conversations/$id';
  static String conversationMessages(String convId) =>
      '$apiPrefix/messaging/conversations/$convId/messages';
  static String searchMessages(String convId) =>
      '$apiPrefix/messaging/conversations/$convId/messages/search';
  static String conversationAttachments(String convId) =>
      '$apiPrefix/messaging/conversations/$convId/attachments';
  static String editMessage(String id) => '$apiPrefix/messaging/messages/$id';
  static String deleteMessage(String id) => '$apiPrefix/messaging/messages/$id';
  static String markMessageSeen(String id) =>
      '$apiPrefix/messaging/messages/$id/seen';
  static const String blockUser = '$apiPrefix/messaging/block';
  static String unblockUser(String targetId) =>
      '$apiPrefix/messaging/block/$targetId';
  static const String reportTarget = '$apiPrefix/messaging/report';
  static const String blocksList = '$apiPrefix/messaging/blocks';
  /// Report a listing or a seller (App Store 1.2): POST {targetType, targetId, reason, note?}.
  static const String reports = '$apiPrefix/reports';

  // ============ Upload Endpoints ============
  static const String uploadFile = '$apiPrefix/upload/file';
  static const String uploadPrivateFile = '$apiPrefix/upload/private-file';
  // static String get cartSync => null;

  // ============ Marketing (Coupons) Endpoints — seller ============
  static String coupons(String storeId) =>
      '$apiPrefix/marketing/$storeId/coupons';
  static String couponById(String storeId, String couponId) =>
      '$apiPrefix/marketing/$storeId/coupons/$couponId';

  // ============ Marketing (Campaigns) Endpoints — seller join/leave ========
  // Campaigns are platform/admin-created; sellers can only browse and
  // join/leave individual stores into them (never create/edit).
  static String joinableCampaigns(String storeId) =>
      '$apiPrefix/marketing/$storeId/campaigns';
  static String joinCampaign(String storeId, String campaignId) =>
      '$apiPrefix/marketing/$storeId/campaigns/$campaignId/join';
  static String leaveCampaign(String storeId, String campaignId) =>
      '$apiPrefix/marketing/$storeId/campaigns/$campaignId/leave';

  // ============ Public Marketing / Homepage Endpoints (unauthenticated) ====
  static const String publicActiveCampaigns =
      '$apiPrefix/public/marketing/campaigns';
  static const String publicPlatformStats =
      '$apiPrefix/store/public/platform-stats';
  static String publicTestimonials({int limit = 6}) =>
      '$apiPrefix/testimonials?limit=$limit';
  static String publicAnnouncements(String audience) =>
      '$apiPrefix/announcements/active?audience=$audience';
  static const String publicWorksheetTrial =
      '$apiPrefix/public/worksheet-builder/try-free';

  // ============ Loyalty & Rewards Endpoints — seller ============
  static String loyaltyOverview(String storeId) =>
      '$apiPrefix/loyalty/$storeId/overview';
  static String loyaltyProgram(String storeId) =>
      '$apiPrefix/loyalty/$storeId/program';
  static String loyaltyEarningRules(String storeId) =>
      '$apiPrefix/loyalty/$storeId/earning-rules';
  static String loyaltyTiers(String storeId) =>
      '$apiPrefix/loyalty/$storeId/tiers';
  static String loyaltyMembers(String storeId) =>
      '$apiPrefix/loyalty/$storeId/members';
  static String loyaltyMemberTransactions(String storeId, String memberId) =>
      '$apiPrefix/loyalty/$storeId/members/$memberId/transactions';
  static String loyaltyAwardPoints(String storeId, String memberId) =>
      '$apiPrefix/loyalty/$storeId/members/$memberId/award';
  // Seller's own management list — includes inactive rewards.
  static String loyaltyRewardsManage(String storeId) =>
      '$apiPrefix/loyalty/$storeId/rewards/manage';
  static String loyaltyRewardById(String storeId, String rewardId) =>
      '$apiPrefix/loyalty/$storeId/rewards/$rewardId';

  // ============ Loyalty & Rewards Endpoints — buyer ============
  // Public catalog — active rewards only.
  static String loyaltyRewards(String storeId) =>
      '$apiPrefix/loyalty/$storeId/rewards';
  static String loyaltyMyBalance(String storeId) =>
      '$apiPrefix/loyalty/$storeId/my-balance';
  static String loyaltyRedeem(String storeId) =>
      '$apiPrefix/loyalty/$storeId/redeem';

  // ============ Seller Analytics Endpoints ============
  // All GET, storeId/range/from/to passed as query params via BaseClient's
  // `queryParameters` (same convention as coupons/loyalty).
  static const String analyticsToday = '$apiPrefix/seller/analytics/today';
  static const String analyticsOverview =
      '$apiPrefix/seller/analytics/overview';
  static const String analyticsRevenueOverTime =
      '$apiPrefix/seller/analytics/revenue-over-time';
  static const String analyticsOrdersOverTime =
      '$apiPrefix/seller/analytics/orders-over-time';
  static const String analyticsTrafficSources =
      '$apiPrefix/seller/analytics/traffic-sources';
  static const String analyticsTopProducts =
      '$apiPrefix/seller/analytics/top-products';
  static const String analyticsCustomers =
      '$apiPrefix/seller/analytics/customers';
  static const String analyticsProductPerformance =
      '$apiPrefix/seller/analytics/products/performance';
  static const String analyticsInventoryInsights =
      '$apiPrefix/seller/analytics/inventory-insights';
  static const String analyticsPaymentMethods =
      '$apiPrefix/seller/analytics/payment-methods';
  static const String analyticsRevenueBreakdown =
      '$apiPrefix/seller/analytics/revenue-breakdown';
  static const String analyticsExport = '$apiPrefix/seller/analytics/export';

  // ============ Seller Finance & Payouts Endpoints ============
  // Backed by `src/finance` on the API — note these routes do NOT use the
  // {success,message,data} envelope other modules use; the JSON body IS the
  // payload (see SellerFinanceRepository for how responses are parsed).
  static String financeDashboard(String storeId) =>
      '$apiPrefix/finance/$storeId/dashboard';
  // Hero tiles: available / clearing (+ release) / expected / commissionOwed.
  static String financeEarningsSummary(String storeId) =>
      '$apiPrefix/finance/$storeId/earnings-summary';
  static String financeEarningsStatement(String storeId) =>
      '$apiPrefix/finance/$storeId/earnings-statement';
  static String financeEarningsStatementDownload(String storeId) =>
      '$apiPrefix/finance/$storeId/earnings-statement/download';
  static String financeFeeEstimate(String storeId) =>
      '$apiPrefix/finance/$storeId/fee-estimate';
  static String financeTransactions(String storeId) =>
      '$apiPrefix/finance/$storeId/transactions';
  static String financeTransactionsExport(String storeId) =>
      '$apiPrefix/finance/$storeId/transactions/export';
  static String financeAnalytics(String storeId) =>
      '$apiPrefix/finance/$storeId/analytics';
  static String financePayoutRequest(String storeId) =>
      '$apiPrefix/finance/$storeId/payouts/request';
  static String financePayouts(String storeId) =>
      '$apiPrefix/finance/$storeId/payouts';
  static String financePayoutById(String storeId, String payoutId) =>
      '$apiPrefix/finance/$storeId/payouts/$payoutId';
  static String financePayoutMethods(String storeId) =>
      '$apiPrefix/finance/$storeId/payout-methods';
  static String financeSetDefaultPayoutMethod(
    String storeId,
    String methodId,
  ) => '$apiPrefix/finance/$storeId/payout-methods/$methodId/default';
  static String financePayoutMethodById(String storeId, String methodId) =>
      '$apiPrefix/finance/$storeId/payout-methods/$methodId';
  static String financePayoutSchedule(String storeId) =>
      '$apiPrefix/finance/$storeId/payout-schedule';
  static String financeTaxReportsGenerate(String storeId) =>
      '$apiPrefix/finance/$storeId/tax-reports/generate';
  static String financeTaxReports(String storeId) =>
      '$apiPrefix/finance/$storeId/tax-reports';

  // ============ Platform Plan Endpoints (seller pays marketplace) ============
  // The DB-managed PlatformPlan system (`src/platform-plans`) — distinct from
  // the seller-sells-to-buyers `seller/subscription*` endpoints above. Owns
  // plans, entitlements (usage vs limits), and add-on purchases.
  static const String platformPlansPublic = '$apiPrefix/platform-plans/public';
  static const String platformSellerOverview =
      '$apiPrefix/platform-plans/seller/overview';
  static String platformStorePlan(String storeId) =>
      '$apiPrefix/platform-plans/$storeId';
  static String platformEntitlements(String storeId) =>
      '$apiPrefix/platform-plans/$storeId/entitlements';
  static String platformChangePlan(String storeId) =>
      '$apiPrefix/platform-plans/$storeId/change-plan';
  static String platformInvoices(String storeId) =>
      '$apiPrefix/platform-plans/$storeId/invoices';
  static String platformAddons(String storeId) =>
      '$apiPrefix/platform-plans/$storeId/addons';
  static String platformCancelAddon(String storeId, String addonId) =>
      '$apiPrefix/platform-plans/$storeId/addons/$addonId';
  static String platformPreviewChangePlan(String storeId) =>
      '$apiPrefix/platform-plans/$storeId/preview-change-plan';
  static String platformCancelPlan(String storeId) =>
      '$apiPrefix/platform-plans/$storeId/cancel';
  static String platformReactivatePlan(String storeId) =>
      '$apiPrefix/platform-plans/$storeId/reactivate';

  // ============ AI Studio Endpoints (seller-only) ============
  // Six AI tools + credits/history — backed by `src/ai-studio` on the API.
  // Credit top-up reuses platformAddons() above (addonType: extra_ai_credits).
  static String aiStudioCredits(String storeId) =>
      '$apiPrefix/ai-studio/$storeId/credits';
  static String aiStudioGenerations(String storeId) =>
      '$apiPrefix/ai-studio/$storeId/generations';
  static String aiStudioGeneration(String storeId, String generationId) =>
      '$apiPrefix/ai-studio/$storeId/generations/$generationId';
  static String aiStudioAcceptGeneration(String storeId, String generationId) =>
      '$apiPrefix/ai-studio/$storeId/generations/$generationId/accept';
  static String aiStudioListingWriter(String storeId) =>
      '$apiPrefix/ai-studio/$storeId/listing-writer/generate';
  static String aiStudioSeoBooster(String storeId) =>
      '$apiPrefix/ai-studio/$storeId/seo-booster/generate';
  static String aiStudioEmailCampaigns(String storeId) =>
      '$apiPrefix/ai-studio/$storeId/email-campaigns/generate';
  static String aiStudioWorksheetBuilder(String storeId) =>
      '$apiPrefix/ai-studio/$storeId/worksheet-builder/generate';
  static String aiStudioPriceOptimizer(String storeId) =>
      '$apiPrefix/ai-studio/$storeId/price-optimizer/generate';
  static String aiStudioImageEnhancerGenerate(String storeId) =>
      '$apiPrefix/ai-studio/$storeId/image-enhancer/generate';
  static String aiStudioImageEnhancerJob(String storeId, String jobId) =>
      '$apiPrefix/ai-studio/$storeId/image-enhancer/jobs/$jobId';

  // ============ SEO Endpoints (seller-only, store-scoped) ============
  // Backed by `src/seo` on the API — store/product on-page SEO management.
  // Distinct from `aiStudioSeoBooster` above (an AI Studio content-generation
  // tool); this is the SEO dashboard/checklist/meta-editor/audit suite.
  static String seoDashboard(String storeId) =>
      '$apiPrefix/store/$storeId/seo/dashboard';
  static String seoStoreMeta(String storeId) =>
      '$apiPrefix/store/$storeId/seo/store';
  static String seoStoreChecklist(String storeId) =>
      '$apiPrefix/store/$storeId/seo/store/checklist';
  static String seoProducts(String storeId) =>
      '$apiPrefix/store/$storeId/seo/products';
  static String seoProductById(String storeId, String productId) =>
      '$apiPrefix/store/$storeId/seo/products/$productId';
  static String seoProductsBulkApplyTemplate(String storeId) =>
      '$apiPrefix/store/$storeId/seo/products/bulk-apply-template';
  static String seoProductsExport(String storeId) =>
      '$apiPrefix/store/$storeId/seo/products/export';

  // ============ Query Parameters Helper ============
  // For product filtering and search
  static String getProductsWithFilters({
    String? search,
    String? category,
    double? minPrice,
    double? maxPrice,
    String? brand,
    String? sort, // price_asc, price_desc, rating, newest
    int page = 1,
    int limit = 10,
  }) {
    String url = products;
    List<String> queryParams = [];

    if (search != null && search.isNotEmpty) {
      queryParams.add('search=$search');
    }
    if (category != null && category.isNotEmpty) {
      queryParams.add('category=$category');
    }
    if (minPrice != null) {
      queryParams.add('minPrice=$minPrice');
    }
    if (maxPrice != null) {
      queryParams.add('maxPrice=$maxPrice');
    }
    if (brand != null && brand.isNotEmpty) {
      queryParams.add('brand=$brand');
    }
    if (sort != null && sort.isNotEmpty) {
      queryParams.add('sort=$sort');
    }
    queryParams.add('page=$page');
    queryParams.add('limit=$limit');

    if (queryParams.isNotEmpty) {
      url += '?${queryParams.join('&')}';
    }

    return url;
  }

  // ============ Promotions Endpoints — seller (paid ad placements) ============
  static const String promotionsPreviewPrice =
      '$apiPrefix/promotions/preview-price';
  static String promotionsList(String storeId) =>
      '$apiPrefix/promotions/$storeId';
  static String promotionsCreate(String storeId) =>
      '$apiPrefix/promotions/$storeId';
  static String promotionsAnalytics(String storeId) =>
      '$apiPrefix/promotions/$storeId/analytics';
  static String promotionsPay(String id) => '$apiPrefix/promotions/$id/pay';
  static String promotionsConfirm(String id) =>
      '$apiPrefix/promotions/$id/confirm';
  static String promotionsCancel(String id) =>
      '$apiPrefix/promotions/$id/cancel';
  static String promotionsTimeline(String id) =>
      '$apiPrefix/promotions/$id/timeline';

  // ============ Promotions Endpoints — public tracking (anonymous-safe) =======
  static const String promotionTrackImpression =
      '$apiPrefix/promotions/track/impression';
  static const String promotionTrackClick = '$apiPrefix/promotions/track/click';

  // ============ Store Banner Endpoints — seller (free storefront hero) ========
  // Seller's own collections (store banner link picker).
  static String sellerCollections(String storeId) =>
      '$apiPrefix/collections/$storeId';
  static String storeBanners(String storeId) =>
      '$apiPrefix/store-banner/$storeId';
  static String storeBannerById(String storeId, String bannerId) =>
      '$apiPrefix/store-banner/$storeId/$bannerId';
  static String storeBannerPause(String storeId, String bannerId) =>
      '$apiPrefix/store-banner/$storeId/$bannerId/pause';
  static String storeBannerResume(String storeId, String bannerId) =>
      '$apiPrefix/store-banner/$storeId/$bannerId/resume';
  static String storeBannerTimeline(String storeId, String bannerId) =>
      '$apiPrefix/store-banner/$storeId/$bannerId/timeline';

  // ============ Store Banner Endpoints — public (buyer storefront) ============
  static String publicStoreBanners(String storeId) =>
      '$apiPrefix/public/store-banners/$storeId';

  // ============ Store: Pinned Products + Announcement Bar — seller ============
  static String storePinnedProducts(String storeId) =>
      '$apiPrefix/store/$storeId/pinned-products';
  static String storeAnnouncement(String storeId) =>
      '$apiPrefix/store/$storeId/announcement';

  // ============ Products: Storefront Promotion Sections — buyer (public) ======
  /// Other editions of the same book (original, translations, sharh).
  static String productVersions(String idOrSlug) =>
      '$apiPrefix/products/versions/$idOrSlug';
  static String productsPinned(String storeId) =>
      '$apiPrefix/products/store/$storeId/pinned';
  static String productsNewArrivals(String storeId, {int limit = 12}) =>
      '$apiPrefix/products/store/$storeId/new-arrivals?limit=$limit';
  static String productsBestSellers(String storeId, {int limit = 12}) =>
      '$apiPrefix/products/store/$storeId/best-sellers?limit=$limit';
  static String productsTrending(String storeId, {int limit = 12}) =>
      '$apiPrefix/products/store/$storeId/trending?limit=$limit';

  // ============ Notifications Endpoints ============
  static const String notifications = '$apiPrefix/notifications';
  static const String notificationsUnreadCount =
      '$apiPrefix/notifications/unread-count';
  static const String notificationsReadAll =
      '$apiPrefix/notifications/read-all';
  static String notificationMarkRead(String id) =>
      '$apiPrefix/notifications/$id/read';
  static String deleteNotification(String id) => '$apiPrefix/notifications/$id';
  static const String notificationDeviceToken =
      '$apiPrefix/notifications/device-token';
  static const String notificationPreferences =
      '$apiPrefix/notifications/preferences';

  // ============ Exchange Rate Endpoints (public) ============
  static const String exchangeRateCurrent = '$apiPrefix/exchange-rate/current';
}
