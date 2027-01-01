import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

class NetworkController extends GetxController {
  var isConnected = true.obs;

  /// Goes up by one each time the phone comes back online after being offline, so screens can reload.
  final RxInt reconnects = 0.obs;

  /// True when the phone reports no connection. Reads the observable, so inside an Obx it rebuilds on change.
  static bool get isOffline => Get.isRegistered<NetworkController>() && !Get.find<NetworkController>().isConnected.value;

  final Connectivity _connectivity = Connectivity();

  @override
  void onInit() {
    super.onInit();

    _checkConnection();

    _connectivity.onConnectivityChanged.listen((result) => setConnected(!result.contains(ConnectivityResult.none)));
  }

  void _checkConnection() async {
    var result = await _connectivity.checkConnectivity();
    setConnected(!result.contains(ConnectivityResult.none));
  }

  /// Updates the state and counts an offline to online change in [reconnects].
  @visibleForTesting
  void setConnected(bool online) {
    final wasOffline = !isConnected.value;
    isConnected.value = online;
    if (online && wasOffline) reconnects.value++;
  }
}
