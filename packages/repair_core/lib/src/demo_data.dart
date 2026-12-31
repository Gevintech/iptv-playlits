import 'backend.dart';
import 'catalog.dart';
import 'guides.dart';

const _sampleNote = 'Sample entry. Check the part before you buy.';

/// Example content so both apps can be tried before Firebase is connected.
/// Returns collection -> id -> record. The admin replaces all of it.
Map<String, Map<String, Map<String, dynamic>>> demoData() {
  final now = nowMs();

  Map<String, Map<String, dynamic>> ordered(
          Map<String, Map<String, dynamic>> m) =>
      {
        for (final (i, e) in m.entries.indexed)
          e.key: {...e.value, 'order': i + 1},
      };

  return {
    Col.settings: {
      'app': {
        'announcement':
            'Welcome! Search any phone to see which parts fit. Something missing? Ask us and we will add it.',
        'whatsapp': '',
        'currency': 'UGX',
        'paymentNote': 'Pay cash when you receive your order.',
        'adsOn': true,
        'adMinutes': 3,
        'catalog': catalogVersion,
      },
    },
    Col.banners: ordered({
      'b1': {
        'title': 'Which part fits?',
        'subtitle': 'Type a phone name and see every match',
        'color': '1565D8',
        'icon': 'screen',
        'active': true,
      },
      'b2': {
        'title': 'Need a tool?',
        'subtitle': 'Order in the shop, pay on delivery',
        'color': '12804A',
        'icon': 'cart',
        'active': true,
      },
      'b3': {
        'title': 'Secret codes',
        'subtitle': 'Test any phone from the dial pad',
        'color': 'D32F2F',
        'icon': 'dial',
        'active': true,
      },
    }),
    Col.brands: ordered({
      'xiaomi': {'name': 'Xiaomi', 'color': 'FF6900'},
      'tecno': {'name': 'TECNO', 'color': '0070BA'},
      'infinix': {'name': 'Infinix', 'color': '17181C'},
      'itel': {'name': 'itel', 'color': 'D81E2C'},
      'samsung': {'name': 'Samsung', 'color': '1428A0'},
      'vivo': {'name': 'vivo', 'color': '0072BC'},
      'realme': {'name': 'realme', 'color': 'FFDD00'},
      'oppo': {'name': 'OPPO', 'color': '00925B'},
      'apple': {'name': 'Apple', 'color': '4A4D55'},
      'nokia': {'name': 'Nokia', 'color': '124191'},
      'huawei': {'name': 'Huawei', 'color': 'CF0A2C'},
      'motorola': {'name': 'Motorola', 'color': '0B4FA8'},
      'oneplus': {'name': 'OnePlus', 'color': 'D50A0A'},
      'google': {'name': 'Google', 'color': '1A73E8'},
      'sony': {'name': 'Sony', 'color': '17181C'},
      'lg': {'name': 'LG', 'color': 'A50034'},
      'lenovo': {'name': 'Lenovo', 'color': 'E2231A'},
      'asus': {'name': 'Asus', 'color': '17181C'},
      'honor': {'name': 'Honor', 'color': '17181C'},
      'tcl': {'name': 'TCL', 'color': 'D7001D'},
      'zte': {'name': 'ZTE', 'color': '0B6FB8'},
      'htc': {'name': 'HTC', 'color': '4F7A1F'},
      'meizu': {'name': 'Meizu', 'color': 'D6202A'},
      'nothing': {'name': 'Nothing', 'color': '17181C'},
    }),
    Col.models: {
      'm1': {'brandId': 'tecno', 'name': 'Tecno Spark 7', 'code': 'KF6'},
      'm2': {'brandId': 'tecno', 'name': 'Tecno Spark 10', 'code': 'KI5'},
      'm3': {'brandId': 'infinix', 'name': 'Infinix Smart 5', 'code': 'X657'},
      'm4': {'brandId': 'itel', 'name': 'itel A60', 'code': 'A662L'},
      'm5': {'brandId': 'samsung', 'name': 'Galaxy A12', 'code': 'SM-A125F'},
      'm6': {'brandId': 'xiaomi', 'name': 'Redmi 9A', 'code': 'M2006C3LG'},
      'm7': {'brandId': 'apple', 'name': 'iPhone 12 mini'},
      'm8': {'brandId': 'apple', 'name': 'iPhone 12 Pro Max'},
      'm9': {'brandId': 'apple', 'name': 'iPhone 15 Pro'},
    },
    Col.folders: ordered({
      'f1': {'name': 'Basic Learning'},
      'f2': {'name': 'Common Faults'},
      'f3': {'name': 'Schematic Short Codes'},
      'f4': {'name': 'EMMC / UFS Storage'},
      'f5': {'name': 'Video Lessons'},
    }),
    Col.files: {
      for (final (i, title) in [
        'Back camera', 'Battery', 'Charging', 'Component names',
        'Front camera', 'LCD', 'LCD light', 'Mic and speaker', //
      ].indexed)
        for (final phone in ['m1', 'm9'])
          'hw_${phone}_$i': {
            'title': title,
            'section': 'Hardware solution',
            'kind': 'pdf',
            'url': 'asset:sample.pdf',
            'modelId': phone,
            'createdAt': now,
          },
      'file1': {
        'title': 'How to read a schematic (sample PDF)',
        'kind': 'pdf',
        'url': 'asset:sample.pdf',
        'folderId': 'f1',
        'createdAt': now,
      },
      'file2': {
        'title': 'Sample schematic',
        'section': 'Schematic diagram',
        'kind': 'pdf',
        'url': 'asset:sample.pdf',
        'modelId': 'm1',
        'createdAt': now,
      },
      'file3': {
        'title': 'Using a multimeter',
        'kind': 'text',
        'folderId': 'f1',
        'createdAt': now,
        'text': useMultimeter,
      },
      'file4': {
        'title': 'Phone does not charge',
        'kind': 'text',
        'folderId': 'f2',
        'createdAt': now,
        'text': notCharging,
      },
      'file5': {
        'title': 'Phone is dead',
        'kind': 'text',
        'folderId': 'f2',
        'createdAt': now,
        'text': deadPhone,
      },
      'file6': {
        'title': 'Short codes and meanings',
        'kind': 'text',
        'folderId': 'f3',
        'createdAt': now,
        'text':
            'VBAT = Battery voltage\n\nVBUS = 5V from the charger\n\nVPH_PWR = Main power line (Qualcomm)\n\nVSYS = Main power line (MediaTek)\n\nGND = Ground\n\nNC = Not connected\n\nTP = Test point\n\nLDO = Small voltage regulator\n\nBUCK = Step-down voltage regulator\n\nI2C = Data lines between chips (SDA and SCL)\n\nPWRKEY = Power button line',
      },
      'file7': {
        'title': 'EMMC or UFS: what is the difference?',
        'kind': 'text',
        'folderId': 'f4',
        'createdAt': now,
        'text':
            'Both store the phone software and the user\'s files.\n\nEMMC is older and slower. It is used in many low-cost phones.\n\nUFS is newer and faster. It is used in mid-range and expensive phones.\n\nYou cannot swap one for the other. The board supports only one type.\n\nAlways save the customer\'s data before you heat or remove the chip.',
      },
    },
    Col.parts: ordered({
      'display': {
        'name': 'Display',
        'icon': 'screen',
        'group': 'screen',
      },
      'dispframe': {
        'name': 'Display with Frame',
        'icon': 'frame',
        'group': 'screen',
      },
      'glass': {
        'name': 'Tempered/UV/Curve Glass',
        'icon': 'glass',
        'group': 'screen',
      },
      'touch': {
        'name': 'OCA Glass',
        'icon': 'touch',
        'group': 'screen',
      },
      'mainflex': {
        'name': 'Main / LCD / Charging Flex',
        'icon': 'flex',
        'group': 'flex',
      },
      'powerflex': {
        'name': 'Power / Volume Flex',
        'icon': 'power',
        'group': 'flex',
      },
      'finger': {
        'name': 'Fingerprint Flex',
        'icon': 'finger',
        'group': 'flex',
      },
      'frontcam': {
        'name': 'Front Cameras',
        'icon': 'camfront',
        'group': 'flex',
        'small': true,
      },
      'backcam': {
        'name': 'Back Cameras',
        'icon': 'camera',
        'group': 'flex',
        'small': true,
      },
      'backpanel': {
        'name': 'Back Panel',
        'icon': 'panel',
        'group': 'body',
      },
      'frame': {
        'name': 'Middle Frame',
        'icon': 'frame',
        'group': 'body',
      },
      'backcover': {
        'name': 'Back Covers',
        'icon': 'cover',
        'group': 'body',
      },
      'camglass': {
        'name': 'Camera Glass',
        'icon': 'lens',
        'group': 'body',
      },
      'charging': {
        'name': 'Charging Sub Board',
        'icon': 'charging',
        'group': 'other',
      },
      'sim': {
        'name': 'SIM Tray / Slot',
        'icon': 'sim',
        'group': 'other',
      },
      'battery': {
        'name': 'Battery',
        'icon': 'battery',
        'group': 'other',
      },
      'dispconn': {
        'name': 'Display Connector',
        'icon': 'connector',
        'group': 'other',
      },
      'speaker': {
        'name': 'Loud Speaker',
        'icon': 'speaker',
        'group': 'other',
      },
    }),
    Col.compat: {
      'c1': {
        'partId': 'display',
        'phones': [
          'Tecno Spark 7', 'Tecno KF6', 'Tecno Spark 6 Go', 'Tecno KE5',
          'Infinix Smart 5', 'Infinix X657', 'itel Vision 1 Pro', //
        ],
        'note': _sampleNote,
      },
      'c2': {
        'partId': 'display',
        'phones': [
          'itel A60', 'itel A60s', 'Infinix Smart 7', 'Tecno Spark 10',
          'Tecno Pop 7', 'Tecno Pop 7 Pro', //
        ],
        'note': _sampleNote,
      },
      'c5': {
        'partId': 'display',
        'phones': ['Redmi 9A', 'Redmi 9C', 'Poco C3'],
        'note': _sampleNote,
      },
      'c3': {
        'partId': 'glass',
        'phones': ['Tecno Spark 7', 'Tecno Spark 8', 'Infinix Smart 5'],
        'note': _sampleNote,
      },
      'c4': {
        'partId': 'battery',
        'phones': ['Tecno Spark 7', 'Tecno Spark 6 Go'],
        'note': _sampleNote,
      },
    },
    Col.ics: {
      'ic1': {
        'name': 'BQ25601',
        'function': 'Charging IC',
        'details': 'Battery charger made by Texas Instruments, up to 3A.',
        'similar': <String>[],
      },
      'ic2': {
        'name': 'PM8953',
        'function': 'Power IC',
        'details': 'Power management IC used with Snapdragon 625 (MSM8953).',
        'similar': <String>[],
      },
      'ic3': {
        'name': 'MT6357',
        'function': 'Power IC',
        'details': 'Power management IC used with MediaTek Helio P22 and P35.',
        'similar': <String>[],
      },
    },
    Col.products: ordered({
      'p1': {
        'name': 'Digital Multimeter',
        'price': 65000,
        'category': 'Tools',
        'icon': 'meter',
        'details': 'Checks voltage, shorts and broken lines.',
        'inStock': true,
      },
      'p2': {
        'name': 'Screwdriver Set',
        'price': 35000,
        'category': 'Tools',
        'icon': 'tools',
        'details': '24 bits for phones and laptops.',
        'inStock': true,
      },
      'p3': {
        'name': 'Hot Air Station',
        'price': 280000,
        'category': 'Machines',
        'icon': 'heat',
        'details': 'For removing and fitting ICs.',
        'inStock': true,
      },
      'p4': {
        'name': 'LCD Glue B-7000',
        'price': 12000,
        'category': 'Materials',
        'icon': 'glue',
        'details': '50 ml tube.',
        'inStock': false,
      },
    }),
    Col.services: ordered({
      's1': {
        'name': 'IMEI check',
        'price': 5000,
        'time': 'Same day',
        'details': 'Find out if a phone is blacklisted or on contract.',
      },
      's2': {
        'name': 'Network unlock',
        'price': 50000,
        'time': '1 to 3 days',
        'details':
            'Official carrier unlock. You need proof that you own the phone.',
      },
      's3': {
        'name': 'Remote software help',
        'price': 30000,
        'time': 'Same day',
        'details': 'We connect to your computer and help you flash a phone.',
      },
    }),
    Col.technicians: {
      't1': {
        'name': 'Demo Technician',
        'skill': 'Board repair, IC change, screens',
        'location': 'Kampala',
        'phone': '',
        'status': 'approved',
        'createdAt': now,
      },
    },
    Col.orders: {},
    Col.requests: {},
    Col.notices: {
      'n1': {
        'title': 'Welcome to Repair Link',
        'body': 'Search for any phone from the Home page to see parts that fit.',
        'createdAt': now,
      },
    },
    Col.users: {},
  };
}

/// The part of [demoData] that is useful in a real, empty project: brands,
/// part types, folders, guides and settings. No sample prices, parts lists
/// or people.
Map<String, Map<String, Map<String, dynamic>>> starterData() {
  final all = demoData();
  all[Col.files]!.removeWhere((_, f) => f['kind'] != 'text');
  return {
    for (final c in [
      Col.settings, Col.banners, Col.brands, Col.models, Col.folders,
      Col.files, Col.parts, Col.ics, //
    ])
      c: all[c]!,
  };
}
