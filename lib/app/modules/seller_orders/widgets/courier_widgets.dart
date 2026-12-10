import 'package:book_store_app/app/data/repositories/seller_orders_repository.dart';
import 'package:book_store_app/app/modules/seller_orders/models/seller_order_extras.dart';
import 'package:book_store_app/app/modules/seller_orders/widgets/order_detail_widgets.dart';
import 'package:book_store_app/core/design/luxe.dart';
import 'package:book_store_app/core/design/luxe_widgets.dart';
import 'package:book_store_app/shared_prefrences/app_prefrences.dart';
import 'package:book_store_app/utils/toast_util.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

/// "Don't ship yet": the Edudeen team is holding this order.
class OrderHoldCard extends StatelessWidget {
  const OrderHoldCard({super.key, required this.hold});
  final SellerOrderHold hold;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Luxe.gold.withValues(alpha: .12),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Luxe.gold),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.pause_circle_outline_rounded, color: Luxe.goldDeep),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text("On hold by Edudeen. Don't ship it yet.", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: cs.onSurface)),
              if (hold.note != null) ...[
                const SizedBox(height: 4),
                Text(hold.note!, style: TextStyle(fontSize: 13, height: 1.4, color: cs.onSurfaceVariant)),
              ],
            ]),
          ),
        ]),
      ),
    );
  }
}

/// Edudeen's buyer check for a cash-on-delivery order.
class BuyerRiskCard extends StatelessWidget {
  const BuyerRiskCard({super.key, required this.trust});
  final SellerOrderTrust trust;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return DetailCard(
      icon: Icons.verified_user_outlined,
      title: 'Buyer check',
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(spacing: 8, runSpacing: 6, children: [
          LuxeBadge(trust.label, tone: trust.isLow ? LuxeTone.ok : LuxeTone.gold),
          if (trust.phoneVerified) const LuxeBadge('Phone verified', tone: LuxeTone.blue),
        ]),
        for (final reason in trust.reasons)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text('• $reason', style: TextStyle(fontSize: 13, height: 1.35, color: cs.onSurfaceVariant)),
          ),
      ]),
    );
  }
}

/// PostEx parcel: status, airway bill, warehouse drop-off, and what to do
/// after a failed delivery attempt.
class PostexParcelCard extends StatefulWidget {
  const PostexParcelCard({super.key, required this.orderId, required this.shipment, required this.onChanged, this.repository});

  final String orderId;
  final SellerShipment shipment;
  final Future<void> Function() onChanged;
  final SellerOrdersRepository? repository;

  @override
  State<PostexParcelCard> createState() => _PostexParcelCardState();
}

class _PostexParcelCardState extends State<PostexParcelCard> {
  late final SellerOrdersRepository _repo = widget.repository ?? SellerOrdersRepository();
  final _remarks = TextEditingController();
  String? _dropOff;
  String _busy = '';
  String? _error;
  String? _sent;

  @override
  void initState() {
    super.initState();
    if (widget.shipment.waitingForDropOff) {
      _repo.postexDropOff().then((a) {
        if (mounted) setState(() => _dropOff = a);
      });
    }
  }

  @override
  void dispose() {
    _remarks.dispose();
    super.dispose();
  }

