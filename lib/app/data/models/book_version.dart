import 'package:book_store_app/app/modules/category/models/product_model.dart';

/// One edition of the same book (`GET /api/products/versions/:id`): the
/// original, a translation, a sharh (commentary) or a summary.
class BookVersion {
  const BookVersion({
    required this.product,
    required this.bookType,
    this.translator,
    this.commentator,
    this.author,
    this.language,
    this.isCurrent = false,
  });

  final ProductModel product;

  /// original | translation | commentary | summary.
  final String bookType;
  final String? translator;
  final String? commentator;
  final String? author;

  /// ur | en | ar | mixed.
  final String? language;
  final bool isCurrent;

  factory BookVersion.fromJson(Map<String, dynamic> json) {
    String? text(Object? v) {
      final s = v?.toString().trim() ?? '';
      return s.isEmpty ? null : s;
    }

    return BookVersion(
      product: ProductModel.fromJson(json),
      bookType: text(json['bookType']) ?? 'original',
      translator: text(json['translator']),
      commentator: text(json['commentator']),
      author: text(json['bookAuthor']),
      language: text(json['bookLanguage']),
      isCurrent: json['isCurrent'] == true,
    );
  }
}
