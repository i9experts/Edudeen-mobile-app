import 'package:book_store_app/app/data/models/seller_dashboard_summary.dart';
import 'package:book_store_app/app/data/models/common_models/store_model.dart';
import 'package:book_store_app/app/network/api_error.dart';
import 'package:book_store_app/app/data/models/store/store_announcement_bar_model.dart';
import 'package:book_store_app/app/network/api_constaints.dart';
import 'package:book_store_app/app/network/base_client.dart';
import 'package:book_store_app/app/network/dio_exception_handler.dart';
import 'package:book_store_app/utils/toast_util.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

class SellerRepository {
  /// GET /api/store/:storeId/dashboard-summary. Throws so the Dashboard can
  /// show error + Retry.
  Future<DashboardSummary> getDashboardSummary(String storeId) async {
    final res = await _client.get(ApiConstants.storeDashboardSummary(storeId), requiresAuth: true);
    return DashboardSummary.fromJson(Map<String, dynamic>.from(res.data as Map));
  }

  final BaseClient _client = BaseClient();

  /// HTTP status of the last failed [createStore] (409 = the seller already
  /// has the most stores allowed), or null. Lets the caller react without the
  /// repository knowing about navigation.
  int? lastCreateStoreStatus;

  // ─── GET /api/store/my-stores ─────────────────────────────────────────────

