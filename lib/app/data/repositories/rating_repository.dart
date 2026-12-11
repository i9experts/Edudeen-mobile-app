import 'package:book_store_app/app/data/models/rating/review_model.dart';
import 'package:book_store_app/app/network/api_constaints.dart';
import 'package:book_store_app/app/network/api_error.dart';
import 'package:book_store_app/app/network/base_client.dart';
import 'package:book_store_app/app/network/dio_exception_handler.dart';
import 'package:book_store_app/shared_prefrences/app_prefrences.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

/// Product reviews — `solvexo-api`'s `/api/rating/*` (`RatingController`).
/// Outcome of `POST /rating/add-review`.
class ReviewResult {
  const ReviewResult.ok()
      : success = true,
        notEligible = false,
        message = null;
  const ReviewResult.notEligible(this.message)
      : success = false,
        notEligible = true;
  const ReviewResult.failed(this.message)
      : success = false,
        notEligible = false;

  final bool success;
  final bool notEligible;
  final String? message;
}

/// AddReviewDto limits (rating.dto, backend 5adba44).
class ReviewRules {
  static const commentMax = 2000;
  static const maxPhotos = 4;
  static const usedFor = ['home', 'classroom', 'school'];
  static String usedForLabel(String v) => switch (v) { 'home' => 'At home', 'classroom' => 'In class', _ => 'At school' };
}

/// Reasons a buyer can report a review: the server's codes
/// (`GET /api/rating/report-reasons`, backend fix #6) with app labels.
/// `other` needs at least [otherMin] characters; text is at most [textMax].
class ReportReasons {
  static const codes = ['spam', 'abusive', 'off_topic', 'personal_info', 'wrong_product', 'other'];
  static const otherMin = 5;
  static const textMax = 300;
  static String label(String code) => switch (code) {
        'spam' => 'Spam or advertising',
        'abusive' => 'Offensive or abusive',
        'off_topic' => 'Not about this product',
        'personal_info' => 'Shares personal information',
        'wrong_product' => 'Wrong product',
        _ => 'Other',
      };
}

class RatingRepository {
  RatingRepository({BaseClient? client}) : _client = client ?? BaseClient();
  final BaseClient _client;

  /// Buyer report: POST /api/rating/:reviewId/report-by-buyer
  /// {reasonCode, text?} -> 201. 409 = already reported by this buyer,
  /// 429 = too many reports today; [message] is the server's text.
  Future<({bool ok, bool alreadyReported, String? message})> reportReview({
    required String reviewId,
    required String reasonCode,
    String text = '',
  }) async {
    try {
      final res = await _client.post(
        ApiConstants.reportReviewByBuyer(reviewId),
        data: {'reasonCode': reasonCode, if (text.trim().isNotEmpty) 'text': text.trim()},
        requiresAuth: true,
      );
      final b = res.data;
      return (ok: b is Map && b['success'] == true, alreadyReported: false, message: ApiError.fromBody(b));
    } on DioException catch (e) {
      return (ok: false, alreadyReported: e.response?.statusCode == 409, message: ApiError.fromDio(e));
    }
  }

  /// Writes a new review, or — if the buyer already reviewed this product —
  /// appends an extra comment to it (mirrors the backend's `addReview`
  /// upsert-like behaviour).
  ///
  /// A 403 means the buyer has no qualifying purchase of this product (only
  /// verified purchasers may review) — reported via [ReviewResult.notEligible]
  /// so the screen can explain it instead of showing a generic failure.
  Future<ReviewResult> addReview({
    required String productId,
    String? productVariantId,
    String? orderId,
    double? rating,
    String? comment,
    bool? isAnonymous,
    String? usedFor,
    List<String> media = const [],
    ReviewVideo? video,
  }) async {
    try {
      final response = await _client.post(
        ApiConstants.addReview,
        data: {
          'productId': productId,
          if (productVariantId != null) 'productVariantId': productVariantId,
          if (orderId != null) 'orderId': orderId,
          if (rating != null) 'rating': rating,
          if (comment != null && comment.isNotEmpty) 'comment': comment,
          if (isAnonymous != null) 'isAnonymous': isAnonymous,
          if (usedFor != null) 'usedFor': usedFor,
          if (media.isNotEmpty) 'media': media,
          if (video != null) 'video': video.toJson(),
        },
      );
      if (response.data['success'] == true) return const ReviewResult.ok();
      return ReviewResult.failed(ApiError.fromBody(response.data));
    } on DioException catch (e) {
      if (e.response?.statusCode == 403) {
        return ReviewResult.notEligible(
          ApiError.fromDio(e) ??
              'Only customers who purchased this product can review it.',
        );
      }
      return ReviewResult.failed(
        ApiError.fromDio(e) ?? 'Could not submit your review. Please try again.',
      );
    } catch (e) {
      debugPrint('❌ addReview error: $e');
      return const ReviewResult.failed('Could not submit your review.');
    }
  }

