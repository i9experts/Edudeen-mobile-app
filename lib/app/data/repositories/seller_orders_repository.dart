import 'dart:typed_data';
import 'dart:convert';

import 'package:book_store_app/app/modules/seller_orders/controllers/seller_orders_controller.dart' show FreeClaim;
import 'package:book_store_app/app/modules/seller_returns/models/seller_return_item.dart';
import 'package:book_store_app/app/network/api_constaints.dart';
import 'package:book_store_app/app/network/api_error.dart';
import 'package:book_store_app/app/network/base_client.dart';
import 'package:book_store_app/app/network/dio_exception_handler.dart';
import 'package:book_store_app/utils/toast_util.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

class SellerOrdersRepository {
  SellerOrdersRepository({BaseClient? client}) : _client = client ?? BaseClient();

  final BaseClient _client;

  // ─── Couriers (booking, PostEx airway bill, failed attempts) ─────────────

  /// Couriers Edudeen has set up. Empty (booking card hidden) on any failure.
  Future<List<({String id, String label})>> listCouriers() async {
    try {
      final res = await _client.get(ApiConstants.couriers, requiresAuth: true);
      final list = res.data is Map ? res.data['data'] : null;
      if (list is! List) return const [];
      return [
        for (final c in list)
          if (c is Map && c['configured'] == true) (id: '${c['id']}', label: '${c['label'] ?? c['id']}'),
      ];
    } catch (e) {
      debugPrint('❌ listCouriers: $e');
      return const [];
    }
  }

  /// POST /api/couriers/shipments. Throws a message to show.
  Future<void> bookShipment({required String storeId, required String orderId, required String courier, double? weightKg}) async {
    try {
      final res = await _client.post(
        ApiConstants.courierShipments,
        data: {'orderId': orderId, 'storeId': storeId, 'courier': courier, if (weightKg != null) 'weightKg': weightKg},
        requiresAuth: true,
      );
      if (res.data is Map && res.data['success'] == true) return;
      throw ApiError.msg(res.data is Map ? res.data['message'] : null) ?? 'Could not book this shipment.';
    } on DioException catch (e) {
      throw ApiError.fromDio(e) ?? 'Could not book this shipment.';
    }
  }

  /// The Edudeen warehouse where PostEx parcels are dropped off.
  Future<String?> postexDropOff() async {
    try {
      final res = await _client.get(ApiConstants.postexDropOff, requiresAuth: true);
      final data = res.data is Map ? res.data['data'] : null;
      final address = data is Map ? data['address']?.toString().trim() : null;
      return (address ?? '').isEmpty ? null : address;
    } catch (e) {
      debugPrint('❌ postexDropOff: $e');
      return null;
    }
  }

  /// The airway bill PDF. Throws PostEx's own message when it refuses.
  Future<Uint8List> postexAirwayBill({required String storeId, required String orderId}) async {
    const fallback = 'Could not get the PDF from PostEx.';
    try {
      final res = await _client.get(
        ApiConstants.postexAirwayBill,
        queryParameters: {'storeId': storeId, 'orderId': orderId},
        requiresAuth: true,
        responseType: ResponseType.bytes,
      );
      final bytes = res.data;
      if (bytes is List<int> && bytes.isNotEmpty) return Uint8List.fromList(bytes);
      throw fallback;
    } on DioException catch (e) {
      // The error body is JSON, but it arrives as bytes on this call.
      String? message;
      final body = e.response?.data;
      if (body is List<int>) {
        try {
          final json = jsonDecode(utf8.decode(body));
          if (json is Map) message = ApiError.msg(json['message']);
        } catch (_) {}
      }
      throw message ?? fallback;
    }
  }

  /// After a failed delivery attempt: `retry` or `return`, with a note.
  Future<void> postexAdvice({required String storeId, required String orderId, required String advice, required String remarks}) async {
    const fallback = 'Could not send this to PostEx.';
    try {
      final res = await _client.post(
        ApiConstants.postexAdvice,
        data: {'storeId': storeId, 'orderId': orderId, 'advice': advice, 'remarks': remarks},
        requiresAuth: true,
      );
      if (res.data is Map && res.data['success'] == false) throw ApiError.msg(res.data['message']) ?? fallback;
    } on DioException catch (e) {
      throw ApiError.fromDio(e) ?? fallback;
    }
  }

