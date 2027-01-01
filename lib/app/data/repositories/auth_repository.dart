import 'dart:convert';
import 'package:book_store_app/app/services/offline_library_service.dart';
import 'dart:async';
import 'package:book_store_app/app/network/api_error.dart';
import 'package:book_store_app/utils/otp_errors.dart';

import 'package:book_store_app/app/data/models/common_models/auth_response_model.dart';
import 'package:book_store_app/app/data/models/common_models/social_login_model.dart';
import 'package:book_store_app/app/data/models/common_models/user_model.dart';
import 'package:book_store_app/app/notification/fcm_service.dart';
import 'package:book_store_app/app/network/api_constaints.dart';
import 'package:book_store_app/app/network/base_client.dart';
import 'package:book_store_app/app/network/dio_exception_handler.dart';
import 'package:book_store_app/app/network/messaging_socket_service.dart';
import 'package:book_store_app/app/network/notifications_socket_service.dart';
import 'package:book_store_app/shared_prefrences/app_prefrences.dart';
import 'package:book_store_app/utils/toast_util.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Response, FormData, MultipartFile;

/// Outcome of `POST /auth/verifyOtp`.
class OtpVerifyResult {
  OtpVerifyResult({this.auth, this.message, this.failure, this.attemptsLeft});
  final AuthResponseModel? auth;
  final String? message;
  final OtpFailure? failure;
  final int? attemptsLeft;
  bool get ok => auth != null;
}

class AuthRepository {
  AuthRepository({BaseClient? client}) : _baseClient = client ?? BaseClient();

  final BaseClient _baseClient;

  // ─────────────────────────────────────────
  // SOCIAL LOGIN
  // ─────────────────────────────────────────

  Future<AuthResponseModel?> socialLogin(SocialLoginModel dto) async {
    try {
      debugPrint('🔄 Social login: ${dto.authProvider} - ${dto.email}');

      final response = await _baseClient.post(
        ApiConstants.socialLogin,
        requiresAuth: false,
        data: dto.toJson(),
      );

      if (response.data['success'] == true) {
        final auth = AuthResponseModel.fromJson(response.data);

        await AppPreferences.setTokens(
          accessToken: auth.token.accessToken,
          refreshToken: auth.token.refreshToken,
        );
        await AppPreferences.saveUserData(
          userId: auth.user.id,
          name: auth.user.name,
          email: auth.user.email,
          role: auth.user.role,
        );
        // Never blocks navigation — push setup failing shouldn't fail login.
        unawaited(FcmService().init());

        debugPrint('✅ Social login successful');
        return auth;
      }

      return null;
    } catch (e) {
      debugPrint('❌ Social login error: $e');
      rethrow;
    }
  }

  // ================= VERIFY EMAIL OTP =================
  Future<OtpVerifyResult> verifyEmailOtp({
    required String email,
    required String otp,
    String role = 'user',
  }) async {
    try {
      final response = await _baseClient.post(
        ApiConstants.verifyOtp,
        requiresAuth: false,
        data: {"email": email, "otp": otp, 'role': role},
      );

      if (response.data['success'] == true) {
        final auth = AuthResponseModel.fromJson(response.data);

        await AppPreferences.setTokens(
          accessToken: auth.token.accessToken,
          refreshToken: auth.token.refreshToken,
        );
        await AppPreferences.saveUserData(
          userId: auth.user.id,
          name: auth.user.name,
          email: auth.user.email,
          role: auth.user.role,
        );
        unawaited(FcmService().init());

        return OtpVerifyResult(auth: auth);
      }

      return OtpVerifyResult(
        message: ApiError.fromBody(response.data) ?? 'Invalid OTP',
        failure: OtpErrors.fromCode(ApiError.codeFromBody(response.data)),
        attemptsLeft: ApiError.attemptsLeftFromBody(response.data),
      );
    } on DioException catch (e) {
      debugPrint("Verify OTP error: ${e.response?.statusCode}");
      final message = ApiError.fromDio(e) ??
          'Could not verify the code. Please check your connection.';
      return OtpVerifyResult(
        message: message,
        failure: OtpErrors.fromCode(ApiError.codeFromDio(e)),
        attemptsLeft: ApiError.attemptsLeftFromDio(e),
      );
    } catch (e) {
      debugPrint("Verify OTP error: $e");
      return OtpVerifyResult(
        message: 'Could not verify the code. Please try again.',
        failure: OtpFailure.other,
      );
    }
  }

