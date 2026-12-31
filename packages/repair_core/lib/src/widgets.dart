import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:url_launcher/url_launcher.dart';

import 'backend.dart';
import 'compat.dart';
import 'theme.dart';

/// Icons an admin can pick by name.
const appIcons = <String, IconData>{
  'screen': Icons.smartphone_rounded,
  'glass': Icons.shield_outlined,
  'touch': Icons.touch_app_outlined,
  'connector': Icons.cable_rounded,
  'battery': Icons.battery_charging_full_rounded,
  'frame': Icons.crop_portrait_rounded,
  'cover': Icons.phone_android_rounded,
  'power': Icons.power_settings_new_rounded,
  'charging': Icons.bolt_rounded,
  'sim': Icons.sim_card_outlined,
  'camera': Icons.camera_alt_outlined,
  'speaker': Icons.volume_up_outlined,
  'panel': Icons.stay_current_portrait_rounded,
  'flex': Icons.route_rounded,
  'finger': Icons.fingerprint_rounded,
  'chip': Icons.memory_rounded,
  'cart': Icons.shopping_cart_outlined,
  'sell': Icons.sell_outlined,
  'dial': Icons.dialpad_rounded,
  'tools': Icons.handyman_outlined,
  'meter': Icons.speed_rounded,
  'heat': Icons.local_fire_department_outlined,
  'glue': Icons.water_drop_outlined,
  'box': Icons.inventory_2_outlined,
  'camfront': Icons.camera_front_outlined,
  'lens': Icons.lens_outlined,
  'tip': Icons.lightbulb_outline_rounded,
  'letters': Icons.sort_by_alpha_rounded,
  'multi': Icons.electrical_services_rounded,
  'video': Icons.play_circle_outline_rounded,
  'book': Icons.menu_book_rounded,
};

/// What the files of a phone are sorted into, with an icon name.
const fileSections = <String, String>{
  'Hardware solution': 'tools',
  'Schematic diagram': 'flex',
  'Board layout': 'chip',
  'Common faults': 'heat',
  'Software': 'power',
};

/// Section of files that were not put in one.
const otherFiles = 'Other files';

String sectionOf(Doc file) => file.s('section', otherFiles).trim().isEmpty
    ? otherFiles
    : file.s('section', otherFiles).trim();

const _topicIcons = <(String, IconData)>[
  ('camera|cam |lens', Icons.camera_alt_outlined),
  ('biometric|face|finger|touch id', Icons.fingerprint_rounded),
  ('charg|usb|type c', Icons.bolt_rounded),
  ('batt', Icons.battery_charging_full_rounded),
  ('light|flash|torch', Icons.light_mode_outlined),
  ('lcd|display|screen|oled', Icons.smartphone_rounded),
  ('touch', Icons.touch_app_outlined),
  ('mic|spk|speaker|ear|audio|sound|ring', Icons.volume_up_outlined),
  ('sim', Icons.sim_card_outlined),
  ('wifi|wi-fi|bluetooth', Icons.wifi_rounded),
  ('network|signal|antenna|baseband', Icons.signal_cellular_alt_rounded),
  ('power|volume|button|key', Icons.power_settings_new_rounded),
  ('lidar|sensor|proximity', Icons.sensors_rounded),
  ('component|ic |chip|cpu', Icons.memory_rounded),
];

/// A picture that fits the title, so a row of diagrams is easy to tell apart.
IconData topicIcon(Doc file) {
  final kind = file.s('kind');
  if (kind == 'video' || kind == 'text' || kind == 'link') {
    return fileIcon(kind);
  }
  final t = '${file.s('title').toLowerCase()} ';
  for (final (words, icon) in _topicIcons) {
    if (RegExp('\\b($words)').hasMatch(t)) return icon;
  }
  return fileIcon(kind);
}

String kindName(String kind) => switch (kind) {
  'pdf' => 'PDF',
  'image' => 'Picture',
  'video' => 'Video',
  'link' => 'Web page',
  _ => 'Guide',
};

/// Page title with a small line below that says where you are.
class PageTitle extends StatelessWidget {
  const PageTitle(this.title, {super.key, this.sub = ''});
  final String title;
  final String sub;

