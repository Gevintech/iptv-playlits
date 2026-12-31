import 'package:material_ui/material_ui.dart';
import 'package:repair_core/repair_core.dart';

import 'ads.dart';
import 'codes.dart';
import 'common.dart';
import 'others.dart';
import 'search.dart';
import 'store.dart';

/// Every brand, standing still.
class BrandsScreen extends StatelessWidget {
  const BrandsScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Phone brands')),
    bottomNavigationBar: const AdBanner(),
    body: BrandList(
      builder: (context, docs) => CardGrid(
        count: docs.length,
        card: (i) => TapCard(
          padding: const EdgeInsets.all(10),
          onTap: () => go<void>(context, BrandScreen(docs[i])),
          child: BrandLogo.of(docs[i], width: double.infinity, height: 60),
        ),
      ),
    ),
  );
}

/// Hands over all phone brands. Shows the well-known ones at once, also while
/// the internet is slow or away.
class BrandList extends StatefulWidget {
  const BrandList({super.key, required this.builder});
  final Widget Function(BuildContext context, List<Doc> brands) builder;

  @override
  State<BrandList> createState() => _BrandListState();
}

class _BrandListState extends State<BrandList> {
  final _brands = backend.watch(Col.brands);

  @override
  Widget build(BuildContext context) => StreamBuilder<List<Doc>>(
    stream: _brands,
    builder: (context, snap) => ListenableBuilder(
      listenable: store,
      builder: (context, _) => widget.builder(
        context,
        // Nothing loaded yet: use the built-in list, whatever the settings say.
        allBrands(
          snap.data ?? const [],
          (snap.data ?? const []).isEmpty
              ? const Doc('app', {})
              : store.settings,
        ),
      ),
    ),
  );
}

/// Step 1 of diagrams: the phones of a brand.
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
    appBar: AppBar(
      title: PageTitle(widget.brand.s('name'), sub: 'Choose the phone'),
    ),
    bottomNavigationBar: const AdBanner(),
    body: Column(
      children: [
        SearchField(
          hint: 'Type the model',
          onChanged: (v) => setState(() => _q = v),
        ),
        Expanded(
          child: Watch(
            Col.models,
            field: 'brandId',
            equals: widget.brand.id,
            builder: (context, docs) {
              final found =
                  docs
                      .where(
                        (d) =>
                            phoneMatches('${d.s('name')} ${d.s('code')}', _q),
                      )
                      .toList()
                    ..sort((a, b) => byCount(a.s('name'), b.s('name')));
              if (found.isEmpty) {
                return EmptyState(
                  icon: Icons.phone_android_rounded,
                  title: _q.isEmpty ? 'No phones here yet' : 'Phone not found',
                  text: 'Tell us the phone and we will add it.',
                  action: 'Ask us to add it',
                  onAction: () => go<void>(
                    context,
                    RequestScreen(text: '${widget.brand.s('name')} $_q'),
                  ),
                );
              }
              return CardGrid(
                count: found.length,
                card: (i) => StepCard(
                  picture: IconBox(
                    Icons.smartphone_rounded,
                    color: Brand.three[i % 3],
                  ),
                  title: found[i].s('name'),
                  sub: found[i].s('code'),
                  onTap: () => go<void>(context, ModelScreen(found[i])),
                ),
              );
            },
          ),
        ),
      ],
    ),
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
      child: Row(
        children: [
          const Icon(Icons.smartphone_rounded, color: Brand.main, size: 28),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  model.s('name'),
                  style: const TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (model.s('code').isNotEmpty)
                  Text(
                    model.s('code'),
                    style: const TextStyle(fontSize: 14, color: Brand.grey),
                  ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: Brand.grey),
        ],
      ),
    ),
  );
}