  Future<bool> resendVerificationOtp(String email, {String role = 'user'}) async {
    try {
      final res = await _baseClient.post(
        ApiConstants.resendOtp,
        requiresAuth: false,
        data: {"email": email, 'role': role},
      );

      if (res.data['success'] == true) {
        debugPrint("Otp has sent once again");
        return true;
      } else {
        debugPrint("Message = ${ApiError.msg(res.data['message'])}");
        return false;
      }
    } catch (_) {
      return false;
    }
  }

  Future<bool> forgotPassword(String email, {String role = 'user'}) async {
    try {
      final res = await _baseClient.post(
        ApiConstants.forgotPassword,
        data: {"email": email, 'role': role},
        requiresAuth: false,
      );

      return res.data['success'] == true;
    } catch (_) {
      return false;
    }
  }

  Future<({bool success, String? message, OtpFailure? failure, int? attemptsLeft})> resetPassword({
    required String email,
    required String otp,
    required String newPassword,
    String role = 'user',
  }) async {
    try {
      final res = await _baseClient.post(
        ApiConstants.resetPassword,
        data: {
          "email": email,
          "otp": otp,
          "newPassword": newPassword,
          'role': role,
        },
        requiresAuth: false,
      );

      if (res.data['success'] == true) {
        return (success: true, message: null, failure: null, attemptsLeft: null);
      }
      return (
        success: false,
        message: ApiError.fromBody(res.data),
        failure: OtpErrors.fromCode(ApiError.codeFromBody(res.data)),
        attemptsLeft: ApiError.attemptsLeftFromBody(res.data),
      );
    } on DioException catch (e) {
      return (
        success: false,
        message: ApiError.fromDio(e),
        failure: OtpErrors.fromCode(ApiError.codeFromDio(e)),
        attemptsLeft: ApiError.attemptsLeftFromDio(e),
      );
    } catch (_) {
      return (success: false, message: null, failure: OtpFailure.other, attemptsLeft: null);
    }
  }

  /// Register new user
  Future<bool> register({
    required String name,
    required String email,
    required String password,
    required String role,
    String? phone,
    String? address,
  }) async {
    try {
      final response = await _baseClient.post(
        ApiConstants.register,
        data: {
          'name': name,
          'email': email,
          'password': password,
          'role': role, // ✅ REQUIRED
          if (phone != null) 'phone': phone,
          if (address != null) 'address': address,
        },
        requiresAuth: false,
      );

      if (response.data['success'] == true) {
        return true;
      } else {
        debugPrint("MESSAGE: ${ApiError.msg(response.data['message'])}");
        ToastUtil.showToast(ApiError.msg(response.data['message']) ?? 'Request failed');
        return false;
      }
    } on DioException catch (e) {
      debugPrint("❌ Status Code: ${e.response?.statusCode}");
      ToastUtil.showToast("${ApiError.msg(e.response?.data['message'])}");
      debugPrint("❌ Response: ${e.response?.data}");
      debugPrint("Register error: $e");
      return false;
    }
  }

  /// Login user
  /// Extra codes for the next [login] calls: `totp` (seller authenticator)
  /// or `deviceCode` (e-mailed for a new device). Set by the login flow.
  Map<String, String> loginCodes = const {};

  Future<AuthResponseModel?> login({
    required String email,
    required String password,
    required String role,
  }) async {
    try {
      final response = await _baseClient.post(
        ApiConstants.login,
        data: {'email': email, 'password': password, 'role': role, ...loginCodes},
        requiresAuth: false,
      );

      debugPrint("Login Response --> ${response.data}");

      // ✅ ADD THESE DEBUG PRINTS
      debugPrint("Status Code: ${response.statusCode}");
      debugPrint("Success field: ${response.data['success']}");
      debugPrint("Data keys: ${response.data.keys}");

      if (response.data['success'] == true) {
        debugPrint("✅ Conditions met, parsing response...");

        try {
          final authResponse = AuthResponseModel.fromJson(response.data);

          debugPrint("✅ Parsing successful!");
          debugPrint("User: ${authResponse.user.name}");
          debugPrint("Email: ${authResponse.user.email}");

          // Save tokens (you already have this)
          await AppPreferences.setTokens(
            accessToken: authResponse.token.accessToken,
            refreshToken: authResponse.token.refreshToken,
          );

          await AppPreferences.saveUserData(
            userId: authResponse.user.id,
            name: authResponse.user.name,
            email: authResponse.user.email,
            role: authResponse.user.role,
          );
          unawaited(FcmService().init());

          debugPrint("✅ Returning authResponse");
          return authResponse;
        } catch (parseError) {
          debugPrint("❌ PARSING ERROR: $parseError");
          debugPrint("Raw data: ${response.data}");
          rethrow; // This will be caught by outer catch
        }
      } else {
        debugPrint("❌ Conditions NOT met!");
        debugPrint("StatusCode is 200? ${response.statusCode == 200}");
        debugPrint("Success is true? ${response.data['success'] == true}");
      }

      return null;
    } on DioException catch (e) {
      debugPrint("❌ DioException: ${e.message}");
      final challenge = LoginChallenge.from(e);
      if (challenge != null) throw challenge;
      DioExceptionHandler.handleDioException(e);
      return null;
    } on LoginChallenge {
      rethrow;
    } catch (e) {
      debugPrint("❌ Login error: $e");
      return null;
    }
  }

