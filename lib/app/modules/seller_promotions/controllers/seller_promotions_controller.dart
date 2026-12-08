import 'package:book_store_app/app/data/models/promotions/promotion_analytics_model.dart';
import 'package:book_store_app/app/data/models/promotions/promotion_request_model.dart';
import 'package:book_store_app/app/data/repositories/promotions_repository.dart';
import 'package:book_store_app/app/data/repositories/seller_analytics_repository.dart' show PlanLockedException;
import 'package:book_store_app/shared_prefrences/app_prefrences.dart';
import 'package:book_store_app/utils/toast_util.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

/// Seller-facing list of paid ad-placement requests (`solvexo-api`'s
/// `src/promotions`) — pull-to-refresh list + aggregate analytics, plus the
/// pay/cancel actions available per request. The heavy lifting (previewing
/// price, submitting the creative, computing entitlements) all lives in
/// [PromotionsRepository] / the backend; this controller only orchestrates
/// what's already built.
class SellerPromotionsController extends GetxController {
  SellerPromotionsController({PromotionsRepository? repository}) : _repo = repository ?? PromotionsRepository();

  final PromotionsRepository _repo;

  String storeId = '';
  final RxBool isLoading = true.obs;

  /// The list request failed (not "no promotions"): error + Retry.
  final RxBool loadFailed = false.obs;

  /// The plan has no promotions (server 403): the locked card, never an error.
  final RxnString lockedMessage = RxnString();

  final RxList<PromotionRequestModel> requests = <PromotionRequestModel>[].obs;
  final Rx<PromotionAnalyticsModel> analytics = Rx<PromotionAnalyticsModel>(PromotionAnalyticsModel.empty);

  /// Id of the request currently being cancelled.
  final RxnString cancelingId = RxnString();

  @override
  void onInit() {
    super.onInit();
    _init();
  }

  Future<void> _init() async {
    storeId = await AppPreferences.getStoreId() ?? '';
    if (storeId.isEmpty) {
      debugPrint('⚠️ SellerPromotionsController: no storeId in prefs');
      isLoading.value = false;
      return;
    }
    await refresh();
  }

  @override
  Future<void> refresh() async {
    if (storeId.isEmpty) {
      isLoading.value = false;
      return;
    }
    isLoading.value = true;
    loadFailed.value = false;
    lockedMessage.value = null;
    final results = await Future.wait([
      _repo.list(storeId, onError: (e) {
        if (e is PlanLockedException) {
          lockedMessage.value = e.message;
        } else {
          loadFailed.value = true;
        }
      }),
      _repo.getAnalytics(storeId),
    ]);
    requests.assignAll(results[0] as List<PromotionRequestModel>);
    analytics.value = results[1] as PromotionAnalyticsModel;
    isLoading.value = false;
  }

  Future<void> cancelRequest(String id) async {
    if (cancelingId.value != null) return;
    cancelingId.value = id;
    try {
      final ok = await _repo.cancel(id);
      if (ok) {
        ToastUtil.showToast('Promotion cancelled.');
        await refresh();
      } else {
        ToastUtil.showToast('Failed to cancel promotion.');
      }
    } finally {
      cancelingId.value = null;
    }
  }
}
