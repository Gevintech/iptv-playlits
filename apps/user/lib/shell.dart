import 'package:material_ui/material_ui.dart';
import 'package:repair_core/repair_core.dart';

import 'codes.dart';
import 'home.dart';
import 'others.dart';
import 'shop.dart';
import 'store.dart';
import 'universal.dart';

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
      const HomePage(),
      const PartsPage(),
      const CodesPage(),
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
        // Pages run on behind the floating bar and leave room at their end.
        extendBody: true,
        body: IndexedStack(
          index: _tab,
          children: [
            for (final (i, p) in pages.indexed)
              _opened.contains(i)
                  ? TickerMode(enabled: i == _tab, child: p)
                  : const SizedBox.shrink(),
          ],
        ),
        bottomNavigationBar: ListenableBuilder(
          listenable: store,
          builder: (_, _) => BottomBar(
            index: _tab,
            onSelect: _select,
            shopBadge: store.cartCount,
          ),
        ),
      ),
    );
  }
}

/// White pill that floats above the bottom of the screen. The open page has a
/// soft blue pill behind a filled icon.
class BottomBar extends StatelessWidget {
  const BottomBar({
    super.key,
    required this.index,
    required this.onSelect,
    this.shopBadge = 0,
  });
  final int index;
  final int shopBadge;
  final ValueChanged<int> onSelect;

  /// Icon, icon of the open page, name.
  static const _items = [
    (Icons.home_outlined, Icons.home_rounded, 'Home'),
    (Icons.build_circle_outlined, Icons.build_circle, 'Parts'),
    (Icons.dialpad_rounded, Icons.dialpad_rounded, 'S-Codes'),
    (Icons.shopping_bag_outlined, Icons.shopping_bag, 'Shop'),
    (Icons.account_circle_outlined, Icons.account_circle, 'More'),
  ];

  @override
  Widget build(BuildContext context) => DecoratedBox(
    // Lets the page fade out under the bar.
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        stops: [.2, 1],
        colors: [Color(0x00FFFFFF), Colors.white],
      ),
    ),
    child: SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Container(
        padding: const EdgeInsets.all(5),
        decoration: const ShapeDecoration(
          color: Colors.white,
          shape: StadiumBorder(),
          shadows: [
            BoxShadow(color: Color(0x14000000), blurRadius: 3),
            BoxShadow(
              color: Color(0x24000000),
              blurRadius: 22,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            for (final (i, item) in _items.indexed)
              Expanded(child: _tab(context, i, item)),
          ],
        ),
      ),
    ),
  );

  Widget _tab(BuildContext context, int i, (IconData, IconData, String) item) {
    final on = i == index;
    final color = on ? Brand.main : Brand.ink;
    return Semantics(
      button: true,
      selected: on,
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: () => onSelect(i),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 5),
          decoration: BoxDecoration(
            color: on ? Brand.tint : const Color(0x00E9F2FE),
            borderRadius: BorderRadius.circular(40),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Badge(
                isLabelVisible: i == 3 && shopBadge > 0,
                label: Text('$shopBadge'),
                backgroundColor: Brand.red,
                child: Icon(on ? item.$2 : item.$1, color: color, size: 27),
              ),
              const SizedBox(height: 1),
              Text(
                item.$3,
                maxLines: 1,
                softWrap: false,
                textScaler: MediaQuery.textScalerOf(context)
                    .clamp(maxScaleFactor: 1.1),
                style: TextStyle(
                  color: color,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
