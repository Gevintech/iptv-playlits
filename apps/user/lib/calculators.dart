import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:repair_core/repair_core.dart';

import 'ads.dart';

const _ohms = {'Ω': 1.0, 'kΩ': 1e3, 'MΩ': 1e6};
const _volts = {'mV': 1e-3, 'V': 1.0};
const _amps = {'mA': 1e-3, 'A': 1.0};
const _watts = {'mW': 1e-3, 'W': 1.0};

/// A number box with its unit buttons. Holds what was typed, so that several
/// boxes can be read together.
class _Input {
  _Input(this.label, this.units, this.unit, [this.start = ''])
    : text = TextEditingController(text: start);
  final String label;
  final Map<String, double> units;
  final String start;
  final TextEditingController text;
  String unit;

  bool get isEmpty => text.text.trim().isEmpty;

  /// Null when empty or not a number.
  double? get value {
    final n = double.tryParse(text.text.trim().replaceAll(',', '.'));
    return n == null || !n.isFinite ? null : n * units[unit]!;
  }

  void put(double v) {
    unit = units.entries
        .lastWhere(
          (u) => v >= u.value * .999,
          orElse: () => units.entries.first,
        )
        .key;
    final n = (v / units[unit]!).toStringAsPrecision(4);
    text.text = double.parse(n).toString().replaceFirst(RegExp(r'\.0$'), '');
  }
}

class _InputBox extends StatelessWidget {
  const _InputBox(this.input, this.onChanged, {this.hint = ''});
  final _Input input;
  final String hint;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          input.label,
          style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: TextField(
                key: ValueKey(input.label),
                controller: input.text,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[\d.,]')),
                  LengthLimitingTextInputFormatter(10),
                ],
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
                onChanged: (_) => onChanged(),
                decoration: InputDecoration(hintText: hint, isDense: true),
              ),
            ),
            const SizedBox(width: 10),
            Container(
              decoration: BoxDecoration(
                color: Brand.paper,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Brand.line),
              ),
              child: Row(
                children: [
                  for (final u in input.units.keys)
                    _Choice(
                      u,
                      on: u == input.unit,
                      onTap: () {
                        input.unit = u;
                        onChanged();
                      },
                    ),
                ],
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class _Choice extends StatelessWidget {
  const _Choice(this.text, {required this.on, required this.onTap});
  final String text;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: on,
    child: Material(
      color: on ? Brand.main : Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 42),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Text(
            text,
            textAlign: TextAlign.center,
            textScaler: MediaQuery.textScalerOf(context)
                .clamp(maxScaleFactor: 1.2),
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
              color: on ? Colors.white : Brand.ink,
            ),
          ),
        ),
      ),
    ),
  );
}

/// One line of an answer.
class _Row extends StatelessWidget {
  const _Row(this.name, this.value);
  final String name;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 9),
    child: Row(
      children: [
        Expanded(
          child: Text(
            name,
            style: const TextStyle(fontSize: 15, color: Brand.grey),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          value,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ],
    ),
  );
}

/// The main answer in green, with details below.
class _Answer extends StatelessWidget {
  const _Answer(this.name, this.value, [this.more = const []]);
  final String name;
  final String value;
  final List<(String, String)> more;

  @override
  Widget build(BuildContext context) => TapCard(
    padding: EdgeInsets.zero,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          color: Brand.green,
          child: InkWell(
            onTap: () {
              Clipboard.setData(ClipboardData(text: value));
              toast(context, 'Copied $value');
            },
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14.5,
                          ),
                        ),
                        Text(
                          value,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 28,
                            height: 1.2,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.copy_rounded,
                    color: Colors.white,
                    size: 22,
                    semanticLabel: 'Copy',
                  ),
                ],
              ),
            ),
          ),
        ),
        if (more.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
            child: Column(
              children: [
                for (final (i, m) in more.indexed) ...[
                  if (i > 0) const Divider(),
                  _Row(m.$1, m.$2),
                ],
              ],
            ),
          ),
      ],
    ),
  );
}

