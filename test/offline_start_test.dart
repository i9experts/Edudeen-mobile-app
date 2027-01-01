import 'dart:convert';

import 'package:book_store_app/app/data/repositories/auth_repository.dart';
import 'package:book_store_app/app/data/repositories/order_repository.dart';
import 'package:book_store_app/app/data/services/network_controller.dart';
import 'package:book_store_app/app/modules/myorders/controllers/my_orders_controller.dart';
import 'package:book_store_app/app/modules/myorders/models/my_order_model.dart';
import 'package:book_store_app/shared_prefrences/app_prefrences.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('dev.fluttercommunity.plus/connectivity');
  var reported = 'wifi';

  setUp(() {
    reported = 'wifi';
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (_) async => [reported]);
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    Get.reset();
  });

  test('no saved profile gives null', () async {
    expect(await AuthRepository().cachedMe(), isNull);
  });

  test('a saved profile is read back with its name and role', () async {
    await AppPreferences.saveCachedUserJson(jsonEncode({'_id': 'u1', 'name': 'Ayesha', 'email': 'a@b.pk', 'role': 'user'}));
    final u = await AuthRepository().cachedMe();
    expect(u?.id, 'u1');
    expect(u?.name, 'Ayesha');
  });

  test('login alone (no getMe yet) is enough for an offline start, and an account switch replaces it', () async {
    await AppPreferences.saveUserData(userId: 'u1', name: 'Ayesha', email: 'a@b.pk', role: 'user');
    expect((await AuthRepository().cachedMe())?.name, 'Ayesha');
    await AppPreferences.saveUserData(userId: 's1', name: 'Ayesha Store', email: 's@b.pk', role: 'seller');
    final u = await AuthRepository().cachedMe();
    expect(u?.id, 's1');
    expect(u?.role, 'seller');
  });

  test('a damaged saved profile gives null instead of crashing', () async {
    await AppPreferences.saveCachedUserJson('{not json');
    expect(await AuthRepository().cachedMe(), isNull);
    await AppPreferences.saveCachedUserJson('[1,2]');
    expect(await AuthRepository().cachedMe(), isNull);
  });

  test('logout style wipe removes the saved profile', () async {
    await AppPreferences.saveCachedUserJson(jsonEncode({'_id': 'u1', 'name': 'Ayesha'}));
    await AppPreferences.clearPreference();
    expect(await AppPreferences.getCachedUserJson(), isNull);
  });

  test('isOffline is false until the network controller says so', () async {
    expect(NetworkController.isOffline, isFalse);
    final n = Get.put(NetworkController());
    await Future<void>.delayed(const Duration(milliseconds: 100)); // its own first check
    n.isConnected.value = false;
    expect(NetworkController.isOffline, isTrue);
    n.isConnected.value = true;
    expect(NetworkController.isOffline, isFalse);
  });

  // connectivity_plus reports a list; comparing it with a single value never matched.
  for (final c in [('none', true), ('wifi', false)]) {
    test('isOffline is ${c.$2} when the phone reports ${c.$1}', () async {
      reported = c.$1;
      Get.put(NetworkController());
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(NetworkController.isOffline, c.$2);
    });
  }

  reconnectTests();

  // Opening the app offline left the Orders count at 0 until a restart.
  test('orders are fetched again when the phone is back online', () async {
    await AppPreferences.setTokens(accessToken: 'a', refreshToken: 'r');
    await AppPreferences.saveUserData(userId: 'u1', name: 'Ayesha', email: 'a@b.pk', role: 'user');
    final n = Get.put(NetworkController());
    await Future<void>.delayed(const Duration(milliseconds: 100)); // its own first check
    n.setConnected(false);
    final repo = _CountingOrders();
    Get.put(MyOrdersController(orderRepository: repo));
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(repo.calls, 1);
    n.setConnected(true);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(repo.calls, 2);
  });
}

class _CountingOrders implements OrderRepository {
  int calls = 0;

  @override
  Future<List<OrderModel>> getMyOrders({int page = 1, int limit = 20}) async {
    calls++;
    return [];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void reconnectTests() {
  test('reconnects goes up only when coming back online', () {
    final n = NetworkController();
    expect(n.reconnects.value, 0);
    n.setConnected(true); // already online
    expect(n.reconnects.value, 0);
    n.setConnected(false);
    n.setConnected(true);
    expect(n.reconnects.value, 1);
    n.setConnected(false);
    n.setConnected(false);
    n.setConnected(true);
    expect(n.reconnects.value, 2);
  });
}
