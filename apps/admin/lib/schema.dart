import 'package:material_ui/material_ui.dart';
import 'package:repair_core/repair_core.dart';

enum Kind { text, long, number, yesNo, image, file, color, icon, choice, ref, lines }

/// One input on an edit form.
class F {
  const F(this.key, this.label, this.kind,
      {this.need = false,
      this.hint = '',
      this.options = const {},
      this.ref = '',
      this.start});
  final String key;
  final String label;
  final Kind kind;
  final bool need;
  final String hint;

  /// Stored value -> label, for [Kind.choice].
  final Map<String, String> options;

  /// Collection to pick from, for [Kind.ref].
  final String ref;
  final Object? start;
}

/// Describes a kind of content the admin can add, change and delete.
class Section {
  const Section(this.col, this.title, this.one, this.icon, this.fields,
      {this.titleKey = 'name', this.subKeys = const [], this.newest = false});
  final String col;
  final String title;
  final String one;
  final IconData icon;
  final List<F> fields;
  final String titleKey;
  final List<String> subKeys;

  /// Newest first instead of by the "position" number.
  final bool newest;
}

const _order = F('order', 'Position in the list (1 is first)', Kind.number);

const sections = [
  Section(Col.compat, 'Parts lists', 'group', Icons.checklist_rounded, [
    F('partId', 'Part', Kind.ref, ref: Col.parts, need: true),
    F('phones', 'Phones that use the same part', Kind.lines,
        need: true, hint: 'One phone on each line'),
    F('brandId', 'Also show under this brand (optional)', Kind.ref,
        ref: Col.brands),
    F('note', 'Note', Kind.long),
  ], titleKey: 'phones', subKeys: ['partId', 'brandId']),
  Section(Col.files, 'Files & guides', 'file', Icons.description_rounded, [
    F('title', 'Title', Kind.text, need: true),
    F('kind', 'Type', Kind.choice, start: 'pdf', options: {
      'pdf': 'PDF',
      'image': 'Picture',
      'video': 'Video link',
      'text': 'Written guide',
      'link': 'Web link',
    }),
    F('url', 'File or link', Kind.file,
        hint: 'Paste a Google Drive, YouTube or web link'),
    F('text', 'Guide text', Kind.long, hint: 'Only for a written guide'),
    F('modelId', 'Show under this phone', Kind.ref, ref: Col.models),
    F('section', 'Section on the phone page', Kind.choice,
        start: 'Hardware solution', options: {
          'Hardware solution': 'Hardware solution',
          'Schematic diagram': 'Schematic diagram',
          'Board layout': 'Board layout',
          'Common faults': 'Common faults',
          'Software': 'Software',
        }),
    F('folderId', 'Or show in this folder', Kind.ref, ref: Col.folders),
  ], titleKey: 'title', subKeys: ['modelId', 'section', 'folderId'], newest: true),
  Section(Col.models, 'Phones', 'phone', Icons.smartphone_rounded, [
    F('brandId', 'Brand', Kind.ref, ref: Col.brands, need: true),
    F('name', 'Phone name', Kind.text, need: true),
    F('code', 'Model code', Kind.text, hint: 'For example KF6'),
  ], subKeys: ['code', 'brandId']),
  Section(Col.brands, 'Brands', 'brand', Icons.sell_rounded, [
    F('name', 'Name', Kind.text, need: true),
    F('color', 'Colour', Kind.color, start: '1565D8'),
    F('logo', 'Logo (optional)', Kind.image),
    F('aliases', 'Other names (optional)', Kind.lines,
        hint: 'One on each line, like Redmi and Poco.\n'
            'Lists with these names show under this brand.'),
    F('codes', 'Secret codes (optional)', Kind.lines,
        hint: 'One on each line: code = what it does\n'
            '*#06# = Shows the IMEI number'),
    _order,
  ]),
  Section(Col.parts, 'Part types', 'part', Icons.category_rounded, [
    F('name', 'Name', Kind.text, need: true),
    F('group', 'Group on the Parts page', Kind.choice,
        start: 'other', options: partGroups),
    F('icon', 'Icon', Kind.icon, start: 'screen'),
    F('small', 'Show as a small button', Kind.yesNo, start: false),
    _order,
  ]),
  Section(Col.folders, 'Folders', 'folder', Icons.folder_rounded, [
    F('name', 'Name', Kind.text, need: true),
    F('parentId', 'Inside another folder (optional)', Kind.ref,
        ref: Col.folders),
    _order,
  ]),
  Section(Col.ics, 'ICs', 'IC', Icons.memory_rounded, [
    F('name', 'IC number', Kind.text, need: true),
    F('function', 'What it does', Kind.text, need: true),
    F('details', 'Details', Kind.long),
    F('similar', 'Can be replaced with', Kind.lines, hint: 'One on each line'),
    F('phones', 'Phones that use it', Kind.lines, hint: 'One on each line'),
    F('image', 'Photo', Kind.image),
  ], subKeys: ['function']),
  Section(Col.banners, 'Banners', 'banner', Icons.view_carousel_rounded, [
    F('title', 'Title', Kind.text, need: true),
    F('subtitle', 'Small text', Kind.text),
    F('image', 'Picture (replaces the text)', Kind.image),
    F('color', 'Colour', Kind.color, start: '1565D8'),
    F('icon', 'Icon', Kind.icon, start: 'screen'),
    F('link', 'Open this link when tapped', Kind.text, hint: 'https://'),
    F('active', 'Show it in the app', Kind.yesNo, start: true),
    _order,
  ], titleKey: 'title', subKeys: ['subtitle']),
  Section(Col.products, 'Shop products', 'product', Icons.shopping_bag_rounded, [
    F('name', 'Name', Kind.text, need: true),
    F('price', 'Price', Kind.number, need: true),
    F('category', 'Category', Kind.text, hint: 'For example Tools'),
    F('image', 'Photo', Kind.image),
    F('icon', 'Icon when there is no photo', Kind.icon, start: 'box'),
    F('details', 'Details', Kind.long),
    F('inStock', 'In stock', Kind.yesNo, start: true),
    _order,
  ], subKeys: ['price', 'category']),
  Section(Col.services, 'Services', 'service',
      Icons.miscellaneous_services_rounded, [
    F('name', 'Name', Kind.text, need: true),
    F('price', 'Price', Kind.number, need: true),
    F('time', 'How long it takes', Kind.text),
    F('details', 'Details', Kind.long),
    _order,
  ], subKeys: ['price', 'time']),
  Section(Col.notices, 'Notifications', 'notification',
      Icons.notifications_rounded, [
    F('title', 'Title', Kind.text, need: true),
    F('body', 'Message', Kind.long, need: true),
  ], titleKey: 'title', subKeys: ['body'], newest: true),
];

const settingsSection =
    Section(Col.settings, 'Settings', 'settings', Icons.settings_rounded, [
  F('announcement', 'Message on the Home page', Kind.long),
  F('whatsapp', 'WhatsApp number for help', Kind.text,
      hint: 'With country code, like 256700000000'),
  F('whatsappChannel', 'WhatsApp channel link', Kind.text,
      hint: 'https://whatsapp.com/channel/...'),
  F('telegram', 'Telegram name or link for help', Kind.text,
      hint: '@repairlink'),
  F('appLink', 'Play Store link of the app', Kind.text,
      hint: 'Used by Rate App and Share App'),
  F('comingSoon', 'Coming soon card on the Home page', Kind.text,
      hint: 'Leave empty to hide it', start: comingSoonText),
  F('terms', 'Terms and conditions (empty = built-in text)', Kind.long),
  F('privacy', 'Privacy policy (empty = built-in text)', Kind.long),
  F('currency', 'Currency', Kind.text, need: true, start: 'UGX'),
  F('paymentNote', 'How customers pay', Kind.long),
  F('adsOn', 'Show ads', Kind.yesNo, start: true),
  F('adMinutes', 'Minutes between full-screen ads', Kind.number, start: 3),
]);
