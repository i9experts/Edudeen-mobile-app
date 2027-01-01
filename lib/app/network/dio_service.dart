import 'package:book_store_app/app/services/offline_library_service.dart';
import 'package:book_store_app/app/network/auth_refresh_interceptor.dart';
import 'package:book_store_app/app/network/maintenance_interceptor.dart';
import 'package:book_store_app/app/network/messaging_socket_service.dart';
import 'package:book_store_app/app/network/notifications_socket_service.dart';
import 'package:book_store_app/app/network/token_refresher.dart';
import 'package:book_store_app/app/routes/app_pages.dart';
import 'package:book_store_app/utils/toast_util.dart';
import 'package:book_store_app/shared_prefrences/app_prefrences.dart';
import 'package:book_store_app/utils/util.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

class DioService {
  static Future<Dio> getDio({Map<String, dynamic>? headers}) async {
    final dio = Dio();

    dio.options.connectTimeout = const Duration(seconds: 30);
    dio.options.receiveTimeout = const Duration(seconds: 30);

    // ✅ DO NOT set Content-Type here — Dio sets it automatically based on
    // the request body type (FormData → multipart/form-data, Map → application/json).
    // Hardcoding it here breaks multipart file uploads.
    dio.options.headers = {
      'Accept': 'application/json',
      'Platform': Util.deviceType(),
      if (headers != null) ...headers,
    };

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final requiresAuth = options.extra['requiresAuth'] ?? false;

          if (requiresAuth) {
            final token = await AppPreferences.getAccessTokenAsync();
            if (token != null && token.isNotEmpty) {
              options.headers['Authorization'] = 'Bearer $token';
            }
          }

          // Let Dio manage Content-Type. Logs stay out of release builds:
          // response bodies hold personal data (addresses, orders).
          if (kDebugMode) {
            debugPrint("➡️ ${options.method} ${options.path}");
          }

          handler.next(options);
        },
        onError: (e, handler) async {
          if (kDebugMode) {
            debugPrint("❌ Dio Error: ${e.response?.statusCode}");
            debugPrint("❌ Response: ${e.response?.data}");
          }

          // 401 handling (refresh once, retry, end the session) lives in
          // AuthRefreshInterceptor, added below.

          // Always hand the error back down the chain — swallowing it here
          // (via a bare `return`) leaves the original request's Future
          // pending forever, so the calling screen's `finally` block never
          // runs and `isLoading` gets stuck true across navigations.
          handler.next(e);
        },
      ),
    );

    dio.interceptors.add(MaintenanceInterceptor());

    dio.interceptors.add(
      AuthRefreshInterceptor(
        dio: dio,
        refresher: TokenRefresher.instance,
        onSessionExpired: _endSession,
      ),
    );

    return dio;
  }

  static bool _endingSession = false;

  /// The refresh token was refused (password reset, suspension, expiry): drop
  /// the local session and send the user to login.
  static Future<void> _endSession() async {
    if (_endingSession) return;
    _endingSession = true;
    try {
      // Onboarding is a device-level flag, not session state.
      final hasSeenOnboarding = await AppPreferences.getHasSeenOnboarding();
      await AppPreferences.clearPreference();
      await AppPreferences.setHasSeenOnboarding(hasSeenOnboarding);
      await OfflineLibraryService.instance.clearAll();
      if (Get.isRegistered<MessagingSocketService>()) {
        Get.find<MessagingSocketService>().disconnect();
      }
      if (Get.isRegistered<NotificationsSocketService>()) {
        Get.find<NotificationsSocketService>().disconnect();
      }
      ToastUtil.showToast('Your session has expired. Please log in again.');
      if (Get.currentRoute != Routes.authTabView) {
        Get.offAllNamed(Routes.authTabView);
      }
    } finally {
      _endingSession = false;
    }
  }
}

// import 'package:book_store_app/shared_prefrences/app_prefrences.dart';
// import 'package:book_store_app/utils/util.dart';

// import 'package:dio/dio.dart';
// import 'package:dio_smart_retry/dio_smart_retry.dart';
// import 'package:flutter/material.dart';

