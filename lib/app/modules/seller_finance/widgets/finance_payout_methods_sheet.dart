import 'package:book_store_app/app/components/custom_confirm_dialog.dart';
import 'package:book_store_app/app/data/models/finance/payout_method_model.dart';
import 'package:book_store_app/app/modules/seller/widgets/seller_sheet.dart';
import 'package:book_store_app/app/modules/seller_finance/controllers/seller_finance_controller.dart';
import 'package:book_store_app/core/design/luxe.dart';
import 'package:book_store_app/core/design/luxe_commerce.dart';
import 'package:book_store_app/core/design/luxe_seller.dart';
import 'package:book_store_app/core/design/luxe_widgets.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Bottom sheet listing a store's payout methods (bank/mobile wallet/PayPal) with
/// set-default/edit/delete actions, plus an "Add" entry point that opens
/// [FinancePayoutMethodFormSheet]. Only the last 4 digits are ever shown.
class FinancePayoutMethodsSheet extends StatelessWidget {
  final SellerFinanceController controller;
  const FinancePayoutMethodsSheet({super.key, required this.controller});

  static void show(BuildContext context, SellerFinanceController controller) {
    showSellerSheet<void>(FinancePayoutMethodsSheet(controller: controller));
  }

  void _confirmDelete(BuildContext context, PayoutMethodModel method) {
    CustomConfirmDialog.show(
      context,
      title: 'Remove payout method?',
      message: method.isDefault
          ? 'This is your default payout method — set another as default first.'
          : '"${method.displayLabel}" will no longer be available for payouts.',
      confirmLabel: 'Remove',
      confirmColor: const Color(0xFFDE4560),
      onConfirm: method.isDefault ? null : () => controller.deletePayoutMethod(method.id),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: cs.outlineVariant, borderRadius: BorderRadius.circular(2)))),
              const SizedBox(height: 16),
              Text('Payout Methods', style: TextStyle(fontFamily: Luxe.serif, fontSize: 20, fontWeight: FontWeight.w600, color: cs.onSurface)),
              const SizedBox(height: 12),
              Flexible(
                child: Obx(() {
                  final methods = controller.payoutMethods;
                  if (controller.isLoadingPayoutMethods.value && methods.isEmpty) {
                    return const Padding(padding: EdgeInsets.symmetric(vertical: 30), child: Center(child: CircularProgressIndicator(strokeWidth: 2, color: Luxe.goldDeep)));
                  }
                  if (methods.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      child: Text('No payout methods yet. Add a bank account, mobile wallet, or PayPal account to receive payouts.', style: TextStyle(fontSize: 14, height: 1.4, color: cs.onSurfaceVariant)),
                    );
                  }
                  return ListView.separated(
                    shrinkWrap: true,
                    itemCount: methods.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, i) => _MethodTile(
                      method: methods[i],
                      onSetDefault: () => controller.setDefaultPayoutMethod(methods[i].id),
                      onEdit: () => FinancePayoutMethodFormSheet.show(context, controller, existing: methods[i]),
                      onDelete: () => _confirmDelete(context, methods[i]),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 14),
              LuxeButton(label: 'Add Payout Method', icon: Icons.add_rounded, height: 52, onPressed: () => FinancePayoutMethodFormSheet.show(context, controller)),
            ],
          ),
        ),
      ),
    );
  }
}

class _MethodTile extends StatelessWidget {
  final PayoutMethodModel method;
  final VoidCallback onSetDefault;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _MethodTile({required this.method, required this.onSetDefault, required this.onEdit, required this.onDelete});

  IconData get _icon {
    switch (method.type) {
      case 'jazzcash':
      case 'easypaisa':
        return Icons.phone_android_rounded;
      case 'paypal':
        return Icons.account_balance_wallet_rounded;
      case 'stripe':
        return Icons.credit_card_rounded;
      case 'bank_transfer':
      default:
        return Icons.account_balance_rounded;
    }
  }

