import 'package:book_store_app/core/design/luxe_form_sheet.dart';
import 'package:book_store_app/app/data/repositories/refund_request_repository.dart';
import 'package:book_store_app/app/data/repositories/order_repository.dart';
import 'package:book_store_app/utils/app_format.dart';
import 'package:book_store_app/app/components/app_image_picker.dart';
import 'package:book_store_app/app/components/buyer_states.dart';
import 'package:book_store_app/app/data/models/refund_request_model.dart';
import 'package:book_store_app/app/data/models/return_reasons.dart';
import 'package:book_store_app/app/modules/myorders/models/order_item_model.dart';
import 'package:book_store_app/app/modules/refund_request/controllers/refund_request_controller.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:book_store_app/app/components/custom_app_bar_two.dart';
import 'package:book_store_app/core/design/luxe.dart';
import 'package:book_store_app/core/design/luxe_commerce.dart';
import 'package:book_store_app/core/design/luxe_widgets.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Returns & refunds (B5): your requests with status + timeline (and the
/// seller's reject reason), then the form. Buyer screen: .tr, RTL-safe.
class RefundRequestView extends StatelessWidget {
  RefundRequestView({super.key});
  final controller = Get.put(RefundRequestController());

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Scaffold(
      appBar: CustomAppBarTwo(title: 'Returns & refunds'),
      body: Obx(() {
        if (c.isLoadingStatuses.value) return const BuyerSkeleton(rows: 3, rowHeight: 100);
        return ListView(padding: const EdgeInsetsDirectional.fromSTEB(20, 4, 20, 40), children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(AppFormat.ltr('#${c.order.orderNumber}'), maxLines: 1, style: TextStyle(fontFamily: Luxe.serif, fontSize: 22, fontWeight: FontWeight.w600, color: Theme.of(context).colorScheme.onSurface)),
          ),
          const SizedBox(height: 8),
          if (c.statusFailed.value) BuyerError(message: 'Could not load your requests.'.tr, onRetry: c.loadExistingRequests),
          for (final r in c.existingRequests) _RequestCard(request: r),
          for (final i in c.itemReturns) _ItemReturnCard(item: i),
          const SizedBox(height: 8),
          if (c.eligibleStores.isEmpty)
            BuyerEmpty(icon: Icons.assignment_return_outlined, title: 'Nothing in this order can be returned now'.tr,
                body: 'Items can be returned or refunded after they are delivered.'.tr)
          else
            const _Form(),
        ]);
      }),
    );
  }
}

String _statusLabel(String s) => switch (s) {
      'pending' || 'requested' => 'Waiting for the seller'.tr,
      'approved' => 'Approved'.tr,
      'rejected' => 'Rejected'.tr,
      'item_received' => 'Item received back'.tr,
      'replacement_sent' => 'Replacement sent'.tr,
      _ => s,
    };

LuxeTone _statusTone(String s) => switch (s) {
      'approved' || 'item_received' || 'replacement_sent' => LuxeTone.ok,
      'rejected' => LuxeTone.bad,
      _ => LuxeTone.warn,
    };

class _RequestCard extends StatelessWidget {
  const _RequestCard({required this.request});
  final RefundRequestModel request;

  @override
  Widget build(BuildContext context) {
    final r = request;
    final cs = Theme.of(context).colorScheme;
    return Container(
      key: Key('refund_${r.id}'),
      margin: const EdgeInsets.only(bottom: 12),
      child: LuxeSurface(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text('Refund request'.tr, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: cs.onSurface))),
            LuxeBadge(_statusLabel(r.status), tone: _statusTone(r.status)),
          ]),
          if (r.fileProblem)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text('Reported broken file. Edudeen decides this refund.'.tr, key: Key('edudeenDecides_${r.id}'), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: cs.onSurfaceVariant)),
            ),
          const SizedBox(height: 6),
          Text(returnReasonLabel(r.reasonCode, r.reason), style: TextStyle(color: cs.onSurface)),
          if ((r.note ?? '').isNotEmpty) Text(r.note!, style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant)),
          if (r.isRejected && (r.resolutionNotes ?? '').isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text('${(r.fileProblem ? 'Edudeen said' : 'Seller said').tr}: ${r.resolutionNotes}', key: const Key('sellerRejectReason'), style: TextStyle(color: cs.error, fontWeight: FontWeight.w600)),
            ),
          _ReturnTracking(
            shipment: r.returnShipment,
            canEdit: r.canAddReturnTracking,
            keyId: r.id,
            onSave: (v) async {
              final ok = await RefundRequestRepository().sendReturnShipment(r.id, carrier: v['carrier']!, trackingNumber: v['tracking']!, note: v['note']);
              if (ok) await Get.find<RefundRequestController>().loadExistingRequests();
              return ok;
            },
          ),
          if (r.history.isNotEmpty) ...[
            const SizedBox(height: 10),
            // Timeline: the real status history only.
            for (final h in r.history)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Container(width: 9, height: 9, margin: const EdgeInsets.only(top: 5), decoration: const BoxDecoration(color: Luxe.gold, shape: BoxShape.circle)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text([
                      _statusLabel('${h['status']}'),
                      if (DateTime.tryParse('${h['at']}') != null) AppFormat.date('d MMM y, h:mm a', DateTime.parse('${h['at']}').toLocal()),
                      if ((h['note'] ?? '').toString().isNotEmpty) '${h['note']}',
                    ].join(' · '), style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                  ),
                ]),
              ),
          ],
        ]),
      ),
    );
  }
}

