import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:repair_core/repair_core.dart';

import 'ads.dart';
import 'common.dart';
import 'others.dart';
import 'store.dart';

/// Hands over the part types, with the ones this version brought.
class PartTypes extends StatelessWidget {
  const PartTypes({super.key, required this.builder});
  final Widget Function(BuildContext context, List<Doc> parts) builder;

  @override
  Widget build(BuildContext context) => Watch(
    Col.parts,
    builder: (_, docs) => ListenableBuilder(
      listenable: store,
      builder: (context, _) => builder(context, allParts(docs, store.settings)),
    ),
  );
}

/// The parts people look for most, and a button for the rest.
class PopularParts extends StatefulWidget {
  const PopularParts({super.key});

  @override
  State<PopularParts> createState() => _PopularPartsState();
}

class _PopularPartsState extends State<PopularParts>
    with AutomaticKeepAliveClientMixin {
  static const _popular = ['display', 'battery', 'charging', 'glass'];
  bool _all = false;

  @override
  bool get wantKeepAlive => true;

  void _toggle() {
    // The page gets much shorter: stay with these parts.
    if (_all) Scrollable.ensureVisible(context, alignment: .2);
    setState(() => _all = !_all);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return PartTypes(
      builder: (context, parts) {
        int rank(Doc d) {
          final i = _popular.indexOf(d.id);
          return i < 0 ? _popular.length : i;
        }

        final sorted = [
          for (var r = 0; r <= _popular.length; r++)
            ...parts.where((p) => rank(p) == r),
        ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TileGrid([
              for (final p in _all ? sorted : sorted.take(4))
                (
                  iconOf(p.s('icon')),
                  p.s('name'),
                  () => go<void>(context, PartScreen(p)),
                ),
            ]),
            if (sorted.length > 4) ...[
              const SizedBox(height: 10),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(64, 48),
                  foregroundColor: Brand.main,
                ),
                onPressed: _toggle,
                iconAlignment: IconAlignment.end,
                icon: Icon(
                  _all ? Icons.expand_less_rounded : Icons.expand_more_rounded,
                ),
                label: Text(_all ? 'Show less' : 'Show more'),
              ),
            ],
          ],
        );
      },
    );
  }
}

/// The Parts tab: parts in groups, each with its name on a blue tab.
class PartsPage extends StatelessWidget {
  const PartsPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Brand.paper,
    appBar: AppBar(
      backgroundColor: Brand.paper,
      title: const Text('Parts that fit'),
    ),
    body: ListView(
      padding: EdgeInsets.fromLTRB(16, 4, 16, 24 + menuRoom(context)),
      children: [
        const Text(
          'Choose the part. Then choose the phone brand.',
          style: TextStyle(fontSize: 16, color: Brand.grey),
        ),
        const SizedBox(height: 18),
        PartTypes(
          builder: (_, parts) => Column(
            children: [
              for (final g in partGroups.entries)
                _PartGroup(g.value, [
                  for (final p in parts)
                    if (g.key ==
                        (partGroups.containsKey(p.s('group'))
                            ? p.s('group')
                            : 'other'))
                      p,
                ]),
            ],
          ),
        ),
      ],
    ),
  );
}

class _PartGroup extends StatelessWidget {
  const _PartGroup(this.title, this.parts);
  final String title;
  final List<Doc> parts;

