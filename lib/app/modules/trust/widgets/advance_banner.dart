import 'package:book_store_app/app/data/repositories/trust_repository.dart';
import 'package:book_store_app/app/modules/trust/views/advance_payment_view.dart';
import 'package:book_store_app/core/design/luxe.dart';
import 'package:book_store_app/utils/money.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// "Pay your advance" strip for one cash-on-delivery order. Shows nothing
/// when the order has none (most orders) or it cannot be read.
class AdvanceBanner extends StatefulWidget {
  const AdvanceBanner({super.key, required this.orderId, this.repository});

  final String orderId;
  final TrustRepository? repository;

  @override
  State<AdvanceBanner> createState() => _AdvanceBannerState();
}

class _AdvanceBannerState extends State<AdvanceBanner> {
  late final TrustRepository _repository = widget.repository ?? TrustRepository();
  CodAdvance? _advance;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(AdvanceBanner old) {
    super.didUpdateWidget(old);
    if (old.orderId != widget.orderId) {
      _advance = null;
      _load();
    }
  }

  Future<void> _load() async {
    final id = widget.orderId;
    try {
      final advance = await _repository.advance(id);
      if (mounted && id == widget.orderId) setState(() => _advance = advance);
    } on TrustException {
      // Nothing to show.
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = _advance;
    if (a == null || (a.status != 'requested' && a.status != 'proof_submitted')) return const SizedBox.shrink();
    final cs = Theme.of(context).colorScheme;
    final pay = a.canPay;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Semantics(
        button: true,
        child: GestureDetector(
          key: Key('advanceBanner_${a.orderId}'),
          behavior: HitTestBehavior.opaque,
          onTap: () async {
            await Get.to(() => AdvancePaymentView(orderId: a.orderId, repository: _repository));
            _load();
          },
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Luxe.gold.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Luxe.gold.withValues(alpha: .45)),
            ),
            child: Row(
              children: [
                Icon(pay ? Icons.account_balance_wallet_outlined : Icons.hourglass_top_rounded, color: Luxe.goldDeep),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    pay ? '${'Pay your advance'.tr}: ${Money.format(a.amount, a.currency)}' : 'Your advance is being checked'.tr,
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: cs.onSurface),
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: cs.onSurfaceVariant),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
