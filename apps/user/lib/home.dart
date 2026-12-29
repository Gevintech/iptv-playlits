import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:repair_core/repair_core.dart';

import 'ads.dart';
import 'common.dart';
import 'library.dart';
import 'others.dart';
import 'search.dart';
import 'store.dart';
import 'universal.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key, required this.onTab});
  final ValueChanged<int> onTab;

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          const _Header(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
            child: Semantics(
              button: true,
              child: TapCard(
                onTap: () => go<void>(context, const SearchScreen()),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
                child: const Row(children: [
                  Icon(Icons.search_rounded, color: Brand.orange, size: 28),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text('Search phone, like Spark 7',
                        style: TextStyle(fontSize: 16, color: Brand.grey)),
                  ),
                ]),
              ),
            ),
          ),
          const SizedBox(height: 18),
          const _Banners(),
          const SectionTitle('Hardware Solution'),
          const _Brands(),
          SectionTitle('Universal List',
              action: 'See all',
              onAction: () => go<void>(context, const UniversalScreen())),
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: Text('Find which phones use the same part',
                style: TextStyle(fontSize: 15, color: Brand.grey)),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Watch(Col.parts,
                builder: (_, docs) =>
                    PartGrid((docs..sort(byOrder)).take(6).toList())),
          ),
          const AdBanner(big: true),
          const SectionTitle('Exclusive Item'),
          const FolderTree(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
            child: OutlinedButton.icon(
              onPressed: () => go<void>(context, const RequestScreen()),
              icon: const Icon(Icons.add_comment_outlined),
              label: const Text("Can't find it? Ask us"),
            ),
          ),
        ],
      );
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return Stack(children: [
      Positioned(
        left: 0,
        right: 0,
        top: 0,
        bottom: 26,
        child: Container(
          decoration: const BoxDecoration(
            color: Brand.orange,
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
          ),
        ),
      ),
      Padding(
        padding: EdgeInsets.fromLTRB(10, top + 14, 16, 0),
        child: Column(children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            IconButton(
              tooltip: 'Menu',
              onPressed: () => Scaffold.of(context).openDrawer(),
              icon: const Icon(Icons.menu_rounded,
                  color: Colors.white, size: 32),
            ),
            const SizedBox(width: 4),
            const Expanded(child: Logo()),
            const _Bell(),
          ]),
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.only(left: 6),
            child: ListenableBuilder(
              listenable: store,
              builder: (_, _) => _Ticker(store.settings
                  .s('announcement', 'Welcome to Repair Link')),
            ),
          ),
        ]),
      ),
    ]);
  }
}

class Logo extends StatelessWidget {
  const Logo({super.key});

  @override
  Widget build(BuildContext context) => FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text.rich(
            TextSpan(children: [
              TextSpan(text: 'Repair'),
              TextSpan(text: 'Link', style: TextStyle(color: Color(0xFFFFE14A))),
            ]),
            style: TextStyle(
                color: Colors.white,
                fontSize: 31,
                height: 1.1,
                letterSpacing: -.5,
                fontWeight: FontWeight.w700),
          ),
          const Text('Schematics, parts and tools',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w500)),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            color: Colors.white,
            child: const Text('Software & Hardware',
                style: TextStyle(
                    color: Brand.orangeDark,
                    fontSize: 12,
                    fontWeight: FontWeight.w600)),
          ),
        ]),
      );
}

class _Bell extends StatelessWidget {
  const _Bell();

  @override
  Widget build(BuildContext context) => StreamBuilder<List<Doc>>(
        stream: _notices,
        builder: (context, snap) => ListenableBuilder(
          listenable: store,
          builder: (context, _) {
            final unread = (snap.data ?? const <Doc>[])
                .where((d) => d.n('createdAt') > store.seenNotices)
                .length;
            return Badge(
              isLabelVisible: unread > 0,
              label: Text('$unread'),
              backgroundColor: Brand.ink,
              largeSize: 20,
              child: IconButton.filled(
                tooltip: 'Notifications',
                style: IconButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: Brand.orange,
                    minimumSize: const Size(48, 48)),
                onPressed: () => go<void>(context, const NoticesScreen()),
                icon: const Icon(Icons.notifications_rounded),
              ),
            );
          },
        ),
      );
}

final _notices = backend.watch(Col.notices).asBroadcastStream();

