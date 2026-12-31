import 'package:material_ui/material_ui.dart';
import 'package:repair_core/repair_core.dart';

import 'ads.dart';
import 'calculators.dart';
import 'codes.dart';
import 'common.dart';
import 'explore.dart';
import 'ics.dart';

/// Quick tools: everything that helps on the work table, on one page.
class ToolsScreen extends StatelessWidget {
  const ToolsScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Quick tools')),
    bottomNavigationBar: const AdBanner(),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        const Heading('Calculators', top: 0),
        TileGrid([
          (
            Icons.calculate_outlined,
            'Voltage divider',
            () => go<void>(context, const VoltageScreen()),
          ),
          (
            Icons.bolt_rounded,
            'Ohm\'s law',
            () => go<void>(context, const OhmScreen()),
          ),
          (
            Icons.qr_code_rounded,
            'Resistor code',
            () => go<void>(context, const ResistorScreen()),
          ),
        ]),
        const Heading('Look up'),
        TileGrid([
          (
            Icons.memory_rounded,
            'Find IC',
            () => go<void>(context, const IcPage()),
          ),
          (
            Icons.dialpad_rounded,
            'Secret codes',
            () => go<void>(context, CodesScreen(codeBrands(const []).first)),
          ),
          for (final t in topics)
            if (t.name != 'Mobile Tips' && t.name != 'Repair Guides')
              (
                iconOf(t.icon),
                t.name,
                () => go<void>(context, ExploreScreen(t)),
              ),
        ]),
      ],
    ),
  );
}