  Future<void> _run(String key, Future<void> Function(String storeId) action) async {
    if (_busy.isNotEmpty) return;
    setState(() {
      _busy = key;
      _error = null;
    });
    try {
      final storeId = await AppPreferences.getStoreId();
      if (storeId == null || storeId.isEmpty) throw 'Open your store first.';
      await action(storeId);
    } catch (e) {
      if (mounted) setState(() => _error = e is String ? e : 'Something went wrong. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = '');
    }
  }

  Future<void> _airwayBill() => _run('print', (storeId) async {
        final box = context.findRenderObject() as RenderBox?;
        final origin = box == null ? null : box.localToGlobal(Offset.zero) & box.size;
        final bytes = await _repo.postexAirwayBill(storeId: storeId, orderId: widget.orderId);
        final name = 'postex-${widget.shipment.trackingNumber}.pdf';
        await SharePlus.instance.share(ShareParams(
          files: [XFile.fromData(bytes, mimeType: 'application/pdf')],
          fileNameOverrides: [name],
          sharePositionOrigin: origin,
        ));
      });

  Future<void> _advise(String advice) async {
    final note = _remarks.text.trim();
    if (note.length < 3) {
      setState(() => _error = 'Write a short note for PostEx first.');
      return;
    }
    await _run(advice, (storeId) async {
      await _repo.postexAdvice(storeId: storeId, orderId: widget.orderId, advice: advice, remarks: note);
      if (mounted) setState(() => _sent = advice);
      await widget.onChanged();
    });
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final s = widget.shipment;
    final muted = TextStyle(fontSize: 13, height: 1.4, color: cs.onSurfaceVariant);
    final status = s.cancelled
        ? 'Booking cancelled'
        : (s.lastStatus ?? 'Booked').toLowerCase() == 'booked'
        ? 'Booked, waiting at the Edudeen warehouse'
        : s.lastStatus!;
    final advice = _sent ?? s.advice;
    final ask = s.needsAdvice && _sent == null;

    return DetailCard(
      icon: Icons.local_post_office_outlined,
      title: 'PostEx parcel',
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(status, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: cs.onSurface)),
        const SizedBox(height: 2),
        Text(s.trackingNumber, style: muted),
        if (s.waitingForDropOff) ...[
          const SizedBox(height: 8),
          Text(
            'Stick the airway bill on the parcel and bring it to the Edudeen warehouse${_dropOff == null ? '' : ': $_dropOff'}. PostEx collects it from there.',
            style: muted,
          ),
        ],
        if (!s.cancelled) ...[
          const SizedBox(height: 12),
          LuxeButton(
            label: 'Airway bill (PDF)',
            icon: Icons.print_outlined,
            style: LuxeButtonStyle.ghost,
            loading: _busy == 'print',
            onPressed: _airwayBill,
          ),
        ],
        if (ask) ...[
          const SizedBox(height: 14),
          Text(
            'PostEx could not deliver${s.attemptReason == null ? '' : ': ${s.attemptReason}'}. What should PostEx do?',
            style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: cs.onSurface),
          ),
          const SizedBox(height: 8),
          LuxeField(label: 'Note for PostEx', controller: _remarks, maxLength: 200),
          const SizedBox(height: 10),
          LuxeButton(label: 'Try delivering again', icon: Icons.refresh_rounded, loading: _busy == 'retry', onPressed: () => _advise('retry')),
          const SizedBox(height: 8),
          LuxeButton(
            label: 'Return the parcel',
            icon: Icons.undo_rounded,
            style: LuxeButtonStyle.ghost,
            loading: _busy == 'return',
            onPressed: () => _advise('return'),
          ),
        ],
        if (!ask && advice != null) ...[
          const SizedBox(height: 10),
          Text(
            'PostEx was asked to ${advice == 'retry' ? 'try delivering again' : 'return the parcel'}'
            '${_sent == null && s.adviceRemarks != null ? ' (${s.adviceRemarks})' : ''}.',
            style: muted,
          ),
        ],
        if (_error != null) ...[
          const SizedBox(height: 8),
          Semantics(liveRegion: true, child: Text(_error!, style: TextStyle(fontSize: 13, color: cs.error))),
        ],
      ]),
    );
  }
}

/// Optional courier booking. Shows nothing when Edudeen has no courier set up,
/// so entering your own tracking number stays unchanged.
class CourierBookingCard extends StatefulWidget {
  const CourierBookingCard({super.key, required this.orderId, required this.onBooked, this.repository});

  final String orderId;
  final Future<void> Function() onBooked;
  final SellerOrdersRepository? repository;

  @override
  State<CourierBookingCard> createState() => _CourierBookingCardState();
}

class _CourierBookingCardState extends State<CourierBookingCard> {
  late final SellerOrdersRepository _repo = widget.repository ?? SellerOrdersRepository();
  late final Future<List<({String id, String label})>> _couriers = _repo.listCouriers();
  final _weight = TextEditingController();
  String? _courier;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _weight.dispose();
    super.dispose();
  }

  Future<void> _book(String courier) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final storeId = await AppPreferences.getStoreId();
      if (storeId == null || storeId.isEmpty) throw 'Open your store first.';
      await _repo.bookShipment(
        storeId: storeId,
        orderId: widget.orderId,
        courier: courier,
        // Left empty, the server uses the products' own weights.
        weightKg: double.tryParse(_weight.text.trim()),
      );
      ToastUtil.showToast('Shipment booked');
      await widget.onBooked();
    } catch (e) {
      if (mounted) setState(() => _error = e is String ? e : 'Could not book this shipment.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return FutureBuilder<List<({String id, String label})>>(
      future: _couriers,
      builder: (context, snapshot) {
        final couriers = snapshot.data ?? const <({String id, String label})>[];
        if (couriers.isEmpty) return const SizedBox.shrink();
        final selected = _courier ?? couriers.first.id;
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: DetailCard(
            icon: Icons.add_box_outlined,
            title: 'Book a courier (optional)',
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (couriers.length > 1) ...[
                Wrap(spacing: 8, children: [
                  for (final c in couriers)
                    ChoiceChip(label: Text(c.label), selected: c.id == selected, onSelected: (_) => setState(() => _courier = c.id)),
                ]),
                const SizedBox(height: 10),
              ],
              LuxeField(
                label: 'Weight in kg (optional)',
                controller: _weight,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
              ),
              const SizedBox(height: 10),
              LuxeButton(
                label: couriers.length == 1 ? 'Book with ${couriers.first.label}' : 'Book shipment',
                icon: Icons.local_shipping_outlined,
                loading: _busy,
                onPressed: () => _book(selected),
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Semantics(liveRegion: true, child: Text(_error!, style: TextStyle(fontSize: 13, color: cs.error))),
              ],
              const SizedBox(height: 6),
              Text('Or skip this and add your own tracking number when you mark it shipped.', style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
            ]),
          ),
        );
      },
    );
  }
}
