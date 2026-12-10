import 'package:book_store_app/app/data/repositories/auth_repository.dart';
import 'package:book_store_app/core/design/luxe_overlays.dart';
import 'package:book_store_app/core/design/luxe_widgets.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// The second sign-in step. Returns the typed code, or null when cancelled.
class LoginCodeSheet {
  LoginCodeSheet._();

  static Future<String?> show(LoginChallenge challenge) => LuxeSheet.show<String>(
        title: challenge.isAuthenticator ? 'Two-step sign-in' : 'Check your email',
        child: _CodeForm(challenge: challenge),
      );
}

class _CodeForm extends StatefulWidget {
  const _CodeForm({required this.challenge});
  final LoginChallenge challenge;

  @override
  State<_CodeForm> createState() => _CodeFormState();
}

class _CodeFormState extends State<_CodeForm> {
  final _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _done() {
    final code = _code.text.trim();
    if (code.length >= 6) Navigator.of(context).pop(code);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final authenticator = widget.challenge.isAuthenticator;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          (authenticator ? 'Enter the code from your authenticator app, or one of your recovery codes.' : 'Enter the code we e-mailed you to sign in from this new device.').tr,
          style: TextStyle(fontSize: 13, height: 1.45, color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: 14),
        LuxeField(
          key: const Key('loginCode'),
          label: 'Code'.tr,
          controller: _code,
          maxLength: 12,
          errorText: widget.challenge.isFirstAsk ? null : widget.challenge.message.tr,
          keyboardType: authenticator ? TextInputType.visiblePassword : TextInputType.number,
          autofillHints: const [AutofillHints.oneTimeCode],
          onSubmitted: (_) => _done(),
        ),
        const SizedBox(height: 16),
        LuxeButton(label: 'Continue'.tr, onPressed: _done),
      ],
    );
  }
}
