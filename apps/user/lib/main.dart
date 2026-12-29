import 'package:material_ui/material_ui.dart';
import 'package:repair_core/repair_core.dart';

import 'ads.dart';
import 'shell.dart';
import 'store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await startBackend();
  store = await Store.open();
  runApp(const RepairLinkApp());
  await Ads.start();
}

class RepairLinkApp extends StatelessWidget {
  const RepairLinkApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Repair Link',
        debugShowCheckedModeBanner: false,
        theme: repairLinkTheme(),
        home: const Shell(),
      );
}