  /// pending_verification / inactive only; active methods show no status pill.
  (String, LuxeTone)? get _statusBadge {
    switch (method.status) {
      case 'pending_verification':
        return ('Pending Verification', LuxeTone.warn);
      case 'inactive':
        return ('Inactive', LuxeTone.muted);
      default:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final statusBadge = _statusBadge;
    return LuxeSurface(
      radius: 18,
      padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: Luxe.gold.withValues(alpha: .16), borderRadius: BorderRadius.circular(12)),
                child: Icon(_icon, size: 19, color: Luxe.goldDeep),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${method.displayLabel} · ${method.currency}', maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: cs.onSurface)),
                    const SizedBox(height: 4),
                    Wrap(spacing: 6, runSpacing: 4, children: [
                      if (method.isDefault) const LuxeBadge('Default', tone: LuxeTone.ok),
                      if (statusBadge != null) LuxeBadge(statusBadge.$1, tone: statusBadge.$2),
                    ]),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Actions',
                style: IconButton.styleFrom(minimumSize: const Size(44, 44)),
                icon: Icon(Icons.more_vert_rounded, size: 20, color: cs.onSurfaceVariant),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                onSelected: (v) {
                  switch (v) {
                    case 'default':
                      onSetDefault();
                      break;
                    case 'edit':
                      onEdit();
                      break;
                    case 'delete':
                      onDelete();
                      break;
                  }
                },
                itemBuilder: (_) => [
                  if (!method.isDefault) const PopupMenuItem(value: 'default', child: Text('Set as default')),
                  const PopupMenuItem(value: 'edit', child: Text('Edit')),
                  const PopupMenuItem(value: 'delete', child: Text('Remove')),
                ],
              ),
            ],
          ),
          if (method.accountTitleMismatchFlagged) ...[
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: SellerNoteCard(
                tone: LuxeTone.warn,
                icon: Icons.warning_amber_rounded,
                text: method.accountTitleMismatchNote ?? 'Account title may not match your registered name — flagged for admin review.',
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Add/edit form for a single payout method — fields shown depend on [type].
class FinancePayoutMethodFormSheet extends StatefulWidget {
  final SellerFinanceController controller;
  final PayoutMethodModel? existing;
  const FinancePayoutMethodFormSheet({super.key, required this.controller, this.existing});

  static void show(BuildContext context, SellerFinanceController controller, {PayoutMethodModel? existing}) {
    showSellerSheet<void>(FinancePayoutMethodFormSheet(controller: controller, existing: existing));
  }

  @override
  State<FinancePayoutMethodFormSheet> createState() => _FinancePayoutMethodFormSheetState();
}

class _FinancePayoutMethodFormSheetState extends State<FinancePayoutMethodFormSheet> {
  late String _type;
  late String _currency;
  late final TextEditingController _bankNameCtrl;
  late final TextEditingController _accountHolderCtrl;
  late final TextEditingController _accountNumberCtrl;
  late final TextEditingController _routingNumberCtrl;
  late final TextEditingController _externalAccountCtrl;
  bool _setAsDefault = false;
  String? _error;

  /// Mirrors the API's own checks so the seller sees them before sending.
  String? _validate() {
    switch (_type) {
      case 'bank_transfer':
        if (_isEdit && _accountNumberCtrl.text.trim().isEmpty) return null;
        if (_bankNameCtrl.text.trim().isEmpty) return 'Bank name is required.';
        if (_accountHolderCtrl.text.trim().isEmpty) return 'Account holder name is required.';
        if (_accountNumberCtrl.text.trim().length < 4) return 'Enter the full account number.';
        return null;
      case 'jazzcash':
      case 'easypaisa':
        final n = _externalAccountCtrl.text.replaceAll(RegExp(r'[\s-]'), '');
        if (!RegExp(r'^03\d{9}$').hasMatch(n)) return 'Enter the 11-digit mobile number (03XXXXXXXXX).';
        return null;
      case 'paypal':
        if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(_externalAccountCtrl.text.trim())) {
          return 'Enter your PayPal email.';
        }
        return null;
      default:
        if (_externalAccountCtrl.text.trim().isEmpty) return 'This field is required.';
        return null;
    }
  }

  bool get _isEdit => widget.existing != null;
  bool get _isMobileWallet => _type == 'jazzcash' || _type == 'easypaisa';

  /// jazzcash/easypaisa default to PKR, everything else to USD — the seller
  /// can still override via the currency chips below.
  static String _defaultCurrencyFor(String type) =>
      (type == 'jazzcash' || type == 'easypaisa') ? 'PKR' : 'USD';

  void _selectType(String type) {
    setState(() {
      _type = type;
      _currency = _defaultCurrencyFor(type);
    });
  }

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _type = e?.type ?? 'bank_transfer';
    _currency = e?.currency ?? _defaultCurrencyFor(_type);
    _bankNameCtrl = TextEditingController(text: e?.bankName ?? '');
    _accountHolderCtrl = TextEditingController(text: e?.accountHolder ?? '');
    _accountNumberCtrl = TextEditingController();
    _routingNumberCtrl = TextEditingController(text: e?.routingNumber ?? '');
    _externalAccountCtrl = TextEditingController(text: e?.externalAccountId ?? '');
    _setAsDefault = e?.isDefault ?? false;
  }

  @override
  void dispose() {
    _bankNameCtrl.dispose();
    _accountHolderCtrl.dispose();
    _accountNumberCtrl.dispose();
    _routingNumberCtrl.dispose();
    _externalAccountCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    // Live API (2026-11-17): bank needs bankName/accountHolder/accountNumber
    // (>= 4 chars); JazzCash/EasyPaisa read the mobile number from
    // `accountNumber` ("Mobile account number is required" when it is sent as
    // externalAccountId). The full number is sent; the API stores it
    // encrypted and only ever returns accountLast4. PayPal (and old
    // read-only records of other types) keep externalAccountId.
    final isBank = _type == 'bank_transfer';
    final err = _validate();
    if (err != null) {
      setState(() => _error = err);
      return;
    }
    final walletNumber = _isMobileWallet
        ? _externalAccountCtrl.text.replaceAll(RegExp(r'[\s-]'), '')
        : null;
    bool ok;
    if (_isEdit) {
      ok = await widget.controller.updatePayoutMethod(
        widget.existing!.id,
        type: widget.existing!.type,
        currency: _currency,
        bankName: isBank ? _bankNameCtrl.text.trim() : null,
        accountHolder: isBank ? _accountHolderCtrl.text.trim() : null,
        accountNumber: isBank ? _accountNumberCtrl.text.trim() : walletNumber,
        routingNumber: isBank ? _routingNumberCtrl.text.trim() : null,
        externalAccountId: !isBank && !_isMobileWallet ? _externalAccountCtrl.text.trim() : null,
      );
    } else {
      ok = await widget.controller.addPayoutMethod(
        type: _type,
        currency: _currency,
        bankName: isBank ? _bankNameCtrl.text.trim() : null,
        accountHolder: isBank ? _accountHolderCtrl.text.trim() : null,
        accountNumber: isBank ? _accountNumberCtrl.text.trim() : walletNumber,
        routingNumber: isBank ? _routingNumberCtrl.text.trim() : null,
        externalAccountId: !isBank && !_isMobileWallet ? _externalAccountCtrl.text.trim() : null,
        setAsDefault: _setAsDefault,
      );
    }
    if (ok && mounted) Get.back();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    const gap = SizedBox(height: 12);
    return SellerSheetFrame(
      title: _isEdit ? 'Edit Payout Method' : 'Add Payout Method',
      children: [
        if (!_isEdit) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              LuxeChip(label: 'Bank', selected: _type == 'bank_transfer', onTap: () => _selectType('bank_transfer')),
              LuxeChip(label: 'JazzCash', selected: _type == 'jazzcash', onTap: () => _selectType('jazzcash')),
              LuxeChip(label: 'EasyPaisa', selected: _type == 'easypaisa', onTap: () => _selectType('easypaisa')),
              LuxeChip(label: 'PayPal', selected: _type == 'paypal', onTap: () => _selectType('paypal')),
            ],
          ),
          gap,
          Text('Currency', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: cs.onSurfaceVariant)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            children: [
              LuxeChip(label: 'USD', selected: _currency == 'USD', onTap: () => setState(() => _currency = 'USD')),
              LuxeChip(label: 'PKR', selected: _currency == 'PKR', onTap: () => setState(() => _currency = 'PKR')),
            ],
          ),
          gap,
        ],
        if (_type == 'bank_transfer') ...[
          LuxeField(label: 'Bank Name', controller: _bankNameCtrl),
          gap,
          LuxeField(label: 'Account Holder', controller: _accountHolderCtrl),
          gap,
          LuxeField(
            label: _isEdit ? 'Account Number (blank = keep)' : 'Account Number',
            controller: _accountNumberCtrl,
            keyboardType: TextInputType.number,
          ),
          gap,
          LuxeField(label: 'Routing Number', controller: _routingNumberCtrl, keyboardType: TextInputType.number),
        ] else if (_isMobileWallet)
          LuxeField(label: '${_type == 'jazzcash' ? 'JazzCash' : 'EasyPaisa'} Mobile Number (03XXXXXXXXX)', controller: _externalAccountCtrl, keyboardType: TextInputType.phone)
        else
          LuxeField(label: _type == 'paypal' ? 'PayPal Email' : 'Account ID', controller: _externalAccountCtrl),
        if (_error != null) ...[
          const SizedBox(height: 8),
          Text(_error!, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: cs.error)),
        ],
        if (!_isEdit) ...[
          gap,
          SellerToggleTile(icon: Icons.star_outline_rounded, title: 'Set as default', value: _setAsDefault, onChanged: () => setState(() => _setAsDefault = !_setAsDefault)),
        ],
        const SizedBox(height: 18),
        Obx(() => LuxeButton(
              label: _isEdit ? 'Save Changes' : 'Add Method',
              height: 52,
              loading: widget.controller.isSavingPayoutMethod.value,
              onPressed: widget.controller.isSavingPayoutMethod.value ? null : _submit,
            )),
      ],
    );
  }
}
