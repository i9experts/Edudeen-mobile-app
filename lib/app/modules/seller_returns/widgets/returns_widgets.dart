import 'package:book_store_app/app/modules/seller/utils/store_currency.dart';
import 'package:book_store_app/app/modules/seller/widgets/screen_states.dart';
import 'package:book_store_app/app/modules/seller/widgets/seller_sheet.dart';
import 'package:book_store_app/app/modules/seller_returns/controllers/seller_returns_controller.dart';
import 'package:book_store_app/core/design/luxe.dart';
import 'package:book_store_app/core/design/luxe_commerce.dart';
import 'package:book_store_app/core/design/luxe_seller.dart';
import 'package:book_store_app/core/design/luxe_widgets.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:book_store_app/core/design/luxe_filter.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class ReturnsSkeleton extends StatelessWidget {
  const ReturnsSkeleton({super.key});

  @override
  Widget build(BuildContext context) =>
      const ListSkeleton(rows: 5, rowHeight: 120);
}

/// Message block (empty / error) shown inside the page.
class ReturnsMessage extends StatelessWidget {
  const ReturnsMessage({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    this.action,
  });

  final IconData icon;
  final String title;
  final String body;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              color: Luxe.gold.withValues(alpha: .16),
              borderRadius: BorderRadius.circular(26),
            ),
            child: Icon(icon, size: 34, color: Luxe.goldDeep),
          ),
          const SizedBox(height: 18),
          Text(
            title,
            style: TextStyle(
              fontFamily: Luxe.serif,
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: cs.onSurface,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            body,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              height: 1.4,
              color: cs.onSurfaceVariant,
            ),
          ),
          if (action != null) ...[const SizedBox(height: 16), action!],
        ],
      ),
    );
  }
}

/// Server stats: open, overdue, 30-day return rate (only when the server has
/// enough orders), refunded (30 days). The refunded amount is the server's.
class ReturnsStats extends StatelessWidget {
  const ReturnsStats({super.key, required this.stats});
  final SellerReturnStats stats;

  @override
  Widget build(BuildContext context) {
    final rate = stats.returnRatePct;
    final cells = <Widget>[
      SellerStatCard(label: 'Open', count: stats.open),
      SellerStatCard(label: 'Overdue', count: stats.overdue),
      if (rate != null)
        SellerStatCard(label: 'Return rate (30d)', valueText: '$rate%'),
      SellerStatCard(
        label: 'Refunded (30d)',
        valueText: StoreCurrency.format(stats.refunded30d),
      ),
    ];
    return Column(
      children: [
        for (var i = 0; i < cells.length; i += 2)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: cells[i]),
                  const SizedBox(width: 10),
                  Expanded(
                    child: i + 1 < cells.length
                        ? cells[i + 1]
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class ReturnsFilters extends StatelessWidget {
  const ReturnsFilters({super.key, required this.controller});
  final SellerReturnsController controller;

  static const _labels = {
    ReturnFilter.open: 'Open',
    ReturnFilter.approved: 'Approved',
    ReturnFilter.rejected: 'Rejected',
    ReturnFilter.all: 'All',
  };

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final selected = controller.selectedFilter.value;
      final counts = {
        for (final f in ReturnFilter.values) f: controller.countFor(f),
      };
      return LuxeFilterBar<ReturnFilter>(
        title: 'Filter returns',
        noun: 'returns',
        values: ReturnFilter.values,
        selected: selected,
        labelOf: (f) => _labels[f]!,
        countOf: (f) => counts[f],
        padding: const EdgeInsets.symmetric(vertical: 8),
        onSelected: controller.setFilter,
      );
    });
  }
}

class RespondByPill extends StatelessWidget {
  const RespondByPill({super.key, required this.respondBy});
  final DateTime respondBy;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final urgency = switch (respondByLevel(respondBy, now)) {
      RespondByLevel.overdue => SellerUrgency.overdue,
      RespondByLevel.soon => SellerUrgency.soon,
      RespondByLevel.normal => SellerUrgency.normal,
    };
    return SellerUrgencyBadge(respondByLabel(respondBy, now), urgency: urgency, icon: Icons.schedule_rounded);
  }
}

