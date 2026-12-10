import 'dart:io';
import 'package:book_store_app/app/network/dio_service.dart';
import 'package:dio/dio.dart';
import 'package:book_store_app/utils/upload_rules.dart';
import 'package:http_parser/http_parser.dart';
import 'package:flutter/foundation.dart';

class BaseClient {
  Future<Response> get(
    String url, {
    Map<String, dynamic>? queryParameters,
    dynamic data,
    bool requiresAuth = false,
    ResponseType? responseType,
  }) async {
    final dio = await DioService.getDio();
    if (kDebugMode) debugPrint("GET → $url");

    return dio.get(
      url,
      queryParameters: queryParameters,
      data: data,
      options: Options(
        extra: {'requiresAuth': requiresAuth},
        responseType: responseType,
      ),
    );
  }

  Future<Response> post(
    String url, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    bool requiresAuth = true,
    Map<String, dynamic>? headers,
    Duration? receiveTimeout,
  }) async {
    final dio = await DioService.getDio();
    if (kDebugMode) debugPrint("POST → $url");

    return dio.post(
      url,
      data: data,
      queryParameters: queryParameters,
      options: Options(
        // FormData: leave null so Dio auto-sets multipart/form-data + boundary.
        // Everything else: explicitly application/json.
        contentType: data is FormData ? null : 'application/json',
        headers: headers,
        extra: {'requiresAuth': requiresAuth},
        receiveTimeout: receiveTimeout,
      ),
    );
  }

  Future<Response> put(
    String url, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    bool requiresAuth = true,
  }) async {
    final dio = await DioService.getDio();
    if (kDebugMode) debugPrint("PUT → $url");

    return dio.put(
      url,
      data: data,
      queryParameters: queryParameters,
      options: Options(extra: {'requiresAuth': requiresAuth}),
    );
  }

  Future<Response> patch(
    String url, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    bool requiresAuth = true,
    Map<String, dynamic>? headers,
  }) async {
    final dio = await DioService.getDio();
    if (kDebugMode) debugPrint("PATCH → $url");

    return dio.patch(
      url,
      data: data,
      queryParameters: queryParameters,
      options: Options(
        contentType: data is FormData ? null : 'application/json',
        headers: headers,
        extra: {'requiresAuth': requiresAuth},
      ),
    );
  }

  Future<Response> delete(
    String url, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    bool requiresAuth = true,
  }) async {
    final dio = await DioService.getDio();
    if (kDebugMode) debugPrint("DELETE → $url");

    return dio.delete(
      url,
      data: data,
      queryParameters: queryParameters,
      options: Options(extra: {'requiresAuth': requiresAuth}),
    );
  }

  /// Multipart upload helper — builds FormData from files + optional fields.
  Future<Response> postMultipart(
    String url, {
    required List<File> files,
    String fieldName = 'file',
    Map<String, dynamic>? additionalData,
    bool requiresAuth = true,
  }) async {
    final dio = await DioService.getDio();
    final map = <String, dynamic>{};

    for (final file in files) {
      final name = file.path.split('/').last;

      map[fieldName] = await MultipartFile.fromFile(
        file.path,
        filename: name,
        contentType: MediaType.parse(UploadRules.mimeFromExtension(name)),
      );
    }

    if (additionalData != null) map.addAll(additionalData);

    return dio.post(
      url,
      data: FormData.fromMap(map),
      options: Options(
        extra: {'requiresAuth': requiresAuth},
        // ✅ No contentType override — Dio sets multipart/form-data automatically
      ),
    );
  }

  /// Streaming POST — for SSE endpoints.
  Future<ResponseBody> postStream(
    String url, {
    required Map<String, dynamic> data,
    Map<String, dynamic>? headers,
  }) async {
    final dio = await DioService.getDio(headers: headers);
    dio.options.responseType = ResponseType.stream;

    final response = await dio.post(url, data: data);
    return response.data as ResponseBody;
  }
}
