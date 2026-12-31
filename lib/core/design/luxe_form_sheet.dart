import 'package:book_store_app/core/design/luxe_overlays.dart';
import 'package:book_store_app/core/design/luxe_widgets.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// One text box of a [LuxeFormSheet].
class FormSheetField {
  const FormSheetField({required this.id, required this.label, this.minLength = 0, this.maxLength = 300, this.lines = 1, this.initial = ''});
  final String id;
  final String label;

  /// 0 = optional.
  final int minLength;
  final int maxLength;
  final int lines;

  /// Text the box starts with (for example the saved value).
  final String initial;
}

/// A small bottom-sheet form: text boxes + one button. [onSubmit] gets the
/// trimmed values by field id and returns true when the server accepted them
/// (the sheet then closes with `true`); the server shows its own error toast.
class LuxeFormSheet extends StatefulWidget {
  const LuxeFormSheet({super.key, required this.fields, required this.submitLabel, required this.onSubmit, this.intro, this.danger = false});
  final List<FormSheetField> fields;
  final String submitLabel;
  final String? intro;
  final bool danger;
  final Future<bool> Function(Map<String, String> values) onSubmit;

  static Future<bool?> show({
    required String title,
    required List<FormSheetField> fields,
    required String submitLabel,
    required Future<bool> Function(Map<String, String> values) onSubmit,
    String? intro,
    bool danger = false,
  }) =>
      LuxeSheet.show<bool>(title: title.tr, child: LuxeFormSheet(fields: fields, submitLabel: submitLabel, onSubmit: onSubmit, intro: intro, danger: danger));

  @override
  State<LuxeFormSheet> createState() => _LuxeFormSheetState();
}

class _LuxeFormSheetState extends State<LuxeFormSheet> {
  late final Map<String, TextEditingController> _c = {for (final f in widget.fields) f.id: TextEditingController(text: f.initial)};
  bool _busy = false;
  bool _tried = false;

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  String? _error(FormSheetField f) {
    final len = _c[f.id]!.text.trim().length;
    if (len == 0 && f.minLength == 0) return null;
    if (len < (f.minLength == 0 ? 1 : f.minLength)) {
      return f.minLength <= 1 ? 'Required'.tr : '${'At least'.tr} ${f.minLength} ${'characters'.tr}';
    }
    return null;
  }

  Future<void> _submit() async {
    setState(() => _tried = true);
    if (widget.fields.any((f) => _error(f) != null) || _busy) return;
    setState(() => _busy = true);
    final ok = await widget.onSubmit({for (final f in widget.fields) f.id: _c[f.id]!.text.trim()});
    if (!mounted) return;
    if (ok) {
      Get.back(result: true);
    } else {
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.intro != null) Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(widget.intro!.tr, style: TextStyle(fontSize: 13, height: 1.45, color: cs.onSurfaceVariant))),
        for (final f in widget.fields)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: LuxeField(
              key: Key('formField_${f.id}'),
              label: f.label.tr,
              controller: _c[f.id],
              maxLines: f.lines,
              maxLength: f.maxLength,
              enabled: !_busy,
              errorText: _tried ? _error(f) : null,
              onChanged: (_) => setState(() {}),
            ),
          ),
        LuxeButton(
          key: const Key('formSheetSubmit'),
          label: widget.submitLabel.tr,
          style: widget.danger ? LuxeButtonStyle.danger : LuxeButtonStyle.gold,
          loading: _busy,
          onPressed: _submit,
        ),
      ],
    );
  }
}