/// Scrolls the announcement from right to left. Stands still when the phone
/// is set to reduce motion.
class _Ticker extends StatefulWidget {
  const _Ticker(this.text);
  final String text;

  @override
  State<_Ticker> createState() => _TickerState();
}

class _TickerState extends State<_Ticker> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this);
  static const _style = TextStyle(fontSize: 15.5, fontWeight: FontWeight.w500);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Container(
        height: 54,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: const [
            BoxShadow(
                color: Color(0x1F000000), blurRadius: 14, offset: Offset(0, 4)),
          ],
        ),
        child: Row(children: [
          const Icon(Icons.campaign_outlined, color: Brand.orange, size: 28),
          const SizedBox(width: 10),
          Expanded(child: LayoutBuilder(builder: (context, box) {
            if (MediaQuery.disableAnimationsOf(context)) {
              _c.stop();
              return Text(widget.text,
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: _style);
            }
            final p = TextPainter(
                text: TextSpan(
                    text: widget.text,
                    style: DefaultTextStyle.of(context).style.merge(_style)),
                textDirection: TextDirection.ltr,
                textScaler: MediaQuery.textScalerOf(context))
              ..layout();
            final travel = box.maxWidth + p.width;
            p.dispose();
            final time = Duration(milliseconds: (travel / 45 * 1000).round());
            if (_c.duration != time) {
              _c.duration = time;
              _c.repeat();
            }
            return ClipRect(
              child: AnimatedBuilder(
                animation: _c,
                builder: (_, child) => Transform.translate(
                    offset: Offset(box.maxWidth - travel * _c.value, 0),
                    child: child),
                child: OverflowBox(
                  maxWidth: double.infinity,
                  alignment: Alignment.centerLeft,
                  child: Text(widget.text,
                      maxLines: 1, softWrap: false, style: _style),
                ),
              ),
            );
          })),
        ]),
      );
}

class _Banners extends StatefulWidget {
  const _Banners();

  @override
  State<_Banners> createState() => _BannersState();
}

class _BannersState extends State<_Banners> {
  final _pages = PageController(viewportFraction: .86);
  Timer? _timer;
  int _count = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || _count < 2 || !_pages.hasClients) return;
      if (MediaQuery.disableAnimationsOf(context)) return;
      _pages.animateToPage(((_pages.page ?? 0).round() + 1) % _count,
          duration: const Duration(milliseconds: 450),
          curve: Curves.easeInOut);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Watch(Col.banners,
      builder: (context, docs) {
        final items = docs.where((d) => d.b('active', true)).toList()
          ..sort(byOrder);
        _count = items.length;
        if (items.isEmpty) return const SizedBox.shrink();
        return SizedBox(
          height: 80 + MediaQuery.textScalerOf(context).scale(92),
          child: PageView(controller: _pages, children: [
            for (final b in items)
              Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: _BannerCard(b)),
          ]),
        );
      });
}

class _BannerCard extends StatelessWidget {
  const _BannerCard(this.b);
  final Doc b;

  @override
  Widget build(BuildContext context) {
    final color = colorOf(b.s('color'));
    final fg = textOn(color);
    final link = b.s('link');
    return Material(
      color: color,
      clipBehavior: Clip.antiAlias,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: link.isEmpty ? null : () => openLink(context, link),
        child: b.s('image').isNotEmpty
            ? Semantics(
                image: true,
                label: b.s('title'),
                child: SizedBox.expand(child: AppImage(b.s('image'))))
            : Stack(children: [
                Positioned(
                  right: -18,
                  bottom: -22,
                  child: Icon(iconOf(b.s('icon')),
                      size: 150, color: fg.withValues(alpha: .22)),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 90, 16),
                  child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(b.s('title'),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                color: fg,
                                fontSize: 22,
                                height: 1.2,
                                fontWeight: FontWeight.w700)),
                        const SizedBox(height: 6),
                        Text(b.s('subtitle'),
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: fg, fontSize: 15)),
                      ]),
                ),
              ]),
      ),
    );
  }
}

class _Brands extends StatelessWidget {
  const _Brands();

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 104,
        child: Watch(Col.brands, builder: (context, docs) {
          docs.sort(byOrder);
          return ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: docs.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (context, i) => BrandTile(docs[i]),
          );
        }),
      );
}