/// "I sent it back": the carrier and tracking number of the returned parcel.
class _ReturnTracking extends StatelessWidget {
  const _ReturnTracking({required this.shipment, required this.canEdit, required this.keyId, required this.onSave});
  final ReturnShipment? shipment;
  final bool canEdit;
  final String keyId;
  final Future<bool> Function(Map<String, String> values) onSave;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final s = shipment;
    if (s == null && !canEdit) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (s != null)
          Text('${'Sent back via'.tr} ${s.carrier} · ${AppFormat.ltr(s.trackingNumber)}', key: Key('returnShipment_$keyId'), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: cs.onSurface)),
        if (s == null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text('Approved. Send the item back, then add the carrier and tracking number so the seller can look for it.'.tr, style: TextStyle(fontSize: 12.5, height: 1.4, color: cs.onSurfaceVariant)),
          ),
        if (canEdit)
          LuxeButton(
            key: Key('addReturnTracking_$keyId'),
            label: (s == null ? 'I sent it back' : 'Change tracking').tr,
            icon: Icons.local_shipping_outlined,
            style: LuxeButtonStyle.ghost,
            height: 44,
            onPressed: () => LuxeFormSheet.show(
              title: 'Return tracking',
              submitLabel: 'Save',
              fields: const [
                FormSheetField(id: 'carrier', label: 'Carrier (TCS, Leopards, PostEx...)', minLength: 1, maxLength: 60),
                FormSheetField(id: 'tracking', label: 'Tracking number', minLength: 1, maxLength: 60),
                FormSheetField(id: 'note', label: 'Note (optional)', maxLength: 300),
              ],
              onSubmit: onSave,
            ),
          ),
      ]),
    );
  }
}

class _ItemReturnCard extends StatelessWidget {
  const _ItemReturnCard({required this.item});
  final OrderItem item;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: LuxeSurface(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(item.name, style: TextStyle(fontWeight: FontWeight.w600, color: cs.onSurface)),
          const SizedBox(height: 6),
          LuxeBadge('${'Return'.tr}: ${_statusLabel(item.returnStatus)}', tone: _statusTone(item.returnStatus)),
          if (item.returnStatus == 'rejected' && (item.returnRejectReason ?? '').isNotEmpty)
            Padding(padding: const EdgeInsets.only(top: 6), child: Text('${'Seller said'.tr}: ${item.returnRejectReason}', style: TextStyle(color: cs.error))),
          if (item.returnStatus == 'approved' && item.type != 'digital')
            _ReturnTracking(
              shipment: item.returnShipment,
              canEdit: item.canAddReturnTracking,
              keyId: item.itemId,
              onSave: (v) async {
                final c = Get.find<RefundRequestController>();
                final ok = await OrderRepository().sendReturnShipment(orderId: c.order.orderId, storeId: item.storeId, itemId: item.itemId, carrier: v['carrier']!, trackingNumber: v['tracking']!, note: v['note']);
                if (ok) await c.reloadOrder();
                return ok;
              },
            ),
        ]),
      ),
    );
  }
}

class _Form extends GetView<RefundRequestController> {
  const _Form();

