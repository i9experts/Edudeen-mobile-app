import 'dart:io';

import 'package:book_store_app/app/data/models/seller_kyc_model.dart';
import 'package:book_store_app/app/network/api_constaints.dart';
import 'package:book_store_app/app/network/api_error.dart';
import 'package:book_store_app/app/network/base_client.dart';
import 'package:dio/dio.dart';

/// Seller identity verification. Every write throws a message to show.
class SellerKycRepository {
  final BaseClient _client = BaseClient();

  SellerKyc _read(Response res) => SellerKyc.fromJson(Map<String, dynamic>.from((res.data as Map)['data'] as Map));

  Future<SellerKyc> get() async => _read(await _client.get(ApiConstants.sellerKyc, requiresAuth: true));

  /// PUT: only the keys in [fields] change. Send null/'' to clear a value.
  Future<SellerKyc> save(Map<String, dynamic> fields) =>
      _write('Could not save your details.', () => _client.put(ApiConstants.sellerKyc, data: fields, requiresAuth: true));

  Future<SellerKyc> uploadDocument(String type, File file) => _write(
        'Could not upload the file.',
        () => _client.postMultipart(ApiConstants.sellerKycDocument(type), files: [file]),
      );

  Future<SellerKyc> submit() => _write('Could not submit for review.', () => _client.post(ApiConstants.sellerKycSubmit, requiresAuth: true));

  Future<SellerKyc> _write(String fallback, Future<Response> Function() call) async {
    try {
      return _read(await call());
    } on DioException catch (e) {
      throw ApiError.fromDio(e) ?? fallback;
    }
  }
}