class ReturnCard extends StatelessWidget {
  const ReturnCard({super.key, required this.item, required this.controller});
  final SellerReturnItem item;
  final SellerReturnsController controller;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final muted = TextStyle(fontSize: 12, color: cs.onSurfaceVariant);
    return LuxeSurface(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              LuxeBadge(
                item.kind == ReturnKind.refundRequest
                    ? 'Refund request'
                    : 'Return',
                tone: LuxeTone.blue,
              ),
              if (item.orderNumber.isNotEmpty)
                Text(
                  '#${item.orderNumber}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Luxe.goldDeep,
                  ),
                ),
              if (item.isOpen && item.respondBy != null)
                RespondByPill(respondBy: item.respondBy!),
              if (!item.isOpen)
                LuxeBadge(
                  _statusLabel(item.status),
                  tone: item.isApproved ? LuxeTone.ok : LuxeTone.muted,
                ),
            ],
          ),
          if (item.productName.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              item.productName,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: cs.onSurface,
              ),
            ),
          ],
          if (item.buyer.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text('Buyer: ${item.buyer}', style: muted),
          ],
          if (item.reason.isNotEmpty || item.reasonLabel.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Reason: ${item.reasonLabel.isNotEmpty ? item.reasonLabel : _reasonLabel(item.reason)}',
              style: TextStyle(fontSize: 14, color: cs.onSurface),
            ),
          ],
          if (item.note != null) ...[
            const SizedBox(height: 4),
            Text(
              item.note!,
              style: TextStyle(fontSize: 14, color: cs.onSurface),
            ),
          ],
          if (item.photos.isNotEmpty) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 64,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: item.photos.length,
                separatorBuilder: (_, __) => const SizedBox(width: 6),
                itemBuilder: (_, i) => ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: CachedNetworkImage(
                    imageUrl: item.photos[i],
                    width: 64,
                    memCacheWidth: 192,
                    height: 64,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            ),
          ],
          if (item.requestedAt != null) ...[
            const SizedBox(height: 8),
            Text(
              'Requested ${DateFormat('d MMM, h:mm a').format(item.requestedAt!)}',
              style: muted,
            ),
          ],
          if (item.followUpStep != null) ...[
            const SizedBox(height: 4),
            Text('Follow-up: ${_stepLabel(item.followUpStep!)}', style: muted),
          ],
          Obx(() {
            final busy = controller.isProcessing(item);
            if (busy) {
              return const Padding(
                padding: EdgeInsets.only(top: 12),
                child: LinearProgressIndicator(color: Luxe.goldDeep),
              );
            }
            if (item.isOpen && item.edudeenDecides) {
              return const Padding(
                padding: EdgeInsets.only(top: 12),
                child: SellerNoteCard(
                  key: Key('edudeenDecidesNote'),
                  tone: LuxeTone.blue,
                  icon: Icons.gavel_rounded,
                  title: 'Edudeen decides this one',
                  text: 'The buyer reported a broken file and it was not fixed in 3 days. Edudeen will approve or reject this refund.',
                ),
              );
            }
            if (item.isOpen) {
              return Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: LuxeButton(
                        label: 'Reject',
                        style: LuxeButtonStyle.ghost,
                        height: 48,
                        onPressed: () =>
                            RejectReturnSheet.show(context, item, controller),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: LuxeButton(
                        label: 'Approve',
                        height: 48,
                        onPressed: () => _confirmApprove(context),
                      ),
                    ),
                  ],
                ),
              );
            }
            // Approved / rejected: details (items, downloads, your reason)
            // and the follow-up steps the server allows.
            return Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: LuxeButton(
                  key: Key('details_${item.requestId}'),
                  label: item.isApproved ? 'Details and next step' : 'Details',
                  expand: false,
                  height: 44,
                  style: LuxeButtonStyle.ghost,
                  onPressed: () => ReturnDetailSheet.show(item, controller),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Future<void> _confirmApprove(BuildContext context) async {
    final ok = await Get.dialog<bool>(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text(
          'Approve this return?',
          style: TextStyle(fontFamily: Luxe.serif, fontWeight: FontWeight.w600),
        ),
        content: Text(
          item.kind == ReturnKind.refundRequest
              ? 'Edudeen refunds the buyer; the amount is taken from your earnings.'
              : 'The buyer will be told to send the item back.',
        ),
        actions: [
          LuxeButton(
            label: 'Cancel',
            expand: false,
            height: 44,
            style: LuxeButtonStyle.ghost,
            onPressed: () => Get.back(result: false),
          ),
          LuxeButton(
            label: 'Approve',
            expand: false,
            height: 44,
            onPressed: () => Get.back(result: true),
          ),
        ],
      ),
    );
    if (ok == true) await controller.approve(item);
  }

  static String _statusLabel(String s) => s.isEmpty
      ? ''
      : '${s[0].toUpperCase()}${s.substring(1).replaceAll('_', ' ')}';

  static String _stepLabel(String s) => switch (s) {
    'item_received' => 'Item received',
    'replacement_sent' => 'Replacement sent',
    _ => s.replaceAll('_', ' '),
  };

  /// The one reason list (docs Part B 2.7); old codes are shown as sent.
  static String _reasonLabel(String r) => switch (r) {
    'damaged' => 'Damaged',
    'missing_pages' => 'Missing pages',
    'printing_error' => 'Printing error',
    'wrong_item' => 'Wrong item',
    'wrong_edition_or_class' => 'Wrong edition or class',
    'not_as_described' => 'Not as described',
    'digital_not_working' => 'Digital file not working',
    'other' => 'Other',
    _ => r,
  };
}

