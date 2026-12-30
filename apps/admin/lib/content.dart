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
      appBar: AppBar(
        title: Text(s.title),
        actions: [
          if (s.col == Col.compat)
            TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: Brand.mainDark),
              onPressed: () => go<void>(context, const ImportScreen()),
              icon: const Icon(Icons.content_paste_rounded),
              label: const Text('Paste list'),
            ),
          if (s.col == Col.brands)
          TextButton.icon(
            style: TextButton.styleFrom(foregroundColor: Brand.mainDark),
            onPressed: () => _addMissingBrands(context),
            icon: const Icon(Icons.playlist_add_rounded),
            label: const Text('Add common'),
          ),
        if (s.col == Col.files)
            TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: Brand.mainDark),
              onPressed: () => go<void>(context, const ManyFilesScreen()),
              icon: const Icon(Icons.drive_folder_upload_rounded),
              label: const Text('Add many'),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: Brand.ink,
        foregroundColor: Colors.white,
        onPressed: () => go<void>(context, EditorScreen(s)),
        icon: const Icon(Icons.add_rounded),
        label: Text('Add ${s.one}', style: const TextStyle(fontSize: 16)),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: TextField(
              onChanged: (v) => setState(() => _q = v),
              decoration: const InputDecoration(
                hintText: 'Search',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
          ),
          Expanded(child: _withNames(refs, {})),
        ],
      ),
    );
  }

  /// Loads the names behind ids such as `brandId`, then builds the list.
  Widget _withNames(Map<String, String> refs, Map<String, String> names) {
    if (refs.isNotEmpty) {
      final first = refs.entries.first;
      return Watch(
        first.value,
        builder: (_, docs) => _withNames({...refs}..remove(first.key), {
          ...names,
          for (final d in docs) d.id: d.s('name'),
        }),
      );
    }
    final s = widget.section;
    String title(Doc d) =>
        s.titleKey == 'phones' ? d.list('phones').join(' = ') : d.s(s.titleKey);
    String sub(Doc d) => [
      for (final k in s.subKeys)
        if (d.s(k).isNotEmpty)
          k.endsWith('Id')
              ? names[d.s(k)] ?? 'Missing'
              : k == 'price'
              ? thousands(d.n(k))
              : d.s(k),
    ].join(' · ');
    return Watch(
      s.col,
      builder: (context, docs) {
        final found =
            docs
                .where(
                  (d) => s.titleKey == 'phones'
                      ? compact(_q).isEmpty ||
                            d.list('phones').any((p) => phoneMatches(p, _q)) ||
                            phoneMatches(sub(d), _q)
                      : phoneMatches('${title(d)} ${sub(d)}', _q),
                )
                .toList()
              ..sort(s.newest || s.col == Col.compat ? byNewest : byOrder);
        if (found.isEmpty) {
          return EmptyState(
            icon: s.icon,
            title: _q.isEmpty ? 'Nothing here yet' : 'Not found',
            text: 'Tap "Add ${s.one}" to add one.',
          );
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
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title(d),
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (sub(d).isNotEmpty)
                            Text(
                              sub(d),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14,
                                color: Brand.grey,
                              ),
                            ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Delete',
                      icon: const Icon(Icons.delete_outline_rounded),
                      onPressed: () async {
                        if (await confirm(
                              context,
                              'Delete this ${s.one}?',
                              text: 'You cannot undo this.',
                              yes: 'Delete',
                            ) &&
                            context.mounted) {
                          await attempt(
                            context,
                            () => backend.delete(s.col, d.id),
                            done: 'Deleted',
                          );
                        }
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

/// Adds the well-known brands that are not in the app yet.
Future<void> _addMissingBrands(BuildContext context) async {
  var added = 0;
  final ok = await attempt(context, () async {
    final docs = await backend.watch(Col.brands).first;
    final have = {for (final d in docs) compact(d.s('name'))};
    var last = docs.fold<num>(
        0, (m, d) => d.n('order') > m ? d.n('order') : m);
    for (final e in starterData()[Col.brands]!.entries) {
      if (have.contains(compact('${e.value['name']}'))) continue;
      await backend.set(Col.brands, e.key, {...e.value, 'order': ++last});
      added++;
    }
  });
  if (ok && context.mounted) {
    toast(context, added == 0 ? 'You have them all' : 'Added $added brands');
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
  String _brand = '';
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
        await backend.add(Col.compat, {
          'partId': _part,
          'brandId': _brand,
          'phones': _groups.first,
          'createdAt': nowMs(),
        });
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
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          '1. Choose the part',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        RefPicker(
          key: const ValueKey('part'),
          col: Col.parts,
          value: _part,
          need: true,
          onChanged: (v) => setState(() => _part = v),
        ),
        const SizedBox(height: 22),
        const Text(
          'Phone brand (optional)',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 4),
        const Text(
          'The app finds the brand from the phone names. Choose one '
          'only if the list has codes without names.',
          style: TextStyle(fontSize: 14, color: Brand.grey),
        ),
        const SizedBox(height: 8),
        RefPicker(
          key: const ValueKey('brand'),
          col: Col.brands,
          value: _brand,
          onChanged: (v) => setState(() => _brand = v),
        ),
        const SizedBox(height: 22),
        const Text(
          '2. Paste the phones',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _text,
          minLines: 6,
          maxLines: 12,
          decoration: const InputDecoration(
            hintText:
                '1. Spark 7 = Spark 6 Go = Smart 5\n2. itel A60 = Smart 7',
          ),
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
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        for (final (i, g) in _groups.take(20).indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: TapCard(
              child: Text(
                '${i + 1}. ${g.join('  =  ')}',
                style: const TextStyle(fontSize: 15, height: 1.5),
              ),
            ),
          ),
        if (_groups.length > 20)
          Text(
            'and ${_groups.length - 20} more',
            style: const TextStyle(fontSize: 15),
          ),
        const SizedBox(height: 16),
        BusyButton(
          label: _groups.isEmpty ? 'Save' : 'Save ${_groups.length} groups',
          onPressed: _groups.isEmpty ? null : _save,
        ),
      ],
    ),
  );
}

/// Adds many diagrams to one phone. Each file name becomes the title.
class ManyFilesScreen extends StatefulWidget {
  const ManyFilesScreen({super.key});

  @override
  State<ManyFilesScreen> createState() => _ManyFilesScreenState();
}

class _ManyFilesScreenState extends State<ManyFilesScreen> {
  String _phone = '';
  String _section = fileSections.keys.first;
  int _total = 0;
  final _done = <String>[];

  Future<void> _pick() async {
    if (_phone.isEmpty) {
      toast(context, 'Choose the phone first.');
      return;
    }
    // Kept from here on, so files never land on a phone chosen later.
    final phone = _phone, section = _section;
    setState(() {
      _total = 0;
      _done.clear();
    });
    final ok = await attempt(
      context,
      () => pickAndUploadFiles(
        onChosen: (n) {
          if (mounted) setState(() => _total = n);
        },
        onStored: (name, url) async {
          final title = titleFromFile(name);
          await backend.add(Col.files, {
            'title': title,
            'kind': name.toLowerCase().endsWith('.pdf') ? 'pdf' : 'image',
            'url': url,
            'modelId': phone,
            'section': section,
            'createdAt': nowMs(),
          });
          if (mounted) setState(() => _done.add(title));
        },
      ),
    );
    if (mounted && ok && _total > 0) toast(context, 'All files added');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Add many files')),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          '1. Choose the phone',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        RefPicker(
          col: Col.models,
          value: _phone,
          need: true,
          onChanged: (v) => setState(() => _phone = v),
        ),
        const SizedBox(height: 22),
        const Text(
          '2. Choose the section',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final n in fileSections.keys)
              ChoiceChip(
                label: Text(n),
                selected: _section == n,
                showCheckmark: false,
                selectedColor: Brand.mainDark,
                labelStyle: TextStyle(
                  fontSize: 15,
                  color: _section == n ? Colors.white : Brand.ink,
                ),
                onSelected: (_) => setState(() => _section = n),
              ),
          ],
        ),
        const SizedBox(height: 22),
        const Text(
          '3. Choose the PDFs or pictures',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 4),
        const Text(
          'The file name becomes the title. "Back camera.pdf" shows '
          'as "Back camera".',
          style: TextStyle(fontSize: 14, color: Brand.grey),
        ),
        const SizedBox(height: 12),
        BusyButton(
          label: 'Choose files',
          icon: Icons.drive_folder_upload_rounded,
          onPressed: _pick,
        ),
        if (_total > 0) ...[
          const SizedBox(height: 22),
          Text(
            '${_done.length} of $_total added',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          for (final t in _done)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  const Icon(
                    Icons.check_circle_rounded,
                    color: Brand.green,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(t, style: const TextStyle(fontSize: 15)),
                  ),
                ],
              ),
            ),
        ],
      ],
    ),
  );
}
