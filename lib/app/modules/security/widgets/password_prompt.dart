import 'package:book_store_app/core/design/luxe_overlays.dart';
import 'package:book_store_app/core/design/luxe_widgets.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// "Enter your password to continue" before money moves. Null = cancelled.
class SellerPasswordPrompt {
  SellerPasswordPrompt._();

  static Future<String?> ask(String? error) => LuxeSheet.show<String>(title: 'Confirm your password', child: _PasswordForm(error: error));
}

class _PasswordForm extends StatefulWidget {
  const _PasswordForm({this.error});
  final String? error;

  @override
  State<_PasswordForm> createState() => _PasswordFormState();
}

class _PasswordFormState extends State<_PasswordForm> {
  final _password = TextEditingController();
  bool _visible = false;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  void _done() {
    if (_password.text.isNotEmpty) Navigator.of(context).pop(_password.text);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('This keeps your money safe if someone else gets into your account.', style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant)),
        const SizedBox(height: 12),
        LuxeField(
          key: const Key('confirmPassword'),
          label: 'Password',
          controller: _password,
          obscure: !_visible,
          errorText: widget.error,
          onSubmitted: (_) => _done(),
          suffix: IconButton(
            tooltip: _visible ? 'Hide password' : 'Show password',
            onPressed: () => setState(() => _visible = !_visible),
            icon: Icon(_visible ? Icons.visibility_rounded : Icons.visibility_off_rounded, size: 20),
          ),
        ),
        const SizedBox(height: 16),
        LuxeButton(label: 'Continue', onPressed: _done),
      ],
    );
  }
}
