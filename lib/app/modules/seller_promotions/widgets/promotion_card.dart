import 'package:book_store_app/app/components/common_image_view.dart';
import 'package:book_store_app/app/components/custom_confirm_dialog.dart';
import 'package:book_store_app/app/data/models/promotions/promotion_request_model.dart';
import 'package:book_store_app/app/modules/seller_promotions/controllers/seller_promotions_controller.dart';
import 'package:book_store_app/app/modules/seller_promotions/views/promotion_detail_view.dart';
import 'package:book_store_app/config/app_config.dart';
import 'package:book_store_app/core/design/luxe.dart';
import 'package:book_store_app/core/design/luxe_commerce.dart';
import 'package:book_store_app/core/design/luxe_seller.dart';
import 'package:book_store_app/core/design/luxe_widgets.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

LuxeTone promotionStatusTone(String status) {
  switch (status) {
    case 'active':
      return LuxeTone.ok;
    case 'approved':
      return LuxeTone.warn;
    case 'rejected':
    case 'cancelled':
      return LuxeTone.bad;
    case 'paused':
    case 'expired':
      return LuxeTone.muted;
    case 'pending':
    default:
      return LuxeTone.blue;
  }
}

LuxeTone paymentStatusTone(String status) {
  switch (status) {
    case 'paid':
      return LuxeTone.ok;
    case 'failed':
      return LuxeTone.bad;
    case 'refunded':
      return LuxeTone.muted;
    case 'pending':
    default:
      return LuxeTone.warn;
  }
}

String paymentStatusLabel(String status) {
  switch (status) {
    case 'paid':
      return 'Paid';
    case 'failed':
      return 'Payment Failed';
    case 'refunded':
      return 'Refunded';
    case 'pending':
    default:
      return 'Payment Pending';
  }
}

/// One promotion request card: creative thumbnail, placement + status, date
/// range, price (the server's) and the pay/cancel actions gated by
/// [PromotionRequestModel.canPay]/[canCancel]. Tapping opens the detail.
class PromotionCard extends StatelessWidget {
  final PromotionRequestModel request;
  final SellerPromotionsController controller;

  const PromotionCard({super.key, required this.request, required this.controller});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: () => Get.to(() => PromotionDetailView(request: request)),
      behavior: HitTestBehavior.opaque,
      child: LuxeSurface(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: CommonImageView(url: request.creativeUrl, height: 60, width: 60, fit: BoxFit.cover),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(kPromotionPlacementLabels[request.placement] ?? request.placement, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: cs.onSurface)),
                      const SizedBox(height: 4),
                      Wrap(spacing: 6, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                        LuxeBadge(promotionStatusLabel(request.status), tone: promotionStatusTone(request.status)),
                        if (request.status == 'approved' || request.isPaid || request.status == 'active')
                          LuxeBadge(paymentStatusLabel(request.paymentStatus), tone: paymentStatusTone(request.paymentStatus)),
                      ]),
                      const SizedBox(height: 4),
                      Text('${DateFormat('MMM d').format(request.startAt.toLocal())} – ${DateFormat('MMM d, yyyy').format(request.endAt.toLocal())}', style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text('\$${request.priceUSD.toStringAsFixed(2)}', style: TextStyle(fontFamily: Luxe.serif, fontSize: 16, fontWeight: FontWeight.w600, color: cs.onSurface)),
              ],
            ),
            if (request.isRejected && (request.rejectionReason?.isNotEmpty ?? false)) ...[
              const SizedBox(height: 10),
              SellerNoteCard(tone: LuxeTone.bad, icon: Icons.block_rounded, text: request.rejectionReason!),
            ],
            if (AppFeatures.digitalPurchases && request.canCancel) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  if (request.canCancel)
                    Expanded(
                      child: Obx(
                        () => LuxeButton(
                          label: 'Cancel',
                          style: LuxeButtonStyle.ghost,
                          height: 48,
                          loading: controller.cancelingId.value == request.id,
                          onPressed: controller.cancelingId.value != null ? null : () => _confirmCancel(context),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _confirmCancel(BuildContext context) {
    CustomConfirmDialog.show(
      context,
      title: 'Cancel Promotion?',
      message: request.isActive
          ? 'This promotion will be taken down immediately. This cannot be undone.'
          : 'This request will be cancelled. This cannot be undone.',
      confirmLabel: 'Cancel Promotion',
      confirmColor: const Color(0xFFDE4560),
      onConfirm: () => controller.cancelRequest(request.id),
    );
  }
}
