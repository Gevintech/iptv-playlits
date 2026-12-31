import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:repair_core/repair_core.dart';

import 'common.dart';
import 'library.dart';

/// A ribbon of brand logos that moves by itself, round and round. It stops
/// while a finger is on it, so a logo is easy to tap.
class BrandMarquee extends StatefulWidget {
  const BrandMarquee(this.brands, {super.key});
  final List<Doc> brands;

  @override
  State<BrandMarquee> createState() => _BrandMarqueeState();
}

class _BrandMarqueeState extends State<BrandMarquee>
    with SingleTickerProviderStateMixin {
  static const _speed = 42.0; // logical pixels each second
  static const _tile = Size(124, 54);
  static const _gap = 10.0;

  final _scroll = ScrollController();
  late final Ticker _ticker;
  Duration _last = Duration.zero;
  bool _held = false;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_move)..start();
  }

  void _move(Duration now) {
    final passed = now - _last;
    _last = now;
    if (_held ||
        !_scroll.hasClients ||
        MediaQuery.accessibleNavigationOf(context)) {
      return;
    }
    // After a pause of the app the strip goes on from where it was.
    final seconds = passed.inMicroseconds / 1e6;
    if (seconds <= 0 || seconds > .25) return;
    _scroll.jumpTo(_scroll.offset + _speed * seconds);
  }

  @override
  void dispose() {
    _ticker.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Widget _logo(Doc b) => Semantics(
    button: true,
    label: b.s('name'),
    excludeSemantics: true,
    child: Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => go<void>(context, BrandScreen(b)),
        child: BrandLogo.of(b, width: _tile.width, height: _tile.height),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final all = widget.brands;
    if (all.isEmpty) return const SizedBox.shrink();
    // Moving things are hard to use with a screen reader.
    final still = MediaQuery.accessibleNavigationOf(context);
    return SizedBox(
      height: _tile.height + 24,
      // From edge to edge of the screen, past the margins of the page.
      child: OverflowBox(
        maxWidth: MediaQuery.sizeOf(context).width,
        child: ColoredBox(
          color: Brand.tint,
          child: Listener(
            onPointerDown: (_) => _held = true,
            onPointerUp: (_) => _held = false,
            onPointerCancel: (_) => _held = false,
            child: ListView.builder(
              controller: _scroll,
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(vertical: 12),
              physics: const ClampingScrollPhysics(),
              itemExtent: _tile.width + _gap,
              itemCount: still ? all.length : null,
              itemBuilder: (_, i) => Padding(
                padding: const EdgeInsets.only(left: _gap),
                child: _logo(all[i % all.length]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