  InputDecoration _deco(BuildContext context, String label, {String? error}) {
    final cs = Theme.of(context).colorScheme;
    OutlineInputBorder b(Color c) => OutlineInputBorder(borderRadius: BorderRadius.circular(17), borderSide: BorderSide(color: c));
    return InputDecoration(
      labelText: label,
      errorText: error,
      filled: true,
      fillColor: cs.surface,
      border: b(cs.outlineVariant),
      enabledBorder: b(cs.outlineVariant),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(17), borderSide: const BorderSide(color: Luxe.gold, width: 1.6)),
      floatingLabelStyle: const TextStyle(color: Luxe.goldDeep, fontWeight: FontWeight.w600),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = Get.find<RefundRequestController>();
    final cs = Theme.of(context).colorScheme;
    return Obx(() => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Report a problem'.tr, style: TextStyle(fontFamily: Luxe.serif, fontSize: 17, fontWeight: FontWeight.w600, color: cs.onSurface)),
          if (c.eligibleStores.length > 1) ...[
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: c.selectedStore.value?.sellerOrderId,
              decoration: _deco(context, 'Seller'.tr),
              items: [for (final s in c.eligibleStores) DropdownMenuItem(value: s.sellerOrderId, child: Text(s.sellerName ?? s.storeId))],
              onChanged: (v) => c.selectStore(c.eligibleStores.firstWhere((s) => s.sellerOrderId == v)),
            ),
          ],
          const SizedBox(height: 10),
          LuxeSurface(
            child: Column(children: [
              for (final i in c.returnableItems)
                CheckboxListTile(
                  key: Key('returnItem_${i.itemId}'),
                  activeColor: Luxe.gold,
                  checkColor: Luxe.onGold,
                  value: c.selectedItemIds.contains(i.itemId),
                  onChanged: c.isWaitingForFix(i) ? null : (_) => c.toggleItem(i.itemId),
                  title: Text(i.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(_itemSubtitle(c, i)),
                ),
            ]),
          ),
          if (c.errors['items'] != null) Padding(padding: const EdgeInsets.only(top: 4), child: Text(c.errors['items']!, style: TextStyle(color: cs.error))),
          if (c.canSendBack) ...[
            const SizedBox(height: 12),
            KeyedSubtree(
              key: const Key('returnKind'),
              child: LuxeSegmented(
                items: ['Return the item'.tr, 'Refund only'.tr],
                index: c.kind.value == 'refund' ? 1 : 0,
                onChanged: (i) => c.kind.value = i == 1 ? 'refund' : 'return',
              ),
            ),
          ],
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            key: const Key('returnReason'),
            initialValue: c.reasonCode.value,
            isExpanded: true,
            decoration: _deco(context, '${'Reason'.tr} *', error: c.errors['reason']),
            items: [for (final r in c.reasons) DropdownMenuItem(value: r.$1, child: Text(r.$2.tr))],
            onChanged: (v) {
              c.reasonCode.value = v;
              c.errors.remove('reason');
            },
          ),
          const SizedBox(height: 14),
          TextField(
            key: const Key('returnNote'),
            controller: c.noteController,
            minLines: 3,
            maxLines: 6,
            maxLength: ReturnRules.noteMax,
            onChanged: (_) => c.errors.remove('note'),
            cursorColor: Luxe.gold,
            decoration: _deco(context, '${'Describe the problem'.tr} *', error: c.errors['note']).copyWith(helperText: '${ReturnRules.noteMin}-${ReturnRules.noteMax} ${'characters'.tr}'),
          ),
          if (!c.selectionIsDigital) ...[
            const SizedBox(height: 6),
            Text('${'Photos'.tr} (${c.photos.length}/${ReturnRules.maxPhotos})', style: TextStyle(fontWeight: FontWeight.w600, color: cs.onSurface)),
            const SizedBox(height: 8),
            Wrap(spacing: 10, runSpacing: 10, children: [
              for (final p in c.photos)
                Stack(clipBehavior: Clip.none, children: [
                  ClipRRect(borderRadius: BorderRadius.circular(16), child: CachedNetworkImage(imageUrl: p, width: 80, memCacheWidth: 240, height: 80, fit: BoxFit.cover)),
                  PositionedDirectional(
                    top: -10,
                    end: -10,
                    child: Semantics(
                      button: true,
                      label: 'Remove'.tr,
                      child: GestureDetector(
                        onTap: () => c.photos.remove(p),
                        behavior: HitTestBehavior.opaque,
                        child: SizedBox(width: 44, height: 44, child: Center(child: Container(padding: const EdgeInsets.all(4), decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle), child: const Icon(Icons.close, size: 14, color: Colors.white)))),
                      ),
                    ),
                  ),
                ]),
              if (c.photos.length < ReturnRules.maxPhotos)
                InkWell(
                  key: const Key('addReturnPhoto'),
                  borderRadius: BorderRadius.circular(16),
                  onTap: c.uploading.value ? null : () => AppImagePicker.show(onPicked: c.addPhoto),
                  child: Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(color: cs.surface, border: Border.all(color: Luxe.gold.withValues(alpha: .7), width: 1.4), borderRadius: BorderRadius.circular(16)),
                    child: c.uploading.value ? const Padding(padding: EdgeInsets.all(26), child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.add_a_photo_outlined, color: Luxe.goldDeep),
                  ),
                ),
            ]),
          ],
          const SizedBox(height: 20),
          LuxeButton(
            key: const Key('returnSubmit'),
            label: (c.kind.value == 'return' && c.canSendBack ? 'Send return request' : 'Send refund request').tr,
            loading: c.isLoading.value,
            onPressed: c.isLoading.value || c.uploading.value ? null : c.submit,
          ),
        ]));
  }
}

String _itemSubtitle(RefundRequestController c, OrderItem i) {
  final kind = i.type == 'digital' ? 'Digital'.tr : 'Physical'.tr;
  final o = c.fileOptionFor(i);
  if (o == null) return kind;
  if (!o.eligible && o.availableAt != null) {
    return '$kind · ${'The seller can still fix this file. You can ask for a refund from'.tr} ${AppFormat.date('d MMM', o.availableAt!)}';
  }
  return '$kind · ${'Reported broken file. Edudeen decides this refund.'.tr}';
}
