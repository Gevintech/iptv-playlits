import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:repair_core/repair_core.dart';

import 'account.dart';
import 'ads.dart';
import 'common.dart';
import 'ics.dart';
import 'library.dart';
import 'marquee.dart';
import 'others.dart';
import 'search.dart';
import 'store.dart';
import 'traces.dart';
import 'universal.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      toolbarHeight: 64,
      title: const RepairLinkName(size: 25),
      actions: const [_Bell(), SizedBox(width: 12)],
    ),
    body: ListView(
      padding: EdgeInsets.fromLTRB(16, 4, 16, 24 + menuRoom(context)),
      children: [
        const _SearchPanel(),
        const SizedBox(height: 12),
        const _Shortcuts(),
        const _Message(),
        const _BrandsHead(),
        Watch(
          Col.brands,
          builder: (_, docs) => BrandMarquee(docs..sort(byOrder)),
        ),
        const _Head('Popular parts'),
        Watch(
          Col.parts,
          builder: (_, docs) =>
              PartGrid((docs..sort(byOrder)).take(6).toList()),
        ),
        const SizedBox(height: 24),
        const _Banners(),
        const AdBanner(big: true),
        const _Head('Learn and fix'),
        const TopicList(),
      ],
    ),
  );
}

class _Head extends StatelessWidget {
  const _Head(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 26, bottom: 12),
    child: Text(
      text,
      style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
    ),
  );
}

/// The first thing to do in the app: type a phone.
class _SearchPanel extends StatelessWidget {
  const _SearchPanel();

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(22),
    child: ColoredBox(
      color: Brand.main,
      child: CustomPaint(
        painter: const TracePainter(Color(0x40FFFFFF)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ValueListenableBuilder(
                valueListenable: backend.user,
                builder: (_, u, _) => Text(
                  (u?.name ?? '').isEmpty
                      ? 'Hello'
                      : 'Hello ${u!.name.split(' ').first}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontSize: 16),
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(right: 70),
                child: Text(
                  'What are you fixing today?',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 23,
                    height: 1.25,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Semantics(
                button: true,
                child: Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => go<void>(context, const SearchScreen()),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 15,
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.search_rounded, color: Brand.main),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Search phone, like Spark 7',
                              style: TextStyle(
                                fontSize: 15.5,
                                color: Brand.grey,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _Shortcuts extends StatelessWidget {
  const _Shortcuts();

  @override
  Widget build(BuildContext context) {
    final items = <(IconData, String, Widget)>[
      (Icons.memory_rounded, 'Find IC', const IcPage()),
      (Icons.engineering_outlined, 'Experts', const TechniciansScreen()),
      (Icons.chat_bubble_outline_rounded, 'Ask us', const RequestScreen()),
    ];
    return Row(
      children: [
        for (final (i, item) in items.indexed) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(
            child: TapCard(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
              onTap: () => go<void>(context, item.$3),
              child: Column(
                children: [
                  Icon(item.$1, color: Brand.three[i], size: 28),
                  const SizedBox(height: 6),
                  Text(
                    item.$2,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Message from the admin. Hidden when it is empty.
class _Message extends StatelessWidget {
  const _Message();

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (_, _) {
      final text = store.settings.s('announcement').trim();
      if (text.isEmpty) return const SizedBox.shrink();
      return Container(
        margin: const EdgeInsets.only(top: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Brand.tint,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(text, style: const TextStyle(fontSize: 15)),
      );
    },
  );
}

class _Bell extends StatefulWidget {
  const _Bell();

  @override
  State<_Bell> createState() => _BellState();
}

class _BellState extends State<_Bell> {
  final _notices = backend.watch(Col.notices);

  @override
  Widget build(BuildContext context) => StreamBuilder<List<Doc>>(
    stream: _notices,
    builder: (context, snap) => ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final unread = (snap.data ?? const <Doc>[])
            .where((d) => d.n('createdAt') > store.seenNotices)
            .length;
        return IconButton(
          tooltip: 'Notifications',
          onPressed: () => go<void>(context, const NoticesScreen()),
          icon: Badge(
            isLabelVisible: unread > 0,
            label: Text('$unread'),
            backgroundColor: Brand.red,
            child: const Icon(Icons.notifications_none_rounded, size: 29),
          ),
        );
      },
    ),
  );
}

class _BrandsHead extends StatelessWidget {
  const _BrandsHead();

  @override
  Widget build(BuildContext context) => Row(
    children: [
      const Expanded(child: _Head('Phone brands')),
      Padding(
        padding: const EdgeInsets.only(top: 14),
        child: TextButton(
          onPressed: () => go<void>(context, const BrandsScreen()),
          child: const Text(
            'See all',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
        ),
      ),
    ],
  );
}

class _Banners extends StatefulWidget {
  const _Banners();

  @override
  State<_Banners> createState() => _BannersState();
}

class _BannersState extends State<_Banners> {
  final _pages = PageController();
  Timer? _timer;
  int _count = 0;
  int _at = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 6), (_) {
      if (!mounted || _count < 2 || !_pages.hasClients) return;
      if (MediaQuery.disableAnimationsOf(context)) return;
      _pages.animateToPage(
        (_at + 1) % _count,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Watch(
    Col.banners,
    builder: (context, docs) {
      final items = docs.where((d) => d.b('active', true)).toList()
        ..sort(byOrder);
      _count = items.length;
      if (items.isEmpty) return const SizedBox.shrink();
      return Column(
        children: [
          SizedBox(
            height: 50 + MediaQuery.textScalerOf(context).scale(94),
            child: PageView(
              controller: _pages,
              onPageChanged: (i) => setState(() => _at = i),
              children: [for (final b in items) _BannerCard(b)],
            ),
          ),
          if (items.length > 1) ...[
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < items.length; i++)
                  Container(
                    width: 8,
                    height: 8,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: i == _at ? Brand.main : Brand.line,
                    ),
                  ),
              ],
            ),
          ],
        ],
      );
    },
  );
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
                child: SizedBox.expand(child: AppImage(b.s('image'))),
              )
            : Padding(
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            b.s('title'),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: fg,
                              fontSize: 20,
                              height: 1.2,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            b.s('subtitle'),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: fg,
                              fontSize: 15,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 14),
                    Icon(iconOf(b.s('icon')), size: 52, color: fg),
                  ],
                ),
              ),
      ),
    );
  }
}
