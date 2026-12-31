import 'package:book_store_app/app/data/models/refund_request_model.dart';
import 'package:book_store_app/app/network/api_error.dart';
import 'package:book_store_app/app/network/api_constaints.dart';
import 'package:book_store_app/app/network/base_client.dart';
import 'package:book_store_app/app/network/dio_exception_handler.dart';
import 'package:book_store_app/utils/toast_util.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

/// Item-level refund request flow — `api/refund-request` — supersedes the old
/// free-text `orders/return-request`/`orders/returns`/`orders/return-action`
/// endpoints (left in place, unused, pending later removal).
class RefundRequestRepository {
  final BaseClient _client = BaseClient();
  static const _uuid = Uuid();

  /// Mutating POST is idempotent server-side — send a fresh key per attempt
  /// so a double-tap/retry can't create two refund requests.
  Map<String, dynamic> get _idempotencyHeader => {'Idempotency-Key': _uuid.v4()};

  /// Downloaded files on this order that may be refunded for a reported file problem, by item id.
  /// An empty map when there are none or the call fails (the normal refund form still works).
  Future<Map<String, FileRefundOption>> fileProblemOptions(String orderId) async {
    try {
      final r = await _client.get(ApiConstants.refundFileProblem(orderId), requiresAuth: true);
      final d = r.data is Map ? (r.data as Map)['data'] : null;
      return {
        if (d is List)
          for (final e in d)
            if (e is Map) '${e['itemId']}': FileRefundOption.fromJson(e),
      };
    } catch (_) {
      return const {};
    }
  }

  /// POST /api/refund-request/:id/return-shipment - the parcel sent back for
  /// an approved request (record only).
  Future<bool> sendReturnShipment(String requestId, {required String carrier, required String trackingNumber, String? note}) async {
    try {
      final response = await _client.post(
        ApiConstants.refundReturnShipment(requestId),
        data: {'carrier': carrier, 'trackingNumber': trackingNumber, if ((note ?? '').isNotEmpty) 'note': note},
        requiresAuth: true,
      );
      if (response.data['success'] == true) return true;
      ToastUtil.showToast(ApiError.msg(response.data['message']) ?? 'Could not save the tracking. Please try again.');
      return false;
    } on DioException catch (e) {
      DioExceptionHandler.handleDioException(e);
      return false;
    } catch (_) {
      ToastUtil.showToast('Could not save the tracking. Please try again.');
      return false;
    }
  }

  /// POST /api/refund-request
  Future<bool> create({
    required String orderId,
    required String sellerOrderId,
    required List<String> itemIds,
    required String reasonCode,
    required String note,
    List<String> evidenceImages = const [],
  }) async {
    try {
      // CreateRefundRequestDto (5adba44): reasonCode + note (20-1000) +
      // up to 4 evidenceImages (uploaded image links); `reason` defaults to
      // the code's label on the server.
      final response = await _client.post(
        ApiConstants.createRefundRequest,
        data: {
          'orderId': orderId,
          'sellerOrderId': sellerOrderId,
          'itemIds': itemIds,
          'reasonCode': reasonCode,
          'note': note,
          if (evidenceImages.isNotEmpty) 'evidenceImages': evidenceImages,
        },
        headers: _idempotencyHeader,
        requiresAuth: true,
      );

      if (response.data['success'] == true) return true;

      ToastUtil.showToast(
        ApiError.msg(response.data['message']) ?? 'Failed to submit refund request.',
      );
      return false;
    } on DioException catch (e) {
      debugPrint('❌ RefundRequestRepository.create DioException: ${e.response?.statusCode}');
      debugPrint('   Response: ${e.response?.data}');
      DioExceptionHandler.handleDioException(e);
      return false;
    } catch (e) {
      debugPrint('❌ RefundRequestRepository.create error: $e');
      ToastUtil.showToast('Failed to submit refund request.');
      return false;
    }
  }

  /// GET /api/refund-request/mine: the buyer's own requests, newest first.
  /// Throws on failure so the screen can show a Retry.
  Future<List<RefundRequestModel>> listMine() async {
    final response = await _client.get(ApiConstants.myRefundRequests, requiresAuth: true);
    final body = response.data;
    if (body is! Map || body['success'] != true) {
      throw StateError('refund-request/mine was not successful');
    }
    return [
      for (final e in (body['data'] as List? ?? const []))
        if (e is Map) RefundRequestModel.fromJson(Map<String, dynamic>.from(e)),
    ];
  }