  // ─── GET /api/orders/seller-free-claims/:storeId ──────────────────────────
  // Verified: {success, data:{claims:[], total, page, totalPages}}. Throws.
  Future<({List<FreeClaim> claims, int total})> getFreeClaims(String storeId, {int page = 1}) async {
    final res = await _client.get(
      ApiConstants.sellerFreeClaims(storeId),
      queryParameters: {'page': page},
      requiresAuth: true,
    );
    final data = Map<String, dynamic>.from((res.data as Map)['data'] as Map);
    final list = data['claims'] is List ? data['claims'] as List : const [];
    return (
      claims: list.whereType<Map>().map((m) => FreeClaim.fromJson(Map<String, dynamic>.from(m))).toList(),
      total: (data['total'] as num?)?.toInt() ?? list.length,
    );
  }

  Future<bool> _handover(String url, Map<String, dynamic> body, String fallback) async {
    try {
      final res = await _client.post(url, data: body, requiresAuth: true);
      if (res.data['success'] == true) return true;
      ToastUtil.showToast(ApiError.msg(res.data['message']) ?? fallback);
      return false;
    } on DioException catch (e) {
      DioExceptionHandler.handleDioException(e);
      return false;
    } catch (_) {
      ToastUtil.showToast(fallback);
      return false;
    }
  }

  /// POST /api/orders/pickup-ready/:orderId {storeId}: the parcel reached the
  /// pickup point; the buyer gets their collection code.
  Future<bool> markPickupReady({required String orderId, required String storeId}) =>
      _handover(ApiConstants.pickupReady(orderId), {'storeId': storeId}, 'Could not mark it ready. Please try again.');

  /// POST /api/orders/pickup-returned/:orderId {storeId}: an uncollected
  /// parcel came back (allowed only after the collection deadline).
  Future<bool> markPickupReturned({required String orderId, required String storeId}) =>
      _handover(ApiConstants.pickupReturned(orderId), {'storeId': storeId}, 'Could not save. Please try again.');

  /// POST /api/orders/delivery-failed/:orderId {storeId, reason 3-200, note?}:
  /// your own delivery attempt failed (record only; the buyer is told).
  Future<bool> reportDeliveryFailed({required String orderId, required String storeId, required String reason, String? note}) =>
      _handover(ApiConstants.deliveryFailed(orderId), {'storeId': storeId, 'reason': reason, if ((note ?? '').isNotEmpty) 'note': note}, 'Could not save the report. Please try again.');

  // ─── GET /api/orders/seller-orders/:storeId/:orderId ──────────────────────
  /// One order of this store with the real line quantities, gift note,
  /// courier / tracking and the package's dates. Null when it fails.
  Future<Map<String, dynamic>?> fetchSellerOrderDetail({required String storeId, required String orderId}) async {
    try {
      final res = await _client.get(ApiConstants.sellerOrderDetail(storeId, orderId), requiresAuth: true);
      if (res.data['success'] == true && res.data['data'] is Map) {
        return Map<String, dynamic>.from(res.data['data'] as Map);
      }
      return null;
    } on DioException catch (e) {
      debugPrint('❌ fetchSellerOrderDetail: ${e.response?.statusCode}');
      return null;
    } catch (e) {
      debugPrint('❌ fetchSellerOrderDetail error: $e');
      return null;
    }
  }

  // ─── GET /api/orders/seller-orders/:storeId ───────────────────────────────

  Future<
      ({
        List<Map<String, dynamic>> orders,
        Map<String, dynamic> stats,
        int totalOrders,
        bool hasMore,
        Map<String, int> counts,
        bool failed,
      })> fetchSellerOrders({
    required String storeId,
    int page = 1,
    int limit = 20,
    // needs_action | shipped | delivered | completed | cancelled | all
    // (verified; anything else -> 400 "Invalid tab"). With a tab the API
    // also returns data.counts for every tab (+ toShip, overdue).
    String? tab,
  }) async {
    try {
      final response = await _client.get(
        ApiConstants.sellerOrders(storeId),
        queryParameters: {'page': page, 'limit': limit, if (tab != null) 'tab': tab},
        requiresAuth: true,
      );

      if (response.data['success'] == true) {
        final data = response.data['data'] as Map<String, dynamic>;
        final rawCounts = data['counts'] is Map ? data['counts'] as Map : const {};
        final counts = <String, int>{
          for (final e in rawCounts.entries)
            if (e.value is num) '${e.key}': (e.value as num).toInt(),
        };
        final pagination = data['pagination'] as Map<String, dynamic>;
        final orders =
            (data['orders'] as List).cast<Map<String, dynamic>>();
        final stats =
            (data['stats'] as Map<String, dynamic>?) ?? {};
        final totalOrders = pagination['totalOrders'] as int? ?? 0;
        final totalPages = pagination['totalPages'] as int? ?? 1;

        return (
          orders: orders,
          stats: stats,
          totalOrders: totalOrders,
          hasMore: page < totalPages,
          counts: counts,
          failed: false,
        );
      }

      return (
        orders: <Map<String, dynamic>>[],
        stats: <String, dynamic>{},
        totalOrders: 0,
        hasMore: false,
        counts: <String, int>{},
        failed: true,
      );
    } on DioException catch (e) {
      debugPrint('❌ fetchSellerOrders DioException: ${e.response?.statusCode}');
      debugPrint('   Response: ${e.response?.data}');
      DioExceptionHandler.handleDioException(e);
      return (
        orders: <Map<String, dynamic>>[],
        stats: <String, dynamic>{},
        totalOrders: 0,
        hasMore: false,
        counts: <String, int>{},
        failed: true,
      );
    } catch (e) {
      debugPrint('❌ fetchSellerOrders error: $e');
      ToastUtil.showToast('Failed to load orders. Please try again.');
      return (
        orders: <Map<String, dynamic>>[],
        stats: <String, dynamic>{},
        totalOrders: 0,
        hasMore: false,
        counts: <String, int>{},
        failed: true,
      );
    }
  }