/// Step 2: what we have for this phone.
class ModelScreen extends StatelessWidget {
  const ModelScreen(this.model, {super.key});
  final Doc model;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: PageTitle(model.s('name'), sub: 'What do you need?')),
    bottomNavigationBar: const AdBanner(),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      children: [
        _BigLink(
          color: Brand.main,
          icon: Icons.checklist_rounded,
          text: 'Parts that fit this phone',
          onTap: () =>
              go<void>(context, SearchScreen(initial: model.s('name'))),
        ),
        const SizedBox(height: 10),
        Watch(
          Col.brands,
          builder: (context, brands) => WithCodes(
            builder: (context, all) {
              final name = brands
                  .where((b) => b.id == model.s('brandId'))
                  .map((b) => compact(b.s('name')))
                  .firstOrNull;
              return _BigLink(
                color: Brand.red,
                icon: Icons.dialpad_rounded,
                text: 'Secret codes',
                onTap: () => go<void>(
                  context,
                  CodesScreen(
                    all.firstWhere(
                      (b) => compact(b.name) == name,
                      orElse: () => all.first,
                    ),
                    phone: model.s('name'),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 24),
        const Text(
          'Diagrams and files',
          style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        Watch(
          Col.files,
          field: 'modelId',
          equals: model.id,
          builder: (context, docs) {
            if (docs.isEmpty) {
              return EmptyState(
                icon: Icons.description_outlined,
                title: 'No files yet',
                text: 'Ask for a diagram and we will look for it.',
                action: 'Ask for this phone',
                onAction: () => go<void>(
                  context,
                  RequestScreen(text: 'Schematic for ${model.s('name')}'),
                ),
              );
            }
            final counts = <String, int>{};
            for (final d in docs) {
              counts.update(sectionOf(d), (n) => n + 1, ifAbsent: () => 1);
            }
            final names = [
              ...fileSections.keys.where(counts.containsKey),
              ...counts.keys.where(
                (n) => n != otherFiles && !fileSections.containsKey(n),
              ),
              if (counts.containsKey(otherFiles)) otherFiles,
            ];
            return CardGrid(
              whole: false,
              count: names.length,
              card: (i) => StepCard(
                picture: IconBox(
                  iconOf(fileSections[names[i]] ?? 'box'),
                  color: Brand.three[i % 3],
                ),
                title: names[i],
                sub: countOf(counts[names[i]]!, 'file'),
                onTap: () =>
                    go<void>(context, PhoneFilesScreen(model, names[i])),
              ),
            );
          },
        ),
      ],
    ),
  );
}

class _BigLink extends StatelessWidget {
  const _BigLink({
    required this.color,
    required this.icon,
    required this.text,
    required this.onTap,
  });
  final Color color;
  final IconData icon;
  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: color,
    borderRadius: BorderRadius.circular(18),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            Icon(icon, color: Colors.white, size: 32),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                text,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const Icon(Icons.arrow_forward_rounded, color: Colors.white),
          ],
        ),
      ),
    ),
  );
}

/// Step 3: every diagram of one section. Tapping one opens it.
class PhoneFilesScreen extends StatefulWidget {
  const PhoneFilesScreen(this.model, this.section, {super.key});
  final Doc model;
  final String section;

  @override
  State<PhoneFilesScreen> createState() => _PhoneFilesScreenState();
}

class _PhoneFilesScreenState extends State<PhoneFilesScreen> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final phone = widget.model.s('name');
    return Scaffold(
      appBar: AppBar(title: PageTitle(widget.section, sub: phone)),
      bottomNavigationBar: const AdBanner(),
      body: Column(
        children: [
          SearchField(
            hint: 'Search, like charging',
            onChanged: (v) => setState(() => _q = v),
          ),
          Expanded(
            child: Watch(
              Col.files,
              field: 'modelId',
              equals: widget.model.id,
              builder: (context, docs) {
                final found =
                    docs
                        .where(
                          (d) =>
                              sectionOf(d) == widget.section &&
                              phoneMatches(d.s('title'), _q),
                        )
                        .toList()
                      ..sort((a, b) => byCount(a.s('title'), b.s('title')));
                if (found.isEmpty) {
                  return EmptyState(
                    icon: Icons.search_off_rounded,
                    title: 'Not found',
                    text: 'Ask for it and we will look for it.',
                    action: 'Ask us',
                    onAction: () =>
                        go<void>(context, RequestScreen(text: '$phone $_q')),
                  );
                }
                return CardGrid(
                  count: found.length,
                  card: (i) => StepCard(
                    picture: IconBox(
                      topicIcon(found[i]),
                      color: Brand.three[i % 3],
                    ),
                    title: found[i].s('title'),
                    sub: kindName(found[i].s('kind')),
                    corner: SaveButton(Col.files, found[i].id),
                    onTap: () => showFile(context, found[i], where: phone),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

List<Doc> childrenOf(List<Doc> all, String id) =>
    all.where((f) => f.s('parentId') == id).toList()..sort(byOrder);

class _TopicTile extends StatelessWidget {
  const _TopicTile(this.folder);
  final Doc folder;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: TapCard(
      onTap: () => go<void>(context, TopicScreen(folder)),
      child: Row(
        children: [
          const IconBox(Icons.menu_book_rounded, color: Brand.green),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              folder.s('name'),
              style: const TextStyle(
                fontSize: 16.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: Brand.grey),
        ],
      ),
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
    body: Watch(
      Col.folders,
      builder: (_, all) => Watch(
        Col.files,
        field: 'folderId',
        equals: folder.id,
        builder: (context, files) {
          final subs = childrenOf(all, folder.id);
          if (subs.isEmpty && files.isEmpty) {
            return EmptyState(
              icon: Icons.menu_book_rounded,
              title: 'Nothing here yet',
              text: 'Tell us what you want to learn.',
              action: 'Ask us',
              onAction: () =>
                  go<void>(context, RequestScreen(text: folder.s('name'))),
            );
          }
          files.sort((a, b) => byCount(a.s('title'), b.s('title')));
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              for (final s in subs) _TopicTile(s),
              for (final f in files) FileTile(f),
            ],
          );
        },
      ),
    ),
  );
}
