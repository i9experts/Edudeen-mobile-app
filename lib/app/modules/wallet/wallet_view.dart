import 'package:book_store_app/app/components/buyer_states.dart';
import 'package:book_store_app/app/components/custom_app_bar_two.dart';
import 'package:book_store_app/app/data/repositories/wallet_repository.dart';
import 'package:book_store_app/core/design/luxe.dart';
import 'package:book_store_app/core/design/luxe_commerce.dart';
import 'package:book_store_app/core/design/luxe_widgets.dart';
import 'package:book_store_app/utils/app_format.dart';
import 'package:book_store_app/utils/money.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Buyer wallet (store credit): balances and movements (GET /api/wallet).
class WalletView extends StatefulWidget {
  const WalletView({super.key, this.repository});
  final WalletRepository? repository;

  @override
  State<WalletView> createState() => _WalletViewState();
}

class _WalletViewState extends State<WalletView> {
  late final WalletRepository _repo = widget.repository ?? WalletRepository();
  WalletSummary? _data;
  final List<WalletTxn> _txns = [];
  bool _failed = false;
  bool _hasMore = false;
  bool _loadingMore = false;
  int _page = 1;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _failed = false);
    try {
      final data = await _repo.fetch();
      if (!mounted) return;
      setState(() {
        _data = data;
        _page = 1;
        _hasMore = data.hasMore;
        _txns
          ..clear()
          ..addAll(data.transactions);
      });
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _more() async {
    if (_loadingMore) return;
    setState(() => _loadingMore = true);
    try {
      final next = await _repo.fetchPage(_page + 1);
      if (!mounted) return;
      setState(() {
        _page++;
        _txns.addAll(next.items);
        _hasMore = next.hasMore;
      });
    } catch (_) {
      // Keep what is shown; the button stays for another try.
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  static String _label(String type) => switch (type) {
        'order_payment' => 'Order payment'.tr,
        'order_refund' => 'Refund'.tr,
        'admin_credit' => 'Credit from Edudeen'.tr,
        'admin_debit' => 'Adjustment'.tr,
        _ => type.replaceAll('_', ' '),
      };

  @override
  Widget build(BuildContext context) {
    final data = _data;
    return Scaffold(
      appBar: CustomAppBarTwo(title: 'My wallet'),
      body: data == null
          ? _failed
              ? BuyerEmpty(
                  icon: Icons.account_balance_wallet_outlined,
                  title: 'Could not load your wallet.'.tr,
                  action: LuxeButton(label: 'Retry'.tr, expand: false, onPressed: _load),
                )
              : const Center(child: CircularProgressIndicator())
          : RefreshIndicator(onRefresh: _load, child: _body(context, data)),
    );
  }

  Widget _body(BuildContext context, WalletSummary data) {
    final cs = Theme.of(context).colorScheme;
    final pkr = data.balances['PKR'] ?? 0;
    final usd = data.balances['USD'] ?? 0;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(gradient: Luxe.heroGradient, borderRadius: BorderRadius.circular(26)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                const Icon(Icons.account_balance_wallet_outlined, color: Luxe.goldLight, size: 20),
                const SizedBox(width: 8),
                Text('Available balance'.tr, style: const TextStyle(color: Luxe.mutedOnDark, fontSize: 13)),
              ]),
              const SizedBox(height: 8),
              Text(Money.format(pkr, 'PKR'), key: const Key('walletBalance'), style: const TextStyle(fontFamily: Luxe.serif, fontSize: 34, fontWeight: FontWeight.w600, color: Colors.white)),
              if (usd > 0) Text(Money.format(usd, 'USD'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Luxe.goldLight)),
              const SizedBox(height: 8),
              Text('Use it at checkout when it covers the whole order.'.tr, style: const TextStyle(color: Luxe.mutedOnDark, fontSize: 12)),
            ],
          ),
        ),
        const SizedBox(height: 22),
        Text('History'.tr, style: TextStyle(fontFamily: Luxe.serif, fontSize: 17, fontWeight: FontWeight.w600, color: cs.onSurface)),
        const SizedBox(height: 10),
        if (_txns.isEmpty)
          LuxeSurface(
            padding: const EdgeInsets.all(24),
            child: Center(child: Text('No wallet activity yet'.tr, style: TextStyle(color: cs.onSurfaceVariant))),
          ),
        for (final t in _txns)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: LuxeSurface(
              radius: 18,
              padding: const EdgeInsets.all(14),
              child: Row(children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(color: Luxe.gold.withValues(alpha: .13), borderRadius: BorderRadius.circular(13)),
                  child: Icon(t.amount >= 0 ? Icons.south_west_rounded : Icons.north_east_rounded, size: 18, color: Luxe.goldDeep),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(_label(t.type), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: cs.onSurface)),
                    if (t.note != null && t.note!.isNotEmpty) Text(t.note!, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                    if (t.createdAt != null) Text(AppFormat.date('d MMM y, h:mm a', t.createdAt!.toLocal()), style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                  ]),
                ),
                const SizedBox(width: 8),
                Text(
                  '${t.amount >= 0 ? '+' : '−'} ${Money.format(t.amount.abs(), t.currency)}',
                  style: TextStyle(fontFamily: Luxe.serif, fontSize: 15, fontWeight: FontWeight.w600, color: t.amount >= 0 ? const Color(0xFF17A07A) : cs.onSurface),
                ),
              ]),
            ),
          ),
        if (_hasMore) LuxeButton(label: 'Load more'.tr, style: LuxeButtonStyle.ghost, loading: _loadingMore, onPressed: _more),
      ],
    );
  }
}