  // ─── PUT /api/orders/update-status ───────────────────────────────────────

  Future<bool> updateOrderStatus({
    required String orderId,
    required String storeId,
    required String status,
    Map<String, String>? tracking,
    void Function()? onForbidden,
  }) async {
    try {
      final body = <String, dynamic>{
        'orderId': orderId,
        'storeId': storeId,
        'status': status,
        if (tracking != null && tracking.isNotEmpty) 'tracking': tracking,
      };
      final response = await _client.put(
        ApiConstants.updateOrderStatus,
        data: body,
        requiresAuth: true,
      );

      if (response.data['success'] == true) return true;

      ToastUtil.showToast(
        ApiError.msg(response.data['message']) ?? 'Failed to update status',
      );
      return false;
    } on DioException catch (e) {
      debugPrint('❌ updateOrderStatus DioException: ${e.response?.statusCode}');
      if (e.response?.statusCode == 403) {
        // Edudeen-fulfilled sub-order: shipping status/tracking belong to Edudeen.
        onForbidden?.call();
        ToastUtil.showToast(
          ApiError.fromDio(e) ?? 'Edudeen manages this order\'s shipping.',
        );
        return false;
      }
      DioExceptionHandler.handleDioException(e);
      return false;
    } catch (e) {
      debugPrint('❌ updateOrderStatus error: $e');
      ToastUtil.showToast('Failed to update order status');
      return false;
    }
  }

  // ─── POST /api/orders/mark-paid/:orderId ──────────────────────────────────

  /// PUT /api/orders/mark-paid/:orderId {storeId}: confirms THIS store's
  /// COD package only (multi-seller orders are paid per package).
  Future<bool> markOrderPaid(
    String orderId, {
    required String storeId,
    void Function()? onForbidden,
  }) async {
    try {
      final response = await _client.put(
        ApiConstants.markOrderPaid(orderId),
        data: {'storeId': storeId},
        requiresAuth: true,
      );

      if (response.data['success'] == true) return true;

      ToastUtil.showToast(
        ApiError.msg(response.data['message']) ?? 'Failed to mark order as paid',
      );
      return false;
    } on DioException catch (e) {
      debugPrint('❌ markOrderPaid DioException: ${e.response?.statusCode}');
      if (e.response?.statusCode == 403) {
        // Only Edudeen can mark an Edudeen-fulfilled (platform COD) order paid.
        onForbidden?.call();
        ToastUtil.showToast(
          ApiError.fromDio(e) ?? 'Edudeen manages payment for this order.',
        );
        return false;
      }
      DioExceptionHandler.handleDioException(e);
      return false;
    } catch (e) {
      debugPrint('❌ markOrderPaid error: $e');
      ToastUtil.showToast('Failed to mark order as paid');
      return false;
    }
  }

  // ─── GET /api/orders/returns ───────────────────────────────────────────────

  Future<
      ({
        List<Map<String, dynamic>> returns,
        Map<String, dynamic> stats,
        bool hasMore,
      })> fetchSellerReturns({
    required String storeId,
    String? status,
    int page = 1,
  }) async {
    try {
      final response = await _client.get(
        ApiConstants.sellerReturns,
        queryParameters: {
          'storeId': storeId,
          'page': page,
          if (status != null && status != 'all') 'status': status,
        },
        requiresAuth: true,
      );

      if (response.data['success'] == true) {
        final data = response.data['data'] as Map<String, dynamic>;
        final pagination = data['pagination'] as Map<String, dynamic>? ?? {};
        final returns =
            (data['returns'] as List? ?? []).cast<Map<String, dynamic>>();
        final stats = (data['stats'] as Map<String, dynamic>?) ?? {};
        final totalPages = pagination['totalPages'] as int? ?? 1;

        return (returns: returns, stats: stats, hasMore: page < totalPages);
      }

      return (
        returns: <Map<String, dynamic>>[],
        stats: <String, dynamic>{},
        hasMore: false,
      );
    } on DioException catch (e) {
      debugPrint('❌ fetchSellerReturns DioException: ${e.response?.statusCode}');
      debugPrint('   Response: ${e.response?.data}');
      DioExceptionHandler.handleDioException(e);
      return (
        returns: <Map<String, dynamic>>[],
        stats: <String, dynamic>{},
        hasMore: false,
      );
    } catch (e) {
      debugPrint('❌ fetchSellerReturns error: $e');
      ToastUtil.showToast('Failed to load returns. Please try again.');
      return (
        returns: <Map<String, dynamic>>[],
        stats: <String, dynamic>{},
        hasMore: false,
      );
    }
  }

