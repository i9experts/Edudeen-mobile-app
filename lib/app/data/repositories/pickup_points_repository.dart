import 'package:book_store_app/app/network/api_constaints.dart';
import 'package:book_store_app/app/network/base_client.dart';

/// A place where the buyer collects an order (GET /api/pickup-points).
class PickupPoint {
  const PickupPoint({
    required this.id,
    required this.name,
    required this.address,
    required this.city,
    this.province = '',
    this.phone = '',
    this.hours = '',
    this.notes = '',
    this.courier,
    this.fee = 0,
    this.lat,
    this.lng,
  });

  final String id;
  final String name;
  final String address;
  final String city;
  final String province;
  final String phone;
  final String hours;
  final String notes;

  /// tcs | leopards | postex; null = an Edudeen partner point.
  final String? courier;

  /// Flat fee per package, always PKR (0 = free).
  final double fee;
  final double? lat;
  final double? lng;

  String get courierLabel => labelFor(courier);

  static String labelFor(String? courier) => switch (courier) {
        'tcs' => 'TCS',
        'leopards' => 'Leopards',
        'postex' => 'PostEx',
        _ => 'Edudeen partner',
      };

  /// Reads both the list rows and the snapshot kept on an order.
  static PickupPoint? fromJson(dynamic raw) {
    if (raw is! Map) return null;
    final name = '${raw['name'] ?? ''}';
    if (name.isEmpty) return null;
    String s(String k) => raw[k] == null ? '' : '${raw[k]}';
    return PickupPoint(
      id: '${raw['_id'] ?? raw['id'] ?? ''}',
      name: name,
      address: s('address'),
      city: s('city'),
      province: s('province'),
      phone: s('phone'),
      hours: s('hours'),
      notes: s('notes'),
      courier: raw['courier']?.toString(),
      fee: (raw['fee'] as num?)?.toDouble() ?? 0,
      lat: (raw['lat'] as num?)?.toDouble(),
      lng: (raw['lng'] as num?)?.toDouble(),
    );
  }
}

class PickupPointsRepository {
  PickupPointsRepository({BaseClient? client}) : _client = client ?? BaseClient();
  final BaseClient _client;

  /// Cities with at least one active point. Empty on failure (the pickup
  /// choice is then not offered).
  Future<List<String>> fetchCities() async {
    try {
      final r = await _client.get(ApiConstants.pickupPointCities, requiresAuth: false);
      return (r.data['data'] as List? ?? []).whereType<Map>().map((e) => '${e['city']}').toList();
    } catch (_) {
      return const [];
    }
  }

  /// Throws so the picker can offer Retry.
  Future<List<PickupPoint>> fetchPoints(String city) async {
    final r = await _client.get(ApiConstants.pickupPoints, requiresAuth: false, queryParameters: {'city': city});
    return (r.data['data'] as List? ?? []).map(PickupPoint.fromJson).whereType<PickupPoint>().toList();
  }
}