  @override
  Widget build(BuildContext context) {
    if (parts.isEmpty) return const SizedBox.shrink();
    final rows = parts.where((p) => !p.b('small')).toList();
    final small = parts.where((p) => p.b('small')).toList();
    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 21),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x14000000),
                  blurRadius: 14,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              clipBehavior: Clip.antiAlias,
              child: Padding(
                padding: const EdgeInsets.only(top: 25, bottom: 4),
                child: Column(
                  children: [
                    for (final (i, p) in rows.indexed) ...[
                      if (i > 0) const Divider(indent: 62),
                      ListRow(
                        icon: Icon(
                          iconOf(p.s('icon')),
                          color: Brand.main,
                          size: 24,
                        ),
                        text: p.s('name'),
                        onTap: () => go<void>(context, PartScreen(p)),
                      ),
                    ],
                    if (small.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
                        child: LayoutBuilder(
                          builder: (context, box) => Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: [
                              for (final p in small)
                                SizedBox(
                                  width: (box.maxWidth - 10) / 2,
                                  child: OutlinedButton(
                                    style: OutlinedButton.styleFrom(
                                      minimumSize: const Size(48, 48),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                      ),
                                      backgroundColor: Brand.paper,
                                    ),
                                    onPressed: () =>
                                        go<void>(context, PartScreen(p)),
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        p.s('name'),
                                        style: const TextStyle(fontSize: 14.5),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 24),
            constraints: const BoxConstraints(minWidth: 190, minHeight: 42),
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 9),
            decoration: BoxDecoration(
              color: Brand.main,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Text(
              title,
              textAlign: TextAlign.center,
              textScaler: MediaQuery.textScalerOf(context)
                  .clamp(maxScaleFactor: 1.15),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The lists of [docs] that name at least one phone of [brand].
List<Doc> listsOfBrand(List<Doc> docs, Doc brand) {
  final names = brandNames(brand.s('name'), brand.list('aliases'));
  return [
    for (final d in docs)
      if (d.s('brandId') == brand.id ||
          d.list('phones').any((p) => isOfBrand(p, names)))
        d,
  ];
}

/// Second step of parts: choose the phone brand, or type the phone.
/// With [brand] it is the last step: the lists of that brand.
class PartScreen extends StatefulWidget {
  const PartScreen(this.part, {super.key, this.brand, this.others = false});
  final Doc part;
  final Doc? brand;

  /// Lists where no brand was recognised.
  final bool others;

  @override
  State<PartScreen> createState() => _PartScreenState();
}

class _PartScreenState extends State<PartScreen> {
  String _q = '';

  bool get _choosing => widget.brand == null && !widget.others;

  @override
  Widget build(BuildContext context) {
    final part = widget.part.s('name');
    return Scaffold(
      appBar: AppBar(
        title: _choosing
            ? PageTitle(part, sub: 'Choose the phone brand')
            : PageTitle(widget.brand?.s('name') ?? 'Other phones', sub: part),
      ),
      bottomNavigationBar: const AdBanner(),
      body: Column(
        children: [
          SearchField(
            hint: 'Type your phone name',
            onChanged: (v) => setState(() => _q = v),
          ),
          Expanded(
            child: Watch(
              Col.brands,
              builder: (_, brands) => Watch(
                Col.compat,
                field: 'partId',
                equals: widget.part.id,
                builder: (context, docs) {
                  final byBrand = {
                    for (final b in brands..sort(byOrder))
                      b: listsOfBrand(docs, b),
                  }..removeWhere((_, lists) => lists.isEmpty);
                  final known = {
                    for (final lists in byBrand.values)
                      for (final d in lists) d.id,
                  };
                  final others = [
                    for (final d in docs)
                      if (!known.contains(d.id)) d,
                  ];
                  if (_choosing && compact(_q).isEmpty && docs.isNotEmpty) {
                    return _brands(byBrand, others.length);
                  }
                  final lists = widget.others
                      ? others
                      : widget.brand == null
                      ? docs
                      : [
                          for (final e in byBrand.entries)
                            if (e.key.id == widget.brand!.id) ...e.value,
                        ];
                  return _lists(part, lists);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _brands(Map<Doc, List<Doc>> byBrand, int others) {
    final all = byBrand.keys.toList();
    return CardGrid(
      count: all.length + (others > 0 ? 1 : 0),
      card: (i) => i < all.length
          ? LogoCard(
              logo: BrandLogo.of(all[i], width: double.infinity, height: 54),
              sub: countOf(byBrand[all[i]]!.length, 'list'),
              onTap: () =>
                  go<void>(context, PartScreen(widget.part, brand: all[i])),
            )
          : LogoCard(
              logo: const BrandLogo(
                name: 'Other phones',
                color: '5F6673',
                width: double.infinity,
                height: 54,
              ),
              sub: countOf(others, 'list'),
              onTap: () =>
                  go<void>(context, PartScreen(widget.part, others: true)),
            ),
    );
  }

  Widget _lists(String part, List<Doc> docs) {
    final found = searchCompat(docs, _q);
    if (found.isEmpty) {
      return EmptyState(
        icon: Icons.search_off_rounded,
        title: _q.isEmpty ? 'No list here yet' : 'Phone not found',
        text: 'Tell us the phone and we will add it.',
        action: 'Ask us to add it',
        onAction: () => go<void>(context, RequestScreen(text: '$part for $_q')),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: found.length,
      itemBuilder: (_, i) => CompatCard(found[i], query: _q, partName: part),
    );
  }
}

/// All phones of a long list.
class CompatScreen extends StatelessWidget {
  const CompatScreen(
    this.group, {
    super.key,
    required this.partName,
    this.query = '',
  });
  final Doc group;
  final String partName;
  final String query;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: PageTitle('Phones that match', sub: partName)),
    bottomNavigationBar: const AdBanner(),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        CompatCard(group, partName: partName, query: query, all: true),
      ],
    ),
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
class CompatCard extends StatelessWidget {
  const CompatCard(
    this.group, {
    super.key,
    required this.partName,
    this.query = '',
    this.all = false,
  });
  final Doc group;
  final String partName;
  final String query;

  /// Show every phone, however long the list is.
  final bool all;

  static const _short = 16;

  @override
  Widget build(BuildContext context) {
    final phones = group.list('phones');
    final searching = compact(query).isNotEmpty;
    bool hit(String p) => searching && phoneMatches(p, query);
    final sorted = [...phones.where(hit), ...phones.where((p) => !hit(p))];
    final shown = all ? sorted : sorted.take(_short);
    final text = '$partName fits:\n${phones.join('\n')}';
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TapCard(
        padding: const EdgeInsets.fromLTRB(14, 6, 6, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.check_circle_rounded,
                  color: Brand.green,
                  size: 22,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Same part for ${phones.length} phones',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                SaveButton(Col.compat, group.id),
              ],
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final p in shown)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: hit(p) ? Brand.mainDark : Brand.paper,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      p,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: hit(p) ? FontWeight.w600 : FontWeight.w400,
                        color: hit(p) ? Colors.white : Brand.ink,
                      ),
                    ),
                  ),
              ],
            ),
            if (!all && phones.length > _short)
              TextButton.icon(
                onPressed: () => go<void>(
                  context,
                  CompatScreen(group, partName: partName, query: query),
                ),
                icon: const Icon(Icons.arrow_forward_rounded, size: 20),
                iconAlignment: IconAlignment.end,
                label: Text(
                  'See all ${phones.length} phones',
                  style: const TextStyle(fontSize: 15),
                ),
                style: TextButton.styleFrom(foregroundColor: Brand.mainDark),
              ),
            if (group.s('note').isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 10, right: 8),
                child: Text(
                  group.s('note'),
                  style: const TextStyle(fontSize: 14, color: Brand.grey),
                ),
              ),
            const SizedBox(height: 4),
            Row(
              children: [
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
              ],
            ),
          ],
        ),
      ),
    );
  }
}