class _Note extends StatelessWidget {
  const _Note(this.text, {this.warn = false});
  final String text;
  final bool warn;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 12),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: warn ? Brand.red.withValues(alpha: .08) : Brand.tint,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          warn ? Icons.warning_amber_rounded : Icons.info_outline_rounded,
          color: warn ? Brand.red : Brand.main,
          size: 22,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 14.5, height: 1.4),
          ),
        ),
      ],
    ),
  );
}

class _Page extends StatelessWidget {
  const _Page({
    required this.title,
    required this.sub,
    required this.onClear,
    required this.children,
  });
  final String title;
  final String sub;
  final VoidCallback onClear;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: PageTitle(title, sub: sub),
      actions: [
        IconButton(
          tooltip: 'Clear',
          onPressed: onClear,
          icon: const Icon(Icons.refresh_rounded),
        ),
        const SizedBox(width: 6),
      ],
    ),
    bottomNavigationBar: const AdBanner(),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: children,
    ),
  );
}

enum _Find {
  vout('Output', 'Vout'),
  r1('R1', 'R1'),
  r2('R2', 'R2'),
  pair('Resistors', 'R1 + R2');

  const _Find(this.name2, this.short);
  final String name2;
  final String short;
}

/// Voltage divider: finds the output voltage, a resistor, or a good pair of
/// standard resistors.
class VoltageScreen extends StatefulWidget {
  const VoltageScreen({super.key});

  @override
  State<VoltageScreen> createState() => _VoltageScreenState();
}

class _VoltageScreenState extends State<VoltageScreen> {
  final _vin = _Input('Input voltage (Vin)', _volts, 'V', '4.2');
  final _vout = _Input('Output voltage (Vout)', _volts, 'V', '1.8');
  final _r1 = _Input('Resistor R1', _ohms, 'kΩ', '100');
  final _r2 = _Input('Resistor R2', _ohms, 'kΩ', '100');
  final _load = _Input('Load on the output (optional)', _ohms, 'kΩ');
  _Find _find = _Find.vout;

  late final _all = [_vin, _vout, _r1, _r2, _load];

  @override
  void dispose() {
    for (final i in _all) {
      i.text.dispose();
    }
    super.dispose();
  }

  void _refresh() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final vin = _vin.value ?? 0;
    final vout = _vout.value ?? 0;
    final load = _load.value ?? 0;
    final needsOut = _find != _Find.vout;
    final pairs = _find == _Find.pair
        ? standardPairs(vin, vout, load: load)
        : const <VoltageDivider>[];
    final r1 = _find == _Find.r1
        ? findR1(vin, vout, _r2.value ?? 0, load: load)
        : _r1.value;
    final r2 = _find == _Find.r2
        ? findR2(vin, vout, _r1.value ?? 0, load: load)
        : _r2.value;
    final VoltageDivider? d = _find == _Find.pair
        ? pairs.firstOrNull
        : r1 == null || r2 == null
        ? null
        : divider(vin, r1, r2, load: load);
    final used = [
      _vin,
      if (needsOut) _vout,
      if (_find == _Find.vout || _find == _Find.r2) _r1,
      if (_find == _Find.vout || _find == _Find.r1) _r2,
    ];

