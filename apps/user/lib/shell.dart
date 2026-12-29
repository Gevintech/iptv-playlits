import 'package:material_ui/material_ui.dart';
import 'package:repair_core/repair_core.dart';

import 'home.dart';
import 'market.dart';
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
        body: IndexedStack(index: _tab, children: [
          for (final (i, p) in pages.indexed)
            _opened.contains(i) ? p : const SizedBox.shrink(),
        ]),
        bottomNavigationBar: ListenableBuilder(
          listenable: store,
          builder: (_, _) => BottomBar(
              index: _tab, onSelect: _select, shopBadge: store.cartCount),
        ),
      ),
    );
  }
}

/// White bar. The open page has an orange tab around its icon and name.
class BottomBar extends StatelessWidget {
  const BottomBar(
      {super.key,
      required this.index,
      required this.onSelect,
      this.shopBadge = 0});
  final int index;
  final int shopBadge;
  final ValueChanged<int> onSelect;

  static const _items = [
    (Icons.home_outlined, 'Home'),
    (Icons.checklist_rounded, 'Parts'),
    (Icons.storefront_outlined, 'Market'),
    (Icons.shopping_bag_outlined, 'Shop'),
    (Icons.menu_rounded, 'More'),
  ];

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: Brand.line))),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            child: Row(children: [
              for (final (i, item) in _items.indexed)
                Expanded(child: _tab(context, i, item.$1, item.$2)),
            ]),
          ),
        ),
      );

  Widget _tab(BuildContext context, int i, IconData icon, String name) {
    final on = i == index;
    final color = on ? Colors.white : Brand.grey;
    return Semantics(
      button: true,
      selected: on,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => onSelect(i),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          margin: const EdgeInsets.symmetric(horizontal: 2),
          padding: const EdgeInsets.symmetric(vertical: 7),
          decoration: BoxDecoration(
              color: on ? Brand.main : Colors.white,
              borderRadius: BorderRadius.circular(14)),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Badge(
              isLabelVisible: i == 3 && shopBadge > 0,
              label: Text('$shopBadge'),
              backgroundColor: Brand.navy,
              child: Icon(icon, color: color, size: 25),
            ),
            const SizedBox(height: 2),
            Text(name,
                maxLines: 1,
                textScaler: MediaQuery.textScalerOf(context)
                    .clamp(maxScaleFactor: 1.15),
                style: TextStyle(
                    color: color, fontSize: 13, fontWeight: FontWeight.w600)),
          ]),
        ),
      ),
    );
  }
}