  /// The seller's stores. Returns null when the request FAILED (network,
  /// 5xx, bad body) so callers can show an error; an empty list means the
  /// API answered and the seller has no store.
  Future<List<StoreModel>?> getMyStores() async {
    try {
      debugPrint('📤 getMyStores → ${ApiConstants.myStores}');
      final response = await _client.get(
        ApiConstants.myStores,
        requiresAuth: true,
      );
      if (response.data['success'] == true) {
        final list = response.data['data'] as List<dynamic>;
        return list
            .map((e) => StoreModel.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      return null;
    } on DioException catch (e) {
      DioExceptionHandler.handleDioException(e);
      return null;
    } catch (e) {
      debugPrint('❌ getMyStores error: $e');
      return null;
    }
  }

  // ─── GET /api/store/getStoreById/:id ──────────────────────────────────────

  Future<StoreModel?> getStoreById(String id) async {
    try {
      final response = await _client.get(
        ApiConstants.getStoreById(id),
        requiresAuth: true,
      );
      if (response.data['success'] == true) {
        return StoreModel.fromJson(
          response.data['data'] as Map<String, dynamic>,
        );
      }
      return null;
    } on DioException catch (e) {
      DioExceptionHandler.handleDioException(e);
      return null;
    } catch (e) {
      debugPrint('❌ getStoreById error: $e');
      return null;
    }
  }

  // ─── POST /api/store/update-store ─────────────────────────────────────────

  Future<StoreModel?> updateStore({
    required String storeId,
    required String name,
    String? logoUrl,
    String? coverImageUrl,
    String? categoryId,
    String? description,
    List<String>? productTypes,
  }) async {
    try {
      debugPrint('📤 updateStore storeId=$storeId');
      final body = <String, dynamic>{
        'storeId': storeId,
        'name': name,
        if ((logoUrl ?? '').isNotEmpty) 'logo': logoUrl,
        if ((coverImageUrl ?? '').isNotEmpty) 'coverImage': coverImageUrl,
        if ((categoryId ?? '').isNotEmpty) 'categoryId': categoryId,
        if ((description ?? '').isNotEmpty) 'description': description,
        if (productTypes != null && productTypes.isNotEmpty)
          'productTypes': productTypes,
      };
      debugPrint('   body: $body');

      final response = await _client.post(
        ApiConstants.updateStore,
        data: body,
        requiresAuth: true,
      );

      if (response.data['success'] == true) {
        final store = StoreModel.fromJson(
          response.data['data'] as Map<String, dynamic>,
        );
        debugPrint('✅ Store updated: ${store.name} | logo: ${store.logo}');
        return store;
      }

      ToastUtil.showToast(
        ApiError.msg(response.data['message']) ?? 'Failed to update store.',
      );
      return null;
    } on DioException catch (e) {
      debugPrint('❌ DioException updateStore: ${e.response?.statusCode}');
      debugPrint('   Response: ${e.response?.data}');
      DioExceptionHandler.handleDioException(e);
      return null;
    } catch (e) {
      debugPrint('❌ updateStore error: $e');
      ToastUtil.showToast('Something went wrong. Please try again.');
      return null;
    }
  }

  // ─── PATCH /api/store/:storeId/pinned-products ─────────────────────────────

  Future<List<String>?> updatePinnedProducts(String storeId, List<String> productIds) async {
    try {
      final response = await _client.patch(
        ApiConstants.storePinnedProducts(storeId),
        data: {'productIds': productIds},
        requiresAuth: true,
      );
      if (response.data['success'] == true) {
        final data = response.data['data'] as Map<String, dynamic>;
        return (data['pinnedProductIds'] as List?)?.cast<String>() ?? const [];
      }
      ToastUtil.showToast(ApiError.msg(response.data['message']) ?? 'Failed to update pinned products.');
      return null;
    } on DioException catch (e) {
      DioExceptionHandler.handleDioException(e);
      return null;
    } catch (e) {
      debugPrint('❌ updatePinnedProducts error: $e');
      return null;
    }
  }

  // ─── PATCH /api/store/:storeId/announcement ────────────────────────────────

  Future<StoreAnnouncementBarModel?> updateAnnouncementBar(String storeId, StoreAnnouncementBarModel bar) async {
    try {
      final response = await _client.patch(
        ApiConstants.storeAnnouncement(storeId),
        data: bar.toJson(),
        requiresAuth: true,
      );
      if (response.data['success'] == true) {
        return StoreAnnouncementBarModel.fromJson(response.data['data'] as Map<String, dynamic>);
      }
      ToastUtil.showToast(ApiError.msg(response.data['message']) ?? 'Failed to update announcement bar.');
      return null;
    } on DioException catch (e) {
      DioExceptionHandler.handleDioException(e);
      return null;
    } catch (e) {
      debugPrint('❌ updateAnnouncementBar error: $e');
      return null;
    }
  }

  // ─── POST /api/store/create-store ─────────────────────────────────────────

  Future<StoreModel?> createStore({
    required String name,
    required String sellerType,
    required List<String> productTypes,
    required String baseCurrency,
    String? logoUrl,
    String? categoryId,
    String? description,
  }) async {
    lastCreateStoreStatus = null;
    try {
      debugPrint('📤 createStore name=$name');
      final body = <String, dynamic>{
        'name': name,
        'sellerType': sellerType,
        'productTypes': productTypes,
        'baseCurrency': baseCurrency,
        if ((logoUrl ?? '').isNotEmpty) 'logo': logoUrl,
        if ((categoryId ?? '').isNotEmpty) 'categoryId': categoryId,
        if ((description ?? '').isNotEmpty) 'description': description,
      };
      debugPrint('   body: $body');

      final response = await _client.post(
        ApiConstants.createStore,
        data: body,
        requiresAuth: true,
      );

      if (response.data['success'] == true) {
        final store = StoreModel.fromJson(
          response.data['data'] as Map<String, dynamic>,
        );
        debugPrint('✅ Store created: ${store.name} (${store.id})');
        return store;
      }

      ToastUtil.showToast(
        ApiError.msg(response.data['message']) ?? 'Failed to create store.',
      );
      return null;
    } on DioException catch (e) {
      lastCreateStoreStatus = e.response?.statusCode;
      debugPrint('❌ DioException createStore: ${e.response?.statusCode}');
      debugPrint('   Response: ${e.response?.data}');
      DioExceptionHandler.handleDioException(e);
      return null;
    } catch (e) {
      debugPrint('❌ createStore error: $e');
      ToastUtil.showToast('Something went wrong. Please try again.');
      return null;
    }
  }

  // ─── GET /api/platform-plans/onboarding/progress ─────────────────────────

  /// The saved onboarding draft `{step, maxReached, form}`, or null when there
  /// is none (or the request failed). Never shows an error: resuming is a
  /// convenience, the wizard works fine from step 1.
  Future<Map<String, dynamic>?> getOnboardingDraft() async {
    try {
      final response = await _client.get(
        ApiConstants.onboardingProgress,
        requiresAuth: true,
      );
      final data = response.data is Map ? response.data['data'] : null;
      final draft = data is Map ? data['draft'] : null;
      return draft is Map ? Map<String, dynamic>.from(draft) : null;
    } catch (e) {
      debugPrint('onboarding progress unavailable: $e');
      return null;
    }
  }

  // ─── PATCH /api/platform-plans/onboarding/draft ──────────────────────────

  /// Saves the wizard position + form. Best effort and silent: a failed save
  /// must never interrupt the seller. [form] must already be free of nulls.
  Future<bool> saveOnboardingDraft({
    required int step,
    required int maxReached,
    required Map<String, dynamic> form,
  }) async {
    try {
      final response = await _client.patch(
        ApiConstants.onboardingDraft,
        data: {'step': step, 'maxReached': maxReached, 'form': form},
        requiresAuth: true,
      );
      return response.data is Map && response.data['success'] == true;
    } catch (e) {
      debugPrint('onboarding draft not saved: $e');
      return false;
    }
  }

  // ─── GET /api/platform-plans/public ──────────────────────────────────────

  /// The free plan a new store starts on (`{name, featureBullets, trialDays}`),
  /// or null. Only used to describe the plan on the last step; the backend
  /// subscribes the store to it by itself when the store is created.
  Future<Map<String, dynamic>?> getFreePlan() async {
    try {
      final response = await _client.get(
        ApiConstants.platformPlansPublic,
        requiresAuth: false,
      );
      final data = response.data is Map ? response.data['data'] : null;
      if (data is! List) return null;
      for (final p in data) {
        if (p is Map && p['isFree'] == true) return Map<String, dynamic>.from(p);
      }
      return null;
    } catch (e) {
      debugPrint('free plan unavailable: $e');
      return null;
    }
  }
}
