import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:repair_core/repair_core.dart';

import 'common.dart';
import 'library.dart';

/// Two rows of brand logos that move by themselves, round and round. They stop
/// while a finger is on them, so a logo is easy to tap.
class BrandMarquee extends StatefulWidget {
  const BrandMarquee(this.brands, {super.key});
  final List<Doc> brands;

  @override
  State<BrandMarquee> createState() => _BrandMarqueeState();
}

class _BrandMarqueeState extends State<BrandMarquee>
    with SingleTickerProviderStateMixin {
  static const _speed = 26.0; // logical pixels each second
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
    if (_held || !_scroll.hasClients) return;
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
    // People who turned motion off, use a screen reader, or have only a few
    // brands get logos that stand still.
    if (all.length < 6 ||
        MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context)) {
      return Wrap(
        spacing: _gap,
        runSpacing: _gap,
        children: [for (final b in all) _logo(b)],
      );
    }
    return SizedBox(
      height: _tile.height * 2 + _gap,
      // From edge to edge of the screen, past the margins of the page.
      child: OverflowBox(
        maxWidth: MediaQuery.sizeOf(context).width,
        child: Listener(
          onPointerDown: (_) => _held = true,
          onPointerUp: (_) => _held = false,
          onPointerCancel: (_) => _held = false,
          child: ListView.builder(
            controller: _scroll,
            scrollDirection: Axis.horizontal,
            physics: const NeverScrollableScrollPhysics(),
            itemExtent: _tile.width + _gap,
            itemBuilder: (_, i) => Padding(
              padding: const EdgeInsets.only(right: _gap),
              child: Column(
                children: [
                  _logo(all[(i * 2) % all.length]),
                  const SizedBox(height: _gap),
                  _logo(all[(i * 2 + 1) % all.length]),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
