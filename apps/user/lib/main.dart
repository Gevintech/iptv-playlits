import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:repair_core/repair_core.dart';

import 'account.dart';
import 'ads.dart';
import 'onboarding.dart';
import 'shell.dart';
import 'store.dart';

Future<void> main() => launch(() async {
      await startBackend();
      store = await Store.open();
      unawaited(Ads.start());
      return const RepairLinkApp();
    });

class RepairLinkApp extends StatelessWidget {
  const RepairLinkApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Repair Link',
        debugShowCheckedModeBanner: false,
        theme: repairLinkTheme(),
        home: const Gate(),
      );
}

/// Welcome pages once, then sign up or log in, then the app.
class Gate extends StatelessWidget {
  const Gate({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([store, backend.user]),
        builder: (context, _) {
          final Widget page = !store.welcomed
              ? const Onboarding(key: ValueKey('welcome'))
              : backend.user.value == null
                  ? LoginScreen(
                      key: const ValueKey('login'), startNew: !store.hadAccount)
                  : const Shell(key: ValueKey('app'));
          return AnimatedSwitcher(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 300),
              child: page);
        },
      );
}
