import 'dart:io';

import 'package:book_store_app/app/components/custom_app_bar_two.dart';
import 'package:book_store_app/app/data/models/seller_kyc_model.dart';
import 'package:book_store_app/app/data/repositories/seller_kyc_repository.dart';
import 'package:book_store_app/app/modules/seller/widgets/screen_states.dart';
import 'package:book_store_app/core/design/luxe_seller.dart';
import 'package:book_store_app/core/design/luxe_widgets.dart';
import 'package:book_store_app/utils/toast_util.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

const _docLabels = {
  'id_front': 'ID front photo',
  'id_back': 'ID back photo',
  'registration_certificate': 'Registration certificate',
  'bank_proof': 'Bank statement or cheque',
};

const _idTypeLabels = {
  'cnic': 'CNIC',
  'passport': 'Passport',
  'national_id': 'National ID',
  'driving_licence': 'Driving licence',
};

/// Seller identity verification (KYC). The seller fills the form, uploads the
/// documents and submits it for review; approved or in-review forms are read-only.
class SellerVerificationView extends StatefulWidget {
  const SellerVerificationView({super.key, this.repository});
  final SellerKycRepository? repository;

  @override
  State<SellerVerificationView> createState() => _SellerVerificationViewState();
}

class _SellerVerificationViewState extends State<SellerVerificationView> {
  late final SellerKycRepository _repo = widget.repository ?? SellerKycRepository();
  final _c = {
    for (final k in ['country', 'state', 'city', 'line', 'fullName', 'idNumber', 'taxNumber', 'legalName', 'regNumber', 'holder', 'bank']) k: TextEditingController(),
  };
  SellerKyc? _kyc;
  String? _sellerType;
  String? _idType;
  bool _loading = true;
  bool _failed = false;
  bool _busy = false;
  String? _uploading;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _apply(SellerKyc k) {
    _kyc = k;
    _sellerType = k.sellerType;
    _idType = k.idType;
    void set(String key, String? v) {
      // Never overwrite what the seller is typing right now.
      if (_c[key]!.text.isEmpty) _c[key]!.text = v ?? '';
    }

    set('country', k.country);
    set('state', k.state);
    set('city', k.city);
    set('line', k.line);
    set('fullName', k.fullName);
    set('legalName', k.legalBusinessName);
    set('regNumber', k.registrationNumber);
    set('holder', k.bankAccountHolder);
    set('bank', k.bankName);
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final k = await _repo.get();
      if (!mounted) return;
      setState(() {
        _apply(k);
        _loading = false;
      });
    } catch (e) {
      debugPrint('SellerVerification load failed: $e');
      if (mounted) {
        setState(() {
          _loading = false;
          _failed = true;
        });
      }
    }
  }

  /// Only what the seller filled is sent; secret numbers only when typed again.
  Map<String, dynamic> _fields() {
    String t(String k) => _c[k]!.text.trim();
    final company = _sellerType == 'company';
    return {
      if (_sellerType != null) 'sellerType': _sellerType,
      if (_idType != null) 'idType': _idType,
      'address': {'country': t('country'), 'state': t('state'), 'city': t('city'), 'line': t('line')},
      'fullName': t('fullName'),
      if (t('idNumber').isNotEmpty) 'idNumber': t('idNumber'),
      if (company) ...{
        'legalBusinessName': t('legalName'),
        'registrationNumber': t('regNumber'),
        if (t('taxNumber').isNotEmpty) 'taxNumber': t('taxNumber'),
      },
      'bankAccountHolder': t('holder'),
      'bankName': t('bank'),
    };
  }

  Future<SellerKyc?> _saveDraft({bool quiet = false}) async {
    try {
      final k = await _repo.save(_fields());
      _c['idNumber']!.clear();
      _c['taxNumber']!.clear();
      if (!quiet) ToastUtil.showToast('Saved');
      return k;
    } catch (e) {
      ToastUtil.showToast(e is String ? e : 'Could not save your details.');
      return null;
    }
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    final k = await _saveDraft();
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (k != null) _apply(k);
    });
  }

  Future<void> _submit() async {
    setState(() => _busy = true);
    try {
      final saved = await _saveDraft(quiet: true);
      if (saved == null) return;
      if (saved.missing.isNotEmpty) {
        if (mounted) setState(() => _apply(saved));
        ToastUtil.showToast('Still needed: ${saved.missing.first}');
        return;
      }
      final done = await _repo.submit();
      if (!mounted) return;
      setState(() => _apply(done));
      ToastUtil.showToast('Sent for review');
    } catch (e) {
      ToastUtil.showToast(e is String ? e : 'Could not submit for review.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickDocument(String type) async {
    final result = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: const ['jpg', 'jpeg', 'png', 'pdf']);
    final path = result?.files.single.path;
    if (path == null) return;
    setState(() => _uploading = type);
    try {
      final k = await _repo.uploadDocument(type, File(path));
      if (!mounted) return;
      setState(() => _apply(k));
    } catch (e) {
      ToastUtil.showToast(e is String ? e : 'Could not upload the file.');
    } finally {
      if (mounted) setState(() => _uploading = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final k = _kyc;
    final editable = k?.editable ?? false;
    return Scaffold(
      appBar: const CustomAppBarTwo(title: 'Identity verification'),
      bottomNavigationBar: _loading || _failed || !editable
          ? null
          : SellerSaveBar(
              key: const Key('kycSaveBar'),
              label: 'Submit for review',
              busy: _busy,
              onPressed: _submit,
              secondaryLabel: 'Save draft',
              onSecondary: _busy ? null : _save,
            ),
      body: _loading
          ? const ListSkeleton(rows: 4, rowHeight: 110)
          : _failed || k == null
              ? ErrorRetry(message: 'Could not load your verification.', onRetry: _load)
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                  children: [
                    _status(k),
                    const SizedBox(height: 14),
                    SellerFormSection(
                      title: 'Seller type',
                      child: SellerFilterChipRow<String>(
                        values: const ['individual', 'company'],
                        padding: EdgeInsets.zero,
                        selected: _sellerType ?? '',
                        labelOf: (v) => v == 'company' ? 'Company' : 'Individual',
                        onSelected: (v) {
                          if (editable) setState(() => _sellerType = v);
                        },
                      ),
                    ),
                    const SizedBox(height: 14),
                    SellerFormSection(
                      title: 'Address',
                      child: Column(children: [
                        _field('country', 'Country', editable),
                        _field('state', 'Province / state', editable),
                        _field('city', 'City', editable),
                        _field('line', 'Street address', editable, maxLength: 300),
                      ]),
                    ),
                    const SizedBox(height: 14),
                    SellerFormSection(
                      title: 'Identity',
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        SellerFilterChipRow<String>(
                          values: _idTypeLabels.keys.toList(),
                          padding: EdgeInsets.zero,
                          selected: _idType ?? '',
                          labelOf: (v) => _idTypeLabels[v] ?? v,
                          onSelected: (v) {
                            if (editable) setState(() => _idType = v);
                          },
                        ),
                        const SizedBox(height: 10),
                        _field('fullName', 'Full name (as on ID)', editable),
                        _field('idNumber', k.idNumberMasked == null ? 'ID / passport number' : 'ID number saved (${k.idNumberMasked}). Type to replace', editable, maxLength: 40),
                      ]),
                    ),
                    if (_sellerType == 'company') ...[
                      const SizedBox(height: 14),
                      SellerFormSection(
                        title: 'Company',
                        child: Column(children: [
                          _field('legalName', 'Legal business name', editable),
                          _field('regNumber', 'Registration number', editable),
                          _field('taxNumber', k.taxNumberMasked == null ? 'National tax number' : 'Tax number saved (${k.taxNumberMasked}). Type to replace', editable, maxLength: 40),
                        ]),
                      ),
                    ],
                    const SizedBox(height: 14),
                    SellerFormSection(
                      title: 'Payout bank',
                      child: Column(children: [
                        _field('holder', 'Account holder name', editable),
                        _field('bank', 'Bank name (optional)', editable),
                      ]),
                    ),
                    const SizedBox(height: 14),
                    SellerFormSection(
                      title: 'Documents',
                      hint: 'JPG, PNG or PDF, up to 10 MB each.',
                      child: Column(children: [
                        for (final type in _requiredDocs(k)) _docRow(k, type, editable),
                      ]),
                    ),
                  ],
                ),
    );
  }

  List<String> _requiredDocs(SellerKyc k) => [
        'id_front',
        if (_idType != 'passport') 'id_back',
        if (_sellerType == 'company') 'registration_certificate',
        'bank_proof',
      ];

  Widget _field(String key, String hint, bool enabled, {int? maxLength}) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: SellerInput(controller: _c[key], hintText: hint, enabled: enabled, maxLength: maxLength ?? 100),
      );

  Widget _docRow(SellerKyc k, String type, bool editable) {
    final has = k.hasDocument(type);
    final busy = _uploading == type;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [
        Icon(has ? Icons.check_circle_rounded : Icons.upload_file_rounded, color: has ? const Color(0xFF17A07A) : Theme.of(context).colorScheme.outline),
        const SizedBox(width: 10),
        Expanded(child: Text(_docLabels[type] ?? type, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600))),
        if (editable)
          LuxeButton(
            key: Key('kycUpload_$type'),
            label: has ? 'Replace' : 'Upload',
            style: LuxeButtonStyle.ghost,
            expand: false,
            height: 40,
            loading: busy,
            onPressed: _uploading == null ? () => _pickDocument(type) : null,
          ),
      ]),
    );
  }

  Widget _status(SellerKyc k) {
    final (LuxeTone tone, IconData icon, String title, String text) = switch (k.status) {
      'approved' => (LuxeTone.ok, Icons.verified_rounded, 'Verified', 'Your identity is verified. Contact support to change anything.'),
      'submitted' || 'under_review' || 'pending' => (LuxeTone.blue, Icons.hourglass_top_rounded, 'Under review', 'The Edudeen team is checking your details. You will be told if they need changes.'),
      'rejected' => (LuxeTone.bad, Icons.report_gmailerrorred_rounded, 'Changes needed', k.rejectionReason ?? 'Please fix your details and submit again.'),
      _ => (LuxeTone.gold, Icons.shield_outlined, 'Verify your identity', 'Needed to withdraw your earnings. Fill in the details, upload your documents and submit.'),
    };
    return SellerNoteCard(key: const Key('kycStatus'), tone: tone, icon: icon, title: title, text: text);
  }
}
