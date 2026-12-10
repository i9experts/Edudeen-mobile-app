import 'dart:io';

import 'package:book_store_app/app/data/models/payment/manual_payment_model.dart';
import 'package:book_store_app/app/network/api_constaints.dart';
import 'package:book_store_app/app/network/api_error.dart';
import 'package:book_store_app/app/network/base_client.dart';
import 'package:dio/dio.dart';

/// The advance a buyer owes on a cash-on-delivery order (server figures).
class CodAdvance {
  const CodAdvance({
    required this.orderId,
    this.orderNumber = '',
    this.currency = 'PKR',
    this.amount = 0,
    this.onDelivery = 0,
    this.status = 'requested',
    this.dueBy,
    this.freeDelivery = false,
    this.rejectReason,
    this.bank,
  });

  final String orderId;
  final String orderNumber;
  final String currency;
  final double amount;
  final double onDelivery;

  /// requested | proof_submitted | paid | waived | expired | cancelled
  final String status;
  final DateTime? dueBy;

  /// true: paid for the free delivery offer (unpaid = delivery is charged),
  /// false: unpaid orders are cancelled.
  final bool freeDelivery;
  final String? rejectReason;

  /// The platform's account for a bank transfer; null = not available.
  final ManualPaymentBankDetails? bank;

  bool get canPay => status == 'requested';

  factory CodAdvance.fromJson(Map<String, dynamic> json) {
    final bank = json['bank'] is Map ? Map<String, dynamic>.from(json['bank'] as Map) : null;
    final proof = json['proof'] is Map ? json['proof'] as Map : null;
    return CodAdvance(
      orderId: (json['orderId'] ?? '').toString(),
      orderNumber: (json['orderNumber'] ?? '').toString(),
      currency: json['currency'] as String? ?? 'PKR',
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
      onDelivery: (json['onDelivery'] as num?)?.toDouble() ?? 0,
      status: json['status'] as String? ?? 'requested',
      dueBy: DateTime.tryParse((json['dueBy'] ?? '').toString())?.toLocal(),
      freeDelivery: json['purpose'] == 'delivery_offer',
      rejectReason: proof?['rejectReason'] as String?,
      bank: bank == null ? null : ManualPaymentBankDetails.fromJson(bank),
    );
  }
}

class TrustException implements Exception {
  const TrustException(this.message);
  final String message;
}

class TrustRepository {
  TrustRepository({BaseClient? client}) : _client = client ?? BaseClient();
  final BaseClient _client;

  static const String _generic = 'Something went wrong. Please try again.';

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on DioException catch (e) {
      throw TrustException(ApiError.fromDio(e) ?? _generic);
    } on TrustException {
      rethrow;
    } catch (_) {
      throw const TrustException(_generic);
    }
  }

  /// Sends the code to the delivery address phone; returns the masked number.
  Future<String?> sendCodOtp(String checkoutId, {required String lang}) => _guard(() async {
        final response = await _client.post(ApiConstants.codOtpSend, data: {'checkoutId': checkoutId, 'lang': lang}, requiresAuth: true);
        final data = response.data['data'];
        return data is Map ? data['sentTo'] as String? : null;
      });

  Future<void> verifyCodOtp(String checkoutId, String otp) => _guard(() async {
        await _client.post(ApiConstants.codOtpVerify, data: {'checkoutId': checkoutId, 'otp': otp}, requiresAuth: true);
      });

  /// Null when the order has no advance (most orders).
  Future<CodAdvance?> advance(String orderId) => _guard(() async {
        final response = await _client.get(ApiConstants.codAdvance(orderId), requiresAuth: true);
        final data = response.data['data'];
        return data is Map ? CodAdvance.fromJson(Map<String, dynamic>.from(data)) : null;
      });

  Future<CodAdvance> submitAdvanceProof(String orderId, File receipt, {String reference = ''}) => _guard(() async {
        final response = await _client.postMultipart(
          ApiConstants.codAdvanceBank(orderId),
          files: [receipt],
          fieldName: 'file',
          additionalData: {if (reference.isNotEmpty) 'reference': reference},
        );
        return CodAdvance.fromJson(Map<String, dynamic>.from(response.data['data'] as Map));
      });
}
