import 'package:material_ui/material_ui.dart';
import 'package:repair_core/repair_core.dart';

import 'editor.dart';
import 'schema.dart';

Future<T?> go<T>(BuildContext context, Widget page) =>
    Navigator.push<T>(context, MaterialPageRoute(builder: (_) => page));

/// List of one kind of content, with search, add, change and delete.
class SectionScreen extends StatefulWidget {
  const SectionScreen(this.section, {super.key});
  final Section section;

  @override
  State<SectionScreen> createState() => _SectionScreenState();
}

class _SectionScreenState extends State<SectionScreen> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final s = widget.section;
    final refs = {
      for (final f in s.fields)
        if (f.kind == Kind.ref && s.subKeys.contains(f.key)) f.key: f.ref,
    };
    return Scaffold(
      appBar: AppBar(title: Text(s.title), actions: [
        if (s.col == Col.compat)
          TextButton.icon(
            style: TextButton.styleFrom(foregroundColor: Brand.mainDark),
            onPressed: () => go<void>(context, const ImportScreen()),
            icon: const Icon(Icons.content_paste_rounded),
            label: const Text('Paste list'),
          ),
      ]),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: Brand.ink,
        foregroundColor: Colors.white,
        onPressed: () => go<void>(context, EditorScreen(s)),
        icon: const Icon(Icons.add_rounded),
        label: Text('Add ${s.one}', style: const TextStyle(fontSize: 16)),
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: TextField(
            onChanged: (v) => setState(() => _q = v),
            decoration: const InputDecoration(
                hintText: 'Search', prefixIcon: Icon(Icons.search_rounded)),
          ),
        ),
        Expanded(child: _withNames(refs, {})),
      ]),
    );
  }

  /// Loads the names behind ids such as `brandId`, then builds the list.
  Widget _withNames(Map<String, String> refs, Map<String, String> names) {
    if (refs.isNotEmpty) {
      final first = refs.entries.first;
      return Watch(first.value,
          builder: (_, docs) => _withNames({...refs}..remove(first.key),
              {...names, for (final d in docs) d.id: d.s('name')}));
    }
    final s = widget.section;
    String title(Doc d) => s.titleKey == 'phones'
        ? d.list('phones').join(' = ')
        : d.s(s.titleKey);
    String sub(Doc d) => [
          for (final k in s.subKeys)
            if (d.s(k).isNotEmpty)
              k.endsWith('Id')
                  ? names[d.s(k)] ?? 'Missing'
                  : k == 'price'
                      ? thousands(d.n(k))
                      : d.s(k),
        ].join(' · ');
    return Watch(s.col, builder: (context, docs) {
      final found = docs
          .where((d) => s.titleKey == 'phones'
              ? compact(_q).isEmpty ||
                  d.list('phones').any((p) => phoneMatches(p, _q)) ||
                  phoneMatches(sub(d), _q)
              : phoneMatches('${title(d)} ${sub(d)}', _q))
          .toList()
        ..sort(s.newest || s.col == Col.compat ? byNewest : byOrder);
      if (found.isEmpty) {
        return EmptyState(
            icon: s.icon,
            title: _q.isEmpty ? 'Nothing here yet' : 'Not found',
            text: 'Tap "Add ${s.one}" to add one.');
      }
      return ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
        itemCount: found.length,
        itemBuilder: (context, i) {
          final d = found[i];
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: TapCard(
              padding: const EdgeInsets.fromLTRB(14, 8, 4, 8),
              onTap: () => go<void>(context, EditorScreen(s, doc: d)),
              child: Row(children: [
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title(d),
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w600)),
                        if (sub(d).isNotEmpty)
                          Text(sub(d),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 14, color: Brand.grey)),
                      ]),
                ),
                IconButton(
                  tooltip: 'Delete',
                  icon: const Icon(Icons.delete_outline_rounded),
                  onPressed: () async {
                    if (await confirm(context, 'Delete this ${s.one}?',
                            text: 'You cannot undo this.', yes: 'Delete') &&
                        context.mounted) {
                      await attempt(context, () => backend.delete(s.col, d.id),
                          done: 'Deleted');
                    }
                  },
                ),
              ]),
            ),
          );
        },
      );
    });
  }
}

/// Adds many groups at once from text copied out of WhatsApp or a document.
class ImportScreen extends StatefulWidget {
  const ImportScreen({super.key});

  @override
  State<ImportScreen> createState() => _ImportScreenState();
}

class _ImportScreenState extends State<ImportScreen> {
  final _text = TextEditingController();
  String _part = '';
  List<List<String>> _groups = const [];
  int _saved = 0;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_part.isEmpty) {
      toast(context, 'Choose the part first.');
      return;
    }
    final ok = await attempt(context, () async {
      // Groups leave the preview as they are saved, so trying again after a
      // problem never adds the same group twice.
      while (_groups.isNotEmpty) {
        await backend.add(Col.compat,
            {'partId': _part, 'phones': _groups.first, 'createdAt': nowMs()});
        if (!mounted) return;
        setState(() {
          _groups = _groups.sublist(1);
          _saved++;
        });
      }
    });
    if (ok && mounted) {
      toast(context, 'Added $_saved groups');
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Paste a list')),
        body: ListView(padding: const EdgeInsets.all(20), children: [
          const Text('1. Choose the part',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          RefPicker(
              col: Col.parts,
              value: _part,
              need: true,
              onChanged: (v) => setState(() => _part = v)),
          const SizedBox(height: 22),
          const Text('2. Paste the phones',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          TextField(
            controller: _text,
            minLines: 6,
            maxLines: 12,
            decoration: const InputDecoration(
                hintText:
                    '1. Spark 7 = Spark 6 Go = Smart 5\n2. itel A60 = Smart 7'),
            onChanged: (v) => setState(() {
              _groups = parseCompatText(v);
              _saved = 0;
            }),
          ),
          const SizedBox(height: 22),
          Text(
              _groups.isEmpty
                  ? '3. Check the result here'
                  : '3. Check the result: ${_groups.length} groups',
              style:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          for (final (i, g) in _groups.take(20).indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: TapCard(
                  child: Text('${i + 1}. ${g.join('  =  ')}',
                      style: const TextStyle(fontSize: 15, height: 1.5))),
            ),
          if (_groups.length > 20)
            Text('and ${_groups.length - 20} more',
                style: const TextStyle(fontSize: 15)),
          const SizedBox(height: 16),
          BusyButton(
              label: _groups.isEmpty ? 'Save' : 'Save ${_groups.length} groups',
              onPressed: _groups.isEmpty ? null : _save),
        ]),
      );
}
