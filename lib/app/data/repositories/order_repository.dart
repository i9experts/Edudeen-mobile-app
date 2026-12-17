import 'package:book_store_app/app/data/models/orders/digital_download_file_model.dart';
import 'package:book_store_app/app/network/api_error.dart';
import 'package:book_store_app/app/modules/myorders/models/my_order_model.dart';
import 'package:book_store_app/app/network/api_constaints.dart';
import 'package:book_store_app/app/network/base_client.dart';
import 'package:book_store_app/app/network/dio_exception_handler.dart';
import 'package:book_store_app/utils/toast_util.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

class OrderRepository {
  final BaseClient _baseClient = BaseClient();

  /// GET /api/orders/my-orders
  Future<List<OrderModel>> getMyOrders({int page = 1, int limit = 20}) async {
    try {
      debugPrint('🔄 Fetching my orders (page $page)...');

      final response = await _baseClient.get(
        ApiConstants.myOrders,
        queryParameters: {'page': page, 'limit': limit},
        requiresAuth: true,
      );

      debugPrint('✅ Get My Orders status: ${response.statusCode}');

      if (response.data['success'] == true) {
        final data = response.data['data'] as Map<String, dynamic>;
        final orderList = (data['orders'] as List? ?? [])
            .map((e) => OrderModel.fromJson(e as Map<String, dynamic>))
            .toList();
        debugPrint('✅ Parsed ${orderList.length} orders');
        return orderList;
      }

      debugPrint('⚠️ Response not successful: ${response.data}');
      return [];
    } catch (e) {
      debugPrint('❌ Get My Orders error: $e');
      rethrow;
    }
  }


  /// GET /api/orders/by-checkout/:checkoutId — every order one checkout
  /// produced (up to two: one digital, one physical), same per-order shape as
  /// my-orders. 404 for another buyer's checkout.
  Future<List<OrderModel>> getOrdersByCheckout(String checkoutId) async {
    try {
      final response = await _baseClient.get(
        ApiConstants.ordersByCheckout(checkoutId),
        requiresAuth: true,
      );
      return parseOrdersByCheckout(response.data);
    } on DioException catch (e) {
      debugPrint('❌ getOrdersByCheckout: ${e.response?.statusCode}');
      rethrow;
    }
  }

