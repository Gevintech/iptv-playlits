import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:repair_core/repair_core.dart';

import 'ads.dart';
import 'common.dart';

/// Hands over the built-in brands together with what the admin added. The
/// built-in codes also show without internet.
class WithCodes extends StatefulWidget {
  const WithCodes({super.key, required this.builder});
  final Widget Function(BuildContext context, List<CodeBrand> brands) builder;

  @override
  State<WithCodes> createState() => _WithCodesState();
}

class _WithCodesState extends State<WithCodes> {
  final _brands = backend.watch(Col.brands);

  @override
  Widget build(BuildContext context) => StreamBuilder<List<Doc>>(
    stream: _brands,
    builder: (context, snap) => widget.builder(
      context,
      codeBrands([
        for (final d in snap.data ?? const <Doc>[])
          (name: d.s('name'), color: d.s('color'), lines: d.list('codes')),
      ]),
    ),
  );
}

/// The S-Codes tab: choose the brand of the phone.
class CodesPage extends StatefulWidget {
  const CodesPage({super.key});

  @override
  State<CodesPage> createState() => _CodesPageState();
}

class _CodesPageState extends State<CodesPage> {
  String _q = '';

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const PageTitle('S-Codes', sub: 'Tap a phone to see its codes'),
    ),
    body: Column(
      children: [
        SearchField(
          hint: 'Search a brand',
          onChanged: (v) => setState(() => _q = v),
        ),
        Expanded(
          child: WithCodes(
            builder: (context, brands) {
              final found = [
                for (final b in brands)
                  if (phoneMatches(b.name, _q)) b,
              ];
              if (found.isEmpty) {
                return EmptyState(
                  icon: Icons.search_off_rounded,
                  title: 'Brand not found',
                  text: 'Try "All phones". Those codes work on most phones.',
                  action: 'See all phones',
                  onAction: () => go<void>(context, CodesScreen(brands.first)),
                );
              }
              return CardGrid(
                count: found.length,
                card: (i) {
                  final b = found[i];
                  final n = b.codes.length + commonCodes(b.name).length;
                  return LogoCard(
                    logo: BrandLogo(
                      name: b.name,
                      color: b.color,
                      width: double.infinity,
                      height: 54,
                    ),
                    sub: countOf(n, 'code'),
                    onTap: () => go<void>(context, CodesScreen(b)),
                  );
                },
              );
            },
          ),
        ),
      ],
    ),
  );
}

/// The codes of one brand, then those that work on every phone.
class CodesScreen extends StatelessWidget {
  const CodesScreen(this.brand, {super.key, this.phone = ''});
  final CodeBrand brand;

  /// The phone the user came from, if any.
  final String phone;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: PageTitle(
        phone.isEmpty ? '${brand.name} codes' : 'Secret codes',
        sub: phone,
      ),
    ),
    bottomNavigationBar: const AdBanner(),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Brand.tint,
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Text(
            'Open the phone app and type the code. Not every code works on '
            'every model. In test menus, only look: do not change settings '
            'you do not know.',
            style: TextStyle(fontSize: 15, height: 1.45),
          ),
        ),
        if (brand.codes.isNotEmpty) ...[
          _head('Only for ${brand.name}'),
          for (final c in brand.codes) _CodeCard(c),
        ],
        _head(brand.codes.isEmpty ? 'Codes' : 'For all phones'),
        for (final c in commonCodes(brand.name)) _CodeCard(c),
      ],
    ),
  );

  Widget _head(String text) => Padding(
    padding: const EdgeInsets.fromLTRB(2, 22, 0, 12),
    child: Text(
      text,
      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
    ),
  );
}

class _CodeCard extends StatelessWidget {
  const _CodeCard(this.item);
  final SecretCode item;

  void _copy(BuildContext context) {
    Clipboard.setData(ClipboardData(text: item.code));
    toast(context, 'Copied ${item.code}');
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: TapCard(
      padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
      onTap: () => _copy(context),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.code,
                  style: const TextStyle(
                    fontSize: 21,
                    letterSpacing: .8,
                    fontWeight: FontWeight.w700,
                    color: Brand.main,
                  ),
                ),
                const SizedBox(height: 2),
                Text(item.does, style: const TextStyle(fontSize: 15.5)),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Copy',
            onPressed: () => _copy(context),
            icon: const Icon(Icons.copy_rounded, color: Brand.grey),
          ),
        ],
      ),
    ),
  );
}
