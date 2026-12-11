import 'package:book_store_app/app/components/common_image_view.dart';
import 'package:book_store_app/app/components/custom_text.dart';
import 'package:book_store_app/app/modules/myorders/models/my_order_model.dart';
import 'package:book_store_app/app/modules/myorders/models/order_item_model.dart';
import 'package:book_store_app/app/modules/myorders/widgets/order_actions.dart';
import 'package:book_store_app/config/resources/app_text_styles.dart';
import 'package:book_store_app/core/theme/base_spacing.dart';
import 'package:book_store_app/utils/app_font_size.dart';
import 'package:book_store_app/utils/money.dart';
import 'package:book_store_app/core/design/luxe.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class MyOrderCard extends StatelessWidget {
  final OrderModel order;
  final VoidCallback? onTap;
  const MyOrderCard({super.key, required this.order, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: BaseSpacing.md),
      decoration: BoxDecoration(
        color: Get.theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Get.theme.colorScheme.outlineVariant.withValues(alpha: .7)),
        boxShadow: Luxe.shadowSoft(false),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Status accent strip ────────────────────────────────
              Container(height: 4, color: order.statusColor),

              // ── Header ──────────────────────────────────────────────
              Padding(
                padding: EdgeInsets.fromLTRB(
                  BaseSpacing.md,
                  BaseSpacing.sm + 2,
                  BaseSpacing.md,
                  BaseSpacing.sm,
                ),
                child: _OrderHeaderRow(order: order),
              ),
              Divider(height: 1, thickness: 1, color: Get.theme.colorScheme.outlineVariant.withValues(alpha: .45)),

              // ── Stores + items ────────────────────────────────────
              for (int i = 0; i < order.stores.length; i++) ...[
                if (i > 0)
                  Divider(height: 1, thickness: 1, color: Get.theme.colorScheme.outlineVariant.withValues(alpha: .45)),
                _StoreSection(store: order.stores[i], currency: order.currency),
              ],

              Divider(height: 1, thickness: 1, color: Get.theme.colorScheme.outlineVariant.withValues(alpha: .45)),

              // ── Total + payment ───────────────────────────────────
              Container(
                width: double.infinity,
                color: Get.theme.colorScheme.outlineVariant.withValues(alpha: .45),
                padding: EdgeInsets.symmetric(
                  horizontal: BaseSpacing.md,
                  vertical: BaseSpacing.sm,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _PaymentStatusChip(order: order),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        CustomText(
                          text: 'Total  ',
                          color: Get.theme.colorScheme.onSurfaceVariant,
                          fontSize: AppFontSize.tiny,
                          fontWeight: FontWeight.w500,
                        ),
                        CustomText(
                          text: order.formattedTotal,
                          color: Get.theme.colorScheme.onSurface,
                          fontSize: AppFontSize.small,
                          fontWeight: FontWeight.w600,
                          fontFamily: AppTextStyles.monoFontFamily,
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // ── Actions ───────────────────────────────────────────
              if (order.isCompleted || order.canCancel)
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    BaseSpacing.md,
                    BaseSpacing.sm,
                    BaseSpacing.md,
                    BaseSpacing.sm + 2,
                  ),
                  child: OrderActions(order: order),
                )
              else
                SizedBox(height: BaseSpacing.xxs),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Header: order #, date, item count + status pill with icon ─────────────────

class _OrderHeaderRow extends StatelessWidget {
  final OrderModel order;
  const _OrderHeaderRow({required this.order});

  IconData get _statusIcon {
    switch (order.orderStatus) {
      case 'completed':
        return Icons.check_circle_rounded;
      case 'shipped':
      case 'partially_shipped':
        return Icons.local_shipping_rounded;
      case 'processing':
        return Icons.autorenew_rounded;
      case 'cancelled':
        return Icons.cancel_rounded;
      default:
        return Icons.schedule_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CustomText(
                text: order.orderNumber,
                color: Get.theme.colorScheme.onSurface,
                fontSize: AppFontSize.extraSmall,
                fontWeight: FontWeight.bold,
                fontFamily: AppTextStyles.monoFontFamily,
              ),
              SizedBox(height: BaseSpacing.xxs / 2),
              Row(
                children: [
                  CustomText(
                    text: order.formattedDate,
                    color: Get.theme.colorScheme.onSurfaceVariant,
                    fontSize: AppFontSize.tiny,
                    fontWeight: FontWeight.w400,
                  ),
                  CustomText(
                    text: '  ·  ',
                    color: Get.theme.colorScheme.onSurfaceVariant,
                    fontSize: AppFontSize.tiny,
                  ),
                  CustomText(
                    text: '${order.totalItemCount} ${(order.totalItemCount == 1 ? 'item' : 'items').tr}',
                    color: Get.theme.colorScheme.onSurfaceVariant,
                    fontSize: AppFontSize.tiny,
                    fontWeight: FontWeight.w400,
                  ),
                ],
              ),
            ],
          ),
        ),
        SizedBox(width: BaseSpacing.xs),
        Container(
          padding: EdgeInsets.symmetric(horizontal: BaseSpacing.xs + 2, vertical: BaseSpacing.xxs),
          decoration: BoxDecoration(
            color: order.statusColor.withOpacity(0.12),
            borderRadius: BorderRadius.circular(BaseRadius.pill),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(_statusIcon, size: 12, color: order.statusColor),
              SizedBox(width: BaseSpacing.xxs / 2),
              CustomText(
                text: order.statusDisplay,
                color: order.statusColor,
                fontSize: AppFontSize.tiny,
                fontWeight: FontWeight.w600,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ── Payment status chip ─────────────────────────────────────────────────────

class _PaymentStatusChip extends StatelessWidget {
  final OrderModel order;
  const _PaymentStatusChip({required this.order});

  IconData get _icon {
    switch (order.paymentStatus) {
      case 'paid':
        return Icons.check_circle_rounded;
      case 'partially_paid':
        return Icons.timelapse_rounded;
      case 'pending_verification':
        return Icons.hourglass_top_rounded;
      case 'failed':
        return Icons.error_rounded;
      case 'refunded':
        return Icons.replay_rounded;
      default:
        return Icons.payments_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(_icon, size: 13, color: order.paymentStatusColor),
        SizedBox(width: BaseSpacing.xxs / 2),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CustomText(
              text: order.paymentStatusDisplay,
              color: order.paymentStatusColor,
              fontSize: AppFontSize.tiny,
              fontWeight: FontWeight.w600,
            ),
            CustomText(
              text: _paymentLabel(order.paymentType),
              color: Get.theme.colorScheme.onSurfaceVariant,
              fontSize: 12,
              fontWeight: FontWeight.w400,
            ),
          ],
        ),
      ],
    );
  }
}

// ── Single store section ──────────────────────────────────────────────────────

class _StoreSection extends StatelessWidget {
  final OrderStore store;
  final String currency;
  const _StoreSection({required this.store, required this.currency});

  Color get _storeStatusColor {
    switch (store.status) {
      case 'shipped':    return const Color(0xFF3B82F6);
      case 'delivered':
      case 'completed':  return const Color(0xFF22C55E);
      case 'processing': return const Color(0xFFF59E0B);
      case 'cancelled':  return const Color(0xFFEF4444);
      default:           return const Color(0xFF6B7280);
    }
  }

  String get _sellerInitial {
    final name = store.sellerName?.trim();
    return (name != null && name.isNotEmpty) ? name[0].toUpperCase() : '?';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Store status row
        Padding(
          padding: EdgeInsets.fromLTRB(BaseSpacing.md, BaseSpacing.sm, BaseSpacing.md, BaseSpacing.xxs),
          child: Row(
            children: [
              if (store.sellerName?.isNotEmpty == true) ...[
                Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color: Get.theme.colorScheme.onSurface.withOpacity(0.12),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: CustomText(
                    text: _sellerInitial,
                    color: Get.theme.colorScheme.onSurface,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(width: BaseSpacing.xxs + 2),
                Flexible(
                  child: CustomText(
                    text: store.sellerName!,
                    color: Get.theme.colorScheme.onSurface,
                    fontSize: AppFontSize.tiny,
                    fontWeight: FontWeight.w600,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (store.sellerVerified) ...[
                  SizedBox(width: 3),
                  Icon(Icons.verified_rounded, color: Luxe.royal, size: 12),
                ],
                const Spacer(),
              ] else
                const Spacer(),
              Container(
                padding: EdgeInsets.symmetric(horizontal: BaseSpacing.xxs + 2, vertical: 2),
                decoration: BoxDecoration(
                  color: _storeStatusColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(BaseRadius.pill),
                ),
                child: CustomText(
                  text: store.status[0].toUpperCase() + store.status.substring(1),
                  color: _storeStatusColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        if (store.tracking != null)
          Padding(
            padding: EdgeInsets.fromLTRB(BaseSpacing.md, BaseSpacing.xxs, BaseSpacing.md, 0),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: BaseSpacing.xs + 2, vertical: BaseSpacing.xxs),
              decoration: BoxDecoration(
                color: Get.theme.colorScheme.outlineVariant.withValues(alpha: .45),
                borderRadius: BorderRadius.circular(BaseRadius.sm),
              ),
              child: Row(
                children: [
                  Icon(Icons.local_shipping_outlined, size: 13, color: Get.theme.colorScheme.onSurfaceVariant),
                  SizedBox(width: BaseSpacing.xxs),
                  Expanded(
                    child: CustomText(
                      text: '${store.tracking!.carrier} · ${store.tracking!.trackingNumber}',
                      color: Get.theme.colorScheme.onSurfaceVariant,
                      fontSize: AppFontSize.tiny,
                      fontWeight: FontWeight.w500,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
        // Items
        Padding(
          padding: EdgeInsets.symmetric(vertical: BaseSpacing.xxs),
          child: Column(
            children: store.items
                .map((item) => _OrderItemRow(item: item, currency: currency))
                .toList(),
          ),
        ),
      ],
    );
  }
}

// ── Single item row ───────────────────────────────────────────────────────────

class _OrderItemRow extends StatelessWidget {
  final OrderItem item;
  final String currency;
  const _OrderItemRow({required this.item, required this.currency});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(BaseSpacing.md, BaseSpacing.xxs, BaseSpacing.md, BaseSpacing.xxs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              CommonImageView(
                url: item.image,
                width: 52,
                height: 52,
                fit: BoxFit.cover,
                radius: BorderRadius.circular(BaseRadius.sm),
                border: Border.all(color: Get.theme.colorScheme.outlineVariant.withValues(alpha: .45), width: 1),
              ),
              if (item.quantity > 1)
                Positioned(
                  right: -4,
                  bottom: -4,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(
                      color: Get.theme.colorScheme.onSurface.withOpacity(0.72),
                      borderRadius: BorderRadius.circular(BaseRadius.pill),
                      border: Border.all(color: Get.theme.colorScheme.surface, width: 1),
                    ),
                    child: CustomText(
                      text: '×${item.quantity}',
                      color: Get.theme.colorScheme.surface,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          SizedBox(width: BaseSpacing.sm),
          Expanded(
            child: CustomText(
              text: item.name,
              color: Get.theme.colorScheme.onSurface,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          SizedBox(width: BaseSpacing.xs),
          CustomText(
            text: Money.format(item.totalPrice, currency),
            color: Get.theme.colorScheme.onSurface,
            fontSize: 12,
            fontWeight: FontWeight.bold,
            fontFamily: AppTextStyles.monoFontFamily,
          ),
        ],
      ),
    );
  }
}

/// Payment method label in the app language (keys already translated).
String _paymentLabel(String type) {
  switch (type) {
    case 'free':
      return 'Free'.tr.toUpperCase();
    case 'cash_on_delivery':
      return 'Cash on delivery'.tr.toUpperCase();
    case 'wallet':
      return 'Wallet'.tr.toUpperCase();
    case 'manual_transfer':
    case 'bank_transfer':
      return 'Bank Transfer'.tr.toUpperCase();
    default:
      return type.replaceAll('_', ' ').toUpperCase();
  }
}
