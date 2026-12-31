import 'package:material_ui/material_ui.dart';
import 'package:repair_core/repair_core.dart';

import 'ads.dart';
import 'common.dart';
import 'library.dart';
import 'others.dart';

/// A stream of records that starts empty, so the built-in help also shows
/// without internet.
class _Maybe extends StatefulWidget {
  const _Maybe(
    this.col, {
    super.key,
    this.field,
    this.equals,
    required this.builder,
  });
  final String col;
  final String? field;
  final Object? equals;
  final Widget Function(BuildContext context, List<Doc> docs) builder;

  @override
  State<_Maybe> createState() => _MaybeState();
}

class _MaybeState extends State<_Maybe> with AutomaticKeepAliveClientMixin {
  late final _docs = backend.watch(
    widget.col,
    field: widget.field,
    equals: widget.equals,
  );

  /// So that a page does not jump when it scrolls back into view.
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return StreamBuilder<List<Doc>>(
      stream: _docs,
      builder: (context, snap) => widget.builder(context, [...?snap.data]),
    );
  }
}

List<Doc> _foldersOf(Topic t, List<Doc> all) {
  final names = {compact(t.name), for (final f in t.folders) compact(f)};
  return [
    for (final f in all)
      if (names.contains(compact(f.s('name')))) f,
  ];
}

/// The built-in topics, then the folders the admin made.
class ExploreGrid extends StatelessWidget {
  const ExploreGrid({super.key});

  @override
  Widget build(BuildContext context) => _Maybe(
    Col.folders,
    builder: (context, all) {
      final used = {
        for (final t in topics)
          for (final f in _foldersOf(t, all)) f.id,
      };
      return TileGrid([
        for (final t in topics)
          (iconOf(t.icon), t.name, () => go<void>(context, ExploreScreen(t))),
        for (final f in childrenOf(all, ''))
          if (!used.contains(f.id))
            (
              iconOf(
                compact(f.s('name')).contains('video')
                    ? 'video'
                    : compact(f.s('name')).contains('emmc')
                    ? 'chip'
                    : 'book',
              ),
              f.s('name'),
              () => go<void>(context, TopicScreen(f)),
            ),
      ]);
    },
  );
}

/// One topic: built-in guides together with the files of the admin. A guide
/// of the admin with the same title takes the place of the built-in one.
class ExploreScreen extends StatefulWidget {
  const ExploreScreen(this.topic, {super.key});
  final Topic topic;

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final words = widget.topic.guides.isEmpty;
    return Scaffold(
      appBar: AppBar(title: Text(widget.topic.name)),
      bottomNavigationBar: const AdBanner(),
      body: Column(
        children: [
          if (words)
            SearchField(
              hint: 'Type the short name, like VBUS',
              onChanged: (v) => setState(() => _q = v),
            ),
          Expanded(
            child: _Maybe(
              Col.folders,
              builder: (_, all) =>
                  _files(_foldersOf(widget.topic, all), const [], (files) {
                    return words ? _words(files) : _guides(files);
                  }),
            ),
          ),
        ],
      ),
    );
  }

  /// Collects the files of every folder in [left].
  Widget _files(
    List<Doc> left,
    List<Doc> found,
    Widget Function(List<Doc>) then,
  ) => left.isEmpty
      ? then(found)
      : _Maybe(
          Col.files,
          key: ValueKey(left.first.id),
          field: 'folderId',
          equals: left.first.id,
          builder: (_, docs) =>
              _files(left.sublist(1), [...found, ...docs], then),
        );

  Widget _guides(List<Doc> found) {
    final files = [...found]
      ..sort((a, b) => byCount(a.s('title'), b.s('title')));
    final mine = {for (final f in files) compact(f.s('title'))};
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        for (final e in widget.topic.guides.entries)
          if (!mine.contains(compact(e.key)))
            GuideTile(title: e.key, text: e.value),
        for (final f in files) FileTile(f),
      ],
    );
  }

  Widget _words(List<Doc> files) {
    final q = compact(_q);
    final found =
        [
          for (final e in abbreviations.entries)
            if (compact(e.key).contains(q) || compact(e.value).contains(q)) e,
        ]..sort((a, b) {
          // Names that start with the letters come first.
          int late(String s) => compact(s).startsWith(q) ? 0 : 1;
          final c = late(a.key).compareTo(late(b.key));
          return c != 0 ? c : a.key.compareTo(b.key);
        });
    final top = [
      if (q.isEmpty)
        for (final f in files) FileTile(f),
    ];
    if (found.isEmpty) {
      return EmptyState(
        icon: Icons.search_off_rounded,
        title: 'Not found',
        text: 'Ask us what it means.',
        action: 'Ask us',
        onAction: () =>
            go<void>(context, RequestScreen(text: 'What does $_q mean?')),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: top.length + found.length,
      itemBuilder: (_, i) {
        if (i < top.length) return top[i];
        final e = found[i - top.length];
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: TapCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  e.key,
                  style: const TextStyle(
                    fontSize: 17,
                    color: Brand.main,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(e.value, style: const TextStyle(fontSize: 15)),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// A row that opens a text that is built into the app.
class GuideTile extends StatelessWidget {
  const GuideTile({super.key, required this.title, required this.text});
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: TapCard(
      padding: const EdgeInsets.fromLTRB(14, 16, 12, 16),
      onTap: () => go<void>(context, textPage(title, text)),
      child: Row(
        children: [
          const Icon(Icons.article_outlined, color: Brand.main, size: 28),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: Brand.grey),
        ],
      ),
    ),
  );
}

Widget textPage(String title, String text) =>
    FileScreen(Doc('', {'title': title, 'kind': 'text', 'text': text}));
