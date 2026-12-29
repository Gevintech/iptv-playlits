import 'dart:ui' show PointMode;

import 'package:material_ui/material_ui.dart';
import 'package:repair_core/repair_core.dart';

import 'store.dart';
import 'traces.dart';

/// Three welcome pages, shown once. The pictures are small versions of the
/// real pages, so people already know what to look for.
class Onboarding extends StatefulWidget {
  const Onboarding({super.key});

  @override
  State<Onboarding> createState() => _OnboardingState();
}

class _OnboardingState extends State<Onboarding> {
  final _pages = PageController();
  int _at = 0;

  static const _steps = <(Widget, String, String)>[
    (
      _PartsPicture(),
      'Find parts that fit',
      'Type a phone name. See every phone that uses the same screen, battery or glass.',
    ),
    (
      _DiagramPicture(),
      'Diagrams and guides',
      'Schematics, IC details and simple steps to help you fix the phone.',
    ),
    (
      _TradePicture(),
      'Buy and sell easily',
      'Order tools, sell your spare parts, and ask us when something is missing.',
    ),
  ];

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _next() {
    if (_at == _steps.length - 1) {
      store.finishWelcome();
    } else if (MediaQuery.disableAnimationsOf(context)) {
      _pages.jumpToPage(_at + 1);
    } else {
      _pages.nextPage(
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOutCubic);
    }
  }

  @override
  Widget build(BuildContext context) {
    final last = _at == _steps.length - 1;
    return Scaffold(
      body: Column(children: [
        Expanded(
          child: PageView(
            controller: _pages,
            onPageChanged: (i) => setState(() => _at = i),
            children: [for (final s in _steps) _Step(s.$1, s.$2, s.$3)],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: Column(children: [
              Semantics(
                label: 'Page ${_at + 1} of ${_steps.length}',
                child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < _steps.length; i++)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: i == _at ? 28 : 9,
                          height: 9,
                          decoration: BoxDecoration(
                              color: i == _at
                                  ? Brand.main
                                  : const Color(0xFFD5D6DC),
                              borderRadius: BorderRadius.circular(5)),
                        ),
                    ]),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                    onPressed: _next, child: Text(last ? 'Get started' : 'Next')),
              ),
              // Keeps its place on the last page so the button does not jump.
              Visibility.maintain(
                visible: !last,
                child: TextButton(
                  onPressed: store.finishWelcome,
                  child: const Text('Skip',
                      style: TextStyle(fontSize: 16, color: Brand.grey)),
                ),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step(this.picture, this.title, this.text);
  final Widget picture;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) => Column(children: [
        Expanded(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
                20, MediaQuery.paddingOf(context).top + 20, 20, 0),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: ColoredBox(
                color: Brand.main,
                child: CustomPaint(
                  painter: const TracePainter(Color(0x40FFFFFF)),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(22),
                    child: ExcludeSemantics(
                      child: FittedBox(
                        child: SizedBox(
                          width: 300,
                          // A picture, so it ignores the text size setting.
                          child:
                              MediaQuery.withNoTextScaling(child: picture),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(28, 26, 28, 16),
          child: Column(children: [
            Text(title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 25, height: 1.2, fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            Text(text,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 16.5, height: 1.45, color: Brand.grey)),
          ]),
        ),
      ]);
}

class _Card extends StatelessWidget {
  const _Card({required this.child, this.padding = const EdgeInsets.all(14)});
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: const [
            BoxShadow(
                color: Color(0x33000000), blurRadius: 18, offset: Offset(0, 8)),
          ],
        ),
        child: child,
      );
}

const _bold = TextStyle(fontSize: 15, fontWeight: FontWeight.w600);

class _PartsPicture extends StatelessWidget {
  const _PartsPicture();

  @override
  Widget build(BuildContext context) => Column(children: [
        const _Card(
          child: Row(children: [
            Icon(Icons.search_rounded, color: Brand.main),
            SizedBox(width: 10),
            Text('Spark 7', style: TextStyle(fontSize: 17)),
          ]),
        ),
        const SizedBox(height: 14),
        _Card(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Row(children: [
              Icon(Icons.smartphone_rounded, color: Brand.main, size: 22),
              SizedBox(width: 8),
              Expanded(child: Text('Display', style: _bold)),
              Icon(Icons.check_circle_rounded, color: Brand.green, size: 22),
            ]),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final (i, p)
                  in ['Spark 7', 'Smart 5', 'Spark 6 Go', 'Vision 1'].indexed)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                      color: i == 0 ? Brand.mainDark : Brand.paper,
                      borderRadius: BorderRadius.circular(10)),
                  child: Text(p,
                      style: TextStyle(
                          fontSize: 14,
                          color: i == 0 ? Colors.white : Brand.ink)),
                ),
            ]),
          ]),
        ),
        const SizedBox(height: 14),
        Row(children: [
          for (final (i, e) in [
            (Icons.battery_charging_full_rounded, 'Battery'),
            (Icons.shield_outlined, 'Glass'),
            (Icons.bolt_rounded, 'Charging'),
          ].indexed) ...[
            if (i > 0) const SizedBox(width: 10),
            Expanded(
              child: _Card(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Column(children: [
                  Icon(e.$1, color: Brand.main, size: 30),
                  const SizedBox(height: 6),
                  Text(e.$2,
                      style: const TextStyle(
                          fontSize: 12.5, fontWeight: FontWeight.w600)),
                ]),
              ),
            ),
          ],
        ]),
      ]);
}

