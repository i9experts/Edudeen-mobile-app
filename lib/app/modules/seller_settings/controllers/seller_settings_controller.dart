import 'package:book_store_app/config/app_config.dart';
import 'package:book_store_app/app/data/models/common_models/user_model.dart';
import 'package:book_store_app/app/data/repositories/auth_repository.dart';
import 'package:book_store_app/app/data/repositories/notifications_repository.dart';
import 'package:book_store_app/app/data/repositories/seller_repository.dart';
import 'package:book_store_app/app/modules/auth/controller/auth_controller.dart';
import 'package:book_store_app/app/modules/profile/controllers/profile_controller.dart';
import 'package:book_store_app/app/modules/seller/utils/plan_lapse.dart';
import 'package:book_store_app/app/routes/app_pages.dart';
import 'package:book_store_app/app/services/account_switch_prompt.dart';
import 'package:book_store_app/app/modules/seller_home/controllers/seller_home_controller.dart';
import 'package:book_store_app/app/modules/seller_messages/controllers/seller_messaging_badge_controller.dart';
import 'package:book_store_app/shared_prefrences/app_prefrences.dart';
import 'package:book_store_app/utils/custom_alert_dialog_util.dart';
import 'package:book_store_app/utils/toast_util.dart';
import 'package:flutter/material.dart';
import 'package:book_store_app/app/modules/seller/utils/store_currency.dart';
import 'package:book_store_app/app/services/legal_links.dart';
import 'package:get/get.dart';

class SettingsTile {
  final IconData icon;
  final String title;
  final String? subtitle;
  final String? trailing;

  /// Count pill (returns waiting, unread messages). Read when the menu builds.
  final int badge;
  final bool isDanger;
  final VoidCallback? onTap;

  const SettingsTile({
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.badge = 0,
    this.isDanger = false,
    this.onTap,
  });
}

class SettingsSection {
  final String header;
  final List<SettingsTile> tiles;

  const SettingsSection({required this.header, required this.tiles});
}

class SellerSettingsController extends GetxController {
  final _repo = SellerRepository();
  final _notificationsRepo = NotificationsRepository();
  final _authRepository = AuthRepository();
  final RxBool isLoading = false.obs;

  // ── Profile (real data only; empty = the block is hidden) ──────────────────
  final RxString name = ''.obs;
  final RxString profileImage = ''.obs;
  final RxString email = ''.obs;
  /// Platform plan name from GET /api/platform-plans/:storeId.
  final RxString plan = ''.obs;

  // ── Notification toggles (mirror `NotificationPreference.prefs` — 'orders'
  // gates both new-order and low-stock alerts on the backend) ────────────────
  final RxBool newOrdersNotif = true.obs;
  final RxBool customerMessagesNotif = true.obs;
  final RxBool lowStockNotif = true.obs;

  // ── Store settings ──────────────────────────────────────────────────────────
  final RxString storeName = ''.obs;

  /// Store card data (real values only; blank = hidden).
  final RxString storeLogo = ''.obs;
  final RxString storeStatus = ''.obs;

  /// How many stores this seller has (legacy sellers can have several).
  final RxInt storeCount = 1.obs;

  /// Opens the store picker for a seller with several stores; with one store
  /// (the normal case) it opens that store's profile instead (the picker would
  /// only bounce back to the Dashboard).
  void openStoreCard() {
    if (storeCount.value > 1) {
      Get.toNamed(Routes.sellerStores);
    } else {
      Get.toNamed(Routes.sellerStoreProfile);
    }
  }

  int get _returnsWaiting =>
      Get.isRegistered<SellerHomeController>() ? (Get.find<SellerHomeController>().summary.value?.actions.returnsPending ?? 0) : 0;

  int get _unreadMessages =>
      Get.isRegistered<SellerMessagingBadgeController>() ? Get.find<SellerMessagingBadgeController>().unreadCount.value : 0;

