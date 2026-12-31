import 'package:book_store_app/app/network/api_constaints.dart';
import 'package:book_store_app/app/network/api_error.dart';
import 'package:book_store_app/app/network/base_client.dart';
import 'package:dio/dio.dart';

/// A school / institute buyer profile (User.institute). Only the name is required.
class InstituteInfo {
  const InstituteInfo({required this.name, this.city = '', this.contactPerson = '', this.ntn = ''});
  final String name;
  final String city;
  final String contactPerson;
  final String ntn;

  factory InstituteInfo.fromJson(Map j) => InstituteInfo(
        name: '${j['name'] ?? ''}',
        city: '${j['city'] ?? ''}',
        contactPerson: '${j['contactPerson'] ?? ''}',
        ntn: '${j['ntn'] ?? ''}',
      );

  Map<String, String> toJson() => {'name': name, 'city': city, 'contactPerson': contactPerson, 'ntn': ntn};
}

/// Same rules as the API (src/users/institute.util.ts). Returns the first problem, or null.
class InstituteRules {
  static final _ntn = RegExp(r'^[0-9A-Za-z-]{5,20}$');

  static String clean(String v) => v.replaceAll(RegExp(r'\s+'), ' ').trim();

  static String? validate({required String name, String city = '', String contactPerson = '', String ntn = ''}) {
    final n = clean(name), c = clean(city), p = clean(contactPerson), t = clean(ntn);
    if (n.length < 2) return 'Institute name is required (at least 2 characters)';
    if (n.length > 120) return 'Institute name can be at most 120 characters';
    if (c.length > 60) return 'City can be at most 60 characters';
    if (p.length > 80) return 'Contact person can be at most 80 characters';
    if ([n, c, p, t].any((s) => s.contains('<') || s.contains('>'))) return 'Please remove < and > characters';
    if (t.isNotEmpty && !_ntn.hasMatch(t)) return 'NTN can have letters, numbers and dashes only (5-20 characters)';
    return null;
  }
}

/// The buyer's school / institute details and the "Billed to" line of one order's invoice.
class InstituteRepository {
  InstituteRepository({BaseClient? client}) : _client = client ?? BaseClient();
  final BaseClient _client;

  /// GET /api/auth/getprofile -> institute (null when none is saved).
  Future<InstituteInfo?> load() async {
    final r = await _client.get(ApiConstants.getUserProfile, requiresAuth: true);
    final d = r.data is Map ? (r.data as Map)['data'] : null;
    final i = d is Map ? d['institute'] : null;
    if (i is! Map) return null;
    final info = InstituteInfo.fromJson(i);
    return info.name.isEmpty ? null : info;
  }

  /// PATCH /api/auth/edit-profile. Null removes the saved details. Throws a message to show.
  Future<void> save(InstituteInfo? info) async {
    try {
      await _client.patch(ApiConstants.editProfile, data: {'institute': info?.toJson()}, requiresAuth: true);
    } on DioException catch (e) {
      throw ApiError.fromDio(e) ?? 'Could not save your details.';
    }
  }

  /// PUT /api/orders/bill-to/:orderId. Null removes it. Display only (the invoice). Throws a message to show.
  Future<String> setBillTo(String orderId, {String? name, String city = '', String ntn = ''}) async {
    try {
      final r = await _client.put(
        ApiConstants.orderBillTo(orderId),
        data: {'billTo': name == null ? null : {'name': name, 'city': city, 'ntn': ntn}},
        requiresAuth: true,
      );
      return (r.data is Map ? (r.data as Map)['message']?.toString() : null) ?? 'Invoice details saved';
    } on DioException catch (e) {
      throw ApiError.fromDio(e) ?? 'Could not save the invoice details.';
    }
  }
}
