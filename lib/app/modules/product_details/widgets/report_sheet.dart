import 'package:book_store_app/app/data/repositories/buyer_reports_repository.dart';
import 'package:book_store_app/core/design/luxe_commerce.dart';
import 'package:book_store_app/core/design/luxe_overlays.dart';
import 'package:book_store_app/core/design/luxe_widgets.dart';
import 'package:book_store_app/utils/toast_util.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// "Report this resource" (product page) and "Report a file problem" (My Library):
/// pick a reason, describe it (10-500 characters) and send.
class ReportSheet extends StatefulWidget {
  const ReportSheet({super.key, required this.productId, this.fileProblem = false, this.repository});
  final String productId;
  final bool fileProblem;
  final BuyerReportsRepository? repository;

  static Future<bool?> open(String productId, {bool fileProblem = false}) => LuxeSheet.show<bool>(
        title: (fileProblem ? 'Report a file problem' : 'Report this resource').tr,
        child: ReportSheet(productId: productId, fileProblem: fileProblem),
      );

  @override
  State<ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends State<ReportSheet> {
  late final BuyerReportsRepository _repo = widget.repository ?? BuyerReportsRepository();
  final _note = TextEditingController();
  late String _reason = _reasons.keys.first;
  bool _busy = false;
  String? _error;

  Map<String, String> get _reasons => widget.fileProblem ? fileProblemReasons : productReportReasons;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final note = _note.text.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (note.length < 10) {
      setState(() => _error = 'Please describe the problem (at least 10 characters).'.tr);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final msg = widget.fileProblem
          ? await _repo.reportFileProblem(widget.productId, reason: _reason, note: note)
          : await _repo.reportProduct(widget.productId, reason: _reason, note: note);
      ToastUtil.showToast(msg);
      Get.back(result: true);
    } catch (e) {
      if (mounted) setState(() => _error = e is String ? e : 'Could not send your report.'.tr);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final e in _reasons.entries)
              LuxeChip(key: Key('reportReason_${e.key}'), label: e.value.tr, selected: _reason == e.key, onTap: () => setState(() => _reason = e.key)),
          ]),
          const SizedBox(height: 14),
          LuxeField(
            key: const Key('reportNote'),
            label: 'What is wrong?'.tr,
            controller: _note,
            maxLines: 4,
            maxLength: 500,
            errorText: _error,
            enabled: !_busy,
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
          ),
          const SizedBox(height: 12),
          LuxeButton(key: const Key('reportSend'), label: 'Send report'.tr, loading: _busy, onPressed: _busy ? null : _send),
          const SizedBox(height: 8),
        ]),
      ),
    );
  }
}
