import 'package:book_store_app/app/components/custom_app_bar_two.dart';
import 'package:book_store_app/app/data/repositories/institute_repository.dart';
import 'package:book_store_app/core/design/luxe_widgets.dart';
import 'package:book_store_app/utils/toast_util.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// "School / institute details" for buyers who order for a school: name, city, contact person and NTN.
/// Used to prefill "Invoice details" on an order. Optional; remove clears it.
class InstituteView extends StatefulWidget {
  const InstituteView({super.key, this.repository});
  final InstituteRepository? repository;

  @override
  State<InstituteView> createState() => _InstituteViewState();
}

class _InstituteViewState extends State<InstituteView> {
  late final InstituteRepository _repo = widget.repository ?? InstituteRepository();
  final _name = TextEditingController();
  final _city = TextEditingController();
  final _person = TextEditingController();
  final _ntn = TextEditingController();
  bool _loading = true;
  bool _failed = false;
  bool _busy = false;
  bool _hasSaved = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in [_name, _city, _person, _ntn]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final i = await _repo.load();
      if (!mounted) return;
      setState(() {
        if (i != null) {
          _name.text = i.name;
          _city.text = i.city;
          _person.text = i.contactPerson;
          _ntn.text = i.ntn;
        }
        _hasSaved = i != null;
        _loading = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _failed = true;
        });
      }
    }
  }

  Future<void> _save() async {
    final problem = InstituteRules.validate(name: _name.text, city: _city.text, contactPerson: _person.text, ntn: _ntn.text);
    if (problem != null) {
      setState(() => _error = problem.tr);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _repo.save(InstituteInfo(
        name: InstituteRules.clean(_name.text),
        city: InstituteRules.clean(_city.text),
        contactPerson: InstituteRules.clean(_person.text),
        ntn: InstituteRules.clean(_ntn.text),
      ));
      ToastUtil.showToast('Saved'.tr);
      if (mounted) setState(() => _hasSaved = true);
    } catch (e) {
      if (mounted) setState(() => _error = e is String ? e : 'Could not save your details.'.tr);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _remove() async {
    setState(() => _busy = true);
    try {
      await _repo.save(null);
      for (final c in [_name, _city, _person, _ntn]) {
        c.clear();
      }
      ToastUtil.showToast('Removed'.tr);
      if (mounted) setState(() => _hasSaved = false);
    } catch (e) {
      ToastUtil.showToast(e is String ? e : 'Could not save your details.'.tr);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CustomAppBarTwo(title: 'School / institute details'.tr),
      body: _loading
          ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
          : _failed
              ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [Text('Could not load this.'.tr), TextButton(onPressed: _load, child: Text('Try again'.tr))]))
              : ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                  children: [
                    Text('Buying for a school? Save its details once and pick them on any invoice.'.tr, style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, height: 1.4)),
                    const SizedBox(height: 16),
                    LuxeField(key: const Key('instName'), label: 'Institute name'.tr, controller: _name, enabled: !_busy, maxLength: 120),
                    const SizedBox(height: 12),
                    LuxeField(key: const Key('instCity'), label: 'City'.tr, controller: _city, enabled: !_busy, maxLength: 60),
                    const SizedBox(height: 12),
                    LuxeField(key: const Key('instPerson'), label: 'Contact person'.tr, controller: _person, enabled: !_busy, maxLength: 80),
                    const SizedBox(height: 12),
                    LuxeField(key: const Key('instNtn'), label: 'NTN (optional)'.tr, controller: _ntn, enabled: !_busy, maxLength: 20, errorText: _error),
                    const SizedBox(height: 20),
                    LuxeButton(key: const Key('instSave'), label: 'Save'.tr, loading: _busy, onPressed: _busy ? null : _save),
                    if (_hasSaved) ...[
                      const SizedBox(height: 10),
                      LuxeButton(key: const Key('instRemove'), label: 'Remove details'.tr, style: LuxeButtonStyle.ghost, onPressed: _busy ? null : _remove),
                    ],
                  ],
                ),
    );
  }
}
