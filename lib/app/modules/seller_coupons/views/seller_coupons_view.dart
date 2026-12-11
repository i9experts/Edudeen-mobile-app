import 'package:book_store_app/app/components/custom_app_bar_two.dart';
import 'package:book_store_app/app/components/custom_confirm_dialog.dart';
import 'package:book_store_app/app/components/custom_refresh_wrapper.dart';
import 'package:book_store_app/app/data/models/marketing/coupon_model.dart';
import 'package:book_store_app/app/modules/seller/widgets/screen_states.dart';
import 'package:book_store_app/app/modules/seller_coupons/controllers/seller_coupons_controller.dart';
import 'package:book_store_app/app/modules/seller_coupons/widgets/campaign_card.dart';
import 'package:book_store_app/app/modules/seller_coupons/widgets/campaigns_shimmer.dart';
import 'package:book_store_app/app/modules/seller_coupons/widgets/coupon_card.dart';
import 'package:book_store_app/app/modules/seller_coupons/widgets/coupon_form_sheet.dart';
import 'package:book_store_app/app/modules/seller_coupons/widgets/coupons_shimmer.dart';
import 'package:book_store_app/core/design/luxe_widgets.dart';
import 'package:book_store_app/core/design/luxe_filter.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class SellerCouponsView extends StatelessWidget {
  SellerCouponsView({super.key});

  final SellerCouponsController controller = Get.put(SellerCouponsController());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const CustomAppBarTwo(title: 'Coupons & Discounts'),
      body: Column(
        children: [
          Obx(() => Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: LuxeSegmented(
                  items: const ['Coupons', 'Campaigns'],
                  index: controller.segment.value.index,
                  onChanged: (i) => controller.setSegment(CouponsScreenSegment.values[i]),
                ),
              )),
          Obx(() {
            if (controller.segment.value != CouponsScreenSegment.coupons) return const SizedBox.shrink();
            final selected = controller.filter.value;
            return LuxeFilterBar<CouponFilter>(
              title: 'Filter coupons',
              values: CouponFilter.values,
              selected: selected,
              labelOf: (v) => switch (v) { CouponFilter.all => 'All', CouponFilter.active => 'Active', CouponFilter.expired => 'Expired' },
              onSelected: controller.setFilter,
            );
          }),
          Obx(() => controller.segment.value == CouponsScreenSegment.coupons
              ? Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: LuxeButton(label: 'New Coupon', icon: Icons.add_rounded, height: 48, onPressed: () => CouponFormSheet.show(context, controller)),
                )
              : const SizedBox.shrink()),
          Expanded(
            child: Obx(() {
              if (controller.segment.value == CouponsScreenSegment.campaigns) {
                return _buildCampaignsBody(context);
              }

              if (controller.isLoading.value) return const CouponsShimmer();

              final items = controller.filteredCoupons;
              if (items.isEmpty) return _EmptyState(filter: controller.filter.value);

              return CustomRefreshWrapper(
                onRefresh: controller.refresh,
                child: ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 48),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (_, i) {
                    final coupon = items[i];
                    return CouponCard(
                      coupon: coupon,
                      onEdit: () => CouponFormSheet.show(context, controller, existing: coupon),
                      onToggleActive: () => controller.toggleActive(coupon),
                      onDelete: () => _confirmDelete(context, coupon),
                    );
                  },
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildCampaignsBody(BuildContext context) {
    if (controller.isLoadingCampaigns.value) return const CampaignsShimmer();

    final items = controller.campaigns;
    if (items.isEmpty) return const _CampaignsEmptyState();

    return CustomRefreshWrapper(
      onRefresh: controller.loadCampaigns,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 48),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (_, i) {
          final campaign = items[i];
          return Obx(
            () => CampaignCard(
              campaign: campaign,
              isProcessing: controller.processingCampaignIds.contains(campaign.id),
              onJoin: () => controller.joinCampaign(campaign),
              onLeave: () => controller.leaveCampaign(campaign),
            ),
          );
        },
      ),
    );
  }

  void _confirmDelete(BuildContext context, CouponModel coupon) {
    CustomConfirmDialog.show(
      context,
      title: 'Delete "${coupon.code}"?',
      message: 'This coupon will no longer be usable. This cannot be undone.',
      confirmLabel: 'Delete',
      confirmColor: const Color(0xFFDE4560),
      onConfirm: () => controller.deleteCoupon(coupon),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final CouponFilter filter;
  const _EmptyState({required this.filter});

  @override
  Widget build(BuildContext context) => EmptyMessage(
        icon: Icons.local_offer_outlined,
        title: 'No coupons found',
        body: switch (filter) {
          CouponFilter.all => 'Create your first coupon to offer discounts to buyers.',
          CouponFilter.active => 'No active coupons right now.',
          CouponFilter.expired => 'No expired or inactive coupons.',
        },
      );
}

class _CampaignsEmptyState extends StatelessWidget {
  const _CampaignsEmptyState();

  @override
  Widget build(BuildContext context) => const EmptyMessage(
        icon: Icons.campaign_outlined,
        title: 'No campaigns available',
        body: 'Platform campaigns you can join will show up here. Check back later for new promotions.',
      );
}
