import 'package:book_store_app/app/components/custom_app_bar_two.dart';
import 'package:book_store_app/app/data/repositories/account_security_repository.dart';
import 'package:book_store_app/core/design/luxe.dart';
import 'package:book_store_app/core/design/luxe_commerce.dart';
import 'package:book_store_app/core/design/luxe_overlays.dart';
import 'package:book_store_app/core/design/luxe_widgets.dart';
import 'package:book_store_app/utils/app_format.dart';
import 'package:book_store_app/utils/toast_util.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Devices this account (buyer or seller) is signed in on.
class DevicesView extends StatefulWidget {
  const DevicesView({super.key, this.repository});
  final AccountSecurityRepository? repository;

  @override
  State<DevicesView> createState() => _DevicesViewState();
}

class _DevicesViewState extends State<DevicesView> {
  late final AccountSecurityRepository _repository = widget.repository ?? AccountSecurityRepository();
  List<SignedInDevice> _devices = const [];
  bool _loading = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final devices = await _repository.devices();
      if (mounted) setState(() => _devices = devices);
    } on SecurityException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _run(Future<void> Function() action, String done) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
      ToastUtil.showToast(done.tr);
      await _load();
    } on SecurityException catch (e) {
      ToastUtil.showToast(e.message, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _signOut(String title, String message, Future<void> Function() action, String done) async {
    final ok = await LuxeDialog.show(icon: Icons.logout_rounded, title: title, message: message.tr, confirmLabel: 'Sign out');
    if (ok == true) await _run(action, done);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final others = _devices.where((d) => !d.current).length;
    return Scaffold(
      appBar: CustomAppBarTwo(title: 'Signed-in devices'.tr),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Luxe.gold))
          : ListView(
              padding: EdgeInsets.fromLTRB(20, 8, 20, 24 + MediaQuery.of(context).padding.bottom),
              children: [
                if (_error != null) ...[
                  Text(_error!.tr, textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  LuxeButton(label: 'Try again'.tr, onPressed: _load),
                ] else if (_devices.isEmpty)
                  Text('No other sign-ins to show.'.tr, textAlign: TextAlign.center, style: TextStyle(color: cs.onSurfaceVariant)),
                for (final d in _devices) ...[
                  LuxeSurface(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Icon(Icons.smartphone_rounded, color: d.current ? Luxe.goldDeep : cs.onSurfaceVariant),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(d.device.isEmpty ? 'Unknown device'.tr : d.device, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: cs.onSurface)),
                              Text(
                                [
                                  if (d.lastActiveAt != null) '${'Last used'.tr} ${AppFormat.date('d MMM, h:mm a', d.lastActiveAt!)}',
                                  if (d.ip.isNotEmpty) AppFormat.ltr(d.ip),
                                ].join(' · '),
                                style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                              ),
                            ],
                          ),
                        ),
                        if (d.current)
                          LuxeBadge('This device'.tr, tone: LuxeTone.ok)
                        else
                          TextButton(
                            onPressed: _busy
                                ? null
                                : () => _signOut('Sign out this device?', 'It will have to sign in again.', () => _repository.signOutDevice(d.id), 'Device signed out'),
                            child: Text('Sign out'.tr),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                if (_error == null && others > 0) ...[
                  const SizedBox(height: 8),
                  LuxeButton(
                    label: 'Sign out all other devices'.tr,
                    style: LuxeButtonStyle.danger,
                    loading: _busy,
                    onPressed: _busy
                        ? null
                        : () => _signOut('Sign out all other devices?', 'Only this device stays signed in.', _repository.signOutOthers, 'Signed out of all other devices'),
                  ),
                ],
              ],
            ),
    );
  }
}