    return _Page(
      title: 'Voltage calculator',
      sub: 'Voltage divider',
      onClear: () => setState(() {
        for (final i in _all) {
          i.text.clear();
        }
      }),
      children: [
        _Circuit(d, find: _find, loaded: load > 0),
        const SizedBox(height: 16),
        const Text(
          'What do you want to find?',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: Brand.paper,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Brand.line),
          ),
          child: Row(
            children: [
              for (final f in _Find.values)
                Expanded(
                  flex: f == _Find.pair ? 5 : 4,
                  child: _Choice(
                    f.name2,
                    on: f == _find,
                    onTap: () => setState(() => _find = f),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        for (final i in used) _InputBox(i, _refresh, hint: '0'),
        _InputBox(_load, _refresh, hint: 'None'),
        const SizedBox(height: 4),
        if (d == null)
          _Note(
            used.any((i) => i.isEmpty)
                ? 'Fill in the numbers to see the answer.'
                : needsOut && vout >= vin
                ? 'The output must be lower than the input.'
                : used.any((i) => (i.value ?? 0) <= 0)
                ? 'Use numbers above 0.'
                : 'This cannot work with this load. Choose smaller resistors.',
            warn: used.every((i) => !i.isEmpty),
          )
        else if (_find == _Find.pair) ...[
          const Text(
            'Best pairs you can buy',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          for (final (i, p) in pairs.indexed) _pair(p, vout, best: i == 0),
        ] else ...[
          _Answer(
            switch (_find) {
              _Find.r1 => 'Resistor R1',
              _Find.r2 => 'Resistor R2',
              _ => 'Output voltage',
            },
            switch (_find) {
              _Find.r1 => withUnit(d.r1, 'Ω'),
              _Find.r2 => withUnit(d.r2, 'Ω'),
              _ => withUnit(d.vout, 'V'),
            },
            [
              if (_find == _Find.r1)
                ('Nearest you can buy', withUnit(nearestStandard(d.r1), 'Ω')),
              if (_find == _Find.r2)
                ('Nearest you can buy', withUnit(nearestStandard(d.r2), 'Ω')),
              (
                'Part of the input',
                '${(d.vout / d.vin * 100).toStringAsFixed(1)} %',
              ),
              ('Current', withUnit(d.current, 'A')),
              ('Heat in R1', withUnit(d.p1, 'W')),
              ('Heat in R2', withUnit(d.p2, 'W')),
            ],
          ),
        ],
        if (d != null && (d.p1 > .05 || d.p2 > .05))
          const _Note(
            'A small phone resistor (0201 size) takes about 50 mW. Use bigger '
            'values or a bigger part, or it burns.',
            warn: true,
          ),
        const _Note(
          'Use a divider only to measure or to give a signal. It cannot power '
          'a chip: for that use a regulator (LDO or buck).',
        ),
      ],
    );
  }

  Widget _pair(VoltageDivider p, double wanted, {required bool best}) {
    final off = (p.vout - wanted) / wanted * 100;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TapCard(
        onTap: () => setState(() {
          _r1.put(p.r1);
          _r2.put(p.r2);
          _find = _Find.vout;
        }),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'R1 ${withUnit(p.r1, 'Ω')}   R2 ${withUnit(p.r2, 'Ω')}',
                    style: const TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Gives ${withUnit(p.vout, 'V')}  '
                    '(${off >= 0 ? '+' : '−'}${off.abs().toStringAsFixed(1)} %)',
                    style: const TextStyle(fontSize: 14.5, color: Brand.grey),
                  ),
                ],
              ),
            ),
            if (best)
              const Icon(
                Icons.check_circle_rounded,
                color: Brand.green,
                semanticLabel: 'Best',
              )
            else
              const Icon(Icons.chevron_right_rounded, color: Brand.grey),
          ],
        ),
      ),
    );
  }
}

/// The circuit, with the numbers written next to the parts.
class _Circuit extends StatelessWidget {
  const _Circuit(this.d, {required this.find, required this.loaded});
  final VoltageDivider? d;
  final _Find find;
  final bool loaded;

  @override
  Widget build(BuildContext context) {
    final d = this.d;
    final text = d == null
        ? 'Voltage divider circuit'
        : 'Vin ${withUnit(d.vin, 'V')}, R1 ${withUnit(d.r1, 'Ω')}, '
              'R2 ${withUnit(d.r2, 'Ω')}, Vout ${withUnit(d.vout, 'V')}';
    return Semantics(
      label: text,
      image: true,
      child: Container(
        height: 210,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Brand.mainDark,
          borderRadius: BorderRadius.circular(18),
        ),
        // A picture, so it keeps its own letter size.
        child: FittedBox(
          child: CustomPaint(
            size: const Size(330, 210),
            painter: _CircuitPainter(
              vin: d == null ? 'Vin' : withUnit(d.vin, 'V'),
              r1: d == null ? '' : withUnit(d.r1, 'Ω'),
              r2: d == null ? '' : withUnit(d.r2, 'Ω'),
              vout: d == null ? 'Vout' : withUnit(d.vout, 'V'),
              find: find,
              loaded: loaded,
            ),
          ),
        ),
      ),
    );
  }
}

