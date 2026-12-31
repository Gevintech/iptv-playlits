import 'package:flutter_test/flutter_test.dart';
import 'package:repair_core/repair_core.dart';

void main() {
  test('voltage divider', () {
    final d = divider(5, 10e3, 10e3)!;
    expect(d.vout, closeTo(2.5, 1e-9));
    expect(d.current, closeTo(250e-6, 1e-12));
    expect(d.p1 + d.p2, closeTo(5 * 250e-6, 1e-9));
    // A 10k load next to R2 makes it 5k.
    expect(divider(5, 10e3, 10e3, load: 10e3)!.vout, closeTo(5 / 3, 1e-9));
    expect(divider(5, 10e3, 0), isNull);
    expect(divider(0, 10e3, 10e3), isNull);
  });

  test('finding a resistor gives back the wanted voltage', () {
    for (final load in [0.0, 200e3]) {
      final r1 = findR1(4.2, 1.8, 47e3, load: load)!;
      expect(divider(4.2, r1, 47e3, load: load)!.vout, closeTo(1.8, 1e-9));
      final r2 = findR2(4.2, 1.8, 47e3, load: load)!;
      expect(divider(4.2, 47e3, r2, load: load)!.vout, closeTo(1.8, 1e-9));
    }
    expect(findR1(3, 3, 1e3), isNull);
    expect(findR2(5, 2.5, 100e3, load: 10e3), isNull);
  });

  test('standard resistors', () {
    expect(nearestStandard(4600), closeTo(4700, 1e-6));
    expect(nearestStandard(9.9e3), closeTo(10e3, 1e-6));
    expect(nearestStandard(1000), closeTo(1000, 1e-6));
    final best = standardPairs(5, 3.3);
    expect(best, hasLength(4));
    for (final d in best) {
      expect(d.vout, closeTo(3.3, 3.3 * .02));
    }
    expect(standardPairs(3, 5), isEmpty);
  });

  test('ohm', () {
    for (final a in [
      ohm(v: 12, i: 2), ohm(v: 12, r: 6), ohm(v: 12, p: 24), //
      ohm(i: 2, r: 6), ohm(i: 2, p: 24), ohm(r: 6, p: 24),
    ]) {
      expect(a!.v, closeTo(12, 1e-9));
      expect(a.i, closeTo(2, 1e-9));
      expect(a.r, closeTo(6, 1e-9));
      expect(a.p, closeTo(24, 1e-9));
    }
    expect(ohm(v: 1), isNull);
    expect(ohm(v: 0, i: 1), isNull);
    expect(ohm(v: 1, i: 1, r: 1), isNull);
  });

  test('resistor codes', () {
    for (final (code, value) in [
      ('103', 10e3), ('000', 0.0), ('0000', 0.0), ('472', 4700.0), //
      ('1002', 10e3), ('4R7', 4.7), ('R10', .1), ('R010', .01), ('10R', 10.0),
      ('01C', 10e3), ('68b', 4990.0), ('96A', 976.0), ('01Y', 1.0),
    ]) {
      expect(smdResistor(code), closeTo(value, value * 1e-9 + 1e-12),
          reason: code);
    }
    for (final bad in ['', 'R', '10', '97C', '00A', 'abc', '12345']) {
      expect(smdResistor(bad), isNull, reason: bad);
    }
  });

  test('values are easy to read', () {
    expect(withUnit(4700, 'Ω'), '4.7 kΩ');
    expect(withUnit(100, 'Ω'), '100 Ω');
    expect(withUnit(100e3, 'Ω'), '100 kΩ');
    expect(withUnit(999.96, 'Ω'), '1 kΩ');
    expect(withUnit(1e6, 'Ω'), '1 MΩ');
    expect(withUnit(250e-6, 'A'), '250 µA');
    expect(withUnit(1.8, 'V'), '1.8 V');
    expect(withUnit(0, 'Ω'), '0 Ω');
  });

  group('an older project', () {
    const old = Doc('app', {'currency': 'UGX'});
    final parts = [
      const Doc('display', {'name': 'Display / Combo', 'order': 1}),
      const Doc('battery', {'name': 'My batteries', 'order': 2}),
      const Doc('x1', {'name': 'Screws', 'order': 3}),
    ];

    test('gets the new parts and groups, and keeps what the admin typed', () {
      final all = {for (final d in allParts(parts, old)) d.id: d};
      expect(all['display']!.s('name'), 'Display');
      expect(all['display']!.s('group'), 'screen');
      expect(all['battery']!.s('name'), 'My batteries');
      expect(all['x1']!.s('name'), 'Screws');
      expect(all['frontcam']!.s('group'), 'flex');
    });

    test('shows only its own content once it was updated', () {
      const now = Doc('app', {'catalog': catalogVersion});
      expect(allParts(parts, now), hasLength(3));
      expect(allBrands(const [], now), isEmpty);
    });

    test('a brand is never there twice', () {
      final all = allBrands(const [Doc('my', {'name': 'SAMSUNG'})], old);
      expect(all.where((b) => compact(b.s('name')) == 'samsung'), hasLength(1));
      expect(all.length, starterData()[Col.brands]!.length);
    });
  });

  test('every part has a known group and icon', () {
    for (final p in starterData()[Col.parts]!.values) {
      expect(partGroups, contains(p['group']));
      expect(appIcons, contains(p['icon']));
    }
    for (final t in topics) {
      expect(appIcons, contains(t.icon));
    }
  });
}