class RejectReturnSheet extends StatefulWidget {
  const RejectReturnSheet({
    super.key,
    required this.item,
    required this.controller,
  });
  final SellerReturnItem item;
  final SellerReturnsController controller;

  static Future<void> show(
    BuildContext context,
    SellerReturnItem item,
    SellerReturnsController c,
  ) => showSellerSheet(RejectReturnSheet(item: item, controller: c));

  @override
  State<RejectReturnSheet> createState() => _RejectReturnSheetState();
}

class _RejectReturnSheetState extends State<RejectReturnSheet> {
  final _text = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final err = SellerReturnsController.validateRejectReason(_text.text);
    setState(() => _error = err);
    if (err != null) return;
    final ok = await widget.controller.reject(widget.item, _text.text);
    if (ok && mounted) Get.back();
  }

  @override
  Widget build(BuildContext context) {
    return SellerSheetFrame(
      title: 'Reject this return',
      subtitle: 'The buyer will see your reason.',
      children: [
        LuxeField(
          key: const Key('rejectReason'),
          label:
              'Reason (at least ${SellerReturnsController.minRejectChars} characters)',
          controller: _text,
          maxLines: 4,
          maxLength: 500,
          keyboardType: TextInputType.multiline,
          errorText: _error,
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
        ),
        const SizedBox(height: 16),
        Obx(
          () => LuxeButton(
            label: 'Reject return',
            style: LuxeButtonStyle.danger,
            height: 52,
            loading: widget.controller.isProcessing(widget.item),
            onPressed: widget.controller.isProcessing(widget.item)
                ? null
                : _submit,
          ),
        ),
      ],
    );
  }
}

/// One return / refund in full, from the detail route. Follow-up buttons
/// appear only when the server's `actions` allow them.
class ReturnDetailSheet extends StatefulWidget {
  const ReturnDetailSheet({
    super.key,
    required this.item,
    required this.controller,
  });
  final SellerReturnItem item;
  final SellerReturnsController controller;

  static Future<void> show(
    SellerReturnItem item,
    SellerReturnsController controller,
  ) => showSellerSheet(ReturnDetailSheet(item: item, controller: controller));

  @override
  State<ReturnDetailSheet> createState() => _ReturnDetailSheetState();
}

