import 'dart:async';

import 'package:book_store_app/app/data/repositories/trust_repository.dart';
import 'package:book_store_app/core/design/luxe_overlays.dart';
import 'package:book_store_app/core/design/luxe_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

/// "Confirm your phone" before a cash-on-delivery order: sends a 6-digit code
/// to the delivery number and checks it. true = confirmed.
class CodOtpSheet extends StatefulWidget {
  const CodOtpSheet({super.key, required this.checkoutId, this.phoneMasked, required this.repository});

  final String checkoutId;
  final String? phoneMasked;
  final TrustRepository repository;

  static Future<bool> show({required String checkoutId, String? phoneMasked, required TrustRepository repository}) async {
    final ok = await LuxeSheet.show<bool>(
      title: 'Confirm your phone',
      child: CodOtpSheet(checkoutId: checkoutId, phoneMasked: phoneMasked, repository: repository),
    );
    return ok == true;
  }

  @override
  State<CodOtpSheet> createState() => _CodOtpSheetState();
}

class _CodOtpSheetState extends State<CodOtpSheet> {
  final _code = TextEditingController();
  Timer? _timer;
  int _wait = 0;
  bool _busy = false;
  String? _sentTo;
  String? _error;

  @override
  void initState() {
    super.initState();
    _sentTo = widget.phoneMasked;
    _send();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _code.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() => _error = null);
    try {
      final to = await widget.repository.sendCodOtp(widget.checkoutId, lang: Get.locale?.languageCode == 'ur' ? 'ur' : 'en');
      if (!mounted) return;
      setState(() {
        _sentTo = to ?? _sentTo;
        _wait = 60;
      });
      _timer?.cancel();
      _timer = Timer.periodic(const Duration(seconds: 1), (t) {
        if (!mounted || _wait <= 1) t.cancel();
        if (mounted) setState(() => _wait = _wait > 0 ? _wait - 1 : 0);
      });
    } on TrustException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _verify() async {
    if (_busy || _code.text.length != 6) {
      setState(() => _error = 'Enter the 6-digit code');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.repository.verifyCodOtp(widget.checkoutId, _code.text);
      if (mounted) Navigator.of(context).pop(true);
    } on TrustException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '${'We sent a 6-digit code to'.tr} ${_sentTo ?? 'your delivery number'.tr}',
          style: TextStyle(fontSize: 13, height: 1.45, color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: 14),
        TextField(
          key: const Key('codOtpField'),
          controller: _code,
          autofocus: true,
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          textDirection: TextDirection.ltr,
          autofillHints: const [AutofillHints.oneTimeCode],
          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
          style: const TextStyle(fontSize: 24, letterSpacing: 10, fontWeight: FontWeight.w600),
          decoration: InputDecoration(
            errorText: _error?.tr,
            errorMaxLines: 3,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(18)),
          ),
          onChanged: (v) {
            if (v.length == 6) _verify();
          },
        ),
        const SizedBox(height: 14),
        LuxeButton(label: 'Confirm and place order'.tr, loading: _busy, onPressed: _busy ? null : _verify),
        TextButton(
          onPressed: _wait > 0 ? null : _send,
          child: Text(_wait > 0 ? '${'Send again in'.tr} ${_wait}s' : 'Send code again'.tr),
        ),
      ],
    );
  }
}
