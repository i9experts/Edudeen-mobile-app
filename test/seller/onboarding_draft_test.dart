import 'package:book_store_app/app/data/models/common_models/store_model.dart';
import 'package:book_store_app/app/data/repositories/seller_repository.dart';
import 'package:book_store_app/app/modules/seller_onboarding/controllers/seller_onboarding_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

class _FakeRepo extends SellerRepository {
  Map<String, dynamic>? draft;
  List<StoreModel>? stores = [];
  final saved = <Map<String, dynamic>>[];

  @override
  Future<List<StoreModel>?> getMyStores() async => stores;
  @override
  Future<Map<String, dynamic>?> getOnboardingDraft() async => draft;
  @override
  Future<Map<String, dynamic>?> getFreePlan() async => null;
  @override
  Future<bool> saveOnboardingDraft({required int step, required int maxReached, required Map<String, dynamic> form}) async {
    saved.add({'step': step, 'maxReached': maxReached, 'form': form});
    return true;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _FakeRepo repo;
  late SellerOnboardingController c;

  setUp(() {
    Get.testMode = true;
    repo = _FakeRepo();
  });
  tearDown(Get.reset);

  Future<SellerOnboardingController> make() async {
    c = SellerOnboardingController(sellerRepository: repo);
    c.onInit();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    return c;
  }

  test('draft form never contains nulls or empty values', () async {
    await make();
    expect(c.draftForm(), isEmpty);
    c.storeName.value = ' Jami Store ';
    c.storeCurrency.value = 'PKR';
    c.sellerType.value = SellerTypeOption.mixOfAbove;
    c.whatYouSell.addAll(WhatYouSellOption.values);
    final f = c.draftForm();
    expect(f['storeName'], 'Jami Store');
    expect(f['baseCurrency'], 'PKR');
    expect(f['sellerType'], 'mix');
    expect(f['productTypes'], ['physical_products', 'digital_downloads']);
    expect(f.values.any((v) => v == null), isFalse);
  });

  test('going next saves step + maxReached (1-based) with the form', () async {
    await make();
    c.storeName.value = 'A';
    c.storeCurrency.value = 'USD';
    c.goNext();
    expect(repo.saved.single['step'], 2);
    expect(repo.saved.single['maxReached'], 2);
    c.goBack();
    expect(repo.saved.last['step'], 1);
    expect(repo.saved.last['maxReached'], 2);
  });

  test('a saved draft is restored on entry', () async {
    repo.draft = {
      'step': 3,
      'maxReached': 3,
      'form': {'storeName': 'Jami Store', 'baseCurrency': 'PKR', 'sellerType': 'educator', 'productTypes': ['digital_downloads']},
    };
    await make();
    expect(c.storeName.value, 'Jami Store');
    expect(c.storeNameCtrl.text, 'Jami Store');
    expect(c.storeCurrency.value, 'PKR');
    expect(c.sellerType.value, SellerTypeOption.educator);
    expect(c.whatYouSell, {WhatYouSellOption.digitalDownloads});
    expect(c.step.value, OnboardingStep.whatYouSell);
    expect(c.isBootstrapping.value, isFalse);
  });

  test('a draft with an incomplete earlier step lands on that step; web step 5 is clamped', () async {
    repo.draft = {'step': 5, 'maxReached': 5, 'form': {'storeName': 'X'}}; // no currency
    await make();
    expect(c.step.value, OnboardingStep.storeInfo);
  });
}
