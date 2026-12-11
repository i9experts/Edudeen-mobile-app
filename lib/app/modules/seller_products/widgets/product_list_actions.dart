import 'dart:async';

import 'package:book_store_app/app/components/skeleton.dart';
import 'package:book_store_app/app/data/models/finance/earnings_models.dart';
import 'package:book_store_app/app/data/repositories/seller_finance_repository.dart';
import 'package:book_store_app/app/modules/seller/utils/store_currency.dart';
import 'package:book_store_app/shared_prefrences/app_prefrences.dart';
import 'package:book_store_app/utils/money.dart';
import 'package:book_store_app/app/modules/seller_products/controllers/seller_products_controller.dart';
import 'package:book_store_app/app/modules/seller/widgets/seller_sheet.dart';
import 'package:book_store_app/core/design/luxe.dart';
import 'package:book_store_app/core/design/luxe_commerce.dart';
import 'package:book_store_app/core/design/luxe_seller.dart';
import 'package:book_store_app/core/design/luxe_widgets.dart';
import 'package:book_store_app/core/design/luxe_filter.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

// Products list (docs Part B 6.3; checklist #11). English only.

/// Status tabs with the server's counts.
class ProductsTabsBar extends StatelessWidget {
  const ProductsTabsBar({super.key, required this.controller});
  final SellerProductsController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final selected = controller.selectedTab.value;
      final counts = {for (final t in ProductsTab.values) t: controller.countForTab(t)};
      return LuxeFilterBar<ProductsTab>(
        title: 'Filter products',
        noun: 'products',
        values: ProductsTab.values,
        selected: selected,
        labelOf: (t) => t.label,
        countOf: (t) => counts[t],
        keyOf: (t) => Key('ptab_${t.name}'),
        onSelected: controller.setTab,
      );
    });
  }
}

/// Bulk bar while products are selected (long-press a card).
class ProductsSelectionBar extends StatelessWidget {
  const ProductsSelectionBar({super.key, required this.controller});
  final SellerProductsController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (!controller.selecting) return const SizedBox.shrink();
      final ids = controller.selectedIds.toList();
      final busy = ids.any(controller.busyIds.contains);
      final cs = Theme.of(context).colorScheme;
      return Container(
        decoration: BoxDecoration(color: cs.surface, border: Border(top: BorderSide(color: cs.outlineVariant.withValues(alpha: .7)))),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 12, 8),
            child: Row(children: [
              Semantics(
                button: true,
                label: 'Clear selection',
                child: GestureDetector(
                  onTap: controller.clearSelection,
                  behavior: HitTestBehavior.opaque,
                  child: SizedBox(width: 48, height: 48, child: Icon(Icons.close_rounded, color: cs.onSurface)),
                ),
              ),
              Expanded(child: Text('${ids.length} selected', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: cs.onSurface))),
              LuxeButton(label: 'Activate', expand: false, height: 44, style: LuxeButtonStyle.ghost, onPressed: busy ? null : () => _run(context, ids, true)),
              const SizedBox(width: 8),
              LuxeButton(label: 'Deactivate', expand: false, height: 44, style: LuxeButtonStyle.ink, onPressed: busy ? null : () => _run(context, ids, false)),
            ]),
          ),
        ),
      );
    });
  }

  Future<void> _run(BuildContext context, List<String> ids, bool active) async {
    final skipped = await controller.setActive(ids, active: active);
    if (skipped.isNotEmpty) await showSkipped(skipped);
  }
}

/// The server's per-product reasons for anything it did not change.
Future<void> showSkipped(List<String> skipped) => Get.dialog(AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Text('${skipped.length} not changed', style: const TextStyle(fontFamily: Luxe.serif, fontWeight: FontWeight.w600)),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [for (final s in skipped) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(s))],
        ),
      ),
      actions: [LuxeButton(label: 'OK', expand: false, height: 44, onPressed: () => Get.back())],
    ));