  @override
  Widget build(BuildContext context) => sub.isEmpty
      ? Text(title)
      : Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textScaler: MediaQuery.textScalerOf(context)
                  .clamp(maxScaleFactor: 1.2),
              style: const TextStyle(fontSize: 18, height: 1.25),
            ),
            Text(
              sub,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textScaler: MediaQuery.textScalerOf(context)
                  .clamp(maxScaleFactor: 1.2),
              style: const TextStyle(
                fontSize: 13.5,
                height: 1.3,
                fontWeight: FontWeight.w400,
                color: Brand.grey,
              ),
            ),
          ],
        );
}

IconData iconOf(String name) => appIcons[name] ?? Icons.inventory_2_outlined;

Color colorOf(String hex, [Color fallback = Brand.main]) {
  final v = int.tryParse(hex.replaceFirst('#', ''), radix: 16);
  return v == null || hex.replaceFirst('#', '').length != 6
      ? fallback
      : Color(0xFF000000 | v);
}

/// Black or white, whichever is easier to read on [c].
Color textOn(Color c) => c.computeLuminance() > 0.4 ? Brand.ink : Colors.white;

Uint8List? _dataBytes(String url) {
  try {
    return base64Decode(url.substring(url.indexOf(',') + 1));
  } on FormatException {
    return null;
  }
}

/// Shows a picture from a link or an upload, or [icon] when there is none.
class AppImage extends StatelessWidget {
  const AppImage(
    this.url, {
    super.key,
    this.icon = Icons.image_outlined,
    this.fit = BoxFit.cover,
  });

  final String url;
  final IconData icon;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final empty = ColoredBox(
      color: Brand.tint,
      child: Center(child: Icon(icon, color: Brand.main, size: 36)),
    );
    if (url.isEmpty) return empty;
    if (url.startsWith('data:')) {
      final bytes = _dataBytes(url);
      return bytes == null
          ? empty
          : Image.memory(
              bytes,
              fit: fit,
              gaplessPlayback: true,
              errorBuilder: (_, _, _) => empty,
            );
    }
    return CachedNetworkImage(
      imageUrl: directLink(url),
      fit: fit,
      placeholder: (_, _) => const ColoredBox(color: Brand.paper),
      errorWidget: (_, _, _) => empty,
    );
  }
}

/// Logos that come with the app. True when the name must be written next to it.
const _logos = <String, bool>{
  'apple': true,
  'asus': false,
  'google': true,
  'honor': false,
  'htc': false,
  'huawei': true,
  'lenovo': false,
  'lg': false,
  'mediatek': false,
  'meizu': true,
  'motorola': true,
  'nokia': false,
  'oneplus': true,
  'oppo': false,
  'qualcomm': true,
  'samsung': false,
  'sony': false,
  'vivo': false,
  'xiaomi': true,
};

/// A brand on a tile in its own colour: the logo the admin uploaded, the one
/// that comes with the app, or else the name.
class BrandLogo extends StatelessWidget {
  const BrandLogo(
      {super.key,
      required this.name,
      required this.color,
      this.logo = '',
      this.width = 104,
      this.height = 46});

  BrandLogo.of(Doc brand, {super.key, this.width = 104, this.height = 46})
      : name = brand.s('name'),
        color = brand.s('color'),
        logo = brand.s('logo');

  final String name;
  final String color;
  final String logo;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final back = colorOf(color);
    final ink = textOn(back);
    final key = compact(name);
    final withName = _logos[key];
    final label = Text(name,
        maxLines: 1,
        style: TextStyle(
            color: ink, fontSize: 19, height: 1.2, fontWeight: FontWeight.w700));
    return Ink(
      width: width,
      height: height,
      padding: logo.isEmpty
          ? const EdgeInsets.symmetric(horizontal: 12, vertical: 10)
          : const EdgeInsets.all(4),
      decoration: BoxDecoration(
          color: logo.isEmpty ? back : Colors.white,
          border: logo.isEmpty ? null : Border.all(color: Brand.line),
          borderRadius: BorderRadius.circular(12)),
      child: logo.isNotEmpty
          ? Semantics(
              label: name,
              child: SizedBox.expand(
                  child: AppImage(logo, fit: BoxFit.contain)))
          // Part of a picture, so it ignores the text size setting.
          : MediaQuery.withNoTextScaling(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  if (withName != null)
                    ConstrainedBox(
                      constraints: BoxConstraints(
                          maxHeight: withName ? 27 : 24, maxWidth: 92),
                      child: Image.asset('assets/brands/$key.png',
                          package: 'repair_core',
                          color: ink,
                          excludeFromSemantics: withName,
                          semanticLabel: withName ? null : name),
                    ),
                  if (withName ?? false) const SizedBox(width: 8),
                  if (withName ?? true) label,
                ]),
              ),
            ),
    );
  }
}

