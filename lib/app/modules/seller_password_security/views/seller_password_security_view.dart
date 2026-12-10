import 'package:book_store_app/app/modules/security/views/two_factor_view.dart';
import 'package:book_store_app/app/modules/security/views/devices_view.dart';
import 'package:book_store_app/app/components/custom_app_bar_two.dart';
import 'package:book_store_app/app/modules/seller_password_security/controllers/seller_password_security_controller.dart';
import 'package:book_store_app/core/design/luxe.dart';
import 'package:book_store_app/core/design/luxe_commerce.dart';
import 'package:book_store_app/core/design/luxe_widgets.dart';
import 'package:book_store_app/utils/password_rules.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Change password. The server answers with a fresh token pair that the
/// repository stores, so the seller stays signed in on this device.
class SellerPasswordSecurityView extends StatelessWidget {
  SellerPasswordSecurityView({super.key});
  final SellerPasswordSecurityController c = Get.put(SellerPasswordSecurityController());

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: CustomAppBarTwo(title: 'Password & security'),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('Change password', style: TextStyle(fontFamily: Luxe.serif, fontSize: 24, fontWeight: FontWeight.w600, color: cs.onSurface)),
            const SizedBox(height: 6),
            Text('Use a password you do not use anywhere else.', style: TextStyle(fontSize: 14, color: cs.onSurfaceVariant)),
            const SizedBox(height: 16),
            LuxeSurface(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                _PwdField(fieldKey: const Key('pwd_current'), label: 'Current password', ctrl: c.currentCtrl, obs: c.currentPwd, visible: c.currentVisible),
                const SizedBox(height: 14),
                _PwdField(fieldKey: const Key('pwd_new'), label: 'New password', ctrl: c.newCtrl, obs: c.newPwd, visible: c.newVisible),
                const SizedBox(height: 8),
                Obx(() => _StrengthBar(label: c.strengthLabel, color: c.strengthColor)),
                const SizedBox(height: 14),
                _PwdField(fieldKey: const Key('pwd_confirm'), label: 'Confirm new password', ctrl: c.confirmCtrl, obs: c.confirmPwd, visible: c.confirmVisible),
                const SizedBox(height: 14),
                Obx(() {
                  final n = c.newPwd.value;
                  return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    _Rule(ok: c.currentPwd.value.isNotEmpty, text: 'Current password entered'),
                    _Rule(
                      ok: n.length >= PasswordRules.minLength && n.length <= PasswordRules.maxLength,
                      text: '${PasswordRules.minLength} to ${PasswordRules.maxLength} characters',
                    ),
                    _Rule(ok: n.isNotEmpty && n == c.confirmPwd.value, text: 'New passwords match'),
                  ]);
                }),
              ]),
            ),
            const SizedBox(height: 20),
            Obx(() => LuxeButton(
                  key: const Key('change_password'),
                  label: 'Change password',
                  icon: Icons.lock_reset_rounded,
                  height: 52,
                  loading: c.isSaving.value,
                  onPressed: c.canSave && !c.isSaving.value ? c.save : null,
                )),
            const SizedBox(height: 28),
            Text('Sign-in security', style: TextStyle(fontFamily: Luxe.serif, fontSize: 20, fontWeight: FontWeight.w600, color: cs.onSurface)),
            const SizedBox(height: 12),
            _SecurityLink(
              key: const Key('twoFactorLink'),
              icon: Icons.verified_user_outlined,
              title: 'Two-step sign-in',
              text: 'Ask for a code from your authenticator app',
              onTap: () => Get.to(() => const TwoFactorView()),
            ),
            const SizedBox(height: 10),
            _SecurityLink(
              key: const Key('devicesLink'),
              icon: Icons.devices_rounded,
              title: 'Signed-in devices',
              text: 'See where you are signed in and sign out others',
              onTap: () => Get.to(() => const DevicesView()),
            ),
          ]),
        ),
      ),
    );
  }
}

class _Rule extends StatelessWidget {
  final bool ok;
  final String text;
  const _Rule({required this.ok, required this.text});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(children: [
        Icon(ok ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded, size: 18, color: ok ? cs.tertiary : cs.outline),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: TextStyle(fontSize: 13, color: ok ? cs.onSurface : cs.onSurfaceVariant))),
      ]),
    );
  }
}

class _PwdField extends StatelessWidget {
  final Key fieldKey;
  final String label;
  final TextEditingController ctrl;
  final RxString obs;
  final RxBool visible;
  const _PwdField({required this.fieldKey, required this.label, required this.ctrl, required this.obs, required this.visible});

  @override
  Widget build(BuildContext context) {
    return Obx(() => LuxeField(
          key: fieldKey,
          label: label,
          controller: ctrl,
          onChanged: (v) => obs.value = v,
          obscure: !visible.value,
          suffix: IconButton(
            tooltip: visible.value ? 'Hide password' : 'Show password',
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            onPressed: visible.toggle,
            icon: Icon(visible.value ? Icons.visibility_rounded : Icons.visibility_off_rounded, size: 20),
          ),
        ));
  }
}

class _StrengthBar extends StatelessWidget {
  final String? label;
  final Color color;
  const _StrengthBar({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    if (label == null) return const SizedBox.shrink();
    final cs = Theme.of(context).colorScheme;
    return Row(children: [
      Expanded(
        child: LinearProgressIndicator(
          value: label == 'Weak' ? 0.25 : label == 'Fair' ? 0.5 : label == 'Good' ? 0.75 : 1.0,
          color: color,
          backgroundColor: cs.outlineVariant,
          minHeight: 4,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
      const SizedBox(width: 10),
      Text(label!, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color)),
    ]);
  }
}

class _SecurityLink extends StatelessWidget {
  const _SecurityLink({super.key, required this.icon, required this.title, required this.text, required this.onTap});

  final IconData icon;
  final String title;
  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: LuxeSurface(
        padding: const EdgeInsets.all(14),
        child: Row(children: [
          Icon(icon, color: Luxe.goldDeep),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: cs.onSurface)),
              Text(text, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
            ]),
          ),
          Icon(Icons.chevron_right_rounded, color: cs.onSurfaceVariant),
        ]),
      ),
    );
  }
}
