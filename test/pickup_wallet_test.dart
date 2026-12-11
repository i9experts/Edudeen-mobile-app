import 'package:book_store_app/app/data/models/rating/review_model.dart';
import 'package:book_store_app/app/data/repositories/checkout_repository.dart';
import 'package:book_store_app/app/data/repositories/pickup_points_repository.dart';
import 'package:book_store_app/app/data/repositories/wallet_repository.dart';
import 'package:book_store_app/app/modules/myorders/models/order_item_model.dart';
import 'package:book_store_app/app/modules/wallet/wallet_view.dart';
import 'package:book_store_app/app/network/base_client.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide Response;

class _Client extends BaseClient {
  final bodies = <Map>[];
  Map<String, dynamic>? sentHeaders;

  @override
  Future<Response> post(String url, {dynamic data, Map<String, dynamic>? queryParameters, bool requiresAuth = true, Map<String, dynamic>? headers, Duration? receiveTimeout}) async {
    bodies.add(data as Map);
    sentHeaders = headers;
    // A refusal is enough: these tests only look at what was sent.
    return Response(requestOptions: RequestOptions(path: url), statusCode: 200, data: {'success': false, 'message': 'no'});
  }
}

class _Wallet extends WalletRepository {
  _Wallet(this.summary);
  final WalletSummary summary;
  @override
  Future<WalletSummary> fetch() async => summary;
}

void main() {
  test('pickup point reads list rows and order snapshots', () {
    final p = PickupPoint.fromJson({'_id': 'p1', 'name': 'Saddar', 'city': 'Karachi', 'address': 'Main road', 'fee': 150, 'courier': 'tcs'})!;
    expect(p.id, 'p1');
    expect(p.fee, 150);
    expect(p.courierLabel, 'TCS');
    expect(PickupPoint.fromJson({'id': 'p2', 'name': 'X', 'city': 'Lahore'})!.courierLabel, 'Edudeen partner');
    expect(PickupPoint.fromJson(null), isNull);
  });

  test('switching delivery sends the same request with or without the point', () async {
    final c = _Client();
    final repo = CheckoutRepository(client: c);
    const request = {'addressId': 'a1', 'shippingZoneId': 'z1', 'pickupPointId': 'old'};
    await repo.recreateCheckout(request, pickupPointId: 'p1');
    await repo.recreateCheckout(request, shippingZoneId: 'z2');
    expect(c.bodies[0], {'addressId': 'a1', 'shippingZoneId': 'z1', 'pickupPointId': 'p1'});
    expect(c.bodies[1], {'addressId': 'a1', 'shippingZoneId': 'z2'});
  });

  test('review video and delivery issues are read', () {
    final review = ReviewModel.fromJson({'reviewId': 'r', 'video': {'url': 'https://x/v.mp4', 'posterUrl': 'https://x/p.jpg'}});
    expect(review.video!.url, 'https://x/v.mp4');
    expect(ReviewModel.fromJson({'reviewId': 'r', 'video': null}).video, isNull);
    final store = OrderStore.fromJson({
      'storeId': 's',
      'deliveryIssues': [{'kind': 'failed_attempt', 'reason': 'Nobody home', 'at': '2026-12-01T10:00:00Z'}],
    });
    expect(store.deliveryIssues.single.kind, 'failed_attempt');
  });

  testWidgets('wallet shows the balance and its history', (t) async {
    await t.pumpWidget(GetMaterialApp(
      home: WalletView(
        repository: _Wallet(const WalletSummary(balances: {'PKR': 1500}, transactions: [WalletTxn(type: 'order_refund', currency: 'PKR', amount: 500)])),
      ),
    ));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('walletBalance')), findsOneWidget);
    expect(find.text('Rs 1,500'), findsOneWidget);
    expect(find.text('+ Rs 500'), findsOneWidget);
  });
}