  /// `data.orders[]` of a by-checkout (or my-orders) response body.
  static List<OrderModel> parseOrdersByCheckout(dynamic body) {
    final data = body is Map ? body['data'] : null;
    final list = data is Map ? data['orders'] : null;
    if (list is! List) return const [];
    return list
        .map((e) => OrderModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// One of my orders by id, in the my-orders shape ([OrderModel] needs `orderId` and `stores`).
  /// GET /api/orders/:id answers with the raw order (`_id`, `sellerOrders`), which does not parse into
  /// [OrderModel] (empty id, no packages), so the order is looked up in my-orders instead.
  Future<OrderModel?> getOrderById(String orderId) async {
    const pageSize = 50;
    for (var page = 1; page <= 10; page++) {
      final orders = await getMyOrders(page: page, limit: pageSize);
      for (final o in orders) {
        if (o.orderId == orderId) return o;
      }
      if (orders.length < pageSize) break;
    }
    return null;
  }

  /// Cancel order — POST /api/orders/cancel/:orderId, body: { reason }
  Future<bool> cancelOrder(String orderId, {required String reason}) async {
    try {
      debugPrint('🔄 Cancelling order: $orderId');

      final response = await _baseClient.post(
        ApiConstants.cancelOrder(orderId),
        data: {'reason': reason},
      );

      debugPrint('✅ Cancel Order Response: ${response.data}');

      return response.data['success'] == true;
    } catch (e) {
      debugPrint('❌ Cancel Order error: $e');
      rethrow;
    }
  }

  /// Send physical items back (item return) -
  /// POST /api/orders/return-request/:orderId {itemIds, reasonCode, note,
  /// evidenceImages}: same reason list and rules as refund requests
  /// (5adba44 orders.service.ts returnRequest); delivered items only.
  Future<bool> requestReturn({
    required String orderId,
    required List<String> itemIds,
    required String reasonCode,
    required String note,
    List<String> evidenceImages = const [],
  }) async {
    try {
      final response = await _baseClient.post(
        ApiConstants.returnRequest(orderId),
        data: {
          'itemIds': itemIds,
          'reasonCode': reasonCode,
          'note': note,
          if (evidenceImages.isNotEmpty) 'evidenceImages': evidenceImages,
        },
        requiresAuth: true,
      );

      debugPrint('✅ Return Request Response: ${response.data}');

      if (response.data['success'] == true) return true;

      ToastUtil.showToast(
        ApiError.msg(response.data['message']) ?? 'Failed to submit refund request.',
      );
      return false;
    } on DioException catch (e) {
      debugPrint('❌ Return Request DioException: ${e.response?.statusCode}');
      debugPrint('   Response: ${e.response?.data}');
      DioExceptionHandler.handleDioException(e);
      return false;
    } catch (e) {
      debugPrint('❌ Return Request error: $e');
      ToastUtil.showToast('Failed to submit refund request.');
      return false;
    }
  }

  Future<bool> _record(String url, Map<String, dynamic> body, String fallback) async {
    try {
      final response = await _baseClient.post(url, data: body, requiresAuth: true);
      if (response.data['success'] == true) return true;
      ToastUtil.showToast(ApiError.msg(response.data['message']) ?? fallback);
      return false;
    } on DioException catch (e) {
      DioExceptionHandler.handleDioException(e);
      return false;
    } catch (_) {
      ToastUtil.showToast(fallback);
      return false;
    }
  }

  /// POST /api/orders/confirm-received/:orderId {storeId} - "I got it".
  Future<bool> confirmReceived(String orderId, String storeId) =>
      _record(ApiConstants.confirmReceived(orderId), {'storeId': storeId}, 'Could not save. Please try again.');

  /// POST /api/orders/not-received/:orderId {storeId, reason 10-500 chars}.
  Future<bool> reportNotReceived(String orderId, String storeId, String reason) =>
      _record(ApiConstants.notReceived(orderId), {'storeId': storeId, 'reason': reason}, 'Could not send your report. Please try again.');

  /// POST /api/orders/return-shipment/:orderId - the parcel sent back for one
  /// approved item return (record only).
  Future<bool> sendReturnShipment({required String orderId, required String storeId, required String itemId, required String carrier, required String trackingNumber, String? note}) => _record(
        ApiConstants.returnShipment(orderId),
        {'storeId': storeId, 'itemId': itemId, 'carrier': carrier, 'trackingNumber': trackingNumber, if ((note ?? '').isNotEmpty) 'note': note},
        'Could not save the tracking. Please try again.',
      );

  // ─── Digital product delivery ──────────────────────────────────────────────

  /// GET /api/orders/download-url — signed, short-lived (10-min) tokens for
  /// every file in a purchased digital product. Requires the order to be paid.
  Future<List<DigitalDownloadFile>> getDigitalDownloadLinks({
    required String orderId,
    required String productId,
  }) async {
    try {
      final response = await _baseClient.get(
        ApiConstants.ordersDownloadUrl,
        queryParameters: {'orderId': orderId, 'productId': productId},
        requiresAuth: true,
      );

      if (response.data['success'] == true) {
        final data = response.data['data'] as Map<String, dynamic>;
        return (data['files'] as List? ?? [])
            .map((e) => DigitalDownloadFile.fromJson(e as Map<String, dynamic>))
            .toList();
      }

      ToastUtil.showToast(ApiError.msg(response.data['message']) ?? 'Failed to get download link.');
      return [];
    } on DioException catch (e) {
      debugPrint('❌ getDigitalDownloadLinks DioException: ${e.response?.statusCode}');
      debugPrint('   Response: ${e.response?.data}');
      DioExceptionHandler.handleDioException(e);
      return [];
    } catch (e) {
      debugPrint('❌ getDigitalDownloadLinks error: $e');
      ToastUtil.showToast('Failed to get download link.');
      return [];
    }
  }

  /// Fetches the raw bytes for one token'd file (the `download-file` /
  /// `stream-pdf-token` endpoints are token-authenticated, not JWT-header
  /// authenticated — the backend streams the file itself, not JSON).
  Future<List<int>?> fetchDigitalFileBytes(DigitalDownloadFile file) async {
    try {
      final response = await _baseClient.get(
        '${ApiConstants.baseUrl}${file.endpoint}',
        queryParameters: {'token': file.token},
        responseType: ResponseType.bytes,
      );
      return response.data as List<int>;
    } on DioException catch (e) {
      debugPrint('❌ fetchDigitalFileBytes DioException: ${e.response?.statusCode}');
      ToastUtil.showToast('Download link expired or invalid. Please try again.');
      return null;
    } catch (e) {
      debugPrint('❌ fetchDigitalFileBytes error: $e');
      ToastUtil.showToast('Failed to download file.');
      return null;
    }
  }
}
