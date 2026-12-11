import 'package:book_store_app/app/data/models/rating/review_model.dart';

/// One row of GET /api/rating/store/:storeId/reviews (public).
class StoreReview {
  const StoreReview({
    required this.rating,
    required this.customerName,
    this.comment = '',
    this.verified = false,
    this.usedFor,
    this.sellerReply,
    this.productTitle,
    this.createdAt,
    this.media = const [],
    this.video,
  });

  final int rating;
  final String customerName;
  final String comment;
  final bool verified;
  final String? usedFor;
  final String? sellerReply;
  final String? productTitle;
  final DateTime? createdAt;
  final List<String> media;
  final ReviewVideo? video;

  factory StoreReview.fromJson(Map<String, dynamic> j) {
    final product = j['product'];
    final reply = j['sellerReply'];
    String? nonEmpty(dynamic v) => v == null || '$v'.trim().isEmpty ? null : '$v';
    return StoreReview(
      rating: (j['rating'] as num?)?.toInt() ?? 0,
      customerName: nonEmpty(j['customerName']) ?? 'Customer',
      comment: '${j['comment'] ?? ''}'.trim(),
      verified: j['isVerifiedPurchase'] == true,
      usedFor: nonEmpty(j['usedFor']),
      sellerReply: reply is Map ? nonEmpty(reply['text']) : null,
      productTitle: product is Map ? nonEmpty(product['title']) : null,
      createdAt: DateTime.tryParse('${j['createdAt'] ?? ''}'),
      media: (j['media'] as List?)?.map((e) => '$e').toList() ?? const [],
      video: ReviewVideo.fromJson(j['video']),
    );
  }
}

class StoreReviewsPage {
  const StoreReviewsPage({required this.reviews, required this.averageRating, required this.totalReviews, required this.page, required this.totalPages});
  final List<StoreReview> reviews;
  final double averageRating;
  final int totalReviews;
  final int page;
  final int totalPages;

  bool get hasMore => page < totalPages;

  factory StoreReviewsPage.fromJson(Map<String, dynamic> data) {
    final stats = data['stats'] is Map ? Map<String, dynamic>.from(data['stats'] as Map) : const <String, dynamic>{};
    final pg = data['pagination'] is Map ? Map<String, dynamic>.from(data['pagination'] as Map) : const <String, dynamic>{};
    return StoreReviewsPage(
      reviews: (data['reviews'] as List? ?? []).whereType<Map>().map((e) => StoreReview.fromJson(Map<String, dynamic>.from(e))).toList(),
      averageRating: (stats['averageRating'] as num?)?.toDouble() ?? 0,
      totalReviews: (stats['totalReviews'] as num?)?.toInt() ?? 0,
      page: (pg['page'] as num?)?.toInt() ?? 1,
      totalPages: (pg['totalPages'] as num?)?.toInt() ?? 1,
    );
  }
}