  // ── Sections (only entries whose screen exists in the app) ───────────────────
  List<SettingsSection> get sections {
    final returns = _returnsWaiting;
    final unread = _unreadMessages;
    return [
      SettingsSection(header: 'Run your store', tiles: [
        SettingsTile(icon: Icons.inventory_2_outlined, title: 'Inventory', subtitle: 'Stock & low-stock limits', onTap: () => Get.toNamed(Routes.sellerInventory)),
        SettingsTile(
          icon: Icons.undo_rounded,
          title: 'Returns & refunds',
          subtitle: returns > 0 ? '$returns waiting' : 'Requests and refunds',
          badge: returns,
          onTap: () => Get.toNamed(Routes.sellerReturns),
        ),
        SettingsTile(
          icon: Icons.chat_bubble_outline_rounded,
          title: 'Messages',
          subtitle: unread > 0 ? '$unread unread' : 'Buyer conversations',
          badge: unread,
          onTap: () => Get.toNamed(Routes.sellerMessages),
        ),
        SettingsTile(icon: Icons.groups_outlined, title: 'Students', subtitle: 'Course roster', onTap: () => Get.toNamed(Routes.sellerStudents)),
      ]),
      SettingsSection(header: 'Money', tiles: [
        SettingsTile(icon: Icons.account_balance_wallet_outlined, title: 'Finance', subtitle: 'Earnings, payouts, statements', onTap: () => Get.toNamed(Routes.sellerFinance)),
        SettingsTile(
          icon: Icons.workspace_premium_outlined,
          title: AppFeatures.digitalPurchases ? 'Plan & billing' : 'Plan',
          subtitle: plan.value.isNotEmpty ? plan.value : null,
          onTap: () => Get.toNamed(Routes.sellerPlatformPlan),
        ),
      ]),
      SettingsSection(header: 'Grow', tiles: [
        SettingsTile(icon: Icons.sell_outlined, title: 'Platform sales', subtitle: 'Join mega sales', onTap: () => Get.toNamed(Routes.sellerPlatformSales)),
        SettingsTile(icon: Icons.bolt_rounded, title: 'Promotions', subtitle: 'Paid placement', onTap: () => Get.toNamed(Routes.sellerPromotions)),
        SettingsTile(icon: Icons.card_giftcard_rounded, title: 'Coupons & discounts', onTap: () => Get.toNamed(Routes.sellerCoupons)),
        SettingsTile(icon: Icons.military_tech_outlined, title: 'Loyalty & rewards', onTap: () => Get.toNamed(Routes.sellerLoyalty)),
        SettingsTile(icon: Icons.public_rounded, title: 'SEO', onTap: () => Get.toNamed(Routes.sellerSeo)),
        SettingsTile(icon: Icons.auto_awesome_outlined, title: 'AI Studio', subtitle: 'Create with AI', onTap: () => Get.toNamed(Routes.sellerAiStudio)),
      ]),
      SettingsSection(header: 'Your store', tiles: [
        SettingsTile(icon: Icons.storefront_outlined, title: 'Store profile', subtitle: storeName.value.isNotEmpty ? storeName.value : null, onTap: () => Get.toNamed(Routes.sellerStoreProfile)),
        SettingsTile(icon: Icons.view_carousel_outlined, title: 'Storefront banners', onTap: () => Get.toNamed(Routes.sellerStoreBanners)),
        SettingsTile(icon: Icons.local_shipping_outlined, title: 'Shipping', subtitle: 'Zones & delivery days', onTap: () => Get.toNamed(Routes.sellerShipping)),
        SettingsTile(icon: Icons.payments_outlined, title: 'Cash on delivery rules', subtitle: 'Limits and buyer checks', onTap: () => Get.toNamed(Routes.sellerCodRules)),
        SettingsTile(icon: Icons.settings_outlined, title: 'Store settings', subtitle: 'COD, returns, ships from', onTap: () => Get.toNamed(Routes.sellerStoreSettings)),
      ]),
      SettingsSection(header: 'Account', tiles: [
        SettingsTile(icon: Icons.person_outline_rounded, title: 'Edit profile', onTap: () => Get.toNamed(Routes.sellerEditProfile)),
        SettingsTile(icon: Icons.lock_outline_rounded, title: 'Password & security', onTap: () => Get.toNamed(Routes.sellerPasswordSecurity)),
        SettingsTile(
          icon: Icons.notifications_none_rounded,
          title: 'Notifications',
          subtitle: 'Orders ${newOrdersNotif.value ? 'on' : 'off'} · Messages ${customerMessagesNotif.value ? 'on' : 'off'} · Low stock ${lowStockNotif.value ? 'on' : 'off'}',
          onTap: () => Get.toNamed(Routes.sellerNotifications),
        ),
        SettingsTile(icon: Icons.history_rounded, title: 'Activity log', onTap: () => Get.toNamed(Routes.sellerActivityLog)),
        // Checklist #5: switch-to-buyer (or create-buyer-account).
        SettingsTile(icon: Icons.shopping_bag_outlined, title: 'Switch to buyer account', subtitle: 'Shop on Edudeen', onTap: AccountSwitchPrompt.toBuyer),
      ]),
      SettingsSection(header: 'Support & legal', tiles: [
        SettingsTile(icon: Icons.block_rounded, title: 'Blocked users', onTap: () => Get.toNamed(Routes.blockedUsersView)),
        SettingsTile(icon: Icons.mail_outline_rounded, title: 'Contact us', onTap: () => Get.toNamed(Routes.contactUsView)),
        // R7: store-compliance pages (seller panel stays English).
        SettingsTile(icon: Icons.privacy_tip_outlined, title: 'Privacy policy', onTap: () => LegalLinks.open(LegalLinks.privacyPolicy)),
        SettingsTile(icon: Icons.description_outlined, title: 'Terms of service', onTap: () => LegalLinks.open(LegalLinks.termsOfService)),
        SettingsTile(icon: Icons.delete_outline_rounded, title: 'Delete account on the website', onTap: () => LegalLinks.open(LegalLinks.deleteAccount)),
      ]),
      SettingsSection(header: 'Sign out', tiles: [
        SettingsTile(icon: Icons.logout_rounded, title: 'Logout', isDanger: true, onTap: signOut),
        SettingsTile(icon: Icons.delete_forever_outlined, title: 'Delete account', isDanger: true, onTap: deleteAccount),
      ]),
    ];
  }