class _CircuitPainter extends CustomPainter {
  const _CircuitPainter({
    required this.vin,
    required this.r1,
    required this.r2,
    required this.vout,
    required this.find,
    required this.loaded,
  });
  final String vin, r1, r2, vout;
  final _Find find;
  final bool loaded;

  static const _hot = Color(0xFFFFD54F);

  @override
  void paint(Canvas canvas, Size size) {
    final wire = Paint()
      ..color = Colors.white
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    const x = 140.0, right = 236.0;
    void line(double a, double b, double c, double d) =>
        canvas.drawLine(Offset(a, b), Offset(c, d), wire);

    // Input on the left, down through R1 and R2 to ground.
    line(48, 28, x, 28);
    line(x, 28, x, 42);
    _resistor(canvas, wire, x, 42);
    line(x, 90, x, 118);
    _resistor(canvas, wire, x, 118);
    line(x, 166, x, 182);
    for (final (i, w) in const [16.0, 10.0, 4.0].indexed) {
      line(x - w, 182.0 + i * 6, x + w, 182.0 + i * 6);
    }
    // Output, and the load in dashes.
    line(x, 104, right, 104);
    if (loaded) {
      line(right - 26, 104, right - 26, 118);
      canvas.drawRect(Rect.fromLTWH(right - 35, 118, 18, 48), wire);
      line(right - 26, 166, right - 26, 182);
      line(x, 182, right - 26, 182);
    }
    final dot = Paint()..color = Colors.white;
    canvas
      ..drawCircle(const Offset(48, 28), 5, dot)
      ..drawCircle(const Offset(x, 104), 4, dot)
      ..drawCircle(const Offset(right, 104), 5, dot);

    final pair = find == _Find.pair;
    _text(canvas, 'IN', const Offset(12, 40), 12, false);
    _text(canvas, vin, const Offset(12, 54), 17, false);
    _text(canvas, 'R1', const Offset(x + 18, 48), 12, false);
    _text(canvas, r1, const Offset(x + 18, 62), 17, find == _Find.r1 || pair);
    _text(canvas, 'R2', const Offset(74, 124), 12, false);
    _text(canvas, r2, const Offset(52, 138), 17, find == _Find.r2 || pair);
    _text(canvas, 'OUT', const Offset(right + 12, 82), 12, false);
    _text(canvas, vout, const Offset(right + 12, 96), 17, find == _Find.vout);
    if (loaded) {
      _text(canvas, 'Load', const Offset(right - 10, 134), 12, false);
    }
  }

  void _resistor(Canvas canvas, Paint wire, double x, double y) {
    final p = Path()..moveTo(x, y);
    for (var i = 0; i < 6; i++) {
      p.lineTo(x + (i.isEven ? 10 : -10), y + 4 + i * 8);
    }
    p.lineTo(x, y + 48);
    canvas.drawPath(p, wire);
  }

