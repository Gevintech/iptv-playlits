import 'package:material_ui/material_ui.dart';
import 'package:repair_core/repair_core.dart';

import 'ads.dart';
import 'common.dart';
import 'others.dart';

List<Doc> searchIcs(List<Doc> docs, String q) => docs
    .where((d) =>
        phoneMatches('${d.s('name')} ${d.s('function')}', q) ||
        d.list('similar').any((s) => phoneMatches(s, q)) ||
        d.list('phones').any((s) => phoneMatches(s, q)))
    .toList()
  ..sort((a, b) => a.s('name').compareTo(b.s('name')));

class IcPage extends StatefulWidget {
  const IcPage({super.key});

  @override
  State<IcPage> createState() => _IcPageState();
}

class _IcPageState extends State<IcPage> {
  String _q = '';

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Find IC')),
        body: Column(children: [
          SearchField(
              hint: 'IC number, like BQ25601',
              onChanged: (v) => setState(() => _q = v)),
          Expanded(
            child: Watch(Col.ics, builder: (context, docs) {
              final found = searchIcs(docs, _q);
              if (found.isEmpty) {
                return EmptyState(
                  icon: Icons.memory_rounded,
                  title: _q.isEmpty ? 'No ICs here yet' : 'IC not found',
                  text: 'Type the numbers printed on top of the chip.',
                  action: 'Ask us to add it',
                  onAction: () =>
                      go<void>(context, RequestScreen(text: 'IC $_q')),
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                itemCount: found.length,
                itemBuilder: (_, i) => IcTile(found[i]),
              );
            }),
          ),
        ]),
      );
}

class IcTile extends StatelessWidget {
  const IcTile(this.ic, {super.key});
  final Doc ic;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: TapCard(
          padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
          onTap: () => go<void>(context, IcScreen(ic)),
          child: Row(children: [
            const Icon(Icons.memory_rounded, color: Brand.orange, size: 32),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(ic.s('name'),
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w600)),
                    Text(ic.s('function'),
                        style:
                            const TextStyle(fontSize: 14, color: Brand.grey)),
                  ]),
            ),
            SaveButton(Col.ics, ic.id),
          ]),
        ),
      );
}

class IcScreen extends StatelessWidget {
  const IcScreen(this.ic, {super.key});
  final Doc ic;

  @override
  Widget build(BuildContext context) {
    Widget block(String title, Widget child) => Padding(
          padding: const EdgeInsets.only(bottom: 22),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title,
                style:
                    const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            child,
          ]),
        );
    Widget chips(List<String> items) =>
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final t in items)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                  color: Brand.paper, borderRadius: BorderRadius.circular(10)),
              child: Text(t, style: const TextStyle(fontSize: 15)),
            ),
        ]);
    return Scaffold(
      appBar: AppBar(
          title: Text(ic.s('name'))),
      bottomNavigationBar: const AdBanner(),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        if (ic.s('image').isNotEmpty) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(height: 220, child: AppImage(ic.s('image'))),
          ),
          const SizedBox(height: 20),
        ],
        block('What it does',
            Text(ic.s('function'), style: const TextStyle(fontSize: 16))),
        if (ic.s('details').isNotEmpty)
          block('Details',
              Text(ic.s('details'), style: const TextStyle(fontSize: 16))),
        if (ic.list('similar').isNotEmpty)
          block('You can use instead', chips(ic.list('similar'))),
        if (ic.list('phones').isNotEmpty)
          block('Found in', chips(ic.list('phones'))),
      ]),
    );
  }
}