  /// GET /api/refund-request/order/:orderId
  Future<List<RefundRequestModel>> listForOrder(String orderId) async {
    try {
      final response = await _client.get(
        ApiConstants.refundRequestsForOrder(orderId),
        requiresAuth: true,
      );

      if (response.data['success'] == true) {
        return (response.data['data'] as List? ?? [])
            .map((e) => RefundRequestModel.fromJson(e as Map<String, dynamic>))
            .toList();
      }

      return [];
    } on DioException catch (e) {
      debugPrint('❌ RefundRequestRepository.listForOrder DioException: ${e.response?.statusCode}');
      debugPrint('   Response: ${e.response?.data}');
      DioExceptionHandler.handleDioException(e);
      return [];
    } catch (e) {
      debugPrint('❌ RefundRequestRepository.listForOrder error: $e');
      ToastUtil.showToast('Failed to load refund requests.');
      return [];
    }
  }

  /// GET /api/refund-request/seller/:storeId?page=&limit=
  Future<({List<RefundRequestModel> items, int total})> listForSeller(
    String storeId, {
    int page = 1,
    int limit = 20,
  }) async {
    try {
      final response = await _client.get(
        ApiConstants.refundRequestsForSeller(storeId),
        queryParameters: {'page': page, 'limit': limit},
        requiresAuth: true,
      );

      if (response.data['success'] == true) {
        final data = response.data['data'] as Map<String, dynamic>;
        final items = (data['items'] as List? ?? [])
            .map((e) => RefundRequestModel.fromJson(e as Map<String, dynamic>))
            .toList();
        final total = data['total'] as int? ?? items.length;
        return (items: items, total: total);
      }

      return (items: <RefundRequestModel>[], total: 0);
    } on DioException catch (e) {
      debugPrint('❌ RefundRequestRepository.listForSeller DioException: ${e.response?.statusCode}');
      debugPrint('   Response: ${e.response?.data}');
      DioExceptionHandler.handleDioException(e);
      return (items: <RefundRequestModel>[], total: 0);
    } catch (e) {
      debugPrint('❌ RefundRequestRepository.listForSeller error: $e');
      ToastUtil.showToast('Failed to load returns. Please try again.');
      return (items: <RefundRequestModel>[], total: 0);
    }
  }

  /// PATCH /api/refund-request/:id/approve
  Future<bool> approve(String id) async {
    try {
      final response = await _client.patch(
        ApiConstants.approveRefundRequest(id),
        headers: _idempotencyHeader,
        requiresAuth: true,
      );

      if (response.data['success'] == true) return true;

      ToastUtil.showToast(
        ApiError.msg(response.data['message']) ?? 'Failed to approve refund request.',
      );
      return false;
    } on DioException catch (e) {
      debugPrint('❌ RefundRequestRepository.approve DioException: ${e.response?.statusCode}');
      debugPrint('   Response: ${e.response?.data}');
      DioExceptionHandler.handleDioException(e);
      return false;
    } catch (e) {
      debugPrint('❌ RefundRequestRepository.approve error: $e');
      ToastUtil.showToast('Failed to approve refund request.');
      return false;
    }
  }

  /// PATCH /api/refund-request/:id/reject, body: { notes }
  Future<bool> reject(String id, String notes) async {
    try {
      final response = await _client.patch(
        ApiConstants.rejectRefundRequest(id),
        data: {'notes': notes},
        requiresAuth: true,
      );

      if (response.data['success'] == true) return true;

      ToastUtil.showToast(
        ApiError.msg(response.data['message']) ?? 'Failed to reject refund request.',
      );
      return false;
    } on DioException catch (e) {
      debugPrint('❌ RefundRequestRepository.reject DioException: ${e.response?.statusCode}');
      debugPrint('   Response: ${e.response?.data}');
      DioExceptionHandler.handleDioException(e);
      return false;
    } catch (e) {
      debugPrint('❌ RefundRequestRepository.reject error: $e');
      ToastUtil.showToast('Failed to reject refund request.');
      return false;
    }
  }

  /// PATCH /api/refund-request/:id/follow-up {step, note?} (FollowUpDto).
  /// step: item_received | replacement_sent; only on an approved request.
  Future<bool> followUp(String id, String step, {String? note}) async {
    try {
      final response = await _client.patch(
        ApiConstants.refundRequestFollowUp(id),
        data: {'step': step, if (note != null && note.trim().isNotEmpty) 'note': note.trim()},
        requiresAuth: true,
      );
      if (response.data is Map && response.data['success'] == true) return true;
      ToastUtil.showToast(ApiError.msg(response.data is Map ? response.data['message'] : null) ?? 'Could not update the request.');
      return false;
    } on DioException catch (e) {
      ToastUtil.showToast(ApiError.fromDio(e) ?? 'Could not update the request.');
      return false;
    }
  }
}
