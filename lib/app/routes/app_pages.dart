import 'package:book_store_app/app/modules/institute/views/institute_view.dart';
import 'package:book_store_app/app/modules/practice/views/practice_view.dart';
import 'package:book_store_app/app/modules/study_buddy/views/study_buddy_view.dart';
import 'package:book_store_app/app/modules/wallet/wallet_view.dart';
import 'package:book_store_app/app/modules/seller_cod_rules/views/seller_cod_rules_view.dart';
import 'package:book_store_app/app/modules/following/views/following_view.dart';
import 'package:book_store_app/app/modules/seller_course/views/course_announcements_view.dart';
import 'package:book_store_app/app/modules/seller_verification/views/seller_verification_view.dart';
import 'package:book_store_app/app/modules/returns/views/my_returns_view.dart';
import 'package:book_store_app/app/modules/photo_search/controllers/photo_search_controller.dart';
import 'package:book_store_app/app/modules/photo_search/views/photo_search_view.dart';
import 'package:book_store_app/app/modules/home/controllers/home_controller.dart';
import 'package:get/get.dart';
import '../modules/contact_us/bindings/contact_us_binding.dart';
import '../modules/contact_us/views/contact_us_view.dart';
import '../modules/blocked_users/blocked_users_view.dart';
import '../modules/notifications/bindings/notifications_binding.dart';
import '../modules/notifications/views/notifications_view.dart';
import '../modules/notification_preferences/bindings/notification_preferences_binding.dart';
import '../modules/notification_preferences/views/notification_preferences_view.dart';
import '../modules/trending_products/bindings/trending_products_binding.dart';
import '../modules/trending_products/views/trending_products_view.dart';
import '../modules/campaign_products/views/campaign_products_view.dart';
import '../modules/messaging/bindings/conversations_binding.dart';
import '../modules/messaging/bindings/chat_binding.dart';
import '../modules/messaging/views/conversations_view.dart';
import '../modules/messaging/views/chat_view.dart';
import '../modules/onboarding/views/onboarding_view.dart';
import '../modules/onboarding/bindings/onboarding_binding.dart';
import '../modules/worksheet_trial/bindings/worksheet_trial_binding.dart';
import '../modules/worksheet_trial/views/worksheet_trial_view.dart';
import '../modules/about/bindings/about_binding.dart';
import '../modules/about/views/about_view.dart';
import '../modules/address/bindings/address_binding.dart';
import '../modules/address/views/add_address_view.dart';
import '../modules/address/views/address_view.dart';
import '../modules/auth/auth_tabs_view.dart';
import '../modules/cart/bindings/cart_binding.dart';
import '../modules/cart/views/cart_view.dart';
import '../modules/category/bindings/category_binding.dart';
import '../modules/category/views/category_view.dart';
import '../modules/change_password/bindings/change_password_binding.dart';
import '../modules/change_password/views/change_password_view.dart';
import '../modules/checkout/bindings/checkout_binding.dart';
import '../modules/checkout/views/checkout_view.dart';
import '../modules/edit_profile/bindings/edit_profile_binding.dart';
import '../modules/edit_profile/views/edit_profile_view.dart';
import '../modules/forget_password/bindings/forget_password_binding.dart';
import '../modules/forget_password/views/forget_password_view.dart';
import '../components/route_args_guard.dart';
import '../modules/seller_products/controllers/seller_products_controller.dart' show SellerProduct;
import '../modules/seller_orders/controllers/seller_orders_controller.dart' show SellerOrder;
import '../modules/help_center/models/faq_model.dart';
import '../modules/myorders/models/my_order_model.dart' show OrderModel;
import '../modules/help_center/bindings/faq_binding.dart';
import '../modules/help_center/views/faq_detail_view.dart';
import '../modules/help_center/views/faq_list_view.dart';
import '../modules/help_center/views/help_center_view.dart';
import '../modules/home/bindings/home_binding.dart';
import '../modules/home/views/main_view.dart';
import '../modules/login/binding/login_binding.dart';
import '../modules/map_picker/bindings/mappicker_binding.dart';
import '../modules/map_picker/views/mappicker_view.dart';
import '../modules/myorders/bindings/profile_myorders_binding.dart';
import '../modules/myorders/views/my_orders_view.dart';
import '../modules/myorders/views/reviews_view.dart';
import '../modules/otp/binding/otp_binding.dart';
import '../modules/otp/views/get_notified.dart';
import '../modules/otp/views/otp_view.dart';
import '../modules/payment/views/payment_success_view.dart';
import '../modules/manual_transfer/bindings/manual_transfer_binding.dart';
import '../modules/manual_transfer/bindings/manual_transfer_status_binding.dart';
import '../modules/manual_transfer/views/manual_transfer_view.dart';
import '../modules/manual_transfer/views/manual_transfer_status_view.dart';
import '../modules/privacy_policy/bindings/privacy_policy_binding.dart';
import '../modules/privacy_policy/views/privacy_policy_view.dart';
import '../modules/product_details/binding/product_detail_binding.dart';
import '../modules/product_details/views/product_details_view.dart';
import '../modules/product_preview/binding/product_preview_binding.dart';
import '../modules/product_preview/views/product_preview_view.dart';
import '../modules/storefront/bindings/seller_storefront_binding.dart';
import '../modules/storefront/views/seller_storefront_view.dart';
import '../modules/stores/bindings/stores_binding.dart';
import '../modules/stores/views/stores_view.dart';
import '../modules/profile/bindings/profile_binding.dart';
import '../modules/profile/views/profile_view.dart';
import '../modules/refund_request/bindings/refund_request_binding.dart';
import '../modules/refund_request/views/refund_request_view.dart';
import '../modules/reset_password/bindings/new_password_binding.dart';
import '../modules/reset_password/views/new_password_view.dart';
import '../modules/search/bindings/search_binding.dart';
import '../modules/search/views/search_view.dart';
import '../modules/splash_screen/bindings/splash_screen_binding.dart';
import '../modules/splash_screen/views/splash_screen_view.dart';
import '../modules/sub_category/binding/sub_category_binding.dart';
import '../modules/sub_category/views/sub_category_view.dart';
import '../modules/wishlist/bindings/wishlist_binding.dart';
import '../modules/wishlist/views/wishlist_view.dart';

