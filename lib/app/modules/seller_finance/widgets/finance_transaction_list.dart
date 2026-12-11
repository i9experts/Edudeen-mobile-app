import 'package:book_store_app/app/data/models/finance/finance_transaction_model.dart';
import 'package:book_store_app/app/modules/seller_finance/controllers/seller_finance_controller.dart';
import 'package:book_store_app/core/design/luxe.dart';
import 'package:book_store_app/core/design/luxe_commerce.dart';
import 'package:book_store_app/core/design/luxe_widgets.dart';
import 'package:book_store_app/core/design/luxe_filter.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

extension _TransactionTypeVisuals on FinanceTransactionType {
  IconData get icon {
    switch (this) {
      case FinanceTransactionType.sale:
        return Icons.arrow_downward_rounded;
      case FinanceTransactionType.payout:
        return Icons.arrow_upward_rounded;
      case FinanceTransactionType.fee:
        return Icons.percent_rounded;
      case FinanceTransactionType.refund:
        return Icons.keyboard_return_rounded;
      case FinanceTransactionType.adjustment:
        return Icons.sync_alt_rounded;
    }
  }

  Color get color {
    switch (this) {
      case FinanceTransactionType.sale:
        return const Color(0xFF16A34A);
      case FinanceTransactionType.payout:
        return const Color(0xFF1F5A9C);
      case FinanceTransactionType.fee:
        return const Color(0xFFE39B2D);
      case FinanceTransactionType.refund:
        return const Color(0xFFDC2626);
      case FinanceTransactionType.adjustment:
        return const Color(0xFF7C3AED);
    }
  }

  Color get bgColor {
    switch (this) {
      case FinanceTransactionType.sale:
        return const Color(0x2117A07A);
      case FinanceTransactionType.payout:
        return const Color(0xFFDBEAFE);
      case FinanceTransactionType.fee:
        return const Color(0x29E39B2D);
      case FinanceTransactionType.refund:
        return const Color(0x1FDE4560);
      case FinanceTransactionType.adjustment:
        return const Color(0x241F5A9C);
    }
  }
}

class FinanceTransactionList extends StatelessWidget {
  final SellerFinanceController controller;
  const FinanceTransactionList({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionHeader(controller: controller),
          const SizedBox(height: 4),
          _FilterChips(controller: controller),
          const SizedBox(height: 8),
          Obx(() {
            if (controller.isLoadingTransactions.value) {
              return const Padding(padding: EdgeInsets.symmetric(vertical: 30), child: Center(child: CircularProgressIndicator(strokeWidth: 2, color: Luxe.goldDeep)));
            }
            final list = controller.transactions;
            if (list.isEmpty) {
              return LuxeSurface(
                padding: const EdgeInsets.all(24),
                child: Center(
                  child: Column(children: [
                    Icon(Icons.receipt_long_outlined, size: 36, color: cs.onSurfaceVariant),
                    const SizedBox(height: 8),
                    Text('No transactions found', style: TextStyle(fontSize: 14, color: cs.onSurfaceVariant)),
                  ]),
                ),
              );
            }
            return Column(
              children: [
                ...List.generate(list.length, (i) => _TransactionCard(tx: list[i])),
                if (controller.hasMoreTransactions)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: controller.isLoadingMoreTransactions.value
                        ? const Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Luxe.goldDeep)))
                        : LuxeButton(label: 'Load more', style: LuxeButtonStyle.ghost, height: 48, onPressed: controller.loadMoreTransactions),
                  ),
              ],
            );
          }),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final SellerFinanceController controller;
  const _SectionHeader({required this.controller});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      children: [
        Expanded(child: Text('Transactions', style: TextStyle(fontFamily: Luxe.serif, fontSize: 17, fontWeight: FontWeight.w600, color: cs.onSurface))),
        Obx(() => LuxeButton(
              label: 'Export',
              icon: Icons.download_rounded,
              expand: false,
              height: 44,
              style: LuxeButtonStyle.ghost,
              loading: controller.isExportingTransactions.value,
              onPressed: controller.isExportingTransactions.value ? null : controller.exportTransactions,
            )),
      ],
    );
  }
}

class _FilterChips extends StatelessWidget {
  final SellerFinanceController controller;
  const _FilterChips({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final filters = controller.filters.toList();
      final active = controller.activeFilter.value;
      return LuxeFilterBar<String>(
        title: 'Filter transactions',
        values: filters,
        selected: active,
        labelOf: (f) => f,
        padding: const EdgeInsets.symmetric(vertical: 8),
        onSelected: controller.setFilter,
      );
    });
  }
}

class _TransactionCard extends StatelessWidget {
  final FinanceTransactionModel tx;
  const _TransactionCard({required this.tx});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: LuxeSurface(
        radius: 18,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(color: tx.type.bgColor, borderRadius: BorderRadius.circular(14)),
              child: Icon(tx.type.icon, size: 18, color: tx.type.color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tx.description, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: cs.onSurface)),
                  const SizedBox(height: 4),
                  Wrap(spacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
                    _TypePill(type: tx.type),
                    Text(DateFormat('MMM d').format(tx.createdAt), style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                  ]),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(tx.formattedAmount, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: tx.isCredit ? const Color(0xFF17A07A) : const Color(0xFFDE4560))),
                const SizedBox(height: 3),
                Text(tx.formattedBalanceAfter, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TypePill extends StatelessWidget {
  final FinanceTransactionType type;
  const _TypePill({required this.type});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(color: type.bgColor, borderRadius: BorderRadius.circular(99)),
        child: Text(type.label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: type.color)),
      );
}
