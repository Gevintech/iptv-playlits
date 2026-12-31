import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:repair_core/repair_core.dart';
import 'package:repairlink/calculators.dart';
import 'package:repairlink/codes.dart';
import 'package:repairlink/explore.dart';
import 'package:repairlink/library.dart';
import 'package:repairlink/main.dart';
import 'package:repairlink/marquee.dart';
import 'package:repairlink/others.dart';
import 'package:repairlink/shop.dart';
import 'package:repairlink/store.dart';
import 'package:repairlink/tools.dart';
import 'package:repairlink/universal.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// `flutter test --update-goldens --dart-define=SHOTS=true` saves pictures of
/// the main pages in test/shots.
const shots = bool.fromEnvironment('SHOTS');

Future<void> settle(WidgetTester t) async {
  // The moving announcement never stops, so pumpAndSettle cannot be used.
  for (var i = 0; i < 12; i++) {
    await t.pump(const Duration(milliseconds: 60));
  }
}

Future<void> start(WidgetTester t,
    {double scale = 1, Size? size, bool fresh = false}) async {
  SharedPreferences.setMockInitialValues(fresh ? {} : {'welcomed': true});
  backend = await DemoBackend.open();
  if (!fresh) {
    await backend.signUp(
        name: 'Ann',
        phone: '0700000000',
        email: 'ann@example.com',
        password: 'secret1');
  }
  store = await Store.open();
  t.view.devicePixelRatio = 2;
  t.view.physicalSize = (size ?? const Size(360, 800)) * 2;
  t.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearAllTestValues);
  await t.pumpWidget(const RepairLinkApp());
  await settle(t);
}

Future<void> shot(WidgetTester t, String name) async {
  if (shots) {
    await expectLater(
        find.byType(MaterialApp), matchesGoldenFile('shots/$name.png'));
  }
}

Future<void> tap(WidgetTester t, Finder f) async {
  // Long pages only build what is near the screen, so scroll until it exists.
  final down = find.byWidgetPredicate((w) =>
      w is Scrollable && axisDirectionToAxis(w.axisDirection) == Axis.vertical);
  for (var i = 0; i < 15 && f.evaluate().isEmpty; i++) {
    await t.drag(down.hitTestable().first, const Offset(0, -250),
        warnIfMissed: false);
    await settle(t);
  }
  await t.ensureVisible(f);
  await settle(t);
  await t.tap(f);
  await settle(t);
}

Future<void> back(WidgetTester t) async {
  await t.pageBack();
  await settle(t);
}

