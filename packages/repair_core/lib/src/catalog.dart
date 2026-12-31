import 'backend.dart';
import 'compat.dart';
import 'demo_data.dart';

/// The groups of the Parts page, in the order they are shown.
const partGroups = <String, String>{
  'screen': 'Screens and Glass (guards)',
  'flex': 'Flex and Sensors',
  'body': 'Body and Housing',
  'other': 'Others',
};

/// Names used by version 5 and older. Only these are renamed, never a name
/// that the admin typed.
const _oldPartNames = <String, String>{
  'display': 'Display / Combo',
  'glass': 'Tempered Glass',
  'touch': 'Touch / OCA Glass',
  'mainflex': 'Main Flex',
  'powerflex': 'Power / Volume',
  'charging': 'Charging Board',
  'backcover': 'Back Cover',
  'speaker': 'Loud speaker',
};

/// Raised when brands or part types are added to the starter data.
const catalogVersion = 2;

bool _upToDate(Doc settings) => settings.n('catalog') >= catalogVersion;

/// What must be written so that a project filled by an older version gets the
/// new brands, part types, names and groups. Collection -> id -> fields.
Map<String, Map<String, Map<String, dynamic>>> catalogChanges(
    {required List<Doc> brands, required List<Doc> parts}) {
  Map<String, Map<String, dynamic>> missing(String col, List<Doc> docs) {
    final names = {for (final d in docs) compact(d.s('name'))};
    final ids = {for (final d in docs) d.id};
    var last = docs.fold<num>(
        0, (m, d) => d.n('order') > m ? d.n('order') : m);
    return {
      for (final e in starterData()[col]!.entries)
        if (!ids.contains(e.key) && !names.contains(compact('${e.value['name']}')))
          e.key: {...e.value, 'order': ++last},
    };
  }

  final starter = starterData()[Col.parts]!;
  return {
    Col.brands: missing(Col.brands, brands),
    Col.parts: {
      ...missing(Col.parts, parts),
      for (final d in parts)
        if (starter[d.id] case final now?)
          if (d.s('group').isEmpty)
            d.id: {
              'group': now['group'],
              if (d.s('name') == _oldPartNames[d.id]) 'name': now['name'],
            },
    },
  };
}

List<Doc> _merge(List<Doc> docs, Map<String, Map<String, dynamic>> changes) {
  final left = {...changes};
  return [
    for (final d in docs) Doc(d.id, {...d.data, ...?left.remove(d.id)}),
    for (final e in left.entries) Doc(e.key, e.value),
  ]..sort(byOrder);
}

/// All brands to show. Until the admin has updated the project, the well-known
/// ones that are missing are added on the phone.
List<Doc> allBrands(List<Doc> docs, Doc settings) => _merge(
    docs,
    _upToDate(settings)
        ? const {}
        : catalogChanges(brands: docs, parts: const [])[Col.brands]!);

/// All part types to show, with the same rule as [allBrands].
List<Doc> allParts(List<Doc> docs, Doc settings) => _merge(
    docs,
    _upToDate(settings)
        ? const {}
        : catalogChanges(brands: const [], parts: docs)[Col.parts]!);