  @override
  void onInit() {
    super.onInit();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    isLoading.value = true;

    // ── User profile (reactive) ───────────────────────────────────────────
    try {
      final profileCtrl = Get.find<ProfileController>();
      _applyUser(profileCtrl.user.value);
      // Keep syncing if data hasn't arrived yet
      ever(profileCtrl.user, (UserModel? u) {
        if (u != null) _applyUser(u);
      });
    } catch (_) {}

    // ── Store data (awaited — ensures sections rebuild with correct name) ──
    await Future.wait([_loadStoreData(), _loadNotificationPrefs(), _loadPlan()]);
    try {
      _applyUser(Get.find<ProfileController>().user.value);
    } catch (_) {}
    isLoading.value = false;
  }

  Future<void> _loadPlan() async {
    final check = await PlanGate.check();
    plan.value = check.planName ?? '';
  }

  Future<void> _loadNotificationPrefs() async {
    final data = await _notificationsRepo.getPreferences();
    final prefs = data?['prefs'] as Map<String, dynamic>? ?? const {};
    newOrdersNotif.value = prefs['orders'] as bool? ?? true;
    customerMessagesNotif.value = prefs['messages'] as bool? ?? true;
    lowStockNotif.value = prefs['orders'] as bool? ?? true;
  }

  Future<void> _loadStoreData() async {
    final storeId = await AppPreferences.getStoreId();
    if (storeId == null || storeId.isEmpty) return;
    final store = await _repo.getStoreById(storeId);
    if (store != null) {
      storeName.value = store.name;
      storeLogo.value = store.logo;
      storeStatus.value = store.status;
    }
    final mine = await _repo.getMyStores();
    if (mine != null && mine.isNotEmpty) storeCount.value = mine.length;
  }

  void _applyUser(UserModel? user) {
    if (user == null) return;
    if (user.name.isNotEmpty) name.value = user.name;
    if (user.profileImage != null && user.profileImage!.isNotEmpty) {
      profileImage.value = user.profileImage!;
    }
    if (user.email.isNotEmpty) email.value = user.email;
  }

