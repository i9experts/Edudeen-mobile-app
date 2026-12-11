import 'package:book_store_app/app/data/repositories/pickup_points_repository.dart';
import 'package:book_store_app/core/design/luxe.dart';
import 'package:book_store_app/core/design/luxe_commerce.dart';
import 'package:book_store_app/core/design/luxe_filter.dart';
import 'package:book_store_app/core/design/luxe_overlays.dart';
import 'package:book_store_app/core/design/luxe_widgets.dart';
import 'package:book_store_app/utils/money.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

/// Name, address, hours and phone of one pickup point.
class PickupPointDetails extends StatelessWidget {
  const PickupPointDetails({super.key, required this.point, this.showFee = false});
  final PickupPoint point;
  final bool showFee;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final muted = TextStyle(fontSize: 12.5, height: 1.45, color: cs.onSurfaceVariant);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: Text(point.name, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: cs.onSurface))),
          if (showFee) ...[
            const SizedBox(width: 8),
            Text(point.fee > 0 ? Money.format(point.fee, 'PKR') : 'Free'.tr, style: TextStyle(fontFamily: Luxe.serif, fontSize: 15, fontWeight: FontWeight.w600, color: cs.onSurface)),
          ],
        ]),
        if (point.courier != null) Padding(padding: const EdgeInsets.only(top: 4, bottom: 2), child: LuxeBadge(point.courierLabel, tone: LuxeTone.blue)),
        Text([point.address, point.city].where((e) => e.isNotEmpty).join(', '), style: muted),
        if (point.hours.isNotEmpty) Text('${'Hours'.tr}: ${point.hours}', style: muted),
        if (point.phone.isNotEmpty) Text('${'Phone'.tr}: ${point.phone}', style: muted),
        if (point.notes.isNotEmpty) Text(point.notes, style: muted),
        if (point.lat != null && point.lng != null)
          TextButton.icon(
            style: TextButton.styleFrom(minimumSize: const Size(44, 36), padding: EdgeInsets.zero, foregroundColor: Luxe.goldDeep),
            onPressed: () => launchUrl(Uri.parse('https://www.google.com/maps/search/?api=1&query=${point.lat},${point.lng}'), mode: LaunchMode.externalApplication),
            icon: const Icon(Icons.map_outlined, size: 16),
            label: Text('View on map'.tr),
          ),
      ],
    );
  }
}

/// Bottom sheet: choose a city, then one of its points. Returns the point.
class PickupPointPicker extends StatefulWidget {
  const PickupPointPicker({super.key, required this.cities, required this.repository, this.initialCity, this.selectedId});
  final List<String> cities;
  final PickupPointsRepository repository;
  final String? initialCity;
  final String? selectedId;

  static Future<PickupPoint?> open({required List<String> cities, required PickupPointsRepository repository, String? initialCity, String? selectedId}) => LuxeSheet.show<PickupPoint>(
        title: 'Choose a pickup point',
        child: PickupPointPicker(cities: cities, repository: repository, initialCity: initialCity, selectedId: selectedId),
      );

  @override
  State<PickupPointPicker> createState() => _PickupPointPickerState();
}

class _PickupPointPickerState extends State<PickupPointPicker> {
  late String _city = widget.cities.firstWhere(
    (c) => c.toLowerCase() == (widget.initialCity ?? '').trim().toLowerCase(),
    orElse: () => widget.cities.first,
  );
  List<PickupPoint>? _points;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final city = _city;
    setState(() {
      _points = null;
      _failed = false;
    });
    try {
      final points = await widget.repository.fetchPoints(city);
      if (mounted && city == _city) setState(() => _points = points);
    } catch (_) {
      if (mounted && city == _city) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final points = _points;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LuxeFilterBar<String>(
          translate: true,
          title: 'Choose city'.tr,
          buttonLabel: 'Change',
          buttonIcon: Icons.location_city_rounded,
          values: widget.cities,
          selected: _city,
          labelOf: (c) => c,
          iconOf: (_) => Icons.location_on_outlined,
          padding: const EdgeInsets.only(bottom: 12),
          onSelected: (c) {
            _city = c;
            _load();
          },
        ),
        if (_failed)
          LuxeButton(label: 'Retry'.tr, style: LuxeButtonStyle.ghost, onPressed: _load)
        else if (points == null)
          const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()))
        else if (points.isEmpty)
          Padding(padding: const EdgeInsets.all(24), child: Text('No pickup points in this city yet.'.tr, textAlign: TextAlign.center))
        else
          for (final p in points)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: LuxeOptionCard(
                key: Key('pickup_${p.id}'),
                selected: p.id == widget.selectedId,
                onTap: () => Get.back(result: p),
                child: PickupPointDetails(point: p, showFee: true),
              ),
            ),
      ],
    );
  }
}