// class DioService {
//   static final Dio _dio = Dio();

//   static Future<Dio> getDio({Map? headers}) async {
//     var token = await AppPreferences.getAccessTokenAsync();

//     _dio.options.headers['Authorization'] = "Bearer $token";
//     // _dio.options.headers["x-access-token"] = token;

//     if (headers != null) {
//       if (headers.containsKey("Authorization")) {
//         _dio.options.headers["Authorization"] =
//             "Bearer ${headers["Authorization"]}";
//       }

//       if (headers.containsKey("x-access-token")) {
//         _dio.options.headers["x-access-token"] = headers["x-access-token"];
//       }

//       _dio.options.headers['Content-Type'] = headers["Content-Type"];
//       _dio.options.headers['Cache-Control'] = headers["Cache-Control"];
//     }

//     _dio.options.headers['Accept'] = "application/json";
//     _dio.options.headers['Platform'] = Util.deviceType();

//     _dio.options.connectTimeout = const Duration(seconds: 30);
//     _dio.options.receiveTimeout = const Duration(seconds: 30);

//     ///Basic interceptor
//     _dio.interceptors.add(
//       InterceptorsWrapper(
//         onResponse: (response, handler) {
//           if (response.statusCode == 401 || response.statusCode == 423) {
//             debugPrint("401 or 423");
//             debugPrint("${response.data} 401 or 423");
//           } else {
//             handler.next(response);
//           }
//         },
//         onError: (error, errorInterceptorHandler) async {
//           if (error.response?.statusCode == 401 ||
//               error.response?.statusCode == 423) {
//             debugPrint("401 or 423");
//             debugPrint("${error.response?.data} 401 or 423");

//             return errorInterceptorHandler.next(error);

//             ///To check if user is already navigated to Login screen
//             // if (gt.Get.currentRoute != Routes.LOGIN) {
//             //   debugPrint("Navigating");
//             //
//             //   // Util.showToast("Session Expired");
//             //   // final MoreViewModel viewModel = Get.put(MoreViewModel());
//             //   //
//             //   // viewModel.logout();
//             //
//             //   var currentLanguage = AppPreferences.getCurrentLanguage();
//             //
//             //   await AppPreferences.clearPreference();
//             //
//             //   await AppPreferences.setCurrentLanguage(language: currentLanguage);
//             //
//             //   ///Updating to old language
//             //   await LocalizationService.updateLanguage(currentLanguage);
//             //
//             //   ///Unsubscribing to topics
//             //   await FcmService().unsubscribeToUserId();
//             //   await FcmService().unSubscribeToTopics();
//             //
//             //   // await _uaePassPlugin.signOut();
//             //
//             //   gt.Get.offAllNamed(Routes.LOGIN);
//             // }
//           } else {
//             errorInterceptorHandler.next(error);
//           }
//         },
//       ),
//     );

//     ///Retry interceptor
//     _dio.interceptors.add(
//       RetryInterceptor(
//         dio: _dio,
//         logPrint: (value) {
//           debugPrint("Retry --> $value");
//         },
//         retries: 0,
//         retryDelays: const [
//           // Duration(seconds: 1), // wait 1 sec before first retry
//           // Duration(seconds: 2), // wait 2 sec before second retry
//           // Duration(seconds: 3), // wait 3 sec before third retry
//         ],
//       ),
//     );

//     // _dio.interceptors.add(CurlLoggerDioInterceptor(printOnSuccess: true));

//     _dio.options;
//     return _dio;
//   }

//   // static Future<void> refreshToken(token) async {
//   //   NetworkUtil().post(url: NetworkEndpoints.refresh, hasHeader: true, token: token, formData: null).then((dynamic response) {
//   //     return response;
//   //   });
//   // }

//   // static Future<Response<dynamic>> _retry(RequestOptions requestOptions) async {
//   //   final options = Options(
//   //     method: requestOptions.method,
//   //     headers: requestOptions.headers,
//   //   );
//   //   return dio.request<dynamic>(requestOptions.path, data: requestOptions.data, queryParameters: requestOptions.queryParameters, options: options);
//   // }
// }
