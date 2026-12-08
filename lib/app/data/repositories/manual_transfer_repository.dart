import 'dart:io';
import 'package:book_store_app/app/network/api_error.dart';
import 'package:book_store_app/app/data/models/payment/manual_payment_model.dart';
import 'package:book_store_app/app/network/api_constaints.dart';
import 'package:book_store_app/app/network/base_client.dart';
import 'package:book_store_app/app/network/dio_exception_handler.dart';
import 'package:book_store_app/utils/toast_util.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

/// The Pakistan "pay into the platform's own bank account, upload proof"
/// track — `api/payment/manual-transfer/*`. Same `{success, message, data}`
/// envelope as `CheckoutRepository`'s COD methods (its sibling routes
/// under `api/payment/*`).
class ManualTransferRepository {
  final BaseClient _client = BaseClient();

  /// GET /api/payment/manual-transfer/bank-details?checkoutId=
  /// Backend 5adba44: `checkoutId` is required (400 "checkoutId is required";
  /// 404 "Checkout not found" when it is not the buyer's). Response:
  /// {payeeName, bankName, accountTitle, accountNumber, iban, jazzcashNumber,
  /// easypaisaNumber, instructions, usdToPkrRate}.
  Future<ManualPaymentBankDetails?> getBankDetails(String checkoutId) async {
    if (checkoutId.isEmpty) return null;
    try {
      final response = await _client.get(
        ApiConstants.manualTransferBankDetails,
        queryParameters: {'checkoutId': checkoutId},
        requiresAuth: true,
      );
      if (response.data['success'] == true) {
        return ManualPaymentBankDetails.fromJson(response.data['data'] as Map<String, dynamic>);
      }
      ToastUtil.showToast(ApiError.msg(response.data['message']) ?? 'Bank transfer is not available right now.');
      return null;
    } on DioException catch (e) {
      DioExceptionHandler.handleDioException(e);
      return null;
    } catch (e) {
      debugPrint('❌ getBankDetails error: $e');
      return null;
    }
  }

  /// POST /api/payment/manual-transfer/submit (multipart) — places the
  /// order(s) and attaches the buyer's uploaded receipt in one step.
  static String manualProofKey(String checkoutId, File f) =>
      'manual-proof:$checkoutId:${f.path.split('/').last}:${f.existsSync() ? f.lengthSync() : 0}';

  Future<({bool success, ManualPaymentProof? proof, String? message})> submitPayment({
    required String checkoutId,
    required File proofImage,
    String? transactionReference,
    String? senderName,
  }) async {
    try {
      final filename = proofImage.path.split('/').last;
      final formData = FormData.fromMap({
        'checkoutId': checkoutId,
        if (transactionReference != null && transactionReference.isNotEmpty) 'transactionReference': transactionReference,
        if (senderName != null && senderName.isNotEmpty) 'senderName': senderName,
        'file': await MultipartFile.fromFile(proofImage.path, filename: filename),
      });

      final response = await _client.post(
        ApiConstants.manualTransferSubmit,
        data: formData,
        requiresAuth: true,
        // Same checkout + same file = same key, so a double tap or retry
        // cannot create two proofs (IdempotencyInterceptor on submit).
        headers: {'Idempotency-Key': manualProofKey(checkoutId, proofImage)},
      );

      if (response.data['success'] == true) {
        final data = response.data['data'] as Map<String, dynamic>;
        return (
          success: true,
          proof: ManualPaymentProof.fromJson(data['proof'] as Map<String, dynamic>),
          message: ApiError.msg(response.data['message']),
        );
      }
      return (success: false, proof: null, message: ApiError.msg(response.data['message']));
    } on DioException catch (e) {
      final data = e.response?.data;
      final message = data is Map ? ApiError.msg(data['message']) : null;
      DioExceptionHandler.handleDioException(e, showToast: false);
      return (success: false, proof: null, message: message ?? 'Failed to submit payment proof');
    } catch (e) {
      debugPrint('❌ submitPayment error: $e');
      return (success: false, proof: null, message: 'Failed to submit payment proof');
    }
  }

  /// POST /api/payment/manual-transfer/:proofId/reupload (multipart) — after
  /// a rejection, try again with a fresh screenshot/reference.
  Future<({bool success, ManualPaymentProof? proof, String? message})> reuploadPayment({
    required String proofId,
    required File proofImage,
    String? transactionReference,
    String? senderName,
  }) async {
    try {
      final filename = proofImage.path.split('/').last;
      final formData = FormData.fromMap({
        if (transactionReference != null && transactionReference.isNotEmpty) 'transactionReference': transactionReference,
        if (senderName != null && senderName.isNotEmpty) 'senderName': senderName,
        'file': await MultipartFile.fromFile(proofImage.path, filename: filename),
      });

      final response = await _client.post(
        ApiConstants.manualTransferReupload(proofId),
        data: formData,
        requiresAuth: true,
      );

      if (response.data['success'] == true) {
        return (
          success: true,
          proof: ManualPaymentProof.fromJson(response.data['data'] as Map<String, dynamic>),
          message: ApiError.msg(response.data['message']),
        );
      }
      return (success: false, proof: null, message: ApiError.msg(response.data['message']));
    } on DioException catch (e) {
      final data = e.response?.data;
      final message = data is Map ? ApiError.msg(data['message']) : null;
      DioExceptionHandler.handleDioException(e, showToast: false);
      return (success: false, proof: null, message: message ?? 'Failed to re-upload payment proof');
    } catch (e) {
      debugPrint('❌ reuploadPayment error: $e');
      return (success: false, proof: null, message: 'Failed to re-upload payment proof');
    }
  }

  /// GET /api/payment/manual-transfer/:proofId — poll this to refresh status.
  Future<ManualPaymentProof?> getProofStatus(String proofId) async {
    try {
      final response = await _client.get(ApiConstants.manualTransferProofById(proofId), requiresAuth: true);
      if (response.data['success'] == true) {
        return ManualPaymentProof.fromJson(response.data['data'] as Map<String, dynamic>);
      }
      return null;
    } on DioException catch (e) {
      DioExceptionHandler.handleDioException(e, showToast: false);
      return null;
    } catch (e) {
      debugPrint('❌ getProofStatus error: $e');
      return null;
    }
  }

  /// GET /api/payment/manual-transfer — every proof the buyer has ever submitted.
  Future<List<ManualPaymentProof>> getMyProofs() async {
    try {
      final response = await _client.get(ApiConstants.manualTransferMyProofs, requiresAuth: true);
      if (response.data['success'] == true) {
        return (response.data['data'] as List).cast<Map<String, dynamic>>().map(ManualPaymentProof.fromJson).toList();
      }
      return [];
    } on DioException catch (e) {
      DioExceptionHandler.handleDioException(e);
      return [];
    } catch (e) {
      debugPrint('❌ getMyProofs error: $e');
      return [];
    }
  }
}