Finder input(String label) => find.byKey(ValueKey(label));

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
      final icons = FontLoader('MaterialIcons')
        ..addFont(File(
                '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf')
            .readAsBytes()
            .then((b) => ByteData.sublistView(b)));
      await icons.load();
    }
  });

  testWidgets('first start: welcome pages, sign up, then the app', (t) async {
    await start(t, fresh: true);
    await shot(t, '0a_welcome');
    await tap(t, find.text('Next'));
    await shot(t, '0b_welcome');
    await tap(t, find.text('Next'));
    await shot(t, '0c_welcome');
    await tap(t, find.text('Get started'));
    expect(find.text('Create your account'), findsOneWidget);
    await shot(t, '0d_signup');
    await tap(t, find.text('Sign up'));
    expect(find.text('Please fill this in'), findsNWidgets(4));
    await t.enterText(input('Your name'), 'Ben');
    await t.enterText(input('Phone number'), '0711111111');
    await t.enterText(input('Email'), 'ben@example.com');
    await t.enterText(input('Password'), 'secret1');
    await tap(t, find.text('Sign up'));
    expect(find.text('What are you fixing today?'), findsOneWidget);
    expect(backend.user.value!.name, 'Ben');
  });

  testWidgets('logging out shows Log in, and logging in returns to the app',
      (t) async {
    await start(t);
    store.rememberAccount();
    await tap(t, find.text('More'));
    await tap(t, find.text('My account'));
    await tap(t, find.text('Log out'));
    expect(find.text('Welcome back'), findsOneWidget);
    await shot(t, '0e_login');
    await t.enterText(input('Email'), 'ann@example.com');
    await t.enterText(input('Password'), 'secret1');
    await tap(t, find.text('Log in'));
    expect(find.text('What are you fixing today?'), findsOneWidget);
  });

  testWidgets('searching a phone shows the parts that fit it', (t) async {
    await start(t);
    await shot(t, '1_home');
    if (shots) {
      await t.drag(find.byType(ListView).first, const Offset(0, -620));
      await settle(t);
      await shot(t, '1b_home');
      await t.drag(find.byType(ListView).first, const Offset(0, -620));
      await settle(t);
      await shot(t, '1bb_home');
      await t.drag(find.byType(ListView).first, const Offset(0, 1600));
      await settle(t);
    }
    await tap(t, find.text('Search phone, like Spark 7'));
    await t.enterText(find.byType(TextField), 'spark7');
    await settle(t);
    expect(find.text('Parts that fit'), findsOneWidget);
    expect(find.text('Same part for 7 phones'), findsOneWidget);
    await shot(t, '2_search');
  });

  testWidgets('a missing phone leads to asking for it', (t) async {
    await start(t);
    await tap(t, find.text('Battery'));
    await shot(t, '3_part');
    await t.enterText(find.byType(TextField), 'Zed 99');
    await settle(t);
    await tap(t, find.text('Ask us to add it'));
    expect(find.text('Battery for Zed 99'), findsOneWidget);
    await tap(t, find.text('Send'));
    final saved = await backend.watch(Col.requests).first;
    expect(saved.single.s('text'), 'Battery for Zed 99');
    expect(saved.single.s('name'), 'Ann');
  });

  testWidgets('diagrams: brand, phone, section, diagram', (t) async {
    await start(t);
    await tap(t, find.text('See all'));
    await tap(t, find.byWidgetPredicate(
        (w) => w is BrandLogo && w.name == 'Apple'));
    await shot(t, '9a_phones');
    await tap(t, find.text('iPhone 15 Pro'));
    await shot(t, '9b_sections');
    expect(find.text('8 files'), findsOneWidget);
    await tap(t, find.text('Hardware solution'));
    await shot(t, '9c_files');
    await t.enterText(find.byType(TextField), 'camera');
    await settle(t);
    expect(find.text('Back camera'), findsOneWidget);
    expect(find.text('LCD'), findsNothing);
  });

  testWidgets('a picture diagram gets bigger and smaller', (t) async {
    await start(t);
    t.state<NavigatorState>(find.byType(Navigator).first).push(
        MaterialPageRoute<void>(
            builder: (_) => const FileScreen(
                Doc('x', {'title': 'LCD', 'kind': 'image', 'url': 'data:,'}),
                where: 'iPhone 15 Pro')));
    await settle(t);
    double scale() => t
        .widget<InteractiveViewer>(find.byType(InteractiveViewer))
        .transformationController!
        .value
        .getMaxScaleOnAxis();
    await tap(t, find.text('Bigger'));
    expect(scale(), closeTo(1.6, .01));
    await tap(t, find.text('Smaller'));
    expect(scale(), 1);
  });

  testWidgets('parts: part, brand, matching phones', (t) async {
    await start(t);
    await backend.add(Col.compat, {
      'partId': 'display',
      'phones': [for (var i = 0; i < 30; i++) 'KG5$i'],
    });
    await tap(t, find.text('Parts'));
    await shot(t, '9d_parts');
    await tap(t, find.text('Display').last);
    await shot(t, '9e_brands');
    expect(find.text('Samsung'), findsNothing);
    await tap(t, find.text('Xiaomi'));
    expect(find.text('Poco C3'), findsOneWidget);
    expect(find.text('Tecno Spark 7'), findsNothing);
    await back(t);
    await tap(t, find.text('Infinix'));
    await shot(t, '9f_lists');
    expect(find.text('Same part for 7 phones'), findsOneWidget);
    await back(t);
    await tap(t, find.text('Other phones'));
    await tap(t, find.text('See all 30 phones'));
    expect(find.text('KG529'), findsOneWidget);
    await shot(t, '9g_all');
  });

  testWidgets('a folder opens a guide', (t) async {
    await start(t);
    // The folder "Common Faults" shows inside Repair Guides.
    expect(find.text('Common Faults'), findsNothing);
    await tap(t, find.text('Repair Guides'));
    await shot(t, '4_folders');
    expect(find.text('Phone is dead'), findsOneWidget);
    await tap(t, find.text('Phone does not charge'));
    expect(find.textContaining('Try another cable'), findsOneWidget);
    await shot(t, '5_guide');
  });

  testWidgets('buying: cart, login, order, then it shows in My orders',
      (t) async {
    await start(t);
    await tap(t, find.text('Shop'));
    await tap(t, find.text('Add to cart').first);
    await shot(t, '6_shop');
    await tap(t, find.text('Open cart (1)'));
    await tap(t, find.byTooltip('More'));
    expect(find.text('UGX 130,000'), findsOneWidget);
    await tap(t, find.text('Order now'));
    await t.enterText(input('Where should we bring it?'), 'Kampala Road');
    await tap(t, find.text('Send order'));
    expect(store.cartCount, 0);
    final o = (await backend.watch(Col.orders).first).single;
    expect(o.n('total'), 130000);
    expect(o.s('status'), 'new');
    t.state<NavigatorState>(find.byType(Navigator).first).push(
        MaterialPageRoute<void>(builder: (_) => const OrdersScreen()));
    await settle(t);
    expect(find.text('2 × Digital Multimeter'), findsOneWidget);
  });

  testWidgets('codes: brand, then its codes', (t) async {
    await start(t);
    await backend.set(Col.brands, 'samsung', {
      'codes': ['*#777# = My own code'],
    });
    await tap(t, find.text('S-Codes'));
    await shot(t, '7_codes');
    await t.enterText(find.byType(TextField).hitTestable(), 'sams');
    await settle(t);
    await tap(t, find.byType(BrandLogo).hitTestable().first);
    expect(find.text('Samsung codes'), findsOneWidget);
    expect(find.text('*#0*#'), findsOneWidget);
    await shot(t, '7b_codes');
    await tap(t, find.text('*#777#'));
    expect(find.text('Copied *#777#'), findsOneWidget);
  });

  testWidgets('a phone leads to the codes of its brand', (t) async {
    await start(t);
    await tap(t, find.text('See all'));
    await shot(t, '9_brands');
    await tap(t, find.byWidgetPredicate(
        (w) => w is BrandLogo && w.name == 'Apple'));
    await tap(t, find.text('iPhone 15 Pro'));
    await tap(t, find.text('Secret codes'));
    expect(find.text('*3001#12345#*'), findsOneWidget);
    expect(find.text('*#*#4636#*#*'), findsNothing);
  });

  testWidgets('the logos move by themselves and can be tapped', (t) async {
    await start(t);
    await t.ensureVisible(find.byType(BrandMarquee));
    await settle(t);
    final logo = find.descendant(
        of: find.byType(BrandMarquee), matching: find.byType(BrandLogo));
    final list = t.widget<ListView>(find.descendant(
        of: find.byType(BrandMarquee), matching: find.byType(ListView)));
    final before = list.controller!.offset;
    await settle(t);
    expect(list.controller!.offset, greaterThan(before));
    final finger = await t.startGesture(t.getCenter(logo.at(1)));
    await t.pump();
    final held = list.controller!.offset;
    await settle(t);
    expect(list.controller!.offset, held);
    await finger.up();
    await settle(t);
    expect(find.byType(BrandScreen), findsOneWidget);
  });

  testWidgets('the ribbon shows every brand before anything has loaded',
      (t) async {
    await start(t);
    for (final b in await backend.watch(Col.brands).first) {
      await backend.delete(Col.brands, b.id);
    }
    await settle(t);
    final ribbon = t.widget<BrandMarquee>(find.byType(BrandMarquee));
    expect(ribbon.brands.length, greaterThan(20));
  });

  testWidgets('popular parts: four, then all, then four', (t) async {
    await start(t);
    await tap(t, find.text('Show more'));
    expect(find.text('Middle Frame'), findsOneWidget);
    await shot(t, '1d_more');
    await tap(t, find.text('Show less'));
    expect(find.text('Middle Frame'), findsNothing);
    expect(find.text('Battery'), findsOneWidget);
  });

  testWidgets('voltage calculator', (t) async {
    await start(t);
    await tap(t, find.text('Voltage calculator'));
    expect(find.text('2.1 V'), findsOneWidget);
    await shot(t, 'v1_vout');
    await t.enterText(input('Input voltage (Vin)'), '5');
    await t.enterText(input('Resistor R1'), '1,5');
    await t.enterText(input('Resistor R2'), '1');
    await settle(t);
    expect(find.text('2 V'), findsOneWidget);
    await tap(t, find.text('Resistors'));
    await t.enterText(input('Output voltage (Vout)'), '3.3');
    await settle(t);
    await shot(t, 'v2_pairs');
    expect(find.textContaining('Gives 3.'), findsWidgets);
    await t.enterText(input('Output voltage (Vout)'), '9');
    await settle(t);
    expect(find.text('The output must be lower than the input.'),
        findsOneWidget);
    await t.enterText(input('Output voltage (Vout)'), '3.3');
    await settle(t);
    await tap(t, find.textContaining('Gives 3.').first);
    expect(find.text('Output voltage'), findsOneWidget);
    await tap(t, find.byTooltip('Clear'));
    expect(find.text('Fill in the numbers to see the answer.'), findsOneWidget);
  });

  testWidgets('quick tools: ohm and resistor code', (t) async {
    await start(t);
    await tap(t, find.text('Quick tools & resources'));
    await shot(t, 'v3_tools');
    await tap(t, find.text('Ohm\'s law'));
    await t.enterText(input('Voltage'), '4');
    await t.enterText(input('Current'), '2');
    await settle(t);
    await shot(t, 'v4_ohm');
    expect(find.text('2 Ω'), findsOneWidget);
    expect(find.text('8 W'), findsOneWidget);
    await back(t);
    await tap(t, find.text('Resistor code'));
    await t.enterText(input('code'), '472');
    await settle(t);
    await shot(t, 'v5_smd');
    expect(find.text('4.7 kΩ'), findsOneWidget);
  });

  testWidgets('abbreviations can be searched', (t) async {
    await start(t);
    await tap(t, find.text('Abbreviations'));
    await t.enterText(find.byType(TextField), 'vbus');
    await settle(t);
    await shot(t, 'v6_words');
    expect(find.text('5V from the charger'), findsOneWidget);
    expect(find.text('Antenna'), findsNothing);
  });

  testWidgets('an issue reaches the admin with its mark', (t) async {
    await start(t);
    await tap(t, find.text('More'));
    await tap(t, find.text('Report an issue'));
    await t.enterText(input('What went wrong?'), 'A picture is missing');
    await tap(t, find.text('Send'));
    final saved = await backend.watch(Col.requests).first;
    expect(saved.single.s('text'), 'Issue: A picture is missing');
  });

  testWidgets('a blocked user cannot order', (t) async {
    await start(t);
    await backend
        .set(Col.users, backend.user.value!.uid, {'blocked': true});
    await tap(t, find.text('More'));
    await shot(t, '8_others');
    await tap(t, find.text('Services'));
    await tap(t, find.text('Ask for this').first);
    expect(find.byType(OrderScreen), findsNothing);
    expect(find.textContaining('blocked'), findsOneWidget);
  });

  testWidgets('the end of a page clears the floating menu', (t) async {
    await start(t);
    for (var i = 0; i < 6; i++) {
      await t.drag(find.byType(ListView).first, const Offset(0, -500));
      await settle(t);
    }
    await shot(t, '1c_home_end');
    expect(t.getBottomLeft(find.byIcon(Icons.star_rounded).first).dy,
        lessThan(t.getTopLeft(find.byIcon(Icons.dialpad_rounded).last).dy));
    await tap(t, find.text('Shop'));
    await tap(t, find.text('Add to cart').first);
    for (var i = 0; i < 6; i++) {
      await t.drag(find.byType(CustomScrollView), const Offset(0, -500));
      await settle(t);
    }
    expect(t.getBottomLeft(find.text('Sold out')).dy,
        lessThan(t.getTopLeft(find.text('Open cart (1)')).dy));
  });

  testWidgets('back goes to Home before leaving the app', (t) async {
    await start(t);
    await tap(t, find.text('Parts'));
    expect(find.text('Fingerprint Flex').hitTestable(), findsOneWidget);
    await t.binding.handlePopRoute();
    await settle(t);
    expect(find.text('What are you fixing today?').hitTestable(), findsOneWidget);
  });

  for (final (name, size, scale) in [
    ('small phone, big letters', const Size(320, 640), 1.5),
    ('tablet', const Size(800, 1200), 1.0),
  ]) {
    testWidgets('welcome and login fit: $name', (t) async {
      await start(t, size: size, scale: scale, fresh: true);
      await tap(t, find.text('Next'));
      await tap(t, find.text('Next'));
      await tap(t, find.text('Get started'));
      await tap(t, find.text('Log in instead'));
      expect(find.text('Welcome back'), findsOneWidget);
    });
    testWidgets('every page fits: $name', (t) async {
      await start(t, size: size, scale: scale);
      await t.drag(find.byType(ListView).first, const Offset(0, -900));
      await settle(t);
      for (final tab in ['Parts', 'S-Codes', 'Shop', 'More']) {
        await tap(t, find.text(tab).last);
      }
      await tap(t, find.text('Home'));
      final nav = t.state<NavigatorState>(find.byType(Navigator).first);
      Future<Doc> doc(String col, String id) async =>
          (await backend.watch(col).first).firstWhere((d) => d.id == id);
      final phone = await doc(Col.models, 'm9');
      final part = await doc(Col.parts, 'display');
      final brand = await doc(Col.brands, 'tecno');
      for (final page in [
        const BrandsScreen(), BrandScreen(brand), ModelScreen(phone), //
        CodesScreen(codeBrands(const [])[10], phone: 'Spark 7'),
        PhoneFilesScreen(phone, 'Hardware solution'),
        PartScreen(part), PartScreen(part, brand: brand),
        const ToolsScreen(), const VoltageScreen(), const OhmScreen(),
        const ResistorScreen(), for (final x in topics) ExploreScreen(x),
      ]) {
        nav.push(MaterialPageRoute<void>(builder: (_) => page));
        await settle(t);
        await back(t);
      }
      await tap(t, find.text('More').last);
      for (final page in [
        'Experts', 'Ask for an item', 'Report an issue', 'Notifications', //
        'Saved', 'My orders', 'Services', 'Rate App', 'Terms and conditions',
        'Privacy Policy', 'My account',
      ]) {
        await t.scrollUntilVisible(find.text(page), 200,
            scrollable: find.byType(Scrollable).last);
        await tap(t, find.text(page));
        await back(t);
      }
    });
  }
}