  void _text(Canvas canvas, String s, Offset at, double size, bool hot) {
    final t = TextPainter(
      text: TextSpan(
        text: s,
        style: TextStyle(
          fontFamily: 'packages/repair_core/Poppins',
          color: hot
              ? _hot
              : size < 14
              ? const Color(0xCCFFFFFF)
              : Colors.white,
          fontSize: size,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    t.paint(canvas, at);
    t.dispose();
  }

  @override
  bool shouldRepaint(_CircuitPainter old) =>
      old.vin != vin ||
      old.r1 != r1 ||
      old.r2 != r2 ||
      old.vout != vout ||
      old.find != find ||
      old.loaded != loaded;
}

/// Volt, ampere, ohm and watt: fill in two, get the other two.
class OhmScreen extends StatefulWidget {
  const OhmScreen({super.key});

  @override
  State<OhmScreen> createState() => _OhmScreenState();
}

class _OhmScreenState extends State<OhmScreen> {
  final _v = _Input('Voltage', _volts, 'V');
  final _i = _Input('Current', _amps, 'A');
  final _r = _Input('Resistance', _ohms, 'Ω');
  final _p = _Input('Power', _watts, 'W');
  late final _all = [_v, _i, _r, _p];

  @override
  void dispose() {
    for (final i in _all) {
      i.text.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filled = _all.where((i) => !i.isEmpty).toList();
    final a = filled.length == 2
        ? ohm(v: _v.value, i: _i.value, r: _r.value, p: _p.value)
        : null;
    final found = a == null
        ? const <(String, String)>[]
        : [
            for (final (input, value, unit) in [
              (_v, a.v, 'V'),
              (_i, a.i, 'A'),
              (_r, a.r, 'Ω'),
              (_p, a.p, 'W'),
            ])
              if (input.isEmpty) (input.label, withUnit(value, unit)),
          ];
    return _Page(
      title: 'Ohm\'s law',
      sub: 'Fill in two, get the other two',
      onClear: () => setState(() {
        for (final i in _all) {
          i.text.clear();
        }
      }),
      children: [
        for (final i in _all) _InputBox(i, () => setState(() {})),
        if (a != null) ...[
          _Answer(found[0].$1, found[0].$2),
          const SizedBox(height: 10),
          _Answer(found[1].$1, found[1].$2),
        ] else
          _Note(
            filled.length > 2
                ? 'Too many. Leave two boxes empty.'
                : filled.length == 2
                ? 'Use numbers above 0.'
                : 'Fill in any two boxes.',
            warn: filled.length >= 2,
          ),
      ],
    );
  }
}

/// Reads the code on a small resistor.
class ResistorScreen extends StatefulWidget {
  const ResistorScreen({super.key});

  @override
  State<ResistorScreen> createState() => _ResistorScreenState();
}

class _ResistorScreenState extends State<ResistorScreen> {
  final _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final code = _code.text.trim();
    final r = smdResistor(code);
    return _Page(
      title: 'Resistor code',
      sub: 'Type what is printed on it',
      onClear: () => setState(_code.clear),
      children: [
        // The part itself, as big as the screen allows.
        Center(
          child: Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 20),
            child: SizedBox(
              width: 260,
              height: 116,
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  color: Brand.ink,
                  border: Border.symmetric(
                    vertical: BorderSide(color: Color(0xFFB9C0CC), width: 30),
                  ),
                ),
                child: Center(
                  child: MediaQuery.withNoTextScaling(
                    child: Text(
                      code.isEmpty ? '103' : code.toUpperCase(),
                      style: TextStyle(
                        color: code.isEmpty ? Colors.white38 : Colors.white,
                        fontSize: 42,
                        letterSpacing: 3,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        TextField(
          key: const ValueKey('code'),
          controller: _code,
          maxLength: 4,
          textAlign: TextAlign.center,
          textCapitalization: TextCapitalization.characters,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(hintText: '103', counterText: ''),
        ),
        const SizedBox(height: 14),
        if (r != null)
          _Answer('Resistance', withUnit(r, 'Ω'), [
            if (r == 0) ('Used as', 'A bridge (0 Ω link)'),
          ])
        else
          _Note(
            code.isEmpty
                ? 'Examples: 103 is 10 kΩ, 4R7 is 4.7 Ω, 1002 is 10 kΩ, '
                      '01C is 10 kΩ.'
                : 'This code is not known. Check it with a magnifier.',
            warn: code.length > 2,
          ),
      ],
    );
  }
}
