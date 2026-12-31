import 'package:book_store_app/app/modules/myorders/models/order_item_model.dart';

/// Item-level refund request — `api/refund-request` (supersedes the old
/// free-text `orders/return-request` flow). One request always scopes to a
/// single seller's items within one order (`sellerOrderId`), never the whole
/// order.
class RefundRequestModel {
  final String id;
  final String orderId;
  final String sellerOrderId;
  final String storeId;
  final List<String> itemIds;
  final String requestedBy;
  final String requestedByRole;
  final String reason;
  final String status; // 'pending' | 'approved' | 'rejected'
  final double? buyerRefundAmount;
  final String? buyerRefundCurrency;
  final double? sellerDebitAmount;
  final String? sellerDebitCurrency;
  final String? stripeRefundId;
  final String? reviewedBy;
  final DateTime? reviewedAt;
  final String? resolutionNotes;
  final String? reasonCode;
  final String? note;
  final List<String> evidenceImages;

  /// [{status, at, by, byRole, note?}] (refund-request history, newest last).
  final List<Map<String, dynamic>> history;

  /// The parcel the buyer sent back, and whether the seller already
  /// confirmed it (then it can no longer be changed).
  final ReturnShipment? returnShipment;

  /// Refund for a reported broken file: only Edudeen decides it.
  final bool fileProblem;
  final bool returnConfirmed;
  final DateTime createdAt;
  final DateTime? updatedAt;

  const RefundRequestModel({
    required this.id,
    required this.orderId,
    required this.sellerOrderId,
    required this.storeId,
    required this.itemIds,
    required this.requestedBy,
    required this.requestedByRole,
    required this.reason,
    required this.status,
    this.buyerRefundAmount,
    this.buyerRefundCurrency,
    this.sellerDebitAmount,
    this.sellerDebitCurrency,
    this.stripeRefundId,
    this.reviewedBy,
    this.reviewedAt,
    this.resolutionNotes,
    this.reasonCode,
    this.note,
    this.evidenceImages = const [],
    this.history = const [],
    this.returnShipment,
    this.fileProblem = false,
    this.returnConfirmed = false,
    required this.createdAt,
    this.updatedAt,
  });

  factory RefundRequestModel.fromJson(Map<String, dynamic> json) {
    return RefundRequestModel(
      id: json['_id'] as String? ?? '',
      orderId: json['orderId'] as String? ?? '',
      sellerOrderId: json['sellerOrderId'] as String? ?? '',
      storeId: json['storeId'] as String? ?? '',
      itemIds: (json['itemIds'] as List? ?? []).map((e) => e.toString()).toList(),
      requestedBy: json['requestedBy'] as String? ?? '',
      requestedByRole: json['requestedByRole'] as String? ?? '',
      reason: json['reason'] as String? ?? '',
      reasonCode: json['reasonCode'] as String?,
      note: json['note'] as String?,
      evidenceImages: (json['evidenceImages'] as List?)?.map((e) => '$e').toList() ?? const [],
      history: [for (final h in (json['history'] as List? ?? const [])) if (h is Map) Map<String, dynamic>.from(h)],
      returnShipment: ReturnShipment.fromJson(json['returnShipment']),
      fileProblem: json['fileProblem'] == true,
      returnConfirmed: json['followUp'] != null,
      status: json['status'] as String? ?? 'pending',
      buyerRefundAmount: (json['buyerRefundAmount'] as num?)?.toDouble(),
      buyerRefundCurrency: json['buyerRefundCurrency'] as String?,
      sellerDebitAmount: (json['sellerDebitAmount'] as num?)?.toDouble(),
      sellerDebitCurrency: json['sellerDebitCurrency'] as String?,
      stripeRefundId: json['stripeRefundId'] as String?,
      reviewedBy: json['reviewedBy'] as String?,
      reviewedAt: json['reviewedAt'] != null
          ? DateTime.tryParse(json['reviewedAt'] as String)
          : null,
      resolutionNotes: json['resolutionNotes'] as String?,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'] as String)
          : null,
    );
  }

  bool get isPending => status == 'pending';
  bool get isApproved => status == 'approved';
  bool get isRejected => status == 'rejected';

  /// Approved and not yet confirmed back by the seller: tracking can be added or corrected.
  bool get canAddReturnTracking => isApproved && !returnConfirmed && !fileProblem;
}

/// A downloaded file that may be refunded because the buyer reported it as broken
/// (GET /api/refund-request/order/:orderId/file-problem). The seller gets 3 days to fix it first.
class FileRefundOption {
  const FileRefundOption({required this.itemId, required this.sellerOrderId, required this.eligible, this.availableAt});
  final String itemId;
  final String sellerOrderId;

  /// True once the 3 fix days have passed.
  final bool eligible;
  final DateTime? availableAt;

  factory FileRefundOption.fromJson(Map j) => FileRefundOption(
        itemId: '${j['itemId'] ?? ''}',
        sellerOrderId: '${j['sellerOrderId'] ?? ''}',
        eligible: j['eligible'] == true,
        availableAt: j['availableAt'] == null ? null : DateTime.tryParse('${j['availableAt']}')?.toLocal(),
      );
}
