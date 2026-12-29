import 'package:material_ui/material_ui.dart';
import 'package:repair_core/repair_core.dart';

import 'ads.dart';
import 'common.dart';
import 'others.dart';
import 'search.dart';

/// Brand as a round badge with its name below.
class BrandTile extends StatelessWidget {
  const BrandTile(this.brand, {super.key});
  final Doc brand;

  @override
  Widget build(BuildContext context) {
    final color = colorOf(brand.s('color'));
    final name = brand.s('name');
    return Semantics(
      button: true,
      label: name,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => go<void>(context, BrandScreen(brand)),
        child: Column(children: [
          const SizedBox(height: 6),
          Container(
            width: 58,
            height: 58,
            clipBehavior: Clip.antiAlias,
            alignment: Alignment.center,
            decoration: BoxDecoration(
                shape: BoxShape.circle, color: color.withValues(alpha: .12)),
            child: brand.s('logo').isNotEmpty
                ? SizedBox.expand(child: AppImage(brand.s('logo')))
                : Icon(Icons.smartphone_rounded,
                    size: 30,
                    color: color.computeLuminance() > .5 ? Brand.ink : color),
          ),
          const SizedBox(height: 6),
          Text(name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style:
                  const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
        ]),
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
            const Icon(Icons.smartphone_rounded, color: Brand.main, size: 28),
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

List<Doc> _childrenOf(List<Doc> all, String id) =>
    all.where((f) => f.s('parentId') == id).toList()..sort(byOrder);

/// Topics on the Home page. A topic can hold files and other topics.
class TopicList extends StatelessWidget {
  const TopicList({super.key});

  @override
  Widget build(BuildContext context) => Watch(Col.folders,
      builder: (context, all) => Column(
          children: [for (final f in _childrenOf(all, '')) _TopicTile(f)]));
}

class _TopicTile extends StatelessWidget {
  const _TopicTile(this.folder);
  final Doc folder;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: TapCard(
          onTap: () => go<void>(context, TopicScreen(folder)),
          child: Row(children: [
            const IconBox(Icons.menu_book_rounded),
            const SizedBox(width: 14),
            Expanded(
                child: Text(folder.s('name'),
                    style: const TextStyle(
                        fontSize: 16.5, fontWeight: FontWeight.w600))),
            const Icon(Icons.chevron_right_rounded, color: Brand.grey),
          ]),
        ),
      );
}

class TopicScreen extends StatelessWidget {
  const TopicScreen(this.folder, {super.key});
  final Doc folder;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(folder.s('name'))),
        bottomNavigationBar: const AdBanner(),
        body: Watch(Col.folders,
            builder: (_, all) => Watch(Col.files,
                    field: 'folderId',
                    equals: folder.id, builder: (context, files) {
                  final subs = _childrenOf(all, folder.id);
                  if (subs.isEmpty && files.isEmpty) {
                    return EmptyState(
                      icon: Icons.menu_book_rounded,
                      title: 'Nothing here yet',
                      text: 'Tell us what you want to learn.',
                      action: 'Ask us',
                      onAction: () => go<void>(
                          context, RequestScreen(text: folder.s('name'))),
                    );
                  }
                  files.sort((a, b) => a.s('title').compareTo(b.s('title')));
                  return ListView(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      children: [
                        for (final s in subs) _TopicTile(s),
                        for (final f in files) FileTile(f),
                      ]);
                })),
      );
}