class _DiagramPicture extends StatelessWidget {
  const _DiagramPicture();

  @override
  Widget build(BuildContext context) => Column(children: [
        const _Card(
          padding: EdgeInsets.all(16),
          child: SizedBox(
              height: 170,
              width: double.infinity,
              child: CustomPaint(painter: _CircuitPainter())),
        ),
        const SizedBox(height: 14),
        for (final (icon, color, t) in const [
          (Icons.menu_book_rounded, Brand.main, 'Common Faults'),
          (Icons.picture_as_pdf_outlined, Brand.main, 'Spark 7 schematic'),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _Card(
              child: Row(children: [
                Icon(icon, color: color, size: 28),
                const SizedBox(width: 12),
                Expanded(child: Text(t, style: _bold)),
              ]),
            ),
          ),
      ]);
}

/// A chip joined to a few parts, drawn like a schematic.
class _CircuitPainter extends CustomPainter {
  const _CircuitPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = Brand.ink
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round;
    final hot = Paint()
      ..color = Brand.navy
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round;
    final c = Offset(size.width / 2, size.height / 2);
    final chip = Rect.fromCenter(center: c, width: 92, height: 92);
    void wire(List<Offset> p, Paint paint) =>
        canvas.drawPoints(PointMode.polygon, p, paint);
    for (var i = 0; i < 4; i++) {
      final y = chip.top + 14 + i * 21.3;
      final p = i == 1 ? hot : line;
      wire([
        Offset(chip.left, y),
        Offset(chip.left - 24, y),
        Offset(chip.left - 40, y + (i - 1.5) * 8),
        Offset(6, y + (i - 1.5) * 8),
      ], p);
      wire([Offset(chip.right, y), Offset(size.width - 34, y)], line);
      canvas.drawCircle(Offset(5, y + (i - 1.5) * 8), 5,
          Paint()..color = i == 1 ? Brand.navy : Brand.ink);
      canvas.drawRect(
          Rect.fromCenter(
              center: Offset(size.width - 22, y), width: 24, height: 11),
          line);
    }
    canvas
      ..drawRRect(RRect.fromRectAndRadius(chip, const Radius.circular(8)),
          Paint()..color = Brand.ink)
      ..drawCircle(chip.topLeft + const Offset(13, 13), 4,
          Paint()..color = Colors.white);
    final label = TextPainter(
        text: const TextSpan(
            text: 'IC',
            style: TextStyle(
                fontFamily: 'packages/repair_core/Poppins',
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.w700)),
        textDirection: TextDirection.ltr)
      ..layout();
    label.paint(canvas, c - Offset(label.width / 2, label.height / 2));
    label.dispose();
  }

  @override
  bool shouldRepaint(_CircuitPainter old) => false;
}

class _TradePicture extends StatelessWidget {
  const _TradePicture();

  @override
  Widget build(BuildContext context) => Column(children: [
        for (final (icon, title, sub, tag) in const [
          (Icons.handyman_outlined, 'Screwdriver set', 'From the shop', 'Buy'),
          (Icons.memory_rounded, 'Phone board', 'From a seller', 'Buy'),
          (Icons.add_a_photo_outlined, 'Your spare part', 'Post a photo', 'Sell'),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: _Card(
              child: Row(children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                      color: Brand.tint,
                      borderRadius: BorderRadius.circular(12)),
                  child: Icon(icon, color: Brand.main, size: 30),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: _bold),
                        Text(sub,
                            style: const TextStyle(
                                fontSize: 13, color: Brand.grey)),
                      ]),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                  decoration: BoxDecoration(
                      color: tag == 'Sell' ? Brand.navy : Brand.mainDark,
                      borderRadius: BorderRadius.circular(10)),
                  child: Text(tag,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w600)),
                ),
              ]),
            ),
          ),
      ]);
}
