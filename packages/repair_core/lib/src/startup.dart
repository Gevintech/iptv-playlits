import 'backend.dart';
import 'demo_backend.dart';
import 'firebase_backend.dart';
import 'firebase_config.dart';

/// Uses Firebase when it has been configured, otherwise demo data.
Future<void> startBackend() async {
  backend = FirebaseConfig.isReady
      ? await FirebaseBackend.open()
      : await DemoBackend.open();
}
