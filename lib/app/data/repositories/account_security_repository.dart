import 'package:book_store_app/app/network/api_constaints.dart';
import 'package:book_store_app/app/network/api_error.dart';
import 'package:book_store_app/app/network/base_client.dart';
import 'package:book_store_app/shared_prefrences/app_prefrences.dart';
import 'package:dio/dio.dart';

class SecurityException implements Exception {
  const SecurityException(this.message);
  final String message;
}

class TwoFactorStatus {
  const TwoFactorStatus({this.enabled = false, this.recoveryCodesLeft = 0, this.hasPassword = true});
  final bool enabled;
  final int recoveryCodesLeft;
  final bool hasPassword;
}

class SignedInDevice {
  const SignedInDevice({required this.id, this.device = '', this.ip = '', this.lastActiveAt, this.current = false});

  final String id;
  final String device;
  final String ip;
  final DateTime? lastActiveAt;
  final bool current;

  factory SignedInDevice.fromJson(Map<String, dynamic> json) => SignedInDevice(
        id: (json['id'] ?? '').toString(),
        device: (json['device'] ?? '').toString(),
        ip: (json['ip'] ?? '').toString(),
        lastActiveAt: DateTime.tryParse((json['lastActiveAt'] ?? '').toString())?.toLocal(),
        current: json['current'] == true,
      );
}

class AccountSecurityRepository {
  AccountSecurityRepository({BaseClient? client}) : _client = client ?? BaseClient();
  final BaseClient _client;

  static const String _generic = 'Something went wrong. Please try again.';

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on DioException catch (e) {
      throw SecurityException(ApiError.fromDio(e) ?? _generic);
    } catch (_) {
      throw const SecurityException(_generic);
    }
  }

  Map<String, dynamic> _data(Response response) => Map<String, dynamic>.from((response.data as Map)['data'] as Map);

  Future<TwoFactorStatus> status() => _guard(() async {
        final d = _data(await _client.get(ApiConstants.twoFactorStatus, requiresAuth: true));
        return TwoFactorStatus(
          enabled: d['enabled'] == true,
          recoveryCodesLeft: (d['recoveryCodesLeft'] as num?)?.toInt() ?? 0,
          hasPassword: d['hasPassword'] != false,
        );
      });

  /// The new secret and the otpauth link (not active until [enable]).
  Future<({String secret, String link})> setup(String? password) => _guard(() async {
        final d = _data(await _client.post(ApiConstants.twoFactorSetup, data: {if (password != null && password.isNotEmpty) 'password': password}, requiresAuth: true));
        return (secret: d['secret'].toString(), link: d['otpauthUrl'].toString());
      });

  /// Returns the one-time recovery codes.
  Future<List<String>> enable(String code) => _guard(() async {
        final d = _data(await _client.post(ApiConstants.twoFactorEnable, data: {'code': code}, requiresAuth: true));
        return (d['recoveryCodes'] as List? ?? const []).map((e) => e.toString()).toList();
      });

  Future<void> disable({String? password, required String code}) => _guard(() async {
        await _client.post(ApiConstants.twoFactorDisable, data: {if (password != null && password.isNotEmpty) 'password': password, 'code': code}, requiresAuth: true);
      });

  Future<List<SignedInDevice>> devices() => _guard(() async {
        final response = await _client.get(ApiConstants.sessions, requiresAuth: true);
        return ((response.data as Map)['data'] as List? ?? const []).map((e) => SignedInDevice.fromJson(Map<String, dynamic>.from(e as Map))).toList();
      });

  Future<void> signOutDevice(String id) => _guard(() async {
        await _client.delete(ApiConstants.session(id), requiresAuth: true);
      });

  /// The server ends every other session and answers with a fresh token pair
  /// for this one, which is saved so this device stays signed in.
  Future<void> signOutOthers() => _guard(() async {
        final response = await _client.put(ApiConstants.logoutOthers, requiresAuth: true);
        final token = (((response.data as Map)['data']) as Map?)?['token'];
        if (token is Map && token['accessToken'] is String && token['refreshToken'] is String) {
          await AppPreferences.setTokens(accessToken: token['accessToken'] as String, refreshToken: token['refreshToken'] as String);
        }
      });
}
