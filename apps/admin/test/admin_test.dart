import 'dart:io';

import 'package:admin/content.dart';
import 'package:admin/editor.dart';
import 'package:admin/main.dart';
import 'package:admin/schema.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:repair_core/repair_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

const shots = bool.fromEnvironment('SHOTS');

Future<void> open(WidgetTester t, {double scale = 1, Size? size}) async {
  SharedPreferences.setMockInitialValues({});
  backend = await DemoBackend.open();
  t.view.devicePixelRatio = 2;
  t.view.physicalSize = (size ?? const Size(360, 800)) * 2;
  t.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearAllTestValues);
  await t.pumpWidget(const AdminApp());
  await t.enterText(find.byType(TextField).first, 'boss@example.com');
  await t.enterText(find.byType(TextField).last, 'secret1');
  await t.tap(find.widgetWithText(FilledButton, 'Log in'));
  await t.pumpAndSettle();
}

Future<void> shot(WidgetTester t, String name) async {
  if (shots) {
    await expectLater(
        find.byType(MaterialApp), matchesGoldenFile('shots/$name.png'));
  }
}

Future<void> tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    const dir = '../../packages/repair_core/assets/fonts';
    final poppins = FontLoader('packages/repair_core/Poppins');
    for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      poppins.addFont(File('$dir/Poppins-$w.ttf')
          .readAsBytes()
          .then((b) => ByteData.sublistView(b)));
    }
    await poppins.load();
    if (shots) {
      final root = Platform.environment['FLUTTER_ROOT'];
      await (FontLoader('MaterialIcons')
            ..addFont(File(
                    '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf')
                .readAsBytes()
                .then((b) => ByteData.sublistView(b))))
          .load();
    }
  });

  testWidgets('approving a technician makes them live', (t) async {
    await open(t);
    await shot(t, '1_dashboard');
    await backend.set(Col.technicians, 't1', {'status': 'pending'});
    await tap(t, find.text('Technicians to approve'));
    await tap(t, find.text('Approve'));
    final d = (await backend.watch(Col.technicians).first).single;
    expect(d.s('status'), 'approved');
  });

  testWidgets('updating an older project keeps what the admin made',
      (t) async {
    await open(t);
    expect(find.text('Update my app'), findsNothing);
    await backend.delete(Col.brands, 'huawei');
    await backend.delete(Col.brands, 'sony');
    await backend.set(Col.brands, 'mine', {'name': 'SONY', 'order': 99});
    await backend.delete(Col.parts, 'frontcam');
    await backend.set(
        Col.parts, 'display', {'name': 'Display / Combo', 'group': ''});
    await backend.set(Col.settings, 'app', {'catalog': 1});
    await t.pumpAndSettle();
    await shot(t, '1b_update');
    await tap(t, find.text('Update my app'));
    expect(find.text('Update my app'), findsNothing);
    final names = [
      for (final d in await backend.watch(Col.brands).first) d.s('name'),
    ];
    expect(names, containsAll(['Huawei', 'SONY']));
    expect(names, isNot(contains('Sony')));
    final parts = {
      for (final d in await backend.watch(Col.parts).first) d.id: d,
    };
    expect(parts['frontcam']!.s('name'), 'Front Cameras');
    expect(parts['display']!.s('name'), 'Display');
    final app = (await backend.watch(Col.settings).first).single;
    expect(app.s('currency'), 'UGX');
  });

  testWidgets('pasting a list saves every group', (t) async {
    await open(t);
    await tap(t, find.text('Parts lists'));
    await tap(t, find.text('Paste list'));
    await tap(t, find.byKey(const ValueKey('part')));
    await t.scrollUntilVisible(find.text('Battery'), 200,
        scrollable: find.byType(Scrollable).last);
    await tap(t, find.text('Battery').last);
    await shot(t, '3a_import');
    await t.enterText(
        find.byType(TextField), '1. A1 = A2 = A3\n2. B1 = B2\n= B3');
    await t.pumpAndSettle();
    await shot(t, '3_paste');
    await tap(t, find.text('Save 2 groups'));
    final saved = (await backend.watch(Col.compat).first)
        .where((d) => d.s('partId') == 'battery')
        .map((d) => d.list('phones').join('='));
    expect(saved, containsAll(['A1=A2=A3', 'B1=B2=B3']));
  });

  testWidgets('many files: the phone comes first', (t) async {
    await open(t);
    await tap(t, find.text('Files & guides'));
    await tap(t, find.text('Add many'));
    await tap(t, find.text('Choose files'));
    expect(find.text('Choose the phone first.'), findsOneWidget);
    await tap(t, find.byType(RefPicker));
    await t.enterText(find.byType(TextField), '15 pro');
    await t.pumpAndSettle();
    await shot(t, '5_choose');
    await tap(t, find.text('iPhone 15 Pro'));
    expect(find.text('iPhone 15 Pro'), findsOneWidget);
    await shot(t, '6_many');
  });

  testWidgets('adding and changing a product', (t) async {
    await open(t);
    await tap(t, find.text('Shop products'));
    await tap(t, find.text('Add product'));
    await tap(t, find.text('Save'));
    expect(find.text('Please fill this in'), findsWidgets);
    await t.enterText(find.byKey(const ValueKey('name')), 'Tweezers');
    await t.enterText(find.byKey(const ValueKey('price')), '7,500');
    await tap(t, find.text('Save'));
    Doc p = (await backend.watch(Col.products).first)
        .firstWhere((d) => d.s('name') == 'Tweezers');
    expect(p.n('price'), 7500);
    expect(p.b('inStock'), isTrue);
    await t.scrollUntilVisible(find.text('Tweezers'), 100,
        scrollable: find.byType(Scrollable).last);
    await tap(t, find.text('Tweezers'));
    await t.enterText(find.byKey(const ValueKey('price')), '8000');
    await tap(t, find.text('Save'));
    p = (await backend.watch(Col.products).first)
        .firstWhere((d) => d.s('name') == 'Tweezers');
    expect(p.n('price'), 8000);
  });

  testWidgets('an order with a changed price is flagged', (t) async {
    await open(t);
    await backend.add(Col.orders, {
      'type': 'product',
      'items': [
        {'id': 'p1', 'name': 'Digital Multimeter', 'price': 1, 'qty': 2},
      ],
      'total': 2,
      'name': 'Ann',
      'phone': '0700000000',
      'status': 'new',
      'createdAt': nowMs(),
    });
    await t.pumpAndSettle();
    await tap(t, find.text('New orders'));
    expect(find.textContaining('130,000'), findsOneWidget);
    await tap(t, find.text('Confirm order'));
    expect((await backend.watch(Col.orders).first).single.s('status'),
        'confirmed');
  });

  testWidgets('settings can turn ads off', (t) async {
    await open(t);
    await tap(t, find.text('Settings & ads'));
    await t.scrollUntilVisible(find.text('Show ads'), 200,
        scrollable: find.byType(Scrollable).first);
    await tap(t, find.text('Show ads'));
    await tap(t, find.text('Save'));
    final s = (await backend.watch(Col.settings).first).single;
    expect(s.b('adsOn', true), isFalse);
    expect(s.s('currency'), 'UGX');
  });

  testWidgets('an empty project can be filled', (t) async {
    await open(t);
    for (final d in await backend.watch(Col.parts).first) {
      await backend.delete(Col.parts, d.id);
    }
    await t.pumpAndSettle();
    await tap(t, find.text('Fill my app'));
    expect(await backend.watch(Col.parts).first, hasLength(18));
    expect(find.text('Fill my app'), findsNothing);
  });

  testWidgets('every form opens on a small phone with big letters',
      (t) async {
    await open(t, size: const Size(320, 640), scale: 1.5);
    final nav = t.state<NavigatorState>(find.byType(Navigator).first);
    for (final s in sections) {
      nav.push(MaterialPageRoute<void>(builder: (_) => SectionScreen(s)));
      await t.pumpAndSettle();
      nav.push(MaterialPageRoute<void>(builder: (_) => EditorScreen(s)));
      await t.pumpAndSettle();
      nav.pop();
      await t.pumpAndSettle();
      nav.pop();
      await t.pumpAndSettle();
    }
  });
}