  // ─── GET /api/orders/seller-returns-all/:storeId ───────────────────────────

  /// Throws on failure so the screen can show error + Retry.
  Future<({List<SellerReturnItem> items, SellerReturnStats stats, int totalPages})>
      getReturnsAll(String storeId, {int page = 1, int limit = 20}) async {
    final res = await _client.get(
      ApiConstants.sellerReturnsAll(storeId),
      queryParameters: {'page': page, 'limit': limit},
      requiresAuth: true,
    );
    final data = Map<String, dynamic>.from((res.data as Map)['data'] as Map);
    final rows = data['items'] is List ? data['items'] as List : const [];
    final pagination = data['pagination'] is Map ? data['pagination'] as Map : const {};
    return (
      items: rows
          .whereType<Map>()
          .map((m) => SellerReturnItem.fromJson(Map<String, dynamic>.from(m)))
          .toList(),
      stats: data['stats'] is Map
          ? SellerReturnStats.fromJson(Map<String, dynamic>.from(data['stats'] as Map))
          : SellerReturnStats.empty,
      totalPages: (pagination['totalPages'] as num?)?.toInt() ?? 1,
    );
  }

  // ─── GET /api/orders/seller-returns-all/:storeId/:source/:requestId ─────────
  /// One row in full: item types, download counts, reject reason and the
  /// server's follow-up `actions`. Throws on failure.
  Future<SellerReturnDetail> getReturnDetail(String storeId, String source, String requestId) async {
    final res = await _client.get(ApiConstants.sellerReturnDetail(storeId, source, requestId), requiresAuth: true);
    return SellerReturnDetail.fromJson(Map<String, dynamic>.from((res.data as Map)['data'] as Map));
  }

  // ─── PATCH /api/orders/return-follow-up/:orderId ───────────────────────────
  // Backend 5adba44 (orders.service.ts ~1961): body {storeId, itemId, step,
  // note?}; only an approved return; item_received is physical only.
  Future<bool> returnFollowUp({
    required String orderId,
    required String storeId,
    required String itemId,
    required String step,
  }) async {
    try {
      final response = await _client.patch(
        ApiConstants.returnFollowUp(orderId),
        data: {'storeId': storeId, 'itemId': itemId, 'step': step},
        requiresAuth: true,
      );
      if (response.data is Map && response.data['success'] == false) {
        ToastUtil.showToast(ApiError.msg(response.data['message']) ?? 'Could not update the return');
        return false;
      }
      return true;
    } on DioException catch (e) {
      DioExceptionHandler.handleDioException(e);
      return false;
    } catch (_) {
      ToastUtil.showToast('Could not update the return');
      return false;
    }
  }

  // ─── PUT /api/orders/return-action/:orderId ────────────────────────────────
  // Verified: {storeId, itemIds, action: approve|reject, rejectReason}; a
  // reject reason under 10 chars -> 400 "Please explain the rejection in at
  // least 10 characters (the buyer will see it)".

  Future<bool> returnAction({
    required String orderId,
    required String storeId,
    required List<String> itemIds,
    required String action, // 'approve' | 'reject'
    String? rejectReason,
  }) async {
    try {
      final response = await _client.put(
        ApiConstants.returnAction(orderId),
        data: {
          'storeId': storeId,
          'itemIds': itemIds,
          'action': action,
          if (rejectReason != null && rejectReason.isNotEmpty)
            'rejectReason': rejectReason,
        },
        requiresAuth: true,
      );

      if (response.data['success'] == true) return true;

      ToastUtil.showToast(
        ApiError.msg(response.data['message']) ?? 'Failed to process return',
      );
      return false;
    } on DioException catch (e) {
      debugPrint('❌ returnAction DioException: ${e.response?.statusCode}');
      DioExceptionHandler.handleDioException(e);
      return false;
    } catch (e) {
      debugPrint('❌ returnAction error: $e');
      ToastUtil.showToast('Failed to process return');
      return false;
    }
  }
}
