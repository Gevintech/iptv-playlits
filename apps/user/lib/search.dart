import 'package:material_ui/material_ui.dart';
import 'package:repair_core/repair_core.dart';

import 'common.dart';
import 'ics.dart';
import 'library.dart';
import 'others.dart';
import 'universal.dart';

/// One box that searches everything: parts, phones, files and ICs.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, this.initial = ''});
  final String initial;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  late String _q = widget.initial;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Search')),
        body: Column(children: [
          SearchField(
              hint: 'Phone, model or IC number',
              initial: widget.initial,
              autofocus: widget.initial.isEmpty,
              onChanged: (v) => setState(() => _q = v)),
          Expanded(
            child: compact(_q).length < 2
                ? const EmptyState(
                    icon: Icons.search_rounded,
                    title: 'What are you repairing?',
                    text: 'Type a phone name like Spark 7, or an IC number.')
                : Watch(Col.parts,
                    builder: (_, parts) => Watch(Col.compat,
                        builder: (_, compat) => Watch(Col.models,
                            builder: (_, models) => Watch(Col.files,
                                builder: (_, files) => Watch(Col.ics,
                                    builder: (_, ics) => _results(parts, compat,
                                        models, files, ics)))))),
          ),
        ]),
      );

  Widget _results(List<Doc> parts, List<Doc> compat, List<Doc> models,
      List<Doc> files, List<Doc> ics) {
    final partById = {for (final p in parts) p.id: p};
    final groups = searchCompat(
        compat.where((c) => partById.containsKey(c.s('partId'))).toList(), _q);
    final phones = models
        .where((d) => phoneMatches('${d.s('name')} ${d.s('code')}', _q))
        .toList();
    final docs = files.where((d) => phoneMatches(d.s('title'), _q)).toList();
    final chips = searchIcs(ics, _q);
    if (groups.isEmpty && phones.isEmpty && docs.isEmpty && chips.isEmpty) {
      return EmptyState(
        icon: Icons.search_off_rounded,
        title: 'Nothing found',
        text: 'Check the spelling, or ask us to add it.',
        action: 'Ask us to add it',
        onAction: () => go<void>(context, RequestScreen(text: _q)),
      );
    }
    Widget head(String t) => Padding(
        padding: const EdgeInsets.fromLTRB(2, 14, 0, 10),
        child: Text(t,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)));
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
      children: [
        if (groups.isNotEmpty) head('Parts that fit'),
        for (final g in groups.take(40)) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(children: [
              Icon(iconOf(partById[g.s('partId')]!.s('icon')),
                  size: 22, color: Brand.orange),
              const SizedBox(width: 8),
              Expanded(
                child: Text(partById[g.s('partId')]!.s('name'),
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w600)),
              ),
            ]),
          ),
          CompatCard(g,
              query: _q, partName: partById[g.s('partId')]!.s('name')),
        ],
        if (phones.isNotEmpty) head('Phones'),
        for (final m in phones.take(30)) ModelTile(m),
        if (docs.isNotEmpty) head('Diagrams and guides'),
        for (final d in docs.take(30)) FileTile(d),
        if (chips.isNotEmpty) head('ICs'),
        for (final d in chips.take(30)) IcTile(d),
      ],
    );
  }
}
