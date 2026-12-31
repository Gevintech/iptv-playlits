import 'dart:math';

/// What a voltage divider does: R1 from the input to the output, R2 from the
/// output to ground, and optionally a load next to R2.
typedef VoltageDivider = ({
  double vin,
  double r1,
  double r2,
  double vout,

  /// Through R1, in ampere.
  double current,

  /// Heat in each resistor, in watt.
  double p1,
  double p2,
});

double _besides(double r, double load) => load > 0 ? r * load / (r + load) : r;

/// Null when the numbers make no sense.
VoltageDivider? divider(double vin, double r1, double r2, {double load = 0}) {
  if (vin <= 0 || r1 < 0 || r2 <= 0 || load < 0) return null;
  final low = _besides(r2, load);
  final i = vin / (r1 + low);
  final vout = i * low;
  return (
    vin: vin,
    r1: r1,
    r2: r2,
    vout: vout,
    current: i,
    p1: i * i * r1,
    p2: vout * vout / r2,
  );
}

double? findR1(double vin, double vout, double r2, {double load = 0}) {
  if (vout <= 0 || vin <= vout || r2 <= 0 || load < 0) return null;
  return _besides(r2, load) * (vin / vout - 1);
}

double? findR2(double vin, double vout, double r1, {double load = 0}) {
  if (vout <= 0 || vin <= vout || r1 <= 0 || load < 0) return null;
  final low = r1 * vout / (vin - vout);
  if (load == 0) return low;
  // The load alone already pulls the output below the wanted voltage.
  if (load <= low) return null;
  return 1 / (1 / low - 1 / load);
}

/// Values sold everywhere (5%).
const _e24 = [
  1.0, 1.1, 1.2, 1.3, 1.5, 1.6, 1.8, 2.0, 2.2, 2.4, 2.7, 3.0, //
  3.3, 3.6, 3.9, 4.3, 4.7, 5.1, 5.6, 6.2, 6.8, 7.5, 8.2, 9.1,
];

/// The standard resistor nearest to [r].
double nearestStandard(double r) {
  final decade = pow(10, (log(r) / ln10).floor()).toDouble();
  return [for (final v in _e24) v * decade, 10 * decade]
      .reduce((a, b) => (a - r).abs() <= (b - r).abs() ? a : b);
}

/// Pairs of standard resistors that come closest to [vout], best first.
List<VoltageDivider> standardPairs(double vin, double vout,
    {double load = 0, int count = 4}) {
  final all = <VoltageDivider>[];
  for (final decade in const [1e3, 1e4, 1e5]) {
    for (final v in _e24) {
      final r2 = v * decade;
      final ideal = findR1(vin, vout, r2, load: load);
      if (ideal == null) continue;
      final r1 = nearestStandard(ideal);
      // Less wastes the battery, more is easily disturbed.
      if (r1 + r2 < 10e3 || r1 + r2 > 500e3) continue;
      if (divider(vin, r1, r2, load: load) case final d?) all.add(d);
    }
  }
  // Tiny differences do not matter: then prefer a total near 50k.
  int off(VoltageDivider d) => ((d.vout - vout).abs() / vout * 1000).round();
  double far(VoltageDivider d) => (log((d.r1 + d.r2) / 50e3)).abs();
  all.sort((a, b) {
    final c = off(a).compareTo(off(b));
    return c != 0 ? c : far(a).compareTo(far(b));
  });
  return all.take(count).toList();
}

typedef Ohm = ({double v, double i, double r, double p});

/// Works out the other two values from exactly two known ones.
Ohm? ohm({double? v, double? i, double? r, double? p}) {
  final known = [v, i, r, p].nonNulls;
  if (known.length != 2 || known.any((x) => x <= 0)) return null;
  final (volt, amp) = switch ((v, i, r, p)) {
    (final v?, final i?, _, _) => (v, i),
    (final v?, _, final r?, _) => (v, v / r),
    (final v?, _, _, final p?) => (v, p / v),
    (_, final i?, final r?, _) => (i * r, i),
    (_, final i?, _, final p?) => (p / i, i),
    (_, _, final r?, final p?) => (sqrt(p * r), sqrt(p / r)),
    _ => (0.0, 1.0),
  };
  return (v: volt, i: amp, r: volt / amp, p: volt * amp);
}

/// Reads the code printed on a small resistor: 103, 4R7, 1002 or 01C.
double? smdResistor(String text) {
  final t = text.trim().toUpperCase();
  if (RegExp(r'^\d{3,4}$').hasMatch(t)) {
    final n = int.parse(t.substring(0, t.length - 1));
    return n * pow(10, int.parse(t[t.length - 1])).toDouble();
  }
  if (RegExp(r'^\d{0,3}R\d{0,3}$').hasMatch(t) && t.length > 1) {
    return double.tryParse('0${t.replaceFirst('R', '.')}0');
  }
  final m = RegExp(r'^(\d\d)([ZYXSABHCDEF])$').firstMatch(t);
  if (m == null) return null;
  final at = int.parse(m[1]!);
  if (at < 1 || at > 96) return null;
  const times = {
    'Z': .001, 'Y': .01, 'X': .1, 'S': .1, 'A': 1.0, 'B': 10.0, 'H': 10.0, //
    'C': 100.0, 'D': 1e3, 'E': 1e4, 'F': 1e5,
  };
  return (100 * pow(10, (at - 1) / 96)).round() * times[m[2]]!;
}

/// "4.7 kΩ", "3.3 V", "12 mA"
String withUnit(double v, String unit) {
  if (v == 0) return '0 $unit';
  const steps = [(1e6, 'M'), (1e3, 'k'), (1.0, ''), (1e-3, 'm'), (1e-6, 'µ')];
  // Rounded first, so that 999.96 becomes 1 k and not 1000.
  final a = double.parse(v.toStringAsPrecision(4));
  final (size, prefix) = steps.firstWhere((s) => a.abs() >= s.$1,
      orElse: () => (1e-9, 'n'));
  var n = (a / size).toStringAsPrecision(4);
  if (n.contains('e')) n = (a / size).toStringAsFixed(0);
  if (n.contains('.')) n = n.replaceFirst(RegExp(r'\.?0+$'), '');
  return '$n $prefix$unit';
}
