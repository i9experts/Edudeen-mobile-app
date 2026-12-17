import 'package:book_store_app/app/data/repositories/seller_orders_repository.dart';
import 'package:book_store_app/app/modules/seller_orders/controllers/seller_orders_controller.dart';
import 'package:book_store_app/shared_prefrences/app_prefrences.dart';
import 'package:get/get.dart';

class SellerOrderDetailController extends GetxController {
  final _repo = SellerOrdersRepository();

  late final Rx<SellerOrder> order;
  final RxBool isLoading = false.obs;

  @override
  void onInit() {
    super.onInit();
    order = (Get.arguments as SellerOrder).obs;
    loadDetail();
  }

  /// True when the detail call failed (the list row's data stays on screen).
  final RxBool detailFailed = false.obs;

  /// Reads this one order from the single-order endpoint (real quantities,
  /// gift note, courier, dates). Keeps the list row on screen meanwhile.
  Future<void> loadDetail() async {
    final storeId = await AppPreferences.getStoreId();
    if (storeId == null || storeId.isEmpty) return;
    final json = await _repo.fetchSellerOrderDetail(storeId: storeId, orderId: order.value.id);
    if (json == null) {
      detailFailed.value = true;
      return;
    }
    detailFailed.value = false;
    final updated = SellerOrder.fromDetailJson(json, order.value);
    order.value = updated;
    _syncToListController(updated);
  }

  Future<bool> _afterAction(Future<bool> Function(String storeId) call) async {
    final storeId = await AppPreferences.getStoreId();
    if (storeId == null || storeId.isEmpty) return false;
    final ok = await call(storeId);
    if (ok) await loadDetail();
    return ok;
  }

  /// The parcel reached the pickup point: the buyer gets a collection code.
  Future<bool> markPickupReady() => _afterAction((s) => _repo.markPickupReady(orderId: order.value.id, storeId: s));

  /// An uncollected parcel came back to you (after the deadline).
  Future<bool> markPickupReturned() => _afterAction((s) => _repo.markPickupReturned(orderId: order.value.id, storeId: s));

  /// Your own delivery attempt failed.
  Future<bool> reportDeliveryFailed(String reason, String? note) => _afterAction((s) => _repo.reportDeliveryFailed(orderId: order.value.id, storeId: s, reason: reason, note: note));

  /// Pull to refresh: re-reads this order from the single-order endpoint.
  Future<void> refreshOrder() async {
    await loadDetail();
  }

  /// Cheap sync — reads the updated order from the already-loaded list controller
  /// without a network call (e.g., after status picker sheet closes).
  void syncFromParent() {
    try {
      final parent = Get.find<SellerOrdersController>();
      final updated = parent.findOrder(order.value.id);
      if (updated != null) order.value = updated;
    } catch (_) {}
  }

  void _syncToListController(SellerOrder updated) {
    try {
      Get.find<SellerOrdersController>().syncOrder(updated);
    } catch (_) {}
  }
}