  Future<void> refreshData() async {
    isLoading.value = true;
    try {
      _applyUser(Get.find<ProfileController>().user.value);
    } catch (_) {}
    await Future.wait([_loadStoreData(), _loadNotificationPrefs(), _loadPlan()]);
    isLoading.value = false;
  }

  String get initials {
    final parts = name.value.trim().split(' ');
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    if (parts[0].isNotEmpty) return parts[0][0].toUpperCase();
    return 'S';
  }

  void signOut() {
    showCustomDialog(
      title: 'Logout',
      content: 'Are you sure you want to logout?',
      leftButtonName: 'Cancel',
      rightButtonName: 'Logout',
      onLeftButtonTap: () => Get.back(),
      onRightButtonTap: () async {
        Get.back();
        await logout();
      },
    );
  }

  /// Real sign-out (same as the buyer's): FCM sign-out, POST logout, clear
  /// tokens + session prefs, close sockets; then the Login screen on top of
  /// guest Home. The old tile only went back to the store list.
  Future<void> logout() async {
    await _authRepository.logout();
    StoreCurrency.code.value = '';
    if (Get.isRegistered<AuthController>()) {
      // The next login form opens in Buyer mode.
      await Get.find<AuthController>().resetToBuyerAfterSignOut();
    } else {
      await AppPreferences.saveIntentRole('user');
    }
    if (Get.isRegistered<ProfileController>()) {
      Get.find<ProfileController>().user.value = null;
    }
    Get.offAllNamed(Routes.mainHome);
    Get.toNamed(Routes.authTabView);
    ToastUtil.showToast('Logged out successfully');
  }

  /// Delete account (DELETE /api/users/profile {confirm:'DELETE', password?}).
  /// Backend 5adba44: an account with a password must send it (400 "Enter
  /// your password to delete your account."); open orders, pending payouts
  /// or a wallet balance -> 409 with the server's message, shown as-is.
  /// Same dialog as the buyer one, English (seller panel).
  Future<void> deleteAccount() async {
    final confirmCtrl = TextEditingController();
    final passwordCtrl = TextEditingController();
    final busy = false.obs;
    final error = RxnString();
    await Get.dialog(
      AlertDialog(
        title: const Text('Delete Account'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('This permanently deletes your account and suspends your store. '
                  'Open orders, pending payouts and any wallet balance must be settled first.'),
              const SizedBox(height: 16),
              TextField(
                key: const Key('deleteConfirm'),
                controller: confirmCtrl,
                autocorrect: false,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(labelText: 'Type DELETE to confirm'),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('deletePassword'),
                controller: passwordCtrl,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Password (if your account has one)'),
              ),
              Obx(() => error.value == null
                  ? const SizedBox.shrink()
                  : Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(error.value!, key: const Key('deleteError'), style: TextStyle(color: Get.theme.colorScheme.error)),
                    )),
            ],
          ),
        ),
        actions: [
          TextButton(
            key: const Key('deleteCancel'),
            style: TextButton.styleFrom(minimumSize: const Size(64, 48)),
            onPressed: () => Get.back(),
            child: const Text('Cancel'),
          ),
          Obx(() => FilledButton(
                key: const Key('deleteSubmit'),
                style: FilledButton.styleFrom(backgroundColor: Get.theme.colorScheme.error, minimumSize: const Size(64, 48)),
                onPressed: busy.value
                    ? null
                    : () async {
                        if (confirmCtrl.text.trim() != 'DELETE') {
                          error.value = 'Type DELETE to confirm';
                          return;
                        }
                        busy.value = true;
                        error.value = null;
                        final result = await _authRepository.deleteAccount(password: passwordCtrl.text);
                        busy.value = false;
                        if (result.ok) {
                          Get.back();
                          ToastUtil.showToast('Account deleted successfully');
                          await AuthController.to.logout();
                        } else {
                          error.value = result.message ?? 'Failed to delete account';
                        }
                      },
                child: const Text('Delete'),
              )),
        ],
      ),
    );
    confirmCtrl.dispose();
    passwordCtrl.dispose();
  }
}
