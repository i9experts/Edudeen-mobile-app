import 'package:book_store_app/app/network/api_constaints.dart';
import 'package:book_store_app/app/network/api_error.dart';
import 'package:book_store_app/app/network/base_client.dart';
import 'package:dio/dio.dart';

/// Reasons for "Report this resource" on a product page (value -> label).
const productReportReasons = {
  'copyright': 'Copyright problem',
  'wrong_content': 'Wrong content',
  'offensive': 'Offensive',
  'spam': 'Spam',
  'other': 'Something else',
};

/// Reasons for "Report a file problem" in My Library.
const fileProblemReasons = {
  'file_wont_open': 'The file does not open',
  'file_wrong_content': 'Not what the listing says',
  'file_missing_pages': 'Pages are missing',
  'file_other': 'Something else',
};

class BuyerReportsRepository {
  BuyerReportsRepository({BaseClient? client}) : _client = client ?? BaseClient();
  final BaseClient _client;

  /// Both calls return the server's thank-you line, or throw a message to show.
  Future<String> reportProduct(String productId, {required String reason, required String note}) =>
      _send(ApiConstants.productReport(productId), reason, note, 'Could not send your report.');

  Future<String> reportFileProblem(String productId, {required String reason, required String note}) =>
      _send(ApiConstants.productFileProblem(productId), reason, note, 'Could not send your report.');

  Future<String> _send(String url, String reason, String note, String fallback) async {
    try {
      final r = await _client.post(url, data: {'reason': reason, 'note': note}, requiresAuth: true);
      return (r.data is Map ? (r.data as Map)['message']?.toString() : null) ?? 'Thanks. Edudeen will review this report.';
    } on DioException catch (e) {
      throw ApiError.fromDio(e) ?? fallback;
    }
  }
}
