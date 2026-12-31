import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:repair_core/repair_core.dart';

import 'account.dart';
import 'ads.dart';
import 'calculators.dart';
import 'common.dart';
import 'explore.dart';
import 'ics.dart';
import 'library.dart';
import 'marquee.dart';
import 'others.dart';
import 'search.dart';
import 'store.dart';
import 'tools.dart';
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
        Heading(
          'Phone brands',
          top: 18,
          action: 'See all',
          onAction: () => go<void>(context, const BrandsScreen()),
        ),
        BrandList(builder: (_, brands) => BrandMarquee(brands)),
        const SizedBox(height: 14),
        const _Shortcuts(),
        const SizedBox(height: 12),
        const _QuickTools(),
        const _Message(),
        const SizedBox(height: 16),
        const _Banners(),
        const Heading('Popular parts'),
        const PopularParts(),
        const Heading('Explore'),
        const ExploreGrid(),
        const _ComingSoon(),
        const SizedBox(height: 16),
        const AdBanner(big: true),
        const Heading('Let\'s connect'),
        const _Connect(),
        const SizedBox(height: 12),
        const _Stars(),
      ],
    ),
  );
}

/// Opens the page with the calculators and lists.
class _QuickTools extends StatelessWidget {
  const _QuickTools();

  @override
  Widget build(BuildContext context) => FilledButton.icon(
    onPressed: () => go<void>(context, const ToolsScreen()),
    icon: const Icon(Icons.bolt_rounded),
    label: const Text('Quick tools & resources'),
  );
}

/// What the admin is working on. Hidden when the text is empty.
class _ComingSoon extends StatelessWidget {
  const _ComingSoon();

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      final text = store.settings.s('comingSoon', comingSoonText).trim();
      if (text.isEmpty) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(top: 16),
        child: TapCard(
          onTap: () => go<void>(
            context,
            const RequestScreen(label: 'Which phone do you need?'),
          ),
          child: Row(
            children: [
              const IconBox(Icons.developer_board_rounded),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      text,
                      style: const TextStyle(
                        fontSize: 16,
                        height: 1.3,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Brand.red,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        'Coming soon',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// WhatsApp channel, and help on WhatsApp or Telegram.
class _Connect extends StatelessWidget {
  const _Connect();

  static Widget _logo(String name) => Image.asset(
    'assets/$name.png',
    package: 'repair_core',
    width: 24,
    height: 24,
    excludeFromSemantics: true,
  );

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      FilledButton.icon(
        style: FilledButton.styleFrom(backgroundColor: Brand.whatsapp),
        onPressed: () {
          final link = store.settings.s('whatsappChannel').trim();
          link.isEmpty
              ? toast(context, 'Our channel opens soon.')
              : openLink(context, link);
        },
        icon: _logo('whatsapp'),
        label: const Text('Join our WhatsApp channel'),
      ),
      const Heading('Contact support', top: 20),
      Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => openSupport(context),
              icon: ImageIcon(
                const AssetImage('assets/whatsapp.png', package: 'repair_core'),
                color: Brand.whatsapp,
              ),
              label: const FittedBox(child: Text('WhatsApp')),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => openTelegram(context),
              icon: _logo('telegram'),
              label: const FittedBox(child: Text('Telegram')),
            ),
          ),
        ],
      ),
    ],
  );
}

/// Five stars to rate the app.
class _Stars extends StatelessWidget {
  const _Stars();

  @override
  Widget build(BuildContext context) => TapCard(
    padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
    child: Column(
      children: [
        const Text(
          'Do you like the app? Rate it',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 1; i <= 5; i++)
              IconButton(
                tooltip: countOf(i, 'star'),
                onPressed: () => rateApp(context, stars: i),
                icon: const Icon(
                  Icons.star_rounded,
                  color: Brand.main,
                  size: 34,
                ),
              ),
          ],
        ),
      ],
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
      (Icons.calculate_outlined, 'Voltage calculator', const VoltageScreen()),
      (Icons.chat_bubble_outline_rounded, 'Ask us', const RequestScreen()),
    ];
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, item) in items.indexed) ...[
            if (i > 0) const SizedBox(width: 10),
            Expanded(
              child: TapCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 4,
                  vertical: 12,
                ),
                onTap: () => go<void>(context, item.$3),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(item.$1, color: Brand.three[i], size: 28),
                    const SizedBox(height: 6),
                    Text(
                      item.$2,
                      maxLines: 2,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.2,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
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
