import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'backend.dart';
import 'demo_backend.dart';
import 'firebase_backend.dart';
import 'firebase_config.dart';
import 'theme.dart';
import 'widgets.dart';

/// Uses Firebase when it has been configured, otherwise demo data.
Future<void> startBackend() async {
  backend = FirebaseConfig.isReady
      ? await FirebaseBackend.open()
      : await DemoBackend.open();
}

/// Prepares the app and shows it. If something goes wrong the user sees the
/// reason instead of a blank screen.
Future<void> launch(Future<Widget> Function() prepare) async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    runApp(await prepare().timeout(const Duration(seconds: 30)));
  } catch (e, stack) {
    debugPrint('Start failed: $e\n$stack');
    runApp(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: repairLinkTheme(),
      home: Scaffold(
        body: EmptyState(
          icon: Icons.error_outline_rounded,
          title: 'The app could not start',
          text: 'Please send us a picture of this page.\n\n$e',
          action: 'Try again',
          onAction: () => launch(prepare),
        ),
      ),
    ));
  }
}
