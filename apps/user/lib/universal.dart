import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:repair_core/repair_core.dart';

import 'ads.dart';
import 'common.dart';
import 'others.dart';

/// Part types as wide tiles, two in a row (one when the letters are large).
class PartGrid extends StatelessWidget {
  const PartGrid(this.parts, {super.key});
  final List<Doc> parts;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final letters = MediaQuery.textScalerOf(context).scale(1);
        final cols = (box.maxWidth / (150 * letters)).floor().clamp(1, 4);
        final w = (box.maxWidth - 10 * (cols - 1)) / cols;
        return Wrap(spacing: 10, runSpacing: 10, children: [
          for (final p in parts)
            SizedBox(
              width: w,
              child: TapCard(
                padding: const EdgeInsets.all(10),
                onTap: () => go<void>(context, PartScreen(p)),
                child: Row(children: [
                  IconBox(iconOf(p.s('icon')), size: 42),
                  const SizedBox(width: 10),
                  Expanded(
                    child: SizedBox(
                      height: 44 * letters,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(p.s('name'),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 14,
                                height: 1.25,
                                fontWeight: FontWeight.w600)),
                      ),
                    ),
                  ),
                ]),
              ),
            ),
        ]);
      });
}

/// The Parts tab.
class PartsPage extends StatelessWidget {
  const PartsPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Parts that fit')),
        body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              const Text('Choose the part you need. Then type your phone.',
                  style: TextStyle(fontSize: 16, color: Brand.grey)),
              const SizedBox(height: 16),
              Watch(Col.parts,
                  builder: (_, docs) => PartGrid(docs..sort(byOrder))),
            ]),
      );
}

class PartScreen extends StatefulWidget {
  const PartScreen(this.part, {super.key});
  final Doc part;

  @override
  State<PartScreen> createState() => _PartScreenState();
}

class _PartScreenState extends State<PartScreen> {
  String _q = '';

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.part.s('name'))),
        bottomNavigationBar: const AdBanner(),
        body: Column(children: [
          SearchField(
              hint: 'Type your phone name',
              onChanged: (v) => setState(() => _q = v)),
          Expanded(
            child: Watch(Col.compat, field: 'partId', equals: widget.part.id,
                builder: (context, docs) {
              final found = searchCompat(docs, _q);
              if (found.isEmpty) {
                return EmptyState(
                  icon: Icons.search_off_rounded,
                  title: _q.isEmpty ? 'No list here yet' : 'Phone not found',
                  text: 'Tell us the phone and we will add it.',
                  action: 'Ask us to add it',
                  onAction: () => go<void>(
                      context,
                      RequestScreen(
                          text: '${widget.part.s('name')} for '
                              '${_q.isEmpty ? '' : _q}')),
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                itemCount: found.length,
                itemBuilder: (_, i) => CompatCard(found[i],
                    query: _q, partName: widget.part.s('name')),
              );
            }),
          ),
        ]),
      );
}

/// Groups that contain a phone matching [query], best match first.
List<Doc> searchCompat(List<Doc> docs, String query) {
  if (compact(query).isEmpty) return docs;
  final hits = [
    for (final d in docs)
      if (d.list('phones').any((p) => phoneMatches(p, query))) d,
  ];
  final rank = {for (final d in hits) d.id: matchRank(d.list('phones'), query)};
  hits.sort((a, b) => rank[a.id]!.compareTo(rank[b.id]!));
  return hits;
}

/// One group of phones that share a part. The searched phone is highlighted
/// and moved to the front.
class CompatCard extends StatefulWidget {
  const CompatCard(this.group,
      {super.key, required this.partName, this.query = ''});
  final Doc group;
  final String partName;
  final String query;

  @override
  State<CompatCard> createState() => _CompatCardState();
}

class _CompatCardState extends State<CompatCard> {
  static const _short = 12;
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final phones = widget.group.list('phones');
    final searching = compact(widget.query).isNotEmpty;
    bool hit(String p) => searching && phoneMatches(p, widget.query);
    final sorted = [...phones.where(hit), ...phones.where((p) => !hit(p))];
    final shown = _all ? sorted : sorted.take(_short);
    final text = '${widget.partName} fits:\n${phones.join('\n')}';
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TapCard(
        padding: const EdgeInsets.fromLTRB(14, 6, 6, 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.check_circle_rounded,
                color: Brand.green, size: 22),
            const SizedBox(width: 8),
            Expanded(
              child: Text('Same part for ${phones.length} phones',
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w600)),
            ),
            SaveButton(Col.compat, widget.group.id),
          ]),
          const SizedBox(height: 4),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final p in shown)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: hit(p) ? Brand.mainDark : Brand.paper,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(p,
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: hit(p) ? FontWeight.w600 : FontWeight.w400,
                        color: hit(p) ? Colors.white : Brand.ink)),
              ),
          ]),
          if (phones.length > _short)
            TextButton(
              onPressed: () => setState(() => _all = !_all),
              child: Text(
                  _all ? 'Show less' : 'Show all ${phones.length} phones',
                  style: const TextStyle(
                      fontSize: 15, color: Brand.mainDark)),
            ),
          if (widget.group.s('note').isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 10, right: 8),
              child: Text(widget.group.s('note'),
                  style: const TextStyle(fontSize: 14, color: Brand.grey)),
            ),
          const SizedBox(height: 4),
          Row(children: [
            TextButton.icon(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: text));
                toast(context, 'Copied');
              },
              icon: const Icon(Icons.copy_rounded, size: 20),
              label: const Text('Copy'),
              style: TextButton.styleFrom(foregroundColor: Brand.ink),
            ),
            TextButton.icon(
              onPressed: () => openWhatsApp(context, text: text),
              icon: const Icon(Icons.share_rounded, size: 20),
              label: const Text('Share'),
              style: TextButton.styleFrom(foregroundColor: Brand.whatsapp),
            ),
          ]),
        ]),
      ),
    );
  }
}