class _ReturnDetailSheetState extends State<ReturnDetailSheet> {
  @override
  void initState() {
    super.initState();
    widget.controller.loadDetail(widget.item);
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final item = widget.item;
    final cs = Theme.of(context).colorScheme;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
        child: Obx(() {
          final d = c.detailFor(item);
          final handle = Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: cs.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          );
          if (d == null && c.detailLoadFailed(item)) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                handle,
                ReturnsMessage(
                  icon: Icons.cloud_off_rounded,
                  title: 'Could not load the details',
                  body: 'Check your connection and try again.',
                  action: LuxeButton(
                    label: 'Retry',
                    style: LuxeButtonStyle.ghost,
                    expand: false,
                    height: 46,
                    onPressed: () => c.loadDetail(item),
                  ),
                ),
              ],
            );
          }
          if (d == null) {
            return const SizedBox(
              height: 220,
              child: Center(
                child: CircularProgressIndicator(color: Luxe.goldDeep),
              ),
            );
          }
          final busy = c.isProcessing(item);
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              handle,
              const SizedBox(height: 14),
              Text(
                item.orderNumber.isEmpty ? 'Return' : '#${item.orderNumber}',
                style: TextStyle(
                  fontFamily: Luxe.serif,
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: cs.onSurface,
                ),
              ),
              const SizedBox(height: 10),
              for (final i in d.items)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: LuxeSurface(
                    padding: const EdgeInsets.all(12),
                    radius: 16,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${i.name} × ${i.quantity}',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: cs.onSurface,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            LuxeBadge(
                              i.type == 'digital' ? 'Digital' : 'Physical',
                              tone: i.type == 'digital'
                                  ? LuxeTone.blue
                                  : LuxeTone.gold,
                            ),
                            if (i.downloadCount != null)
                              LuxeBadge(
                                'Downloaded: ${i.downloadCount! > 0 ? 'Yes (${i.downloadCount})' : 'No'}',
                                tone: i.downloadCount! > 0
                                    ? LuxeTone.warn
                                    : LuxeTone.muted,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 4),
              _Timeline(item: item, detail: d),
              if (d.shipment != null) ...[
                const SizedBox(height: 10),
                SellerNoteCard(
                  key: const Key('buyerReturnShipment'),
                  tone: LuxeTone.ok,
                  icon: Icons.local_shipping_outlined,
                  title: 'Buyer sent it back',
                  text: [
                    '${d.shipment!.carrier} · ${d.shipment!.trackingNumber}',
                    if (d.shipment!.note != null) d.shipment!.note!,
                  ].join('\n'),
                ),
              ],
              if (d.rejectReason != null) ...[
                const SizedBox(height: 10),
                SellerNoteCard(
                  tone: LuxeTone.bad,
                  icon: Icons.block_rounded,
                  title: 'Your reason',
                  text: d.rejectReason!,
                ),
              ],
              const SizedBox(height: 14),
              if (busy) const LinearProgressIndicator(color: Luxe.goldDeep),
              if (!busy && d.canMarkReceived)
                LuxeButton(
                  key: const Key('markReceived'),
                  label: 'Mark item received',
                  style: LuxeButtonStyle.ghost,
                  height: 52,
                  onPressed: () async {
                    if (await c.followUp(item, 'item_received')) Get.back();
                  },
                ),
              if (!busy && d.canMarkReplacementSent) ...[
                if (d.canMarkReceived) const SizedBox(height: 8),
                LuxeButton(
                  key: const Key('markReplacement'),
                  label: 'Mark replacement sent',
                  style: LuxeButtonStyle.ghost,
                  height: 52,
                  onPressed: () async {
                    if (await c.followUp(item, 'replacement_sent')) Get.back();
                  },
                ),
              ],
            ],
          );
        }),
      ),
    );
  }
}

/// Steps from the data the server already sent: requested, the decision,
/// the follow-up. Nothing is invented.
class _Timeline extends StatelessWidget {
  const _Timeline({required this.item, required this.detail});
  final SellerReturnItem item;
  final SellerReturnDetail detail;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final steps = <(String, String?)>[
      (
        'Requested',
        item.requestedAt == null
            ? null
            : DateFormat('d MMM, h:mm a').format(item.requestedAt!),
      ),
      if (item.isApproved) ('Approved', null),
      if (item.isRejected) ('Rejected', null),
      if (detail.followUp != null)
        (
          detail.followUp == 'item_received'
              ? 'Item received'
              : 'Replacement sent',
          detail.followUpNote,
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Timeline',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: cs.onSurface,
          ),
        ),
        const SizedBox(height: 6),
        for (var i = 0; i < steps.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 10,
                  height: 10,
                  margin: const EdgeInsets.only(top: 4, right: 10),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i == steps.length - 1
                        ? Luxe.gold
                        : cs.outlineVariant,
                  ),
                ),
                Expanded(
                  child: Text(
                    [
                      steps[i].$1,
                      if (steps[i].$2 != null) steps[i].$2!,
                    ].join(' · '),
                    style: TextStyle(fontSize: 13, color: cs.onSurface),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
