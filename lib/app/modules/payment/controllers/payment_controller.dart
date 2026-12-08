import 'package:book_store_app/app/data/repositories/checkout_repository.dart';
import 'package:book_store_app/app/modules/checkout/controllers/checkout_controller.dart';
import 'package:book_store_app/utils/toast_util.dart';
import 'package:get/get.dart';

class PaymentController extends GetxController {
  PaymentController({
    CheckoutController? checkoutController,
    CheckoutRepository? checkoutRepository,
  }) : checkoutController =
           checkoutController ?? Get.find<CheckoutController>(),
       _checkoutRepository = checkoutRepository ?? CheckoutRepository();

  final CheckoutController checkoutController;
  final CheckoutRepository _checkoutRepository;

  final RxBool isProcessing = false.obs;

  /// Polls `/payment/status` until the backend has created the order(s) for
  /// [checkoutId], then hands off to the success screen. Kept for the hosted
  /// gateways (JazzCash, Faysal Bank): call it once the gateway sends the buyer
  /// back, because the order is only created after the gateway's server-side
  /// callback reaches the backend, so briefly poll rather than assume success.
  Future<void> confirmOrderCreated(String checkoutId) async {
    for (var attempt = 0; attempt < 10; attempt++) {
      final status = await _checkoutRepository.getPaymentStatus(checkoutId);
      if (status.isCompleted) {
        checkoutController.onPaymentSuccess(orderIds: status.orderIds);
        return;
      }
      if (status.isFailed) {
        ToastUtil.showToast(
          'Payment could not be completed. Please try again.',
        );
        return;
      }
      await Future.delayed(const Duration(seconds: 1));
    }

    // The gateway reported success but our confirmation is still pending
    // (callback delayed) — still treat this as success from the buyer's
    // perspective; the order will finish appearing shortly.
    checkoutController.onPaymentSuccess();
  }
}
