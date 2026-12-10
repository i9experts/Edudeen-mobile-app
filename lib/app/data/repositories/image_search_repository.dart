import 'dart:io';

import 'package:book_store_app/app/modules/category/models/product_model.dart';
import 'package:book_store_app/app/network/api_constaints.dart';
import 'package:book_store_app/app/network/api_error.dart';
import 'package:book_store_app/app/network/base_client.dart';
import 'package:book_store_app/shared_prefrences/app_prefrences.dart';
import 'package:book_store_app/utils/upload_rules.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:http_parser/http_parser.dart';

/// What the server read from the photo (never computed on the device).
class PhotoReading {
  const PhotoReading({this.title = '', this.subject = '', this.classLevel = '', this.keywords = const []});

  final String title;
  final String subject;
  final String classLevel;
  final List<String> keywords;

  bool get isEmpty => title.isEmpty && subject.isEmpty && classLevel.isEmpty && keywords.isEmpty;

  factory PhotoReading.fromJson(Map<String, dynamic> json) => PhotoReading(
        title: (json['title'] ?? '').toString(),
        subject: (json['subject'] ?? '').toString(),
        classLevel: (json['classLevel'] ?? '').toString(),
        keywords: (json['keywords'] as List? ?? const []).map((e) => e.toString()).where((e) => e.isNotEmpty).toList(),
      );
}

/// `POST /api/search/by-image`. [available] false = the feature is switched off
/// on the server (or the call could not be made), so a retry may not help.
class PhotoSearchResult {
  const PhotoSearchResult({this.available = true, this.message, this.reading = const PhotoReading(), this.products = const []});

  final bool available;
  final String? message;
  final PhotoReading reading;

  /// Best match first, in the server's order.
  final List<ProductModel> products;

  factory PhotoSearchResult.fromJson(Map<String, dynamic> json) {
    final data = json['data'] is Map ? Map<String, dynamic>.from(json['data'] as Map) : const <String, dynamic>{};
    final products = <ProductModel>[];
    for (final raw in data['products'] as List? ?? const []) {
      try {
        products.add(ProductModel.fromJson(Map<String, dynamic>.from(raw as Map)));
      } catch (e) {
        debugPrint('photo search: product skipped: $e');
      }
    }
    return PhotoSearchResult(
      available: json['available'] != false,
      message: ApiError.fromBody(json),
      reading: json['reading'] is Map ? PhotoReading.fromJson(Map<String, dynamic>.from(json['reading'] as Map)) : const PhotoReading(),
      products: products,
    );
  }
}

/// A failed photo search with a message safe to show.
class PhotoSearchException implements Exception {
  const PhotoSearchException(this.message, {this.canRetry = true});
  final String message;
  final bool canRetry;
}

class ImageSearchRepository {
  final BaseClient _client = BaseClient();

  /// The photo is sent once and not stored by the server. Guests may search;
  /// a session is attached when there is one (member prices).
  Future<PhotoSearchResult> searchByImage(File photo) async {
    final name = photo.path.split('/').last;
    try {
      final form = FormData.fromMap({
        'image': await MultipartFile.fromFile(
          photo.path,
          filename: name,
          contentType: MediaType.parse(UploadRules.mimeFromExtension(name)),
        ),
      });
      final response = await _client.post(
        ApiConstants.searchByImage,
        data: form,
        requiresAuth: await AppPreferences.isLoggedIn(),
        // Reading the photo takes longer than a normal request.
        receiveTimeout: const Duration(seconds: 45),
      );
      return PhotoSearchResult.fromJson(Map<String, dynamic>.from(response.data as Map));
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      throw PhotoSearchException(
        status == 413
            ? 'This photo is too large. Please choose a smaller one.'
            : ApiError.fromDio(e) ?? 'Search by photo failed. Please check your connection and try again.',
        // 429 = today's limit (or the per-minute throttle): retrying right away fails again.
        canRetry: status != 429,
      );
    }
  }
}
