import 'dart:io';

import 'package:book_store_app/app/components/app_image_picker.dart';
import 'package:book_store_app/app/components/custom_app_bar_two.dart';
import 'package:book_store_app/app/data/repositories/trust_repository.dart';
import 'package:book_store_app/app/modules/manual_transfer/widgets/bank_detail_card.dart';
import 'package:book_store_app/app/modules/manual_transfer/widgets/proof_upload_tile.dart';
import 'package:book_store_app/config/app_config.dart';
import 'package:book_store_app/core/design/luxe.dart';
import 'package:book_store_app/core/design/luxe_commerce.dart';
import 'package:book_store_app/core/design/luxe_widgets.dart';
import 'package:book_store_app/utils/app_format.dart';
import 'package:book_store_app/utils/money.dart';
import 'package:book_store_app/utils/toast_util.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

/// Pay the online advance of a cash-on-delivery order by bank transfer and
/// send the receipt. Other ways to pay open on the website.
class AdvancePaymentView extends StatefulWidget {
  const AdvancePaymentView({super.key, required this.orderId, this.repository});

  final String orderId;
  final TrustRepository? repository;

  @override
  State<AdvancePaymentView> createState() => _AdvancePaymentViewState();
}

class _AdvancePaymentViewState extends State<AdvancePaymentView> {
  late final TrustRepository _repository = widget.repository ?? TrustRepository();
  final _reference = TextEditingController();
  CodAdvance? _advance;
  File? _receipt;
  String? _error;
  bool _loading = true;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _reference.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final advance = await _repository.advance(widget.orderId);
      if (mounted) setState(() => _advance = advance);
    } on TrustException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _pickReceipt() {
    AppImagePicker.show(
      title: 'Upload Payment Proof',
      canRemove: _receipt != null,
      onRemove: () => setState(() => _receipt = null),
      onPicked: (file) {
        if (mounted) setState(() => _receipt = file);
      },
    );
  }

  Future<void> _submit() async {
    if (_sending) return;
    final receipt = _receipt;
    if (receipt == null) {
      ToastUtil.showToast('Please upload a screenshot or receipt of your transfer');
      return;
    }
    setState(() => _sending = true);
    try {
      final advance = await _repository.submitAdvanceProof(widget.orderId, receipt, reference: _reference.text.trim());
      if (mounted) setState(() => _advance = advance);
    } on TrustException catch (e) {
      ToastUtil.showToast(e.message, error: true);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = _advance;
    return Scaffold(
      appBar: CustomAppBarTwo(title: 'Advance payment'.tr),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Luxe.gold))
          : ListView(
              padding: EdgeInsets.fromLTRB(20, 8, 20, 24 + MediaQuery.of(context).padding.bottom),
              children: [
                if (_error != null) ...[
                  Text(_error!.tr, textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  LuxeButton(label: 'Try again'.tr, onPressed: _load),
                ] else if (a == null)
                  Text('No advance is due on this order.'.tr, textAlign: TextAlign.center)
                else
                  ..._content(context, a),
              ],
            ),
    );
  }

  List<Widget> _content(BuildContext context, CodAdvance a) {
    final cs = Theme.of(context).colorScheme;
    final note = TextStyle(fontSize: 13, height: 1.45, color: cs.onSurfaceVariant);
    final status = switch (a.status) {
      'proof_submitted' => 'We have your receipt and are checking it.',
      'paid' || 'waived' => 'Your advance is settled. Thank you!',
      'expired' || 'cancelled' => 'This advance can no longer be paid.',
      _ => a.freeDelivery
          ? 'Pay in time to keep free delivery. Otherwise the delivery charge is added.'
          : 'Pay in time so your order can be sent. Unpaid orders are cancelled.',
    };
    return [
      SizedBox(
        width: double.infinity,
        child: LuxeHeroCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${'Order'.tr} #${a.orderNumber}', style: const TextStyle(color: Luxe.mutedOnDark, fontSize: 13)),
            const SizedBox(height: 4),
            Text(Money.format(a.amount, a.currency), style: const TextStyle(fontFamily: Luxe.serif, fontSize: 28, fontWeight: FontWeight.w600, color: Colors.white)),
            const SizedBox(height: 6),
            Text('${Money.format(a.onDelivery, a.currency)} ${'in cash on delivery'.tr}', style: const TextStyle(color: Luxe.mutedOnDark, fontSize: 13)),
            if (a.canPay && a.dueBy != null)
              Text('${'Pay before'.tr} ${AppFormat.date('d MMM, h:mm a', a.dueBy!)}', style: const TextStyle(color: Luxe.goldLight, fontSize: 13, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
      ),
      const SizedBox(height: 14),
      Text(status.tr, style: note),
      if (a.canPay && (a.rejectReason ?? '').isNotEmpty) ...[
        const SizedBox(height: 8),
        Text('${'Your last receipt was not accepted'.tr}: ${a.rejectReason}', style: note.copyWith(color: cs.error)),
      ],
      if (a.canPay && a.bank != null) ...[
        const SizedBox(height: 16),
        BankDetailCard(details: a.bank!, instructions: a.bank!.instructions),
        const SizedBox(height: 16),
        ProofUploadTile(file: _receipt, onTap: _pickReceipt, onRemove: () => setState(() => _receipt = null)),
        const SizedBox(height: 12),
        LuxeField(label: 'Transaction Reference (optional)'.tr, controller: _reference, textInputAction: TextInputAction.done),
        const SizedBox(height: 16),
        LuxeButton(label: "I've Made the Transfer".tr, loading: _sending, onPressed: _sending ? null : _submit),
      ],
      if (a.canPay) ...[
        const SizedBox(height: 10),
        LuxeButton(
          label: 'More ways to pay on the website'.tr,
          style: LuxeButtonStyle.ghost,
          onPressed: () => launchUrl(Uri.parse('${AppConfig.webBaseUrl}/pay-advance/${a.orderId}'), mode: LaunchMode.externalApplication),
        ),
      ],
    ];
  }
}
