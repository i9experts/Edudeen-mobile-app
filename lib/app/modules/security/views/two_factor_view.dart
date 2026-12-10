import 'package:book_store_app/app/components/custom_app_bar_two.dart';
import 'package:book_store_app/app/data/repositories/account_security_repository.dart';
import 'package:book_store_app/core/design/luxe.dart';
import 'package:book_store_app/core/design/luxe_commerce.dart';
import 'package:book_store_app/core/design/luxe_widgets.dart';
import 'package:book_store_app/utils/toast_util.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

/// Seller two-step sign-in: turn it on with an authenticator app (recovery
/// codes shown once), or turn it off with the password and a code.
class TwoFactorView extends StatefulWidget {
  const TwoFactorView({super.key, this.repository});
  final AccountSecurityRepository? repository;

  @override
  State<TwoFactorView> createState() => _TwoFactorViewState();
}

class _TwoFactorViewState extends State<TwoFactorView> {
  late final AccountSecurityRepository _repository = widget.repository ?? AccountSecurityRepository();
  final _password = TextEditingController();
  final _code = TextEditingController();
  TwoFactorStatus? _status;
  ({String secret, String link})? _setup;
  List<String>? _recovery;
  String? _loadError;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _password.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loadError = null);
    try {
      final status = await _repository.status();
      if (mounted) setState(() => _status = status);
    } on SecurityException catch (e) {
      if (mounted) setState(() => _loadError = e.message);
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } on SecurityException catch (e) {
      ToastUtil.showToast(e.message, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _start() => _run(() async {
        final setup = await _repository.setup(_password.text);
        if (mounted) setState(() => _setup = setup);
      });

  Future<void> _enable() => _run(() async {
        final codes = await _repository.enable(_code.text.trim());
        _code.clear();
        _password.clear();
        if (mounted) {
          setState(() {
            _setup = null;
            _recovery = codes;
          });
        }
        await _load();
      });

  Future<void> _disable() => _run(() async {
        await _repository.disable(password: _password.text, code: _code.text.trim());
        _code.clear();
        _password.clear();
        if (mounted) setState(() => _recovery = null);
        ToastUtil.showToast('Two-step sign-in turned off');
        await _load();
      });

  Future<void> _copy(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    ToastUtil.showToast('Copied');
  }

  Future<void> _openApp(String link) async {
    final opened = await launchUrl(Uri.parse(link), mode: LaunchMode.externalApplication).catchError((_) => false);
    if (!opened) ToastUtil.showToast('No authenticator app found. Copy the key instead.');
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final status = _status;
    final note = TextStyle(fontSize: 13, height: 1.45, color: cs.onSurfaceVariant);
    return Scaffold(
      appBar: CustomAppBarTwo(title: 'Two-step sign-in'),
      body: ListView(
        padding: EdgeInsets.fromLTRB(20, 8, 20, 24 + MediaQuery.of(context).padding.bottom),
        children: [
          if (_loadError != null) ...[
            Text(_loadError!, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            LuxeButton(label: 'Try again', onPressed: _load),
          ] else if (status == null)
            const Padding(padding: EdgeInsets.only(top: 60), child: Center(child: CircularProgressIndicator(color: Luxe.gold)))
          else ...[
            Row(children: [
              const Icon(Icons.verified_user_rounded, color: Luxe.goldDeep),
              const SizedBox(width: 10),
              Expanded(child: Text(status.enabled ? 'On' : 'Off', style: TextStyle(fontFamily: Luxe.serif, fontSize: 22, fontWeight: FontWeight.w600, color: cs.onSurface))),
              LuxeBadge(status.enabled ? 'Protected' : 'Not set up', tone: status.enabled ? LuxeTone.ok : LuxeTone.warn),
            ]),
            const SizedBox(height: 8),
            Text('When it is on, signing in also needs a 6-digit code from an authenticator app such as Google Authenticator.', style: note),
            const SizedBox(height: 18),
            if (_recovery != null) ..._recoveryCodes(context, _recovery!),
            if (!status.enabled && _setup == null) ...[
              if (status.hasPassword) ...[
                LuxeField(key: const Key('twoFactorPassword'), label: 'Your password', controller: _password, obscure: true),
                const SizedBox(height: 14),
              ],
              LuxeButton(label: 'Set up', loading: _busy, onPressed: _busy ? null : _start),
            ],
            if (!status.enabled && _setup != null) ...[
              Text('1. Add Edudeen to your authenticator app', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: cs.onSurface)),
              const SizedBox(height: 10),
              LuxeButton(label: 'Open in authenticator app', icon: Icons.open_in_new_rounded, style: LuxeButtonStyle.ink, onPressed: () => _openApp(_setup!.link)),
              const SizedBox(height: 10),
              Text('Or add this key by hand:', style: note),
              const SizedBox(height: 6),
              LuxeSurface(
                padding: const EdgeInsets.all(14),
                child: Row(children: [
                  Expanded(child: SelectableText(_setup!.secret, textDirection: TextDirection.ltr, style: const TextStyle(fontSize: 15, letterSpacing: 1.5, fontWeight: FontWeight.w600))),
                  IconButton(tooltip: 'Copy', onPressed: () => _copy(_setup!.secret), icon: const Icon(Icons.copy_rounded, size: 20)),
                ]),
              ),
              const SizedBox(height: 18),
              Text('2. Enter the code the app shows', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: cs.onSurface)),
              const SizedBox(height: 10),
              LuxeField(key: const Key('twoFactorCode'), label: '6-digit code', controller: _code, keyboardType: TextInputType.number, maxLength: 6),
              const SizedBox(height: 14),
              LuxeButton(label: 'Turn on', loading: _busy, onPressed: _busy ? null : _enable),
            ],
            if (status.enabled) ...[
              Text('Recovery codes left: ${status.recoveryCodesLeft}', style: note),
              const SizedBox(height: 18),
              Text('Turn off', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: cs.onSurface)),
              const SizedBox(height: 10),
              if (status.hasPassword) ...[
                LuxeField(key: const Key('twoFactorPassword'), label: 'Your password', controller: _password, obscure: true),
                const SizedBox(height: 12),
              ],
              LuxeField(key: const Key('twoFactorCode'), label: 'Code from the app or a recovery code', controller: _code, maxLength: 12),
              const SizedBox(height: 14),
              LuxeButton(label: 'Turn off two-step sign-in', style: LuxeButtonStyle.danger, loading: _busy, onPressed: _busy ? null : _disable),
            ],
          ],
        ],
      ),
    );
  }

  List<Widget> _recoveryCodes(BuildContext context, List<String> codes) {
    final cs = Theme.of(context).colorScheme;
    return [
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Luxe.gold.withValues(alpha: .12),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Luxe.gold.withValues(alpha: .45)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Save your recovery codes', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: cs.onSurface)),
            const SizedBox(height: 4),
            Text('Shown only once. Each one works once if you lose your phone.', style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
            const SizedBox(height: 10),
            Wrap(
              spacing: 16,
              runSpacing: 8,
              children: [for (final c in codes) Text(c, textDirection: TextDirection.ltr, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, letterSpacing: 1))],
            ),
            const SizedBox(height: 12),
            LuxeButton(label: 'Copy all', style: LuxeButtonStyle.ghost, onPressed: () => _copy(codes.join('\n'))),
          ],
        ),
      ),
      const SizedBox(height: 18),
    ];
  }
}
