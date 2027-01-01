import 'package:get/get.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

class NetworkController extends GetxController {
  var isConnected = true.obs;

  /// True when the phone reports no connection. Reads the observable, so inside an Obx it rebuilds on change.
  static bool get isOffline => Get.isRegistered<NetworkController>() && !Get.find<NetworkController>().isConnected.value;

  final Connectivity _connectivity = Connectivity();

  @override
  void onInit() {
    super.onInit();

    _checkConnection();

    _connectivity.onConnectivityChanged.listen((result) {
      isConnected.value = !result.contains(ConnectivityResult.none);
    });
  }

  void _checkConnection() async {
    var result = await _connectivity.checkConnectivity();
    isConnected.value = !result.contains(ConnectivityResult.none);
  }
}
