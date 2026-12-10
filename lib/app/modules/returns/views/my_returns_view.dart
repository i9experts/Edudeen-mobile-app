import 'package:book_store_app/app/components/buyer_states.dart';
import 'package:book_store_app/app/components/common_image_view.dart';
import 'package:book_store_app/app/components/custom_app_bar_two.dart';
import 'package:book_store_app/app/data/models/refund_request_model.dart';
import 'package:book_store_app/app/data/repositories/order_repository.dart';
import 'package:book_store_app/app/data/repositories/refund_request_repository.dart';
import 'package:book_store_app/app/modules/myorders/models/my_order_model.dart';
import 'package:book_store_app/app/modules/myorders/models/order_item_model.dart';
import 'package:book_store_app/core/design/luxe.dart';
import 'package:book_store_app/core/design/luxe_widgets.dart';
import 'package:book_store_app/utils/app_format.dart';
import 'package:book_store_app/utils/money.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

typedef _Returns = ({List<RefundRequestModel> requests, Map<String, OrderModel> orders});

/// Every return / refund request the buyer has made, with where it stands.
class MyReturnsView extends StatefulWidget {
  const MyReturnsView({super.key, this.refunds, this.orders});

  final RefundRequestRepository? refunds;
  final OrderRepository? orders;

  @override
  State<MyReturnsView> createState() => _MyReturnsViewState();
}

class _MyReturnsViewState extends State<MyReturnsView> {
  late final RefundRequestRepository _refunds = widget.refunds ?? RefundRequestRepository();
  late final OrderRepository _orders = widget.orders ?? OrderRepository();
  late Future<_Returns> _data = _load();

  Future<_Returns> _load() async {
    final requests = await _refunds.listMine();
    // Order numbers and item pictures are a nicety: without them the cards
    // still show every request.
    var orders = <String, OrderModel>{};
    if (requests.isNotEmpty) {
      try {
        orders = {for (final o in await _orders.getMyOrders(limit: 100)) o.orderId: o};
      } catch (e) {
        debugPrint('MyReturnsView: orders lookup failed: $e');
      }
    }
    return (requests: requests, orders: orders);
  }

  Future<void> _reload() async {
    final next = _load();
    setState(() => _data = next);
    try {
      await next;
    } catch (_) {
      // Shown by the FutureBuilder.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CustomAppBarTwo(title: 'Returns & refunds'.tr),
      body: FutureBuilder<_Returns>(
        future: _data,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Padding(padding: EdgeInsets.all(20), child: BuyerSkeleton(rows: 4, rowHeight: 120));
          }
          final data = snapshot.data;
          if (snapshot.hasError || data == null) {
            return BuyerError(message: 'Could not load your returns.'.tr, onRetry: _reload);
          }
          if (data.requests.isEmpty) {
            return BuyerEmpty(
              icon: Icons.assignment_return_outlined,
              title: 'No return requests'.tr,
              body: 'To return an item, open a delivered order and request a return.'.tr,
            );
          }
          return RefreshIndicator(
            onRefresh: _reload,
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 20, 32),
              itemCount: data.requests.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (_, i) {
                final request = data.requests[i];
                return _ReturnCard(request: request, order: data.orders[request.orderId]);
              },
            ),
          );
        },
      ),
    );
  }
}

(String, LuxeTone) _statusOf(String status) => switch (status) {
  'approved' => ('Approved'.tr, LuxeTone.ok),
  'rejected' => ('Declined'.tr, LuxeTone.blue),
  _ => ('Under review'.tr, LuxeTone.gold),
};

String _stepLabel(String status) => switch (status) {
  'pending' => 'Request sent'.tr,
  'approved' => 'Approved'.tr,
  'rejected' => 'Declined'.tr,
  'item_received' => 'Item received by seller'.tr,
  'replacement_sent' => 'Replacement sent'.tr,
  _ => status.replaceAll('_', ' '),
};

String _date(Object? value) {
  final date = value is DateTime ? value : DateTime.tryParse('${value ?? ''}');
  return date == null ? '' : AppFormat.date('d MMM y', date.toLocal());
}

class _ReturnCard extends StatelessWidget {
  const _ReturnCard({required this.request, required this.order});

  final RefundRequestModel request;
  final OrderModel? order;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final muted = TextStyle(fontSize: 12, color: cs.onSurfaceVariant);
    final (label, tone) = _statusOf(request.status);
    final List<OrderItem> items =
        order?.allItems.where((i) => request.itemIds.contains(i.itemId)).toList() ?? const [];
    final number = order?.orderNumber ?? '';
    final amount = request.buyerRefundAmount;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: .7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  number.isEmpty ? 'Return request'.tr : number,
                  style: TextStyle(fontFamily: Luxe.serif, fontSize: 16, fontWeight: FontWeight.w600, color: cs.onSurface),
                ),
              ),
              LuxeBadge(label, tone: tone),
            ],
          ),
          const SizedBox(height: 2),
          Text(_date(request.createdAt), style: muted),
          for (final item in items)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: CommonImageView(url: item.image, width: 40, height: 52, fit: BoxFit.cover),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(item.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: cs.onSurface)),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 10),
          Text(request.reason, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: cs.onSurface)),
          if ((request.note ?? '').isNotEmpty) Text(request.note!, style: muted),
          if (request.isApproved && amount != null) ...[
            const SizedBox(height: 8),
            Text(
              'Refund: @amount'.trParams({'amount': Money.format(amount, request.buyerRefundCurrency ?? 'PKR')}),
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: cs.onSurface),
            ),
          ],
          if ((request.resolutionNotes ?? '').isNotEmpty) ...[
            const SizedBox(height: 8),
            Text('Reply: @note'.trParams({'note': request.resolutionNotes!}), style: muted),
          ],
          if (request.history.length > 1) ...[
            Divider(height: 20, color: cs.outlineVariant.withValues(alpha: .6)),
            for (final step in request.history)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: [
                    const Icon(Icons.circle, size: 7, color: Luxe.gold),
                    const SizedBox(width: 8),
                    Expanded(child: Text(_stepLabel('${step['status'] ?? ''}'), style: TextStyle(fontSize: 12.5, color: cs.onSurface))),
                    Text(_date(step['at']), style: muted),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}