  Future<bool> editReview(String reviewId, {double? rating, String? comment}) async {
    try {
      final response = await _client.patch(
        ApiConstants.editReview(reviewId),
        data: {
          if (rating != null) 'rating': rating,
          if (comment != null) 'comment': comment,
        },
      );
      return response.data['success'] == true;
    } on DioException catch (e) {
      DioExceptionHandler.handleDioException(e);
      return false;
    } catch (e) {
      debugPrint('❌ editReview error: $e');
      return false;
    }
  }

  Future<bool> deleteReview(String reviewId) async {
    try {
      final response = await _client.delete(ApiConstants.deleteReview(reviewId));
      return response.data['success'] == true;
    } on DioException catch (e) {
      DioExceptionHandler.handleDioException(e);
      return false;
    } catch (e) {
      debugPrint('❌ deleteReview error: $e');
      return false;
    }
  }

  /// GET /api/rating/my-reviews; throws so the screen can offer Retry.
  Future<List<ReviewModel>> fetchMyReviews({int page = 1}) async {
    final r = await _client.get(ApiConstants.myReviews, requiresAuth: true, queryParameters: {'page': page, 'limit': 50});
    final data = r.data['data'] as Map<String, dynamic>;
    return (data['reviews'] as List? ?? []).map((e) => ReviewModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<({List<ReviewModel> reviews, int total, int totalPages})> getMyReviews({int page = 1}) async {
    try {
      final response = await _client.get(
        ApiConstants.myReviews,
        requiresAuth: true,
        queryParameters: {'page': page},
      );
      final data = response.data['data'] as Map<String, dynamic>;
      final pagination = data['pagination'] as Map<String, dynamic>? ?? {};
      final reviews = (data['reviews'] as List? ?? [])
          .map((r) => ReviewModel.fromJson(r as Map<String, dynamic>))
          .toList();
      return (
        reviews: reviews,
        total: pagination['total'] as int? ?? reviews.length,
        totalPages: pagination['totalPages'] as int? ?? 1,
      );
    } on DioException catch (e) {
      DioExceptionHandler.handleDioException(e);
      return (reviews: <ReviewModel>[], total: 0, totalPages: 0);
    } catch (e) {
      debugPrint('❌ getMyReviews error: $e');
      return (reviews: <ReviewModel>[], total: 0, totalPages: 0);
    }
  }

  /// [sort]: newest | oldest | highest_rating | lowest_rating | most_helpful.
  /// Sends auth when logged in so the backend can fill `helpfulByMe`
  /// (the route uses an optional-JWT guard, so guests still work).
  Future<({ReviewStats stats, List<ReviewModel> reviews, bool hasMore})> getProductReviews(
    String productId, {
    int page = 1,
    int limit = 10,
    String? sort,
    bool? hasMedia,
    bool? verifiedOnly,
  }) async {
    try {
      final response = await _client.get(
        ApiConstants.productReviews(productId),
        requiresAuth: await AppPreferences.isLoggedIn(),
        queryParameters: {
          'page': page,
          'limit': limit,
          if (sort != null) 'sort': sort,
          if (hasMedia == true) 'hasMedia': 'true',
          if (verifiedOnly == true) 'verifiedOnly': 'true',
        },
      );
      final data = response.data['data'] as Map<String, dynamic>;
      final pagination = data['pagination'] as Map<String, dynamic>? ?? {};
      final reviews = (data['reviews'] as List? ?? [])
          .map((r) => ReviewModel.fromJson(r as Map<String, dynamic>))
          .toList();
      final currentPage = pagination['page'] as int? ?? page;
      final totalPages = pagination['totalPages'] as int? ?? 1;
      return (
        stats: ReviewStats.fromJson(data['stats'] as Map<String, dynamic>? ?? {}),
        reviews: reviews,
        hasMore: currentPage < totalPages,
      );
    } on DioException catch (e) {
      DioExceptionHandler.handleDioException(e);
      return (stats: const ReviewStats(), reviews: <ReviewModel>[], hasMore: false);
    } catch (e) {
      debugPrint('❌ getProductReviews error: $e');
      return (stats: const ReviewStats(), reviews: <ReviewModel>[], hasMore: false);
    }
  }

  /// Toggles the caller's "helpful" vote on a review. Returns the new
  /// `(helpfulCount, helpfulByMe)` from the backend, or null on failure.
  Future<({int helpfulCount, bool helpfulByMe})?> toggleHelpful(String reviewId) async {
    try {
      final response = await _client.post(ApiConstants.reviewHelpful(reviewId));
      if (response.data['success'] == true) {
        final data = response.data['data'] as Map<String, dynamic>? ?? {};
        return (
          helpfulCount: data['helpfulCount'] as int? ?? 0,
          helpfulByMe: data['helpfulByMe'] as bool? ?? false,
        );
      }
      return null;
    } on DioException catch (e) {
      DioExceptionHandler.handleDioException(e);
      return null;
    } catch (e) {
      debugPrint('❌ toggleHelpful error: $e');
      return null;
    }
  }
}
