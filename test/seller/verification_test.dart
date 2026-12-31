import 'dart:io';

import 'package:book_store_app/app/data/models/seller_kyc_model.dart';
import 'package:book_store_app/app/data/repositories/seller_kyc_repository.dart';
import 'package:book_store_app/app/modules/seller_verification/views/seller_verification_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

SellerKyc _kyc(Map<String, dynamic> extra) => SellerKyc.fromJson({'status': 'not_started', 'editable': true, ...extra});

class _FakeRepo extends SellerKycRepository {
  _FakeRepo(this.current);
  SellerKyc current;
  Map<String, dynamic>? saved;
  bool submitted = false;

  @override
  Future<SellerKyc> get() async => current;

  @override
  Future<SellerKyc> save(Map<String, dynamic> fields) async {
    saved = fields;
    return current;
  }

  @override
  Future<SellerKyc> uploadDocument(String type, File file) async => current;

  @override
  Future<SellerKyc> submit() async {
    submitted = true;
    return current = _kyc({'status': 'pending', 'editable': false});
  }
}

Future<void> _open(WidgetTester t, SellerKycRepository repo) async {
  // Tall screen: the document rows sit at the bottom of a lazy list.
  t.view.physicalSize = const Size(800, 2400);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(home: SellerVerificationView(repository: repo)));
  await t.pump();
  await t.pump(const Duration(milliseconds: 100));
}

void main() {
  test('parses the masked seller view', () {
    final k = _kyc({
      'sellerType': 'company',
      'address': {'country': 'PK', 'city': 'Karachi'},
      'idNumberMasked': '****1234',
      'documents': [
        {'type': 'id_front', 'fileName': 'a.jpg'}
      ],
      'missing': ['City'],
    });
    expect(k.isCompany, isTrue);
    expect(k.city, 'Karachi');
    expect(k.state, isNull);
    expect(k.idNumberMasked, '****1234');
    expect(k.hasDocument('id_front'), isTrue);
    expect(k.hasDocument('bank_proof'), isFalse);
    expect(k.missing, ['City']);
  });

  testWidgets('an empty form lists only the individual documents and refuses to submit', (t) async {
    final repo = _FakeRepo(_kyc({'missing': ['Seller type']}));
    await _open(t, repo);
    expect(find.byKey(const Key('kycStatus')), findsOneWidget);
    expect(find.byKey(const Key('kycUpload_id_front')), findsOneWidget);
    expect(find.byKey(const Key('kycUpload_registration_certificate')), findsNothing);
    await t.tap(find.text('Submit for review'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
    expect(repo.saved, isNotNull);
    expect(repo.submitted, isFalse);
  });

  testWidgets('a company sees the registration certificate row', (t) async {
    await _open(t, _FakeRepo(_kyc({'sellerType': 'company'})));
    expect(find.byKey(const Key('kycUpload_registration_certificate')), findsOneWidget);
  });

  testWidgets('a form under review is read-only', (t) async {
    await _open(t, _FakeRepo(_kyc({'status': 'pending', 'editable': false})));
    expect(find.text('Under review'), findsOneWidget);
    expect(find.byKey(const Key('kycSaveBar')), findsNothing);
    expect(find.byKey(const Key('kycUpload_id_front')), findsNothing);
  });

  testWidgets('a rejected form shows the reason and can be edited', (t) async {
    await _open(t, _FakeRepo(_kyc({'status': 'rejected', 'rejectionReason': 'ID photo is blurry'})));
    expect(find.text('ID photo is blurry'), findsOneWidget);
    expect(find.byKey(const Key('kycSaveBar')), findsOneWidget);
  });
}