import '../modules/library/views/library_view.dart';

import '../modules/add_seller_product/bindings/add_seller_product_binding.dart';
import '../modules/add_seller_product/views/add_seller_product_view.dart';
import '../modules/edit_seller_product/bindings/edit_seller_product_binding.dart';
import '../modules/edit_seller_product/views/edit_seller_product_view.dart';
import '../modules/seller_store_profile/bindings/seller_store_profile_binding.dart';
import '../modules/seller_store_profile/views/seller_store_profile_view.dart';
import '../modules/seller_notifications/bindings/seller_notifications_binding.dart';
import '../modules/seller_notifications/views/seller_notifications_view.dart';
import '../modules/seller_password_security/bindings/seller_password_security_binding.dart';
import '../modules/seller_password_security/views/seller_password_security_view.dart';
import '../modules/ai_studio/bindings/ai_studio_hub_binding.dart';
import '../modules/ai_studio/views/ai_studio_hub_view.dart';
import '../modules/ai_studio/bindings/ai_studio_history_binding.dart';
import '../modules/ai_studio/views/ai_studio_history_view.dart';
import '../modules/ai_studio/bindings/ai_generation_detail_binding.dart';
import '../modules/ai_studio/views/ai_generation_detail_view.dart';
import '../modules/ai_studio/bindings/listing_writer_binding.dart';
import '../modules/ai_studio/views/listing_writer_view.dart';
import '../modules/ai_studio/bindings/seo_booster_binding.dart';
import '../modules/ai_studio/views/seo_booster_view.dart';
import '../modules/ai_studio/bindings/email_campaign_binding.dart';
import '../modules/ai_studio/views/email_campaign_view.dart';
import '../modules/ai_studio/bindings/worksheet_builder_binding.dart';
import '../modules/ai_studio/views/worksheet_builder_view.dart';
import '../modules/ai_studio/bindings/price_optimizer_binding.dart';
import '../modules/ai_studio/views/price_optimizer_view.dart';
import '../modules/ai_studio/bindings/image_enhancer_binding.dart';
import '../modules/ai_studio/views/image_enhancer_view.dart';
import '../modules/seller_messages/bindings/seller_messages_binding.dart';
import '../modules/seller_messages/views/seller_messages_view.dart';
import '../modules/seller_onboarding/bindings/seller_onboarding_binding.dart';
import '../modules/seller_onboarding/views/seller_onboarding_view.dart';
import '../modules/seller_stores/bindings/seller_stores_binding.dart';
import '../modules/seller_stores/views/seller_stores_view.dart';
import '../modules/welcome/views/welcome_view.dart';
import '../modules/welcome/bindings/welcome_binding.dart';
import '../modules/seller_analytics/bindings/seller_analytics_binding.dart';
import '../modules/seller_finance/bindings/seller_finance_binding.dart';
import '../modules/seller_finance/views/seller_finance_view.dart';
import '../modules/seller_coupons/bindings/seller_coupons_binding.dart';
import '../modules/seller_coupons/views/seller_coupons_view.dart';
import '../modules/seller_loyalty/bindings/seller_loyalty_binding.dart';
import '../modules/seller_loyalty/views/seller_loyalty_view.dart';
import '../modules/seller_platform_plans/bindings/seller_platform_plans_binding.dart';
import '../modules/seller_platform_plans/views/seller_platform_plans_view.dart';
import '../modules/seller_plan_expired/bindings/seller_plan_expired_binding.dart';
import '../modules/seller_plan_expired/views/seller_plan_expired_view.dart';
import '../modules/seller_seo/bindings/seller_seo_binding.dart';
import '../modules/seller_seo/views/seller_seo_view.dart';
import '../modules/seller_seo_products/bindings/seller_seo_products_binding.dart';
import '../modules/seller_seo_products/views/seller_seo_products_view.dart';
import '../modules/seller_activity_log/bindings/seller_activity_log_binding.dart';
import '../modules/seller_activity_log/views/seller_activity_log_view.dart';
import '../modules/seller_store_banners/bindings/seller_store_banners_binding.dart';
import '../modules/seller_store_banners/views/seller_store_banners_view.dart';
import '../modules/retention/views/retention_views.dart';
import '../modules/my_reviews/my_reviews_view.dart';
import '../modules/collections/collections_views.dart';
import '../modules/children/bindings/children_binding.dart';
import '../modules/children/views/children_view.dart';
import '../modules/premium/bindings/premium_binding.dart';
import '../modules/premium/views/premium_view.dart';
import '../modules/certificate/bindings/certificate_binding.dart';
import '../modules/certificate/views/certificate_views.dart';
import '../modules/course_player/bindings/course_player_binding.dart';
import '../modules/course_player/views/course_player_view.dart';
import '../modules/seller_course/bindings/seller_course_binding.dart';
import '../modules/seller_course/views/course_builder_view.dart';
import '../modules/seller_course/views/students_view.dart';
import '../modules/seller_store_settings/bindings/seller_store_settings_binding.dart';
import '../modules/seller_store_settings/views/seller_shipping_view.dart';
import '../modules/seller_store_settings/views/seller_store_settings_view.dart';
import '../modules/seller_inventory/bindings/seller_inventory_binding.dart';
import '../modules/seller_inventory/views/seller_inventory_view.dart';
import '../modules/seller_platform_sales/bindings/seller_platform_sales_binding.dart';
import '../modules/seller_platform_sales/views/seller_platform_sales_view.dart';
import '../modules/seller_promotions/bindings/seller_promotions_binding.dart';
import '../modules/seller_promotions/views/seller_promotions_view.dart';
import '../modules/loyalty_rewards/bindings/loyalty_rewards_binding.dart';
import '../modules/loyalty_rewards/views/loyalty_rewards_view.dart';
import '../modules/seller_edit_profile/bindings/seller_edit_profile_binding.dart';
import '../modules/seller_edit_profile/views/seller_edit_profile_view.dart';
import '../modules/seller/bindings/seller_binding.dart';
import '../modules/seller_orders/bindings/seller_order_detail_binding.dart';
import '../modules/seller_orders/bindings/seller_orders_binding.dart';
import '../modules/seller_orders/views/seller_order_detail_view.dart';
import '../modules/seller_returns/bindings/seller_returns_binding.dart';
import '../modules/seller_returns/views/seller_returns_view.dart';
import '../modules/seller_products/bindings/seller_products_binding.dart';
import '../modules/seller_settings/bindings/seller_settings_binding.dart';
import '../modules/seller_analytics/views/seller_analytics_view.dart';
import '../modules/seller/views/seller_main_view.dart';
import '../modules/seller_orders/views/seller_orders_view.dart';
import '../modules/seller_products/views/seller_products_view.dart';
import '../modules/seller_settings/views/seller_settings_view.dart';