/// Listens to a collection and handles loading, errors and re-subscribing.
class Watch extends StatefulWidget {
  const Watch(
    this.col, {
    super.key,
    this.field,
    this.equals,
    required this.builder,
  });

  final String col;
  final String? field;
  final Object? equals;
  final Widget Function(BuildContext context, List<Doc> docs) builder;

  @override
  State<Watch> createState() => _WatchState();
}

class _WatchState extends State<Watch> {
  late Stream<List<Doc>> _stream = _open();

  Stream<List<Doc>> _open() =>
      backend.watch(widget.col, field: widget.field, equals: widget.equals);

  @override
  void didUpdateWidget(Watch old) {
    super.didUpdateWidget(old);
    if (old.col != widget.col ||
        old.field != widget.field ||
        old.equals != widget.equals) {
      _stream = _open();
    }
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<List<Doc>>(
    stream: _stream,
    builder: (context, snap) {
      if (snap.hasError) {
        return EmptyState(
          icon: Icons.wifi_off_rounded,
          title: 'Could not load this',
          text: 'Check your internet, then try again.',
          action: 'Try again',
          onAction: () => setState(() => _stream = _open()),
        );
      }
      final docs = snap.data;
      if (docs == null) {
        return const Padding(
          padding: EdgeInsets.all(28),
          child: Center(child: CircularProgressIndicator()),
        );
      }
      return widget.builder(context, docs);
    },
  );
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.text = '',
    this.action,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String text;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 52, color: Brand.main),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
          if (text.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              text,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 15, color: Brand.grey),
            ),
          ],
          if (action != null) ...[
            const SizedBox(height: 18),
            FilledButton(onPressed: onAction, child: Text(action!)),
          ],
        ],
      ),
    ),
  );
}

/// White rounded card that reacts to taps.
class TapCard extends StatelessWidget {
  const TapCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(14),
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: const BorderSide(color: Brand.line),
    ),
    child: InkWell(
      onTap: onTap,
      child: Padding(padding: padding, child: child),
    ),
  );
}

class StatusChip extends StatelessWidget {
  const StatusChip(this.status, {super.key});
  final String status;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      'pending' => ('Waiting for approval', const Color(0xFF8A5300)),
      'approved' => ('Live', Brand.green),
      'rejected' => ('Not approved', const Color(0xFFB3261E)),
      'new' => ('New', const Color(0xFF8A5300)),
      'confirmed' => ('Confirmed', const Color(0xFF0B4FA8)),
      'sent' => ('On the way', const Color(0xFF0B4FA8)),
      'done' => ('Done', Brand.green),
      'cancelled' => ('Cancelled', const Color(0xFFB3261E)),
      _ => (status, Brand.grey),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

void toast(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

/// Runs [work], shows any problem in plain words, and says if it worked.
Future<bool> attempt(
  BuildContext context,
  Future<void> Function() work, {
  String? done,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  void say(String text) => messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
  try {
    await work();
    if (done != null) say(done);
    return true;
  } on FriendlyError catch (e) {
    say(e.message);
  } catch (e) {
    debugPrint('attempt failed: $e');
    say('Something went wrong. Please try again.');
  }
  return false;
}

Future<bool> confirm(
  BuildContext context,
  String title, {
  String text = '',
  required String yes,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title),
        content: text.isEmpty ? null : Text(text),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(yes),
          ),
        ],
      ),
    ) ??
    false;

