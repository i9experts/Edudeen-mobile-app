import 'package:book_store_app/app/network/api_constaints.dart';
import 'package:book_store_app/app/network/api_error.dart';
import 'package:book_store_app/app/network/base_client.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

/// "Free delivery" offer of one checkout. Every figure is the server's.
class DeliveryOffer {
  const DeliveryOffer({
    required this.eligible,
    this.reason,
    this.shortByPKR = 0,
    this.choice,
    this.advancePercent = 40,
    this.payWithinHours = 24,
    this.currency = 'PKR',
    this.saving = 0,
    this.totalIfFree = 0,
    this.advanceAmount = 0,
    this.advanceAvailable = false,
  });

  final bool eligible;

  /// off | city | minimum | no_delivery | already_free (null when eligible).
  final String? reason;
  final double shortByPKR;

  /// 'advance', 'online' or null (not taken).
  final String? choice;
  final int advancePercent;
  final int payWithinHours;
  final String currency;
  final double saving;
  final double totalIfFree;
  final double advanceAmount;
  final bool advanceAvailable;

  /// Shown when it can be taken, is taken, or the buyer is just short of it.
  bool get visible => eligible || choice != null || (reason == 'minimum' && shortByPKR > 0);

  static double _num(dynamic v) => v is num ? v.toDouble() : 0;

  static DeliveryOffer? fromJson(dynamic json) {
    if (json is! Map) return null;
    return DeliveryOffer(
      eligible: json['eligible'] == true,
      reason: json['reason'] as String?,
      shortByPKR: _num(json['shortByPKR']),
      choice: json['choice'] as String?,
      advancePercent: (json['advancePercent'] as num?)?.toInt() ?? 40,
      payWithinHours: (json['payWithinHours'] as num?)?.toInt() ?? 24,
      currency: json['currency'] as String? ?? 'PKR',
      saving: _num(json['saving']),
      totalIfFree: _num(json['totalIfFree']),
      advanceAmount: _num(json['advanceAmount']),
      advanceAvailable: json['advanceAvailable'] == true,
    );
  }
}

class DeliveryOfferRepository {
  DeliveryOfferRepository({BaseClient? client}) : _client = client ?? BaseClient();
  final BaseClient _client;

  /// Null when there is no offer or it cannot be read (checkout works without it).
  Future<DeliveryOffer?> view(String checkoutId) async {
    try {
      final response = await _client.get(ApiConstants.deliveryOffer(checkoutId), requiresAuth: true);
      return DeliveryOffer.fromJson(response.data['data']);
    } catch (e) {
      debugPrint('delivery offer: $e');
      return null;
    }
  }

  Future<({DeliveryOffer? offer, double? shippingFee, String? error})> choose(String checkoutId, String? choice) async {
    try {
      final response = await _client.post(ApiConstants.deliveryOffer(checkoutId), data: {'choice': choice}, requiresAuth: true);
      final data = response.data['data'] as Map;
      return (offer: DeliveryOffer.fromJson(data['deliveryOffer']), shippingFee: (data['shippingFee'] as num?)?.toDouble(), error: null);
    } on DioException catch (e) {
      return (offer: null, shippingFee: null, error: ApiError.fromDio(e) ?? 'Something went wrong. Please try again.');
    } catch (_) {
      return (offer: null, shippingFee: null, error: 'Something went wrong. Please try again.');
    }
  }
}
