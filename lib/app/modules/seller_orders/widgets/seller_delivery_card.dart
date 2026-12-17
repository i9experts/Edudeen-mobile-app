import 'package:book_store_app/app/modules/seller_orders/models/seller_order_extras.dart';
import 'package:book_store_app/app/modules/seller_orders/controllers/seller_order_detail_controller.dart';
import 'package:book_store_app/app/modules/seller_orders/controllers/seller_orders_controller.dart';
import 'package:book_store_app/core/design/luxe.dart';
import 'package:book_store_app/core/design/luxe_commerce.dart';
import 'package:book_store_app/core/design/luxe_form_sheet.dart';
import 'package:book_store_app/core/design/luxe_overlays.dart';
import 'package:book_store_app/core/design/luxe_widgets.dart';
import 'package:book_store_app/utils/app_format.dart';
import 'package:flutter/material.dart';

/// Delivery follow-up of this order for the seller: the buyer's "not received"
/// report, pickup-point handover, failed delivery attempts. Shows nothing when
/// there is nothing to do or read.
class SellerDeliveryCard extends StatelessWidget {
  const SellerDeliveryCard({super.key, required this.order, required this.controller});
  final SellerOrder order;
  final SellerOrderDetailController controller;

  String _date(DateTime d) => AppFormat.date('d MMM y', d);

  static String _issueLabel(String kind) => switch (kind) {
        'failed_attempt' => 'Delivery attempt failed',
        'rescheduled' => 'Rescheduled',
        'returned_to_sender' => 'Returned to sender',
        _ => 'Delivery update',
      };

  /// Own delivery that is on its way: the seller may record a failed attempt.
  bool get _canReportFailed =>
      order.status == OrderStatus.shipped && order.pickupPoint == null && order.fulfillmentMode != 'platform' && order.delivery.attempts < 5 && !order.items.every((i) => i.type.toLowerCase() == 'digital');

  @override
  Widget build(BuildContext context) {
    final d = order.delivery;
    if (d.isEmpty && !_canReportFailed) return const SizedBox.shrink();
    final cs = Theme.of(context).colorScheme;
    final muted = TextStyle(fontSize: 12.5, height: 1.45, color: cs.onSurfaceVariant);
    return LuxeSurface(
      key: const Key('sellerDeliveryCard'),
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Delivery follow-up', style: TextStyle(fontFamily: Luxe.serif, fontSize: 17, fontWeight: FontWeight.w600, color: cs.onSurface)),
        if (d.notReceivedOpen) ...[
          const SizedBox(height: 10),
          Container(
            key: const Key('notReceivedAlert'),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: cs.error.withValues(alpha: .08), borderRadius: BorderRadius.circular(14)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('The buyer says this was not received', style: TextStyle(fontWeight: FontWeight.w700, color: cs.error)),
              if (d.notReceivedAt != null) Text(_date(d.notReceivedAt!), style: muted),
              if ((d.notReceivedReason ?? '').isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text(d.notReceivedReason!, style: TextStyle(fontSize: 13, color: cs.onSurface))),
              Text('Edudeen has been told. Please contact the buyer or your courier.', style: muted),
            ]),
          ),
        ],
        if (d.buyerConfirmedAt != null) ...[
          const SizedBox(height: 10),
          Row(children: [
            const Icon(Icons.check_circle_rounded, size: 18, color: Color(0xFF17A07A)),
            const SizedBox(width: 8),
            Expanded(child: Text('The buyer confirmed receiving this on ${_date(d.buyerConfirmedAt!)}', style: muted)),
          ]),
        ],
        if (d.autoCompleteAt != null && d.buyerConfirmedAt == null && !d.notReceivedOpen) ...[
          const SizedBox(height: 10),
          Text('Completes by itself on ${_date(d.autoCompleteAt!)} if there is no problem or return.', style: muted),
        ],
        if (order.pickupPoint != null) ..._pickup(context, d, muted, cs),
        if (d.issues.isNotEmpty) ...[
          const SizedBox(height: 12),
          for (final i in d.issues)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Text([_issueLabel(i.kind), if (i.reason != null) i.reason!, if (i.at != null) _date(i.at!)].join(' · '), style: muted),
            ),
        ],
        if (_canReportFailed) ...[
          const SizedBox(height: 12),
          LuxeButton(
            key: const Key('reportDeliveryFailed'),
            label: 'Delivery failed',
            icon: Icons.report_gmailerrorred_outlined,
            style: LuxeButtonStyle.ghost,
            height: 46,
            onPressed: () => LuxeFormSheet.show(
              title: 'Delivery failed',
              intro: 'Tell the buyer briefly why the delivery did not work. This is only a record; it does not cancel the order.',
              submitLabel: 'Send report',
              fields: const [
                FormSheetField(id: 'reason', label: 'Reason (e.g. nobody home)', minLength: 3, maxLength: 200),
                FormSheetField(id: 'note', label: 'Note (optional)', maxLength: 300, lines: 2),
              ],
              onSubmit: (v) => controller.reportDeliveryFailed(v['reason']!, v['note']),
            ),
          ),
        ],
      ]),
    );
  }

  List<Widget> _pickup(BuildContext context, SellerDelivery d, TextStyle muted, ColorScheme cs) {
    return [
      const SizedBox(height: 12),
      Row(children: [
        Text('Pickup point', style: TextStyle(fontWeight: FontWeight.w600, color: cs.onSurface)),
        const SizedBox(width: 8),
        switch (d.pickupState) {
          'ready' => const LuxeBadge('Waiting for the buyer', tone: LuxeTone.blue),
          'collected' => const LuxeBadge('Collected', tone: LuxeTone.ok),
          'expired' => const LuxeBadge('Not collected in time', tone: LuxeTone.warn),
          'returned' => const LuxeBadge('Returned to you', tone: LuxeTone.muted),
          _ => const LuxeBadge('Not at the point yet', tone: LuxeTone.muted),
        },
      ]),
      if (d.pickupReadyAt != null) Text('Ready since ${_date(d.pickupReadyAt!)}', style: muted),
      if (d.pickupDeadlineAt != null && d.pickupState != 'collected') Text('Buyer can collect until ${_date(d.pickupDeadlineAt!)}', style: muted),
      if (d.canMarkReady) ...[
        const SizedBox(height: 10),
        LuxeButton(
          key: const Key('markPickupReady'),
          label: 'Parcel reached the pickup point',
          icon: Icons.store_mall_directory_outlined,
          height: 46,
          onPressed: () async {
            final ok = await LuxeDialog.show(
              title: 'Mark ready for collection?',
              message: 'The buyer will get a collection code and a deadline.',
              icon: Icons.store_mall_directory_outlined,
              confirmLabel: 'Mark ready',
            );
            if (ok == true) await controller.markPickupReady();
          },
        ),
      ],
      if (d.canRecordReturn) ...[
        const SizedBox(height: 10),
        LuxeButton(
          key: const Key('markPickupReturned'),
          label: 'Parcel came back to me',
          style: LuxeButtonStyle.ghost,
          height: 46,
          onPressed: () async {
            final ok = await LuxeDialog.show(
              title: 'Parcel came back?',
              message: 'Use this once the uncollected parcel is back with you. Edudeen support settles the order.',
              icon: Icons.assignment_return_outlined,
              confirmLabel: 'Yes, it is back',
            );
            if (ok == true) await controller.markPickupReturned();
          },
        ),
      ],
    ];
  }
}
