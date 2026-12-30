import 'package:flutter_test/flutter_test.dart';
import 'package:repair_core/src/compat.dart';
import 'package:repair_core/src/secret_codes.dart';

void main() {
  test('reads a wrapped, numbered list copied from WhatsApp', () {
    final g = parseCompatText('''
3. Tecno KE5 = Tecno KE5S = Tecno KE5K
= Tecno KE5S = Tecno Spark 6 GO = Tecno
Spark GO 2020 = SPARKGO 2021 = kg6 = tecno
spark 8 = Infinix Hot 10 Lite ✅
4. Itel a60 = itel a60s = X6516
= X6515 = Spark10 =Pop7
''');
    expect(g, hasLength(2));
    expect(g[0], [
      'Tecno KE5', 'Tecno KE5S', 'Tecno KE5K', 'Tecno Spark 6 GO', //
      'Tecno Spark GO 2020', 'SPARKGO 2021', 'kg6', 'tecno spark 8',
      'Infinix Hot 10 Lite',
    ]);
    expect(g[1],
        ['Itel a60', 'itel a60s', 'X6516', 'X6515', 'Spark10', 'Pop7']);
  });

  test('without numbers, each line is its own group', () {
    expect(parseCompatText('A1 = A2\nB1 = B2\n\nlonely\n'), [
      ['A1', 'A2'],
      ['B1', 'B2'],
    ]);
  });

  test('a line ending in = continues, a new number never does', () {
    expect(parseCompatText('A1 =\nA2\nB1 = B2'), [
      ['A1', 'A2'],
      ['B1', 'B2'],
    ]);
    expect(parseCompatText('1. A1 = A2\n2) B1 = B2'), hasLength(2));
  });

  test('plus models stay different', () {
    expect(parseCompatText('Redmi Note 9 = Redmi Note 9+').single,
        ['Redmi Note 9', 'Redmi Note 9+']);
  });

  test('search ignores spaces, case and word order', () {
    for (final q in ['spark7', 'SPARK 7', '7 spark', 'tecno spa', '']) {
      expect(phoneMatches('Tecno Spark 7', q), isTrue, reason: q);
    }
    expect(phoneMatches('Tecno Spark 7', 'spark 8'), isFalse);
  });

  test('exact phone ranks above longer names', () {
    expect(matchRank(['Tecno Spark 7'], 'tecno spark 7'),
        lessThan(matchRank(['Tecno Spark 7T'], 'tecno spark 7')));
  });

  test('Google Drive share links become file links', () {
    expect(directLink('https://drive.google.com/file/d/AbC_1-2/view?usp=x'),
        'https://drive.google.com/uc?export=download&id=AbC_1-2');
    expect(directLink('https://example.com/a.pdf'), 'https://example.com/a.pdf');
  });

  test('money', () {
    expect(thousands(950), '950');
    expect(thousands(1250000), '1,250,000');
  });

  test('the name of the shop that shared a list is not a phone', () {
    expect(
        parseCompatText('4.(ONE TECH SPARE KERALA ) Infinix Smart 6 HD = X6512')
            .single,
        ['Infinix Smart 6 HD', 'X6512']);
    expect(parseCompatText('(4G) A1 = A2').single, ['(4G) A1', 'A2']);
  });

  test('phones find their brand', () {
    bool of(String brand, String phone) =>
        isOfBrand(phone, brandNames(brand, const []));
    expect(of('Xiaomi', 'Redmi 9A'), isTrue);
    expect(of('Xiaomi', 'Mi10'), isTrue);
    expect(of('Xiaomi', 'Micromax A1'), isFalse);
    expect(of('TECNO', 'SPARKGO 2021'), isTrue);
    expect(of('TECNO', 'Spark10'), isTrue);
    expect(of('Infinix', 'Tecno Pop 7 Smart'), isFalse);
    expect(of('Infinix', 'KG5K'), isFalse);
    expect(isOfBrand('M Horse 5', brandNames('M Horse', const [])), isTrue);
    expect(isOfBrand('Note 9', brandNames('Xiaomi', ['Note'])), isTrue);
  });

  test('phones are sorted by number', () {
    final names = ['iPhone 12 mini', 'iPhone 5S', 'iPhone 15', 'iPhone 6'];
    expect(names..sort(byCount),
        ['iPhone 5S', 'iPhone 6', 'iPhone 12 mini', 'iPhone 15']);
  });

  test('a file name becomes a title', () {
    expect(titleFromFile('back_camera-12mp.pdf'), 'Back camera 12mp');
  });

  test('secret codes: admin lines are added to the built-in ones', () {
    expect(parseCode('*#06# = Shows the IMEI')!.code, '*#06#');
    expect(parseCode('.12345+= = Hardware test')!.code, '.12345+=');
    expect(parseCode('*#1#=Test')!.does, 'Test');
    expect(parseCode('no code here'), isNull);
    final all = codeBrands([
      (name: 'SAMSUNG', color: '', lines: ['*#0*# = Mine', '*#5# = New']),
      (name: 'Bontel', color: 'D32F2F', lines: ['*#9# = Test']),
    ]);
    expect(all.first.name, 'All phones');
    final s = all.where((b) => compact(b.name) == 'samsung').single;
    expect(s.codes.where((c) => c.code == '*#0*#').single.does, 'Mine');
    expect(s.codes.last.code, '*#5#');
    expect(all.where((b) => b.name == 'Bontel').single.codes, hasLength(1));
  });

  test('no built-in code wipes or resets a phone', () {
    for (final b in codeBrands(const [])) {
      for (final c in [...b.codes, ...commonCodes(b.name)]) {
        expect(c.code, isNot(anyOf(contains('7780'), contains('2767'))));
        expect(c.does.toLowerCase(), isNot(contains('reset')));
      }
    }
  });
}
