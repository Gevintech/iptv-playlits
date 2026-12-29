import 'package:material_ui/material_ui.dart';
import 'package:repair_core/repair_core.dart';

import 'ads.dart';
import 'common.dart';
import 'others.dart';
import 'search.dart';

class BrandTile extends StatelessWidget {
  const BrandTile(this.brand, {super.key});
  final Doc brand;

  @override
  Widget build(BuildContext context) {
    final color = colorOf(brand.s('color'));
    return Semantics(
      button: true,
      label: brand.s('name'),
      excludeSemantics: true,
      child: Container(
        width: 92,
        height: 92,
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [
            BoxShadow(
                color: Color(0x1C000000), blurRadius: 8, offset: Offset(0, 3)),
          ],
        ),
        padding: const EdgeInsets.all(6),
        child: Material(
          color: color,
          clipBehavior: Clip.antiAlias,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            onTap: () => go<void>(context, BrandScreen(brand)),
            child: brand.s('logo').isNotEmpty
                ? AppImage(brand.s('logo'))
                : Center(
                    child: Padding(
                      padding: const EdgeInsets.all(6),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(brand.s('name'),
                            style: TextStyle(
                                color: textOn(color),
                                fontSize: 19,
                                fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class BrandScreen extends StatefulWidget {
  const BrandScreen(this.brand, {super.key});
  final Doc brand;

  @override
  State<BrandScreen> createState() => _BrandScreenState();
}

class _BrandScreenState extends State<BrandScreen> {
  String _q = '';

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.brand.s('name'))),
        bottomNavigationBar: const AdBanner(),
        body: Column(children: [
          SearchField(
              hint: 'Type the model',
              onChanged: (v) => setState(() => _q = v)),
          Expanded(
            child: Watch(Col.models, field: 'brandId', equals: widget.brand.id,
                builder: (context, docs) {
              final found = docs
                  .where((d) => phoneMatches('${d.s('name')} ${d.s('code')}', _q))
                  .toList()
                ..sort((a, b) => a.s('name').compareTo(b.s('name')));
              if (found.isEmpty) {
                return EmptyState(
                  icon: Icons.phone_android_rounded,
                  title: _q.isEmpty ? 'No phones here yet' : 'Phone not found',
                  text: 'Tell us the phone and we will add it.',
                  action: 'Ask us to add it',
                  onAction: () => go<void>(context,
                      RequestScreen(text: '${widget.brand.s('name')} $_q')),
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                itemCount: found.length,
                itemBuilder: (_, i) => ModelTile(found[i]),
              );
            }),
          ),
        ]),
      );
}

class ModelTile extends StatelessWidget {
  const ModelTile(this.model, {super.key});
  final Doc model;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: TapCard(
          onTap: () => go<void>(context, ModelScreen(model)),
          child: Row(children: [
            const Icon(Icons.smartphone_rounded, color: Brand.orange, size: 28),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(model.s('name'),
                        style: const TextStyle(
                            fontSize: 16.5, fontWeight: FontWeight.w600)),
                    if (model.s('code').isNotEmpty)
                      Text(model.s('code'),
                          style: const TextStyle(
                              fontSize: 14, color: Brand.grey)),
                  ]),
            ),
            const Icon(Icons.chevron_right_rounded, color: Brand.grey),
          ]),
        ),
      );
}

class ModelScreen extends StatelessWidget {
  const ModelScreen(this.model, {super.key});
  final Doc model;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(model.s('name'))),
        bottomNavigationBar: const AdBanner(),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            FilledButton.icon(
              onPressed: () => go<void>(
                  context, SearchScreen(initial: model.s('name'))),
              icon: const Icon(Icons.checklist_rounded),
              label: const Text('See parts that fit this phone'),
            ),
            const SizedBox(height: 22),
            const Text('Diagrams and files',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            Watch(Col.files, field: 'modelId', equals: model.id,
                builder: (context, docs) {
              if (docs.isEmpty) {
                return EmptyState(
                  icon: Icons.description_outlined,
                  title: 'No files yet',
                  text: 'Ask for a schematic and we will look for it.',
                  action: 'Ask for this phone',
                  onAction: () => go<void>(context,
                      RequestScreen(text: 'Schematic for ${model.s('name')}')),
                );
              }
              docs.sort((a, b) => a.s('title').compareTo(b.s('title')));
              return Column(children: [for (final d in docs) FileTile(d)]);
            }),
          ],
        ),
      );
}

/// The yellow folders. A folder can hold files and other folders.
class FolderTree extends StatelessWidget {
  const FolderTree({super.key});

  @override
  Widget build(BuildContext context) => Watch(Col.folders,
      builder: (context, all) => Column(children: [
            for (final f in _childrenOf(all, '')) _FolderNode(f, all, 0),
          ]));
}

List<Doc> _childrenOf(List<Doc> all, String id) =>
    all.where((f) => f.s('parentId') == id).toList()..sort(byOrder);

class _FolderNode extends StatefulWidget {
  const _FolderNode(this.folder, this.all, this.depth);
  final Doc folder;
  final List<Doc> all;
  final int depth;

  @override
  State<_FolderNode> createState() => _FolderNodeState();
}

class _FolderNodeState extends State<_FolderNode> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final subs = _childrenOf(widget.all, widget.folder.id);
    return Column(children: [
      Semantics(
        button: true,
        expanded: _open,
        child: InkWell(
          onTap: () => setState(() => _open = !_open),
          child: Padding(
            padding: EdgeInsets.fromLTRB(24 + widget.depth * 20.0, 11, 20, 11),
            child: Row(children: [
              Icon(
                  _open
                      ? Icons.indeterminate_check_box_outlined
                      : Icons.add_box_outlined,
                  color: Brand.grey,
                  size: 24),
              const SizedBox(width: 18),
              Icon(_open ? Icons.folder_open_rounded : Icons.folder_rounded,
                  color: const Color(0xFFFFC21A), size: 34),
              const SizedBox(width: 16),
              Expanded(
                  child: Text(widget.folder.s('name'),
                      style: const TextStyle(fontSize: 17))),
            ]),
          ),
        ),
      ),
      if (_open) ...[
        // Depth is limited so folders that point at each other cannot loop.
        if (widget.depth < 6)
          for (final s in subs) _FolderNode(s, widget.all, widget.depth + 1),
        Padding(
          padding: EdgeInsets.fromLTRB(24 + widget.depth * 20.0, 4, 16, 4),
          child: Watch(Col.files, field: 'folderId', equals: widget.folder.id,
              builder: (context, docs) {
            if (docs.isEmpty && subs.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(12),
                child: Text('Nothing here yet. Check again soon.',
                    style: TextStyle(fontSize: 15, color: Brand.grey)),
              );
            }
            docs.sort((a, b) => a.s('title').compareTo(b.s('title')));
            return Column(children: [for (final d in docs) FileTile(d)]);
          }),
        ),
      ],
    ]);
  }
}
