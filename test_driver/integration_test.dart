// Saves the screenshots the integration tests take (flutter drive).
//   flutter drive --driver=test_driver/integration_test.dart --target=integration_test/web_parity_flows_test.dart \
//     -d <simulator-id> --dart-define=API_BASE_URL=http://localhost:3098 ...
import 'dart:io';

import 'package:integration_test/integration_test_driver_extended.dart';

Future<void> main() async {
  final dir = Platform.environment['SHOT_DIR'] ?? 'build/flow_shots';
  await Directory(dir).create(recursive: true);
  await integrationDriver(
    onScreenshot: (name, bytes, [args]) async {
      await File('$dir/$name.png').writeAsBytes(bytes);
      return true;
    },
  );
}
