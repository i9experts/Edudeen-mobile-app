import 'package:book_store_app/app/data/services/currency_controller.dart';
import 'package:book_store_app/app/modules/cart/controllers/cart_controller.dart';
import 'package:book_store_app/app/modules/cart/models/cart_response_model.dart';
import 'package:book_store_app/app/modules/cart/utils/cart_subtotal.dart';
import 'package:book_store_app/app/modules/cart/widgets/inc_dicr_quantity_widget.dart';
import 'package:book_store_app/utils/money.dart';
import 'package:book_store_app/core/design/luxe.dart';
import 'package:book_store_app/core/design/luxe_commerce.dart';
import 'package:book_store_app/core/design/luxe_widgets.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// One cart line: select box, cover, name / options / type, server unit
/// price, quantity stepper (digital shows "Qty 1") and the wishlist / remove
/// actions. All callbacks are the controller's, unchanged.
class CartItemWidget extends StatelessWidget {
  final CartItem item;
  CartItemWidget({super.key, required this.item});

  final controller = Get.find<CartController>();

  CurrencyController get currencyController {
    if (!Get.isRegistered<CurrencyController>()) {
      Get.put(CurrencyController(), permanent: true);
    }
    return Get.find<CurrencyController>();
  }

  void _remove() => controller.showDeleteConfirmation(
        onLeftButtonTap: () => controller.showWishListConformation(
          onRightButtonTap: () => controller.moveToWishlist(item),
        ),
        onRightButtonTap: () => controller.removeFromCart(item.productId, item.productVariantId),
      );

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(6, 12, 12, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 44,
            height: 44,
            child: Checkbox(
              activeColor: Luxe.gold,
              checkColor: Luxe.onGold,
              materialTapTargetSize: MaterialTapTargetSize.padded,
              value: item.isSelected,
              onChanged: (v) => controller.toggleItemSelection(item, v!),
            ),
          ),
          SizedBox(
            width: 64,
            height: 84,
            child: LuxeProductCover(title: item.name, imageUrl: item.displayImage, style: 'book', radius: 12),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, height: 1.25, fontWeight: FontWeight.w600, color: cs.onSurface)),
                if (item.sellerName?.isNotEmpty == true) ...[
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Flexible(child: Text('${'by'.tr} ${item.sellerName!}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant))),
                      if (item.sellerVerified) ...[const SizedBox(width: 3), const Icon(Icons.verified_rounded, color: Luxe.royal, size: 12)],
                    ],
                  ),
                ],
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    LuxeBadge((item.isDigital ? 'Digital' : 'Physical').tr, tone: item.isDigital ? LuxeTone.blue : LuxeTone.muted),
                    for (final o in item.options) LuxeBadge('${o.name}: ${o.value}', tone: LuxeTone.muted),
                  ],
                ),
                const SizedBox(height: 4),
                // Price and the two icon actions share one row (the details
                // column is only ~180 dp wide on a 360 dp phone); the quantity
                // stepper sits on its own row beneath.
                Row(
                  children: [
                    Expanded(
                      child: Obx(() => Text(
                            CartSubtotal.lineText(item, controller.backendCart.value?.displayCurrency, Money.format) ??
                                currencyController.format(item.actualPrice, item.currency),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontFamily: Luxe.serif, fontSize: 17, fontWeight: FontWeight.w600, color: cs.onSurface),
                          )),
                    ),
                    IconButton(
                      tooltip: 'Move to Wishlist'.tr,
                      visualDensity: VisualDensity.compact,
                      constraints: const BoxConstraints(minWidth: 40, minHeight: 44),
                      padding: EdgeInsets.zero,
                      onPressed: () => controller.showWishListConformation(onRightButtonTap: () => controller.moveToWishlist(item)),
                      icon: Icon(Icons.favorite_border_rounded, size: 21, color: cs.onSurfaceVariant),
                    ),
                    IconButton(
                      tooltip: 'Remove from cart'.tr,
                      visualDensity: VisualDensity.compact,
                      constraints: const BoxConstraints(minWidth: 40, minHeight: 44),
                      padding: EdgeInsets.zero,
                      onPressed: _remove,
                      icon: const Icon(Icons.delete_outline_rounded, size: 22, color: Color(0xFFDE4560)),
                    ),
                  ],
                ),
                Align(alignment: AlignmentDirectional.centerStart, child: IncDicrQuantityWidget(item: item)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