/// Inline price / stock edit (validated before the call).
class InlineEditSheet extends StatefulWidget {
  const InlineEditSheet({
    super.key,
    required this.title,
    required this.initial,
    required this.isPrice,
    required this.validate,
    required this.save,
  });

  final String title;
  final String initial;
  final bool isPrice;
  final String? Function(String) validate;
  final Future<bool> Function(String) save;

  static Future<void> price(SellerProductsController c, SellerProduct p) => showSellerSheet(
        InlineEditSheet(
          title: 'Price',
          initial: p.price % 1 == 0 ? p.price.toInt().toString() : p.price.toString(),
          isPrice: true,
          validate: SellerProductsController.validatePrice,
          save: (v) => c.setPrice(p, v),
        ),
      );

  static Future<void> stock(SellerProductsController c, SellerProduct p) => showSellerSheet(
        InlineEditSheet(
          title: 'Stock',
          initial: p.stock?.toString() ?? '',
          isPrice: false,
          validate: SellerProductsController.validateStock,
          save: (v) => c.setStock(p, v),
        ),
      );

  @override
  State<InlineEditSheet> createState() => _InlineEditSheetState();
}

class _InlineEditSheetState extends State<InlineEditSheet> {
  late final TextEditingController _c = TextEditingController(text: widget.initial);
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final err = widget.validate(_c.text);
    setState(() => _error = err);
    if (err != null) return;
    setState(() => _busy = true);
    final ok = await widget.save(_c.text);
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) Get.back();
  }

  @override
  Widget build(BuildContext context) {
    final symbol = StoreCurrency.symbol;
    return SellerSheetFrame(
      title: 'Edit ${widget.title.toLowerCase()}',
      children: [
        LuxeField(
          key: const Key('inlineEditField'),
          label: widget.isPrice && symbol.isNotEmpty ? '${widget.title} ($symbol)' : widget.title,
          controller: _c,
          keyboardType: TextInputType.numberWithOptions(decimal: widget.isPrice),
          errorText: _error,
        ),
        const SizedBox(height: 16),
        LuxeButton(label: 'Save', loading: _busy, height: 52, onPressed: _busy ? null : _submit),
      ],
    );
  }
}

/// Raw-status label for the card (null = use the stock-based badge).
(String, LuxeTone)? rawStatusLabel(SellerProduct p) {
  if (p.pausedByPlan) return ('Paused – plan ended', LuxeTone.bad);
  return switch (p.rawStatus) {
    'pending_review' => ('In review', LuxeTone.warn),
    'rejected' => ('Needs changes', LuxeTone.bad),
    'inactive' => ('Inactive', LuxeTone.muted),
    _ => null,
  };
}

/// Premium offer for one product (docs 2.5): members get [percent] % off,
/// 1-50. "Your earnings" is the server's fee estimate (GET finance/:storeId/
/// fee-estimate) for the normal price and, with `premiumPercent`, at the
/// member price (backend fix #5); the app does no money maths.
class PremiumOfferSheet extends StatefulWidget {
  const PremiumOfferSheet({super.key, required this.controller, required this.product, this.finance});
  final SellerProductsController controller;
  final SellerProduct product;
  final SellerFinanceRepository? finance;

  static Future<void> open(SellerProductsController c, SellerProduct p) => Get.bottomSheet(
        PremiumOfferSheet(controller: c, product: p),
        isScrollControlled: true,
        backgroundColor: Get.theme.colorScheme.surface,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      );

  @override
  State<PremiumOfferSheet> createState() => _PremiumOfferSheetState();
}

class _PremiumOfferSheetState extends State<PremiumOfferSheet> {
  late final TextEditingController _c = TextEditingController(text: widget.product.premiumPercent?.toString() ?? '');
  String? _error;
  bool _busy = false;
  FeeEstimate? _estimate;
  bool _estimateFailed = false;
  Timer? _debounce;
  int _request = 0;

  @override
  void initState() {
    super.initState();
    _c.addListener(_percentChanged);
    _loadEstimate();
  }

  /// The typed percent when it is valid (1-50), else null.
  int? get _validPercent =>
      SellerProductsController.validatePremium(_c.text) == null ? int.tryParse(_c.text.trim()) : null;

