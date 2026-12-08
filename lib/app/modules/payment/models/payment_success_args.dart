/// Arguments handed to [PaymentSuccessView] via `Get.offAllNamed(..., arguments: ...)`
/// by every checkout path (COD, free, online).
class PaymentSuccessArgs {
  /// One order per seller store in the checkout — a multi-seller cart
  /// produces more than one.
  final List<String> orderIds;

  /// Present only for a split (mixed digital+physical) order — the amount
  /// the courier will collect in cash for the physical items on delivery.
  final double? codAmountDue;

  /// The checkout's resolved currency (see CheckoutController.currency) —
  /// [codAmountDue] is denominated in this, not always USD.
  final String currency;

  /// The checkout that produced the orders; the success screen reads them
  /// back (GET /api/orders/by-checkout/:id) for the per-package status.
  final String checkoutId;

  const PaymentSuccessArgs({
    this.checkoutId = '',
    this.orderIds = const [],
    this.codAmountDue,
    this.currency = 'PKR',
  });
}
