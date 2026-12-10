import 'package:book_store_app/app/data/repositories/delivery_offer_repository.dart';
import 'package:book_store_app/core/design/luxe.dart';
import 'package:book_store_app/core/design/luxe_commerce.dart';
import 'package:book_store_app/core/design/luxe_widgets.dart';
import 'package:book_store_app/utils/money.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Free delivery offer on the checkout: pay part (or all) online and the
/// delivery fee is waived, or "add Rs X more" when just under the minimum.
class DeliveryOfferCard extends StatelessWidget {
  const DeliveryOfferCard({super.key, required this.offer, required this.onChoose, this.busy = false});

  final DeliveryOffer offer;
  final ValueChanged<String?> onChoose;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final short = !offer.eligible && offer.choice == null;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Luxe.gold.withValues(alpha: .10),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Luxe.gold.withValues(alpha: .45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.local_shipping_rounded, color: Luxe.goldDeep),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  (offer.choice != null ? 'Free delivery is on' : 'Get free delivery').tr,
                  style: TextStyle(fontFamily: Luxe.serif, fontSize: 17, fontWeight: FontWeight.w600, color: cs.onSurface),
                ),
              ),
              if (busy) const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Luxe.gold)),
              if (!busy && offer.saving > 0) LuxeBadge('${'Save'.tr} ${Money.format(offer.saving, offer.currency)}', tone: LuxeTone.ok),
            ],
          ),
          const SizedBox(height: 8),
          if (short)
            Text(
              'Add @amount more to get free delivery.'.trParams({'amount': Money.format(offer.shortByPKR, 'PKR')}),
              style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant),
            )
          else ...[
            if (offer.advanceAvailable || offer.choice == 'advance')
              _option(
                context,
                value: 'advance',
                title: 'Pay @percent% online, rest in cash'.trParams({'percent': '${offer.advancePercent}'}),
                text: '${Money.format(offer.advanceAmount, offer.currency)} ${'online within'.tr} ${offer.payWithinHours} ${'hours after ordering.'.tr}',
              ),
            _option(context, value: 'online', title: 'Pay the full amount online'.tr, text: '${'Total'.tr} ${Money.format(offer.totalIfFree, offer.currency)}'),
            _option(context, value: null, title: 'No thanks'.tr, text: 'Pay the delivery charge as normal.'.tr),
          ],
        ],
      ),
    );
  }

  Widget _option(BuildContext context, {required String? value, required String title, required String text}) {
    final cs = Theme.of(context).colorScheme;
    final selected = offer.choice == value;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: LuxeOptionCard(
        key: Key('offer_${value ?? 'none'}'),
        selected: selected,
        onTap: busy || selected ? null : () => onChoose(value),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: cs.onSurface)),
                  const SizedBox(height: 2),
                  Text(text, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                ],
              ),
            ),
            Icon(selected ? Icons.check_circle_rounded : Icons.circle_outlined, color: selected ? Luxe.goldDeep : cs.outline, size: 22),
          ],
        ),
      ),
    );
  }
}