  // ================= LOGOUT =================
  Future<void> logout() async {
    // Files kept for offline use belong to the account that is leaving.
    await OfflineLibraryService.instance.clearAll();
    // Must run before `clearPreference()` below wipes the user id it reads.
    try {
      await FcmService().signOut();
    } catch (e) {
      debugPrint('FCM sign-out error (ignored): $e');
    }

    try {
      // final token = await AppPreferences.getAccessTokenAsync();

      // Sending the refresh token lets the server end this device's session.
      final refresh = await AppPreferences.getRefreshToken();
      await _baseClient.post(ApiConstants.logout, data: {if (refresh != null && refresh.isNotEmpty) 'refreshToken': refresh});
      await AppPreferences.clearAccessToken();
    } catch (e) {
      // Ignore API errors (401 is OK here)
      debugPrint('Logout API error (ignored): $e');
    } finally {
      // ALWAYS clear local data — but the first-launch onboarding carousel
      // is a device-level flag, not session state, so it must survive a
      // logout (`clearPreference()` wipes every SharedPreferences key).
      final hasSeenOnboarding = await AppPreferences.getHasSeenOnboarding();
      await AppPreferences.clearPreference();
      await AppPreferences.setHasSeenOnboarding(hasSeenOnboarding);
      // Tear down the realtime messaging socket so the next login doesn't
      // reuse this user's authenticated connection.
      if (Get.isRegistered<MessagingSocketService>()) {
        Get.find<MessagingSocketService>().disconnect();
      }
      if (Get.isRegistered<NotificationsSocketService>()) {
        Get.find<NotificationsSocketService>().disconnect();
      }
    }
  }

  /// Get current user profile
  Future<UserModel?> getMe({required String token}) async {
    try {
      final response = await _baseClient.get(
        ApiConstants.getMe,
        requiresAuth: true,
      );

      debugPrint("========== GET ME DEBUG ==========");
      debugPrint("Status: ${response.statusCode}");
      debugPrint("Raw response: ${response.data}");
      debugPrint("Success field: ${response.data['success']}");
      debugPrint("Data field: ${response.data['data']}");
      debugPrint("==================================");

      if (response.statusCode == 200 && response.data['success'] == true) {
        final data = response.data['data'];
        await _cacheProfile(data);
        return UserModel.fromJson(data);
      }

      return null;
    } catch (e) {
      debugPrint("GetMe error: $e");
      return null;
    }
  }

  Future<void> _cacheProfile(dynamic data) async {
    try {
      await AppPreferences.saveCachedUserJson(jsonEncode(data));
    } catch (_) {/* caching is best effort */}
  }

  /// The last saved profile; null when none or unreadable.
  Future<UserModel?> cachedMe() async {
    try {
      final raw = await AppPreferences.getCachedUserJson();
      if (raw == null || raw.isEmpty) return null;
      final d = jsonDecode(raw);
      return d is Map<String, dynamic> ? UserModel.fromJson(d) : null;
    } catch (_) {
      return null;
    }
  }

  /// Get user profile
  Future<UserModel?> getUserProfile({required String token}) async {
    try {
      final response = await _baseClient.get(
        ApiConstants.getUserProfile,
        requiresAuth: true,
      );

      debugPrint("Get Profile Response --> ${response.data}");

      if (response.statusCode == 200 && response.data['success'] == true) {
        await _cacheProfile(response.data['data']);
        return UserModel.fromJson(response.data['data']);
      }

      return null;
    } on DioException catch (e) {
      DioExceptionHandler.handleDioException(e);
      return null;
    } catch (e) {
      debugPrint("Get Profile error --> $e");
      return null;
    }
  }

  /// Edit user profile (PATCH /auth/edit-profile) — works for both user and seller
  Future<UserModel?> editProfile({
    String? name,
    String? email,
    String? phone,
    String? profileImage,
  }) async {
    try {
      final Map<String, dynamic> data = {};
      if (name != null) data['name'] = name;
      if (email != null) data['email'] = email;
      if (phone != null) data['phone'] = phone;
      if (profileImage != null) data['profileImage'] = profileImage;

      final response = await _baseClient.patch(
        ApiConstants.editProfile,
        data: data,
      );

      debugPrint("Edit Profile Response --> ${response.data}");

      if (response.data['success'] == true) {
        return UserModel.fromJson(response.data['data']);
      }

      ToastUtil.showToast(ApiError.msg(response.data['message']) ?? 'Update failed');
      return null;
    } on DioException catch (e) {
      DioExceptionHandler.handleDioException(e);
      return null;
    } catch (e) {
      debugPrint("Edit Profile error: $e");
      return null;
    }
  }