part 'app_routes.dart';

class AppPages {
  static const initialRoute = Routes.splashScreen;

  static final routes = [
    GetPage(
      name: Routes.welcome,
      page: () => const WelcomeView(),
      binding: WelcomeBinding(),
    ),
    GetPage(
      name: Routes.sellerStores,
      page: () => SellerStoresView(),
      binding: SellerStoresBinding(),
    ),
    GetPage(
      name: Routes.sellerOnboarding,
      page: () => SellerOnboardingView(),
      binding: SellerOnboardingBinding(),
    ),
    GetPage(
      name: Routes.sellerHome,
      page: () => SellerMainView(),
      binding: SellerBinding(),
    ),
    GetPage(
      name: Routes.sellerMessages,
      page: () => SellerMessagesView(),
      binding: SellerMessagesBinding(),
    ),
    GetPage(
      name: Routes.sellerOrders,
      page: () => SellerOrdersView(),
      binding: SellerOrdersBinding(),
    ),
    GetPage(
      name: Routes.sellerOrderDetail,
      page: () => RouteArgsGuard(valid: () => hasRouteArgs<SellerOrder>(), child: () => const SellerOrderDetailView()),
      binding: BindingsBuilder(() {
        if (hasRouteArgs<SellerOrder>()) SellerOrderDetailBinding().dependencies();
      }),
    ),
    GetPage(
      name: Routes.sellerReturns,
      page: () => SellerReturnsView(),
      binding: SellerReturnsBinding(),
    ),
    GetPage(
      name: Routes.addSellerProduct,
      page: () => AddSellerProductView(),
      binding: AddSellerProductBinding(),
    ),
    GetPage(
      name: Routes.editSellerProduct,
      page: () => RouteArgsGuard(valid: () => hasRouteArgs<SellerProduct>(), child: () => EditSellerProductView()),
      binding: BindingsBuilder(() {
        if (hasRouteArgs<SellerProduct>()) EditSellerProductBinding().dependencies();
      }),
    ),
    GetPage(
      name: Routes.sellerProducts,
      page: () => SellerProductsView(),
      binding: SellerProductsBinding(),
    ),
    GetPage(
      name: Routes.sellerAnalytics,
      page: () => SellerAnalyticsView(),
      binding: SellerAnalyticsBinding(),
    ),
    GetPage(
      name: Routes.sellerFinance,
      page: () => SellerFinanceView(),
      binding: SellerFinanceBinding(),
    ),
    GetPage(
      name: Routes.sellerCoupons,
      page: () => SellerCouponsView(),
      binding: SellerCouponsBinding(),
    ),
    GetPage(
      name: Routes.sellerLoyalty,
      page: () => SellerLoyaltyView(),
      binding: SellerLoyaltyBinding(),
    ),
    GetPage(
      name: Routes.sellerPlatformPlan,
      page: () => const SellerPlatformPlansView(),
      binding: SellerPlatformPlansBinding(),
    ),
    GetPage(
      name: Routes.sellerPlanExpired,
      page: () => const SellerPlanExpiredView(),
      binding: SellerPlanExpiredBinding(),
    ),
    GetPage(
      name: Routes.sellerSeo,
      page: () => const SellerSeoView(),
      binding: SellerSeoBinding(),
    ),
    GetPage(
      name: Routes.sellerSeoProducts,
      page: () => const SellerSeoProductsView(),
      binding: SellerSeoProductsBinding(),
    ),
    GetPage(
      name: Routes.sellerActivityLog,
      page: () => SellerActivityLogView(),
      binding: SellerActivityLogBinding(),
    ),
    GetPage(
      name: Routes.sellerStoreBanners,
      page: () => SellerStoreBannersView(),
      binding: SellerStoreBannersBinding(),
    ),
    GetPage(name: Routes.sharedWishlist, page: () => const SharedWishlistView()),
    GetPage(name: Routes.referrals, page: () => const ReferralsView()),
    GetPage(name: Routes.myReviews, page: () => const MyReviewsView()),
    GetPage(name: Routes.wallet, page: () => const WalletView()),
    GetPage(name: Routes.myReturns, page: () => const MyReturnsView()),
    GetPage(name: Routes.sellerCodRules, page: () => const SellerCodRulesView()),
    GetPage(name: Routes.following, page: () => const FollowingView()),
    GetPage(name: Routes.sellerCourseAnnouncements, page: () => const CourseAnnouncementsView()),
    GetPage(name: Routes.sellerVerification, page: () => const SellerVerificationView()),
    GetPage(name: Routes.institute, page: () => const InstituteView()),
    GetPage(name: Routes.practice, page: () => const PracticeView()),
    GetPage(name: Routes.studyBuddy, page: () => const StudyBuddyView()),
    GetPage(name: Routes.shelf, page: () => const ShelfView()),
    GetPage(name: Routes.learningPaths, page: () => const LearningPathsView()),
    GetPage(
      name: Routes.children,
      page: () => const ChildrenView(),
      binding: ChildrenBinding(),
    ),
    GetPage(
      name: Routes.premium,
      page: () => const PremiumView(),
      binding: PremiumBinding(),
    ),
    GetPage(
      name: Routes.certificateView,
      page: () => const CertificateView(),
      binding: CertificateBinding(),
    ),
    GetPage(
      name: Routes.certificateDetails,
      page: () => const CertificateDetailsView(),
      binding: CertificateDetailsBinding(),
    ),
    GetPage(
      name: Routes.coursePlayer,
      page: () => const CoursePlayerView(),
      binding: CoursePlayerBinding(),
    ),
    GetPage(
      name: Routes.sellerStudents,
      page: () => const StudentsView(),
      binding: StudentsBinding(),
    ),
    GetPage(
      name: Routes.sellerCourseBuilder,
      page: () => const CourseBuilderView(),
      binding: CourseBuilderBinding(),
    ),
    GetPage(
      name: Routes.sellerStoreSettings,
      page: () => const SellerStoreSettingsView(),
      binding: SellerStoreSettingsBinding(),
    ),
    GetPage(
      name: Routes.sellerShipping,
      page: () => const SellerShippingView(),
      binding: SellerShippingBinding(),
    ),
    GetPage(
      name: Routes.sellerInventory,
      page: () => const SellerInventoryView(),
      binding: SellerInventoryBinding(),
    ),
    GetPage(
      name: Routes.sellerPlatformSales,
      page: () => const SellerPlatformSalesView(),
      binding: SellerPlatformSalesBinding(),
    ),
    GetPage(
      name: Routes.sellerPromotions,
      page: () => const SellerPromotionsView(),
      binding: SellerPromotionsBinding(),
    ),
    GetPage(
      name: Routes.loyaltyRewards,
      page: () => LoyaltyRewardsView(),
      binding: LoyaltyRewardsBinding(),
    ),
    GetPage(
      name: Routes.sellerEditProfile,
      page: () => SellerEditProfileView(),
      binding: SellerEditProfileBinding(),
    ),
    GetPage(
      name: Routes.sellerAiStudio,
      page: () => const AiStudioHubView(),
      binding: AiStudioHubBinding(),
    ),
    GetPage(
      name: Routes.aiStudioHistory,
      page: () => const AiStudioHistoryView(),
      binding: AiStudioHistoryBinding(),
    ),
    GetPage(
      name: Routes.aiStudioGenerationDetail,
      page: () => RouteArgsGuard(valid: () => hasRouteArgs<String>(test: (v) => v.isNotEmpty), child: () => const AiGenerationDetailView()),
      binding: BindingsBuilder(() {
        if (hasRouteArgs<String>(test: (v) => v.isNotEmpty)) AiGenerationDetailBinding().dependencies();
      }),
    ),
    GetPage(
      name: Routes.aiStudioListingWriter,
      page: () => const ListingWriterView(),
      binding: ListingWriterBinding(),
    ),
    GetPage(
      name: Routes.aiStudioSeoBooster,
      page: () => const SeoBoosterView(),
      binding: SeoBoosterBinding(),
    ),
    GetPage(
      name: Routes.aiStudioEmailCampaigns,
      page: () => const EmailCampaignView(),
      binding: EmailCampaignBinding(),
    ),
    GetPage(
      name: Routes.aiStudioWorksheetBuilder,
      page: () => const WorksheetBuilderView(),
      binding: WorksheetBuilderBinding(),
    ),
    GetPage(
      name: Routes.aiStudioPriceOptimizer,
      page: () => const PriceOptimizerView(),
      binding: PriceOptimizerBinding(),
    ),
    GetPage(
      name: Routes.aiStudioImageEnhancer,
      page: () => const ImageEnhancerView(),
      binding: ImageEnhancerBinding(),
    ),
    GetPage(
      name: Routes.sellerSettings,
      page: () => SellerSettingsView(),
      binding: SellerSettingsBinding(),
    ),
    GetPage(
      name: Routes.sellerStoreProfile,
      page: () => SellerStoreProfileView(),
      binding: SellerStoreProfileBinding(),
    ),
    GetPage(
      name: Routes.sellerNotifications,
      page: () => SellerNotificationsView(),
      binding: SellerNotificationsBinding(),
    ),
    GetPage(
      name: Routes.sellerPasswordSecurity,
      page: () => SellerPasswordSecurityView(),
      binding: SellerPasswordSecurityBinding(),
    ),
    GetPage(
      name: Routes.library,
      page: () => const LibraryView(),
    ),
    // The Help chatbot was removed from the backend: every old "support chat"
    // entry (notifications, banners, deep links) now opens the contact form.
    GetPage(
      name: Routes.supportChat,
      page: () => ContactUsView(),
      binding: ContactUsBinding(),
    ),
    GetPage(
      name: Routes.mainHome,
      page: () => MainView(),
      binding: HomeBinding(),
    ),
    GetPage(
      name: Routes.splashScreen,
      page: () => SplashView(),
      binding: SplashScreenBinding(),
    ),
    GetPage(
      name: Routes.onboarding,
      page: () => const OnboardingView(),
      binding: OnboardingBinding(),
    ),
    GetPage(
      name: Routes.authTabView,
      page: () => AuthTabsView(),
      binding: LoginBinding(),
    ),
    GetPage(name: Routes.otpView, page: () => OtpView(), binding: OtpBinding()),
    GetPage(
      name: Routes.getNotified,
      page: () => GetNotified(),
      binding: OtpBinding(),
    ),
    // GetPage(name: Routes.signUpView, page: () => SignUpView()),
    // GetPage(name: Routes.loginView, page: () => LoginView()),
    GetPage(
      name: Routes.categoryView,
      page: () => CategoryView(),
      binding: CategoryBinding(),
    ),
    GetPage(
      name: Routes.subCategoryView,
      page: () => const SubCategoryView(),
      binding: SubCategoryBinding(),
    ),
    GetPage(
      name: Routes.productDetailsView,
      page: () => ProductDetailsView(),
      binding: ProductDetailBinding(),
    ),
    GetPage(
      name: Routes.productPreviewView,
      page: () => ProductPreviewView(),
      binding: ProductPreviewBinding(),
    ),
    GetPage(
      name: Routes.sellerStorefront,
      page: () => SellerStorefrontView(),
      binding: SellerStorefrontBinding(),
    ),
    GetPage(
      name: Routes.storesView,
      page: () => StoresView(),
      binding: StoresBinding(),
    ),
    GetPage(
      name: Routes.searchView,
      page: () => SearchView(),
      binding: SearchBinding(),
    ),
    GetPage(
      name: Routes.photoSearch,
      page: () => const PhotoSearchView(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => PhotoSearchController());
        // The result cards use the home cart/wishlist state.
        if (!Get.isRegistered<HomeController>()) Get.lazyPut(() => HomeController(), fenix: true);
      }),
    ),
    GetPage(
      name: Routes.cartView,
      page: () => CartView(),
      binding: CartBinding(),
    ),
    GetPage(
      name: Routes.checkoutView,
      page: () => CheckoutView(),
      binding: CheckoutBinding(),
    ),
    GetPage(name: Routes.paymentSuccessView, page: () => PaymentSuccessView()),
    GetPage(
      name: Routes.manualTransferView,
      page: () => ManualTransferView(),
      binding: ManualTransferBinding(),
    ),
    GetPage(
      name: Routes.manualTransferStatusView,
      page: () => ManualTransferStatusView(),
      binding: ManualTransferStatusBinding(),
    ),
    GetPage(
      name: Routes.profileView,
      page: () => ProfileView(),
      binding: ProfileBinding(),
    ),
    GetPage(
      name: Routes.notificationPreferences,
      page: () => NotificationPreferencesView(),
      binding: NotificationPreferencesBinding(),
    ),
    GetPage(name: Routes.campaignProducts, page: () => const CampaignProductsView()),
    GetPage(
      name: Routes.trendingProducts,
      page: () => TrendingProductsView(),
      binding: TrendingProductsBinding(),
    ),
    GetPage(
      name: Routes.myOrdersView,
      page: () => MyOrdersView(),
      binding: ProfileMyordersBinding(),
    ),
    // GetPage(
    //   name: Routes.orderTrackingView,
    //   page: () => OrderTrackingView(),
    //   binding: ProfileMyordersBinding(),
    // ),
    GetPage(
      name: Routes.reviewsView,
      page: () => ReviewsView(),
      binding: ProfileMyordersBinding(),
    ),
    GetPage(
      name: Routes.addressView,
      page: () => AddressView(),
      binding: AddressBinding(),
    ),
    GetPage(
      name: Routes.addAddressView,
      page: () => AddAddressView(),
      binding: AddressBinding(),
    ),
    GetPage(
      name: Routes.refundRequestView,
      page: () => RouteArgsGuard(valid: () => hasRouteArgs<OrderModel>(), child: () => RefundRequestView()),
      binding: RefundRequestBinding(),
    ),
    GetPage(
      name: Routes.helpCenterView,
      page: () => HelpCenterView(),
      binding: FaqBinding(),
    ),
    GetPage(
      name: Routes.faqListView,
      page: () => FAQListView(),
      binding: FaqBinding(),
    ),
    GetPage(
      name: Routes.faqDetailView,
      page: () => RouteArgsGuard(valid: () => hasRouteArgs<FaqModel>(), child: () => FAQDetailView()),
      binding: FaqBinding(),
    ),
    GetPage(name: Routes.blockedUsersView, page: () => const BlockedUsersView()),
    GetPage(
      name: Routes.contactUsView,
      page: () => ContactUsView(),
      binding: ContactUsBinding(),
    ),
    GetPage(
      name: Routes.mapPickerView,
      page: () => MapPickerScreen(),
      binding: MappickerBinding(),
    ),
    GetPage(
      name: Routes.editProfileView,
      page: () => const EditProfileView(),
      binding: EditProfileBinding(),
    ),
    GetPage(
      name: Routes.forgetPasswordView,
      page: () => const ForgetPasswordView(),
      binding: ForgetPasswordBinding(),
    ),
    GetPage(
      name: Routes.newPasswordView,
      page: () => RouteArgsGuard(valid: () => hasRouteArgs<Map>(test: (m) => m['email'] != null && m['otp'] != null), child: () => const NewPasswordView()),
      binding: NewPasswordBinding(),
    ),
    // GetPage(
    //   name: Routes.SETTINGS,
    //   page: () => const SettingsView(),
    //   binding: SettingsBinding(),
    // ),
    GetPage(
      name: Routes.CHANGE_PASSWORD,
      page: () => ChangePasswordView(),
      binding: ChangePasswordBinding(),
    ),
    GetPage(
      name: Routes.PRIVACY_POLICY,
      page: () => const PrivacyPolicyView(),
      binding: PrivacyPolicyBinding(),
    ),
    GetPage(
      name: Routes.ABOUT,
      page: () => const AboutView(),
      binding: AboutBinding(),
    ),
    GetPage(
      name: Routes.WISHLIST,
      page: () => const WishlistView(),
      binding: WishlistBinding(),
    ),
    GetPage(
      name: Routes.messagesView,
      page: () => ConversationsView(),
      binding: ConversationsBinding(),
    ),
    GetPage(
      name: Routes.chatView,
      page: () => ChatView(),
      binding: ChatBinding(),
    ),
    GetPage(
      name: Routes.worksheetTrial,
      page: () => const WorksheetTrialView(),
      binding: WorksheetTrialBinding(),
    ),
    GetPage(
      name: Routes.notifications,
      page: () => NotificationsView(),
      binding: NotificationsBinding(),
    ),
  ];
}