/// Button that shows progress and cannot be pressed twice.
class BusyButton extends StatefulWidget {
  const BusyButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
  });
  final String label;
  final IconData? icon;
  final Future<void> Function()? onPressed;

  @override
  State<BusyButton> createState() => _BusyButtonState();
}

class _BusyButtonState extends State<BusyButton> {
  bool _busy = false;

  Future<void> _go() async {
    setState(() => _busy = true);
    try {
      await widget.onPressed!();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: FilledButton(
      onPressed: _busy || widget.onPressed == null ? null : _go,
      child: _busy
          ? const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 3),
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.icon != null) ...[
                  Icon(widget.icon),
                  const SizedBox(width: 8),
                ],
                Flexible(child: Text(widget.label)),
              ],
            ),
    ),
  );
}

/// Lets the user choose a photo; [value] is the stored address.
class PhotoField extends StatefulWidget {
  const PhotoField({super.key, required this.value, required this.onChanged});
  final String value;
  final ValueChanged<String> onChanged;

  @override
  State<PhotoField> createState() => _PhotoFieldState();
}

class _PhotoFieldState extends State<PhotoField> {
  bool _busy = false;

  Future<void> _pick() async {
    await attempt(context, () async {
      final f = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1280,
        imageQuality: 72,
      );
      if (f == null) return;
      if (mounted) setState(() => _busy = true);
      widget.onChanged(await backend.upload(await f.readAsBytes(), f.name));
    });
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Choose a photo',
    child: InkWell(
      onTap: _busy ? null : _pick,
      borderRadius: BorderRadius.circular(16),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(
          height: 170,
          width: double.infinity,
          child: _busy
              ? const Center(child: CircularProgressIndicator())
              : widget.value.isNotEmpty
              ? AppImage(widget.value)
              : const ColoredBox(
                  color: Brand.tint,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.add_a_photo_outlined,
                        size: 40,
                        color: Brand.main,
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Tap to add a photo',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
        ),
      ),
    ),
  );
}

/// Asks for a PDF or picture, stores it and returns its address.
Future<String?> pickAndUploadFile() async {
  final f = await FilePicker.pickFile(
    type: FileType.custom,
    allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png', 'webp'],
  );
  if (f == null) return null;
  return backend.upload(await f.readAsBytes(), f.name);
}

/// Like [pickAndUploadFile] for many files. Hands over each one as soon as it
/// is stored, so nothing is lost if the internet stops half-way.
Future<void> pickAndUploadFiles({
  required void Function(int total) onChosen,
  required Future<void> Function(String name, String url) onStored,
}) async {
  final files = await FilePicker.pickFiles(
    type: FileType.custom,
    allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png', 'webp'],
  );
  onChosen(files.length);
  for (final f in files) {
    await onStored(f.name, await backend.upload(await f.readAsBytes(), f.name));
  }
}

Future<void> openLink(BuildContext context, String url) =>
    attempt(context, () async {
      final u = Uri.tryParse(url);
      if (u == null ||
          !const {'http', 'https', 'tel', 'mailto'}.contains(u.scheme) ||
          !await launchUrl(u, mode: LaunchMode.externalApplication)) {
        throw const FriendlyError('This link could not be opened.');
      }
    });

/// Opens WhatsApp. Without a [phone] the user picks who to send [text] to.
Future<void> openWhatsApp(
  BuildContext context, {
  String phone = '',
  String text = '',
}) {
  final digits = phone.replaceAll(RegExp(r'\D'), '');
  return openLink(
    context,
    Uri.https(
      'wa.me',
      '/$digits',
      text.isEmpty ? null : {'text': text},
    ).toString(),
  );
}

/// Opens a guide, PDF, picture, video or web page in the right viewer.
/// [where] says what it belongs to, such as the phone name.
Future<void> openFile(
  BuildContext context,
  Doc file, {
  String where = '',
}) async {
  final kind = file.s('kind');
  if (kind == 'video' || kind == 'link') {
    return openLink(context, file.s('url'));
  }
  await Navigator.push(
    context,
    MaterialPageRoute<void>(builder: (_) => FileScreen(file, where: where)),
  );
}

IconData fileIcon(String kind) => switch (kind) {
  'pdf' => Icons.picture_as_pdf_outlined,
  'image' => Icons.image_outlined,
  'video' => Icons.play_circle_outline_rounded,
  'link' => Icons.open_in_new_rounded,
  _ => Icons.article_outlined,
};

