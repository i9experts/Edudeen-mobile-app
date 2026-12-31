import 'package:book_store_app/app/data/repositories/institute_repository.dart';
import 'package:book_store_app/core/design/luxe_form_sheet.dart';
import 'package:book_store_app/utils/toast_util.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// "Invoice details": the school / institute printed as "Billed to" on this order's invoice.
/// Prefilled from the buyer's saved institute; clearing the name removes it.
class BillToTile extends StatelessWidget {
  const BillToTile({super.key, required this.orderId, this.repository});
  final String orderId;
  final InstituteRepository? repository;

  Future<void> _open() async {
    final repo = repository ?? InstituteRepository();
    InstituteInfo? saved;
    try {
      saved = await repo.load();
    } catch (_) {
      // Open an empty form.
    }
    await LuxeFormSheet.show(
      title: 'Invoice details',
      intro: 'Shown as "Billed to" on the invoice. Leave the name empty to remove it.'.tr,
      submitLabel: 'Save',
      fields: [
        FormSheetField(id: 'name', label: 'School / institute name', maxLength: 120, initial: saved?.name ?? ''),
        FormSheetField(id: 'city', label: 'City', maxLength: 60, initial: saved?.city ?? ''),
        FormSheetField(id: 'ntn', label: 'NTN (optional)', maxLength: 20, initial: saved?.ntn ?? ''),
      ],
      onSubmit: (v) async {
        final name = InstituteRules.clean(v['name'] ?? '');
        if (name.isNotEmpty) {
          final problem = InstituteRules.validate(name: name, city: v['city'] ?? '', ntn: v['ntn'] ?? '');
          if (problem != null) {
            ToastUtil.showToast(problem.tr);
            return false;
          }
        }
        try {
          final msg = await repo.setBillTo(orderId, name: name.isEmpty ? null : name, city: InstituteRules.clean(v['city'] ?? ''), ntn: InstituteRules.clean(v['ntn'] ?? ''));
          ToastUtil.showToast(msg);
          return true;
        } catch (e) {
          ToastUtil.showToast(e is String ? e : 'Could not save the invoice details.'.tr);
          return false;
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton.icon(
          key: Key('billTo_$orderId'),
          style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
          onPressed: _open,
          icon: const Icon(Icons.receipt_long_outlined, size: 18),
          label: Text('Invoice details (school / institute)'.tr),
        ),
      ),
    );
  }
}
