import 'package:book_store_app/app/components/custom_app_bar_two.dart';
import 'package:book_store_app/app/modules/seller_loyalty/controllers/seller_loyalty_controller.dart';
import 'package:book_store_app/app/modules/seller_loyalty/widgets/loyalty_members_tab.dart';
import 'package:book_store_app/app/modules/seller_loyalty/widgets/loyalty_overview_tab.dart';
import 'package:book_store_app/app/modules/seller_loyalty/widgets/loyalty_program_tab.dart';
import 'package:book_store_app/app/modules/seller_loyalty/widgets/loyalty_rewards_tab.dart';
import 'package:book_store_app/app/modules/seller/widgets/plan_locked_card.dart';
import 'package:book_store_app/app/modules/seller/widgets/screen_states.dart';
import 'package:book_store_app/core/design/luxe_filter.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class SellerLoyaltyView extends StatelessWidget {
  SellerLoyaltyView({super.key});

  final SellerLoyaltyController controller = Get.put(SellerLoyaltyController());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const CustomAppBarTwo(title: 'Loyalty & Rewards'),
      body: Column(
        children: [
          _TabBar(controller: controller),
          Expanded(
            child: Obx(() {
              final locked = controller.lockedMessage.value;
              if (locked != null) return PlanLockedCard(title: 'Loyalty is not on your plan', message: locked);
              final tab = controller.tab.value;
              final loading = switch (tab) {
                LoyaltyTab.overview => controller.isLoadingOverview.value,
                LoyaltyTab.program => controller.isLoadingProgram.value,
                LoyaltyTab.members => controller.isLoadingMembers.value,
                LoyaltyTab.rewards => controller.isLoadingRewards.value,
              };
              if (controller.loadFailed.value && !loading && tab != LoyaltyTab.rewards) {
                return ErrorRetry(
                  message: 'Could not load loyalty.',
                  onRetry: switch (tab) {
                    LoyaltyTab.overview => controller.loadOverview,
                    LoyaltyTab.program => controller.loadProgram,
                    _ => controller.loadMembers,
                  },
                );
              }
              return switch (controller.tab.value) {
                LoyaltyTab.overview => LoyaltyOverviewTab(controller: controller),
                LoyaltyTab.program => LoyaltyProgramTab(controller: controller),
                LoyaltyTab.members => LoyaltyMembersTab(controller: controller),
                LoyaltyTab.rewards => LoyaltyRewardsTab(controller: controller),
              };
            }),
          ),
        ],
      ),
    );
  }
}

class _TabBar extends StatelessWidget {
  final SellerLoyaltyController controller;
  const _TabBar({required this.controller});

  static const _labels = {
    LoyaltyTab.overview: 'Overview',
    LoyaltyTab.program: 'Program',
    LoyaltyTab.members: 'Members',
    LoyaltyTab.rewards: 'Rewards',
  };

  @override
  Widget build(BuildContext context) {
    return Obx(() => LuxeFilterBar<LoyaltyTab>(
          title: 'Choose section',
          buttonLabel: 'Change',
          buttonIcon: Icons.swap_horiz_rounded,
          values: LoyaltyTab.values,
          selected: controller.tab.value,
          labelOf: (t) => _labels[t]!,
          iconOf: (t) => switch (t) {
            LoyaltyTab.overview => Icons.insights_rounded,
            LoyaltyTab.program => Icons.tune_rounded,
            LoyaltyTab.members => Icons.people_outline_rounded,
            LoyaltyTab.rewards => Icons.card_giftcard_rounded,
          },
          onSelected: controller.changeTab,
        ));
  }
}