class FileScreen extends StatefulWidget {
  const FileScreen(this.file, {super.key, this.where = ''});
  final Doc file;
  final String where;

  @override
  State<FileScreen> createState() => _FileScreenState();
}

class _FileScreenState extends State<FileScreen> {
  static const _maxZoom = 12.0;
  final _pdf = PdfViewerController();
  final _picture = TransformationController();
  Size _area = Size.zero;

  @override
  void dispose() {
    _picture.dispose();
    super.dispose();
  }

  void _zoom(bool larger) {
    if (widget.file.s('kind') != 'image') {
      if (_pdf.isReady) larger ? _pdf.zoomUp() : _pdf.zoomDown();
      return;
    }
    final now = _picture.value.getMaxScaleOnAxis();
    final next = (larger ? now * 1.6 : now / 1.6).clamp(1.0, _maxZoom);
    if (next == 1) {
      _picture.value = Matrix4.identity();
      return;
    }
    // Keep the middle of the screen in the middle.
    final middle = _area.center(Offset.zero);
    final at = _picture.toScene(middle);
    _picture.value = Matrix4.identity()
      ..translateByDouble(
        (middle.dx - at.dx * next).clamp(_area.width * (1 - next), 0),
        (middle.dy - at.dy * next).clamp(_area.height * (1 - next), 0),
        0,
        1,
      )
      ..scaleByDouble(next, next, 1, 1);
  }

  @override
  Widget build(BuildContext context) {
    final file = widget.file;
    final url = file.s('url');
    final isText = file.s('kind') == 'text';
    final Widget body;
    if (isText) {
      body = SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
        child: SelectableText(
          file.s('text'),
          style: const TextStyle(fontSize: 17, height: 1.55),
        ),
      );
    } else if (url.isEmpty) {
      body = const EmptyState(
        icon: Icons.hourglass_empty_rounded,
        title: 'Not ready yet',
        text: 'This file has not been uploaded.',
      );
    } else if (file.s('kind') == 'image') {
      body = LayoutBuilder(
        builder: (_, box) {
          _area = box.biggest;
          return InteractiveViewer(
            transformationController: _picture,
            maxScale: _maxZoom,
            child: SizedBox.expand(child: AppImage(url, fit: BoxFit.contain)),
          );
        },
      );
    } else {
      final params = PdfViewerParams(
        backgroundColor: Brand.paper,
        errorBannerBuilder: (_, _, _, _) => EmptyState(
          icon: Icons.wifi_off_rounded,
          title: 'This file could not be opened',
          text: 'Check your internet, or open it in your browser.',
          action: url.startsWith('http') ? 'Open in browser' : null,
          onAction: () => openLink(context, url),
        ),
      );
      final bytes = url.startsWith('data:') ? _dataBytes(url) : null;
      body = url.startsWith('asset:')
          ? PdfViewer.asset(
              'packages/repair_core/assets/${url.substring(6)}',
              controller: _pdf,
              params: params,
            )
          : bytes != null
          ? PdfViewer.data(
              bytes,
              sourceName: file.id,
              controller: _pdf,
              params: params,
            )
          : PdfViewer.uri(
              Uri.parse(directLink(url)),
              controller: _pdf,
              params: params,
            );
    }
    return Scaffold(
      appBar: AppBar(title: PageTitle(file.s('title'), sub: widget.where)),
      body: body,
      bottomNavigationBar: isText || url.isEmpty
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _zoom(false),
                        icon: const Icon(Icons.zoom_out_rounded),
                        label: const Text('Smaller'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => _zoom(true),
                        icon: const Icon(Icons.zoom_in_rounded),
                        label: const Text('Bigger'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

String timeAgo(DateTime t) {
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 1) return 'Just now';
  if (d.inHours < 1) return '${d.inMinutes} min ago';
  if (d.inDays < 1) return '${d.inHours} h ago';
  if (d.inDays == 1) return 'Yesterday';
  if (d.inDays < 30) return '${d.inDays} days ago';
  return '${t.day}/${t.month}/${t.year}';
}
