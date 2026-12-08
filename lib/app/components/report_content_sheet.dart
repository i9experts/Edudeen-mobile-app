import 'package:book_store_app/app/data/repositories/messaging_repository.dart';
import 'package:book_store_app/app/data/services/auth_gate_service.dart';
import 'package:book_store_app/core/design/luxe.dart';
import 'package:book_store_app/core/design/luxe_commerce.dart';
import 'package:book_store_app/core/design/luxe_widgets.dart';
import 'package:book_store_app/utils/toast_util.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Reasons for reporting a listing or a seller, mapped to the backend enum.
class ContentReportReasons {
  static const noteMax = 500;
  static const codes = ['spam', 'harassment', 'inappropriate_content', 'fraud', 'prohibited_item', 'other'];
  static String label(String code) => switch (code) {
        'spam' => 'Spam',
        'harassment' => 'Harassment',
        'inappropriate_content' => 'Offensive',
        'fraud' => 'Fake or misleading',
        'prohibited_item' => 'Prohibited item',
        _ => 'Other',
      };
}

/// Bottom sheet to report a listing (`targetType: 'listing'`) or a seller
/// (`'seller'`). Opens only for a signed-in user (login prompt otherwise).
class ReportContentSheet extends StatefulWidget {
  const ReportContentSheet({super.key, required this.title, required this.targetType, required this.targetId, this.repo});

  final String title;
  final String targetType;
  final String targetId;
  final MessagingRepository? repo;

  static Future<void> open({required String title, required String targetType, required String targetId}) async {
    if (!await AuthGateService.instance.requireAuth(message: 'Login to report this.')) return;
    await Get.bottomSheet(
      ReportContentSheet(title: title, targetType: targetType, targetId: targetId),
      isScrollControlled: true,
      backgroundColor: Get.theme.colorScheme.surface,
    );
  }

  @override
  State<ReportContentSheet> createState() => _ReportContentSheetState();
}

class _ReportContentSheetState extends State<ReportContentSheet> {
  late final MessagingRepository _repo = widget.repo ?? MessagingRepository();
  final _note = TextEditingController();
  String? _reason;
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_reason == null) return setState(() => _error = 'Choose a reason.'.tr);
    setState(() {
      _busy = true;
      _error = null;
    });
    final r = await _repo.reportContent(
      targetType: widget.targetType,
      targetId: widget.targetId,
      reason: _reason!,
      note: _note.text,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (r.ok) {
      Get.back();
      ToastUtil.showToast('Thank you. Our team will review your report.'.tr);
    } else if (r.status == 409) {
      Get.back();
      ToastUtil.showToast("You've already reported this.".tr);
    } else {
      setState(() => _error = (r.message ?? 'Could not send your report. Please try again.').tr);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 12, 20, MediaQuery.of(context).viewInsets.bottom + 16),
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: cs.outlineVariant, borderRadius: BorderRadius.circular(2)))),
          const SizedBox(height: 16),
          Text(widget.title.tr, style: TextStyle(fontFamily: Luxe.serif, fontSize: 17, fontWeight: FontWeight.w600, color: cs.onSurface)),
          const SizedBox(height: 14),
          for (final code in ContentReportReasons.codes)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: LuxeOptionCard(
                key: Key('contentReason_$code'),
                selected: _reason == code,
                onTap: () => setState(() => _reason = code),
                child: Text(ContentReportReasons.label(code).tr, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: cs.onSurface)),
              ),
            ),
          const SizedBox(height: 4),
          LuxeField(label: 'Note (optional)'.tr, controller: _note, maxLines: 3, maxLength: ContentReportReasons.noteMax),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_error!, key: const Key('contentReportError'), style: TextStyle(fontSize: 12, color: cs.error)),
            ),
          const SizedBox(height: 14),
          LuxeButton(key: const Key('contentReportSend'), label: 'Send report'.tr, onPressed: _busy ? null : _send),
        ]),
      ),
    );
  }
}