  /// Update user profile
  Future<UserModel?> updateProfile({
    required String token,
    String? name,
    String? email,
    String? phone,
    String? profileImage,
    String? address,
    String? currencyPreference,
    String? displayCurrency,
  }) async {
    try {
      final Map<String, dynamic> data = {};

      if (name != null) data['name'] = name;
      if (email != null) data['email'] = email;
      if (phone != null) data['phone'] = phone;
      if (profileImage != null) data['profileImage'] = profileImage;
      if (address != null) data['address'] = address;
      if (currencyPreference != null) data['currencyPreference'] = currencyPreference;
      // Display-only currency (the menu next to the notification icon): never charged.
      if (displayCurrency != null) data['displayCurrency'] = displayCurrency;

      final response = await _baseClient.put(
        ApiConstants.updateUserProfile,

        data: data,
      );

      debugPrint("Update Profile Response --> ${response.data}");

      if (response.statusCode == 200 && response.data['success'] == true) {
        return UserModel.fromJson(response.data['data']);
      }

      return null;
    } on DioException catch (e) {
      DioExceptionHandler.handleDioException(e);
      return null;
    } catch (e) {
      debugPrint("Update Profile error --> $e");
      return null;
    }
  }

  /// Change password
  Future<bool> changePassword({
    required String token,
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      final response = await _baseClient.put(
        ApiConstants.changePassword,
        data: {'currentPassword': currentPassword, 'newPassword': newPassword},
      );

      debugPrint("Change Password Response --> ${response.data}");

      final ok = response.statusCode == 200 && response.data['success'] == true;
      if (ok) {
        // The API revokes every session on a password change (tokenVersion bump)
        // and returns a fresh pair for THIS device. Without saving it, the next
        // request 401s and the user is logged out right after changing password.
        final token = (response.data['data'] as Map?)?['token'];
        if (token is Map &&
            token['accessToken'] is String &&
            token['refreshToken'] is String) {
          await AppPreferences.setTokens(
            accessToken: token['accessToken'] as String,
            refreshToken: token['refreshToken'] as String,
          );
        }
      }
      return ok;
    } on DioException catch (e) {
      DioExceptionHandler.handleDioException(e);
      return false;
    } catch (e) {
      debugPrint("Change Password error --> $e");
      return false;
    }
  }

  /// Delete user account
  /// DELETE /api/users/profile {confirm:'DELETE', password?}.
  /// Returns the server's own message on refusal (e.g. 409
  /// ACCOUNT_DELETE_BLOCKED while orders are open or Premium is active).
  Future<({bool ok, String? message})> deleteAccount({String? password}) async {
    try {
      final response = await _baseClient.delete(
        ApiConstants.deleteUserAccount,
        data: {
          'confirm': 'DELETE',
          if (password != null && password.isNotEmpty) 'password': password,
        },
        requiresAuth: true,
      );
      final ok = (response.statusCode == 200 || response.statusCode == 204) &&
          (response.data is! Map || response.data['success'] != false);
      return (ok: ok, message: ok ? null : ApiError.fromBody(response.data));
    } on DioException catch (e) {
      return (
        ok: false,
        message: ApiError.fromBody(e.response?.data) ??
            'Could not delete the account. Please try again.',
      );
    } catch (_) {
      return (
        ok: false,
        message: 'Could not delete the account. Please try again.',
      );
    }
  }

}

/// Login needs one more step: a code from the seller's authenticator app, or
/// the code e-mailed for a device this account has not used before.
class LoginChallenge implements Exception {
  const LoginChallenge({required this.code, required this.message, this.locked = false, this.expired = false});

  final String code;
  final String message;
  final bool locked;
  final bool expired;

  bool get isAuthenticator => code.startsWith('TOTP_');

  /// The server asked for the code (not that a code was wrong).
  bool get isFirstAsk => code.endsWith('_REQUIRED');

  static LoginChallenge? from(DioException e) {
    final code = ApiError.codeFromDio(e);
    if (code == null || !(code.startsWith('TOTP_') || code.startsWith('DEVICE_CODE_'))) return null;
    final data = e.response?.data as Map;
    return LoginChallenge(code: code, message: ApiError.fromDio(e) ?? '', locked: data['locked'] == true, expired: data['expired'] == true);
  }
}
