import 'package:book_store_app/app/components/announcement_banner.dart';
import 'package:book_store_app/app/components/custom_refresh_wrapper.dart';
import 'package:book_store_app/app/modules/seller_home/controllers/seller_home_controller.dart';
import 'package:book_store_app/app/modules/seller_home/widgets/custom_low_stock_alert.dart';
import 'package:book_store_app/app/modules/seller_home/widgets/custom_recent_orders.dart';
import 'package:book_store_app/app/modules/seller_home/widgets/seller_messages_section.dart';
import 'package:book_store_app/app/modules/seller/widgets/seller_app_bar.dart';
import 'package:book_store_app/app/modules/seller_home/widgets/seller_home_shimmer.dart';
import 'package:book_store_app/app/modules/seller_home/widgets/seller_quick_actions.dart';
import 'package:book_store_app/app/modules/seller_home/widgets/seller_status_card.dart';
import 'package:book_store_app/app/modules/seller_home/widgets/seller_verification_banner.dart';
import 'package:book_store_app/app/routes/app_pages.dart';
import 'package:book_store_app/app/modules/seller_home/widgets/dashboard_summary_cards.dart';
import 'package:book_store_app/core/design/luxe_widgets.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class SellerHomeView extends StatelessWidget {
  final controller = Get.put(SellerHomeController());

  SellerHomeView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          SellerAppBar(),
          Expanded(
            child: CustomRefreshWrapper(
              onRefresh: () => controller.refreshData(),
              child: SingleChildScrollView(
                padding: EdgeInsets.only(bottom: 16 + MediaQuery.paddingOf(context).bottom),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Active announcement banner (audience='sellers') — not
                    // gated behind the full-page shimmer below, same as the
                    // buyer home's banner staying visible immediately.
                    Obx(
                      () => AnnouncementBanner(
                        announcement: controller.announcementDismissed.value
                            ? null
                            : controller.announcements.firstOrNull,
                        onDismiss: controller.dismissAnnouncement,
                      ),
                    ),
                    Obx(
                      () => controller.isLoading.value
                          ? const SellerHomeShimmer()
                          : const _SellerHomeContent(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Loaded-state content (status card, quick actions, orders, messages) ────
// Split out of `SellerHomeView.build` so the new announcement banner above
// can sit outside the `isLoading` shimmer-swap without duplicating it.
class _SellerHomeContent extends StatelessWidget {
  const _SellerHomeContent();

  @override
  Widget build(BuildContext context) {
    final c = Get.find<SellerHomeController>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SellerStatusCard(),
        const SellerVerificationBanner(),
        DashboardActionsCard(controller: c),
        DashboardChecklistCard(controller: c),
        DashboardKpisCard(controller: c),
        const LuxeSectionHeader('Quick Actions', padding: EdgeInsets.fromLTRB(20, 20, 20, 10)),
        SellerQuickActions(),
        CustomLowStockAlert(),
        LuxeSectionHeader('Recent Orders', action: 'View all', onAction: () => Get.toNamed(Routes.sellerOrders), padding: const EdgeInsets.fromLTRB(20, 20, 20, 10)),
        CustomRecentOrders(),
        SellerMessagesSection(),
        const SizedBox(height: 30),
      ],
    );
  }
}
