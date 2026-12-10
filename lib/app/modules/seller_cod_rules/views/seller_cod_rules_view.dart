import 'package:book_store_app/app/components/custom_app_bar_two.dart';
import 'package:book_store_app/app/data/repositories/trust_repository.dart';
import 'package:book_store_app/app/modules/seller/widgets/screen_states.dart';
import 'package:book_store_app/core/design/luxe_seller.dart';
import 'package:book_store_app/shared_prefrences/app_prefrences.dart';
import 'package:book_store_app/utils/toast_util.dart';
import 'package:flutter/material.dart';

/// The store's own cash-on-delivery rules (Edudeen's safety checks still apply).
class SellerCodRulesView extends StatefulWidget {
  const SellerCodRulesView({super.key, this.repository});
  final TrustRepository? repository;

  @override
  State<SellerCodRulesView> createState() => _SellerCodRulesViewState();
}

class _SellerCodRulesViewState extends State<SellerCodRulesView> {
  late final TrustRepository _repo = widget.repository ?? TrustRepository();
  final _max = TextEditingController();
  String? _blockFrom;
  bool _alwaysOtp = false;
  bool _codEnabled = true;
  bool _loading = true;
  bool _failed = false;
  bool _saving = false;
  String _storeId = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _max.dispose();
    super.dispose();
  }

  void _apply(CodRules r) {
    _max.text = r.maxCodPKR?.toString() ?? '';
    _blockFrom = r.blockFrom;
    _alwaysOtp = r.alwaysOtp;
    _codEnabled = r.codEnabled;
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      _storeId = await AppPreferences.getStoreId() ?? '';
      final rules = await _repo.getStoreRules(_storeId);
      if (!mounted) return;
      setState(() {
        _apply(rules);
        _loading = false;
      });
    } catch (e) {
      debugPrint('SellerCodRules load failed: $e');
      if (mounted) {
        setState(() {
          _loading = false;
          _failed = true;
        });
      }
    }
  }

  Future<void> _save() async {
    final text = _max.text.trim();
    final max = text.isEmpty ? null : int.tryParse(text);
    if (text.isNotEmpty && (max == null || max < 0 || max > 10000000)) {
      ToastUtil.showToast('Enter a valid limit in whole rupees, or leave it empty');
      return;
    }
    setState(() => _saving = true);
    try {
      final saved = await _repo.saveStoreRules(_storeId, CodRules(maxCodPKR: max, blockFrom: _blockFrom, alwaysOtp: _alwaysOtp));
      if (!mounted) return;
      setState(() => _apply(saved));
      ToastUtil.showToast('Saved');
    } catch (e) {
      ToastUtil.showToast(e is String ? e : 'Could not save your rules.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const CustomAppBarTwo(title: 'Cash on delivery rules'),
      bottomNavigationBar: _loading || _failed ? null : SellerSaveBar(label: 'Save rules', busy: _saving, onPressed: _save),
      body: _loading
          ? const ListSkeleton(rows: 3, rowHeight: 120)
          : _failed
          ? ErrorRetry(message: 'Could not load your rules.', onRetry: _load)
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
              children: [
                if (!_codEnabled) ...[
                  const SellerNoteCard(text: 'Cash on delivery is switched off for your store. Turn it on in Store settings; these rules apply once it is on.'),
                  const SizedBox(height: 14),
                ],
                SellerFormSection(
                  title: 'Largest order',
                  hint: 'Orders above this amount cannot be paid on delivery. Leave empty for no limit.',
                  child: SellerInput(controller: _max, hintText: 'Limit in Rs', keyboardType: TextInputType.number, maxLength: 8),
                ),
                const SizedBox(height: 14),
                SellerFormSection(
                  title: 'Risky buyers',
                  hint: "Based on Edudeen's buyer check.",
                  child: SellerFilterChipRow<String>(
                    values: const ['', 'high', 'medium'],
                    padding: EdgeInsets.zero,
                    selected: _blockFrom ?? '',
                    labelOf: (v) => switch (v) {
                      'high' => 'Block high risk',
                      'medium' => 'Block medium and high',
                      _ => 'Allow everyone',
                    },
                    onSelected: (v) => setState(() => _blockFrom = v.isEmpty ? null : v),
                  ),
                ),
                const SizedBox(height: 14),
                SellerToggleTile(
                  icon: Icons.sms_outlined,
                  title: 'Always ask for a phone code',
                  subtitle: 'Every cash-on-delivery buyer confirms their number',
                  value: _alwaysOtp,
                  onChanged: () => setState(() => _alwaysOtp = !_alwaysOtp),
                ),
              ],
            ),
    );
  }
}
