import 'package:material_ui/material_ui.dart';
import 'package:repair_core/repair_core.dart';

import 'home.dart';
import 'ics.dart';
import 'market.dart';
import 'others.dart';
import 'shop.dart';
import 'store.dart';

class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _tab = 0;
  final _opened = {0};

  void _select(int i) => setState(() {
        _tab = i;
        _opened.add(i);
      });

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomePage(onTab: _select),
      const IcPage(),
      const MarketPage(),
      const ShopPage(),
      const OthersPage(),
    ];
    return PopScope(
      // The back button returns to Home before it closes the app.
      canPop: _tab == 0,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _select(0);
      },
      child: Scaffold(
        drawer: AppDrawer(onTab: _select),
        body: IndexedStack(index: _tab, children: [
          for (final (i, p) in pages.indexed)
            _opened.contains(i) ? p : const SizedBox.shrink(),
        ]),
        bottomNavigationBar: ListenableBuilder(
          listenable: store,
          builder: (_, _) => NotchBar(
              index: _tab, onSelect: _select, shopBadge: store.cartCount),
        ),
      ),
    );
  }
}

/// Orange bar with a bubble that slides to the open page.
class NotchBar extends StatelessWidget {
  const NotchBar(
      {super.key,
      required this.index,
      required this.onSelect,
      this.shopBadge = 0});
  final int index;
  final int shopBadge;
  final ValueChanged<int> onSelect;

  static const _items = [
    (Icons.home_rounded, 'Home'),
    (Icons.search_rounded, 'Find IC'),
    (Icons.swap_vert_rounded, 'Buy & Sell'),
    (Icons.shopping_cart_rounded, 'Shop'),
    (Icons.grid_view_rounded, 'Others'),
  ];
  static const _bump = 24.0;
  static const _height = 66.0;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return TweenAnimationBuilder<double>(
      tween: Tween(end: index.toDouble()),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      builder: (context, at, _) => SizedBox(
        height: _height + _bump + bottom,
        child: LayoutBuilder(builder: (context, box) {
          final w = box.maxWidth / _items.length;
          return Stack(children: [
            Positioned.fill(
                child: CustomPaint(painter: _NotchPainter(at, w, _bump))),
            Positioned(
              left: w * at + w / 2 - 23,
              top: 0,
              child: Container(
                width: 46,
                height: 46,
                decoration: const BoxDecoration(
                    color: Brand.orange, shape: BoxShape.circle),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              bottom: bottom,
              child: Row(children: [
                for (final (i, item) in _items.indexed)
                  Expanded(
                    child: Semantics(
                      button: true,
                      selected: i == index,
                      child: InkResponse(
                        onTap: () => onSelect(i),
                        child: Column(children: [
                          SizedBox(height: i == index ? 10 : _bump + 8),
                          Badge(
                            isLabelVisible: i == 3 && shopBadge > 0,
                            label: Text('$shopBadge'),
                            backgroundColor: Brand.ink,
                            child: Icon(item.$1, color: Colors.white, size: 26),
                          ),
                          const Spacer(),
                          Text(item.$2,
                              maxLines: 1,
                              textScaler: MediaQuery.textScalerOf(context)
                                  .clamp(maxScaleFactor: 1.15),
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600)),
                          const SizedBox(height: 8),
                        ]),
                      ),
                    ),
                  ),
              ]),
            ),
          ]);
        }),
      ),
    );
  }
}

class _NotchPainter extends CustomPainter {
  _NotchPainter(this.at, this.w, this.top);
  final double at;
  final double w;
  final double top;

  @override
  void paint(Canvas canvas, Size size) {
    final c = w * at + w / 2;
    const r = 29.0; // half the width of the dip
    const depth = 31.0;
    final path = Path()
      ..moveTo(0, top)
      ..lineTo(c - r - 20, top)
      ..cubicTo(c - r - 2, top, c - r, top + depth, c, top + depth)
      ..cubicTo(c + r, top + depth, c + r + 2, top, c + r + 20, top)
      ..lineTo(size.width, top)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas
      ..clipRect(Offset.zero & size)
      ..drawRect(Offset.zero & size, Paint()..color = Colors.white)
      ..drawPath(path, Paint()..color = Brand.orange);
  }

  @override
  bool shouldRepaint(_NotchPainter old) =>
      old.at != at || old.w != w || old.top != top;
}