  void _percentChanged() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), _loadEstimate);
  }

  Future<void> _loadEstimate() async {
    final request = ++_request;
    setState(() => _estimateFailed = false);
    try {
      final storeId = await AppPreferences.getStoreId() ?? '';
      final e = await (widget.finance ?? SellerFinanceRepository()).getFeeEstimate(storeId,
          price: widget.product.price, type: widget.product.isPhysical ? 'physical' : 'digital', premiumPercent: _validPercent);
      if (mounted && request == _request) setState(() => _estimate = e);
    } catch (_) {
      if (mounted && request == _request) setState(() => _estimateFailed = true);
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _c.removeListener(_percentChanged);
    _c.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final err = SellerProductsController.validatePremium(_c.text);
    setState(() => _error = err);
    if (err != null) return;
    setState(() => _busy = true);
    final skipped = await widget.controller.setOffer([widget.product.id], 'premium_on', percent: int.parse(_c.text.trim()));
    if (!mounted) return;
    setState(() => _busy = false);
    Get.back();
    if (skipped.isNotEmpty) await showSkipped(skipped);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final small = TextStyle(fontSize: 12, height: 1.4, color: cs.onSurfaceVariant);
    final e = _estimate;
    return SellerSheetFrame(
      title: 'Premium offer',
      subtitle: 'Edudeen Premium members get this discount on top of the platform\'s member discount. '
          'A product is in Premium or in a platform sale, not both.',
      children: [
        if (widget.product.inPlatformSale) ...[
          const SellerNoteCard(tone: LuxeTone.bad, icon: Icons.sell_outlined, text: 'This product is in a platform sale.'),
          const SizedBox(height: 12),
        ],
        LuxeField(
          key: const Key('premiumPercent'),
          label: 'Member discount (%, 1 to 50)',
          controller: _c,
          keyboardType: TextInputType.number,
          errorText: _error,
        ),
        const SizedBox(height: 12),
        LuxeSurface(
          padding: const EdgeInsets.all(14),
          child: e != null
              ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Your earnings', style: TextStyle(fontFamily: Luxe.serif, fontSize: 16, fontWeight: FontWeight.w600, color: cs.onSurface)),
                  const SizedBox(height: 4),
                  Text('At ${Money.format(e.price, e.currency)}: platform fee ${Money.format(e.fee, e.currency)}, '
                      'you get ${Money.format(e.net, e.currency)}.',
                      key: const Key('earningsLine')),
                  if (e.reason != null) Text(e.reason!, style: small),
                  if (e.premium != null) ...[
                    const SizedBox(height: 6),
                    Text(
                        'Members pay ${Money.format(e.premium!.memberPrice, e.currency)}'
                        '${e.premium!.platformFunded > 0 ? ' (Edudeen adds ${Money.format(e.premium!.platformFunded, e.currency)})' : ''}: '
                        'platform fee ${Money.format(e.premium!.fee, e.currency)}, you get ${Money.format(e.premium!.net, e.currency)}.',
                        key: const Key('memberEarningsLine')),
                  ] else if (e.premiumAsked) ...[
                    const SizedBox(height: 6),
                    Text('Members would not pay less than the normal price here, so no member price applies.',
                        key: const Key('memberEarningsLine'), style: small),
                  ],
                  const SizedBox(height: 4),
                  Text('Member orders are paid at the member price; each order shows what you earn.', style: small),
                ])
              : _estimateFailed
                  ? Row(children: [
                      const Expanded(child: Text('Could not load your earnings.')),
                      LuxeButton(label: 'Retry', style: LuxeButtonStyle.ghost, expand: false, height: 44, onPressed: _loadEstimate),
                    ])
                  : const Skeleton(height: 48, width: double.infinity, cornerRadius: 12),
        ),
        const SizedBox(height: 16),
        LuxeButton(key: const Key('savePremium'), label: 'Save', loading: _busy, height: 52, onPressed: _busy ? null : _save),
      ],
    );
  }
}
