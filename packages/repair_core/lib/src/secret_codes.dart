import 'compat.dart';

/// A code typed in the phone app, and what it does.
typedef SecretCode = ({String code, String does});

/// A brand on the S-Codes page.
typedef CodeBrand = ({String name, String color, List<SecretCode> codes});

/// Work on every phone, because they talk to the network.
const _network = <SecretCode>[
  (code: '*#06#', does: 'Shows the IMEI number'),
  (code: '*#21#', does: 'Are calls being sent to another number?'),
  (code: '*#62#', does: 'Where calls go when the phone is off'),
  (code: '*#67#', does: 'Where calls go when the line is busy'),
  (code: '##002#', does: 'Stops all call forwarding'),
  (code: '*#43#', does: 'Is call waiting on?'),
  (code: '*43#', does: 'Turns call waiting on'),
  (code: '#43#', does: 'Turns call waiting off'),
  (code: '*#31#', does: 'Is your number hidden when you call?'),
];

const _android = <SecretCode>[
  (code: '*#*#4636#*#*', does: 'Phone, battery and network details'),
  (code: '*#07#', does: 'Radio (SAR) and safety details'),
];

const _mtk = (
  code: '*#*#3646633#*#*',
  does: 'MediaTek engineer mode (MediaTek phones only)',
);
const _unisoc = (
  code: '*#*#83781#*#*',
  does: 'Unisoc engineer mode (Unisoc / Spreadtrum phones only)',
);
const _board = (code: '*#888#', does: 'Shows the main board number');
const _software = (code: '*#6776#', does: 'Shows model and software version');
const _engineer = (code: '*#899#', does: 'Opens the test menu (engineer mode)');

/// Codes that wipe or reset a phone are left out on purpose.
const _brands = <CodeBrand>[
  (name: 'All phones', color: '1565D8', codes: []),
  (
    name: 'Apple',
    color: '17181C',
    codes: [(code: '*3001#12345#*', does: 'Field test: signal details')],
  ),
  (
    name: 'Asus',
    color: '17181C',
    codes: [
      (code: '.12345+=', does: 'Hardware test. Type it in the Calculator app'),
    ],
  ),
  (name: 'Google', color: '1A73E8', codes: []),
  (
    name: 'Honor',
    color: '17181C',
    codes: [(code: '*#*#2846579#*#*', does: 'Opens the Project Menu')],
  ),
  (
    name: 'HTC',
    color: '4F7A1F',
    codes: [(code: '*#*#3424#*#*', does: 'Opens the HTC test menu')],
  ),
  (
    name: 'Huawei',
    color: 'CF0A2C',
    codes: [(code: '*#*#2846579#*#*', does: 'Opens the Project Menu')],
  ),
  (name: 'Infinix', color: '17181C', codes: [_mtk]),
  (name: 'itel', color: 'D81E2C', codes: [_unisoc, _mtk]),
  (
    name: 'Lenovo',
    color: 'E2231A',
    codes: [
      (code: '####1111#', does: 'Hardware test'),
      (code: '####0000#', does: 'Shows the software version'),
    ],
  ),
  (
    name: 'LG',
    color: 'A50034',
    codes: [
      (
        code: '3845#*MODEL#',
        does: 'Hidden menu. Put the numbers of the model in place of MODEL',
      ),
      (code: '*#2886#', does: 'Automatic hardware test'),
    ],
  ),
  (name: 'MediaTek', color: 'C26A00', codes: [_mtk]),
  (name: 'Meizu', color: 'D6202A', codes: []),
  (
    name: 'Motorola',
    color: '0B4FA8',
    codes: [(code: '*#*#2486#*#*', does: 'Opens the quick test menu')],
  ),
  (
    name: 'Nokia',
    color: '124191',
    codes: [(code: '*#*#372733#*#*', does: 'Service tests (FQC menu)')],
  ),
  (name: 'Nothing', color: '17181C', codes: []),
  (
    name: 'OnePlus',
    color: 'D50A0A',
    codes: [
      _engineer,
      (code: '*#36446337#', does: 'Engineer mode on some models'),
      _board,
    ],
  ),
  (
    name: 'OPPO',
    color: '00754A',
    codes: [
      _engineer,
      (code: '*#36446337#', does: 'Engineer mode on some models'),
      _software,
      _board,
    ],
  ),
  (name: 'realme', color: 'FFC915', codes: [_engineer, _software, _board]),
  (
    name: 'Samsung',
    color: '1428A0',
    codes: [
      (code: '*#0*#', does: 'Hardware test: screen, touch, camera, speaker'),
      (code: '*#1234#', does: 'Shows the software version'),
      (code: '*#12580*369#', does: 'Software and hardware details'),
      (code: '*#0228#', does: 'Battery status'),
      (code: '*#0011#', does: 'Network and signal details'),
      (code: '*#9900#', does: 'SysDump: system logs'),
    ],
  ),
  (
    name: 'Sony',
    color: '17181C',
    codes: [(code: '*#*#7378423#*#*', does: 'Service menu and tests')],
  ),
  (name: 'TCL', color: 'D7001D', codes: []),
  (name: 'TECNO', color: '0070BA', codes: [_mtk]),
  (name: 'Unisoc', color: '12804A', codes: [_unisoc]),
  (
    name: 'vivo',
    color: '415FFF',
    codes: [
      (code: '*#558#', does: 'Test menu: screen, touch, camera, sound'),
      (code: '*#*#64663#*#*', does: 'Factory test'),
      (code: '*#2886#', does: 'Automatic hardware test'),
    ],
  ),
  (
    name: 'Xiaomi',
    color: 'D95500',
    codes: [
      (code: '*#*#6484#*#*', does: 'Hardware test (CIT). Redmi and Poco too'),
      (code: '*#*#64663#*#*', does: 'Hardware test on some models'),
      (code: '*#*#284#*#*', does: 'Saves a bug report'),
    ],
  ),
  (name: 'ZTE', color: '0B6FB8', codes: []),
];

/// The codes that work on phones of any brand.
List<SecretCode> commonCodes(String brand) => [
  ..._network,
  if (compact(brand) != 'apple') ..._android,
];

/// Reads a line typed by the admin: "*#06# = Shows the IMEI number".
SecretCode? parseCode(String line) {
  var at = line.indexOf(' = ');
  if (at < 0) at = line.lastIndexOf('=');
  if (at <= 0) return null;
  final code = line.substring(0, at).trim();
  final does = line.substring(at).trim().replaceFirst('=', '').trim();
  return code.isEmpty || does.isEmpty ? null : (code: code, does: does);
}

/// The built-in brands together with those the admin added. An admin line with
/// the same code replaces the built-in one.
List<CodeBrand> codeBrands(
  Iterable<({String name, String color, List<String> lines})> added,
) {
  final all = {for (final b in _brands) compact(b.name): b};
  for (final a in added) {
    final key = compact(a.name);
    if (key.isEmpty) continue;
    final old = all[key];
    final codes = {
      for (final c in old?.codes ?? const <SecretCode>[]) c.code: c,
      for (final c in a.lines.map(parseCode).nonNulls) c.code: c,
    };
    all[key] = (
      name: old?.name ?? a.name,
      color: a.color.isEmpty ? old?.color ?? '' : a.color,
      codes: codes.values.toList(),
    );
  }
  final first = all.remove('allphones')!;
  return [
    first,
    ...all.values.toList()..sort((a, b) => byCount(a.name, b.name)),
  ];
}
