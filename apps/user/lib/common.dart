import 'package:material_ui/material_ui.dart';
import 'package:repair_core/repair_core.dart';

import 'account.dart';
import 'ads.dart';
import 'store.dart';

Future<T?> go<T>(BuildContext context, Widget page) =>
    Navigator.push<T>(context, MaterialPageRoute(builder: (_) => page));

/// Returns the logged-in user, asking them to log in first when needed.
Future<AppUser?> requireUser(BuildContext context) async {
  if (backend.user.value == null) await go<void>(context, const LoginScreen());
  final u = backend.user.value;
  if (u != null && u.blocked) {
    if (context.mounted) {
      toast(context, 'Your account is blocked. Please contact support.');
    }
    return null;
  }
  return u;
}

/// Room for the floating menu at the end of a page (0 on other pages).
double menuRoom(BuildContext context) => MediaQuery.paddingOf(context).bottom;

/// Icon on a soft coloured square.
class IconBox extends StatelessWidget {
  const IconBox(
    this.icon, {
    super.key,
    this.size = 48,
    this.color = Brand.main,
  });
  final IconData icon;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: color.withValues(alpha: .1),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Icon(icon, color: color, size: size * .56),
  );
}

/// A line in a card that holds several of them.
class ListRow extends StatelessWidget {
  const ListRow({
    super.key,
    required this.icon,
    required this.text,
    required this.onTap,
  });
  final Widget icon;
  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(18, 9, 12, 9),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 36),
        child: Row(
          children: [
            icon,
            const SizedBox(width: 18),
            Expanded(
              child: Text(
                text,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: Brand.grey),
          ],
        ),
      ),
    ),
  );
}

/// Title above a group on a page.
class Heading extends StatelessWidget {
  const Heading(
    this.text, {
    super.key,
    this.top = 26,
    this.action,
    this.onAction,
  });
  final String text;
  final double top;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: top, bottom: 12),
    child: Row(
      children: [
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
          ),
        ),
        if (action != null)
          TextButton(
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 32),
              padding: const EdgeInsets.symmetric(horizontal: 10),
            ),
            onPressed: onAction,
            child: Text(
              action!,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
          ),
      ],
    ),
  );
}

/// Small wide cards with an icon, two in a row (one when the letters are
/// large, more on a tablet).
class TileGrid extends StatelessWidget {
  const TileGrid(this.items, {super.key});
  final List<(IconData, String, VoidCallback)> items;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final letters = MediaQuery.textScalerOf(context).scale(1);
      final cols = (box.maxWidth / (150 * letters)).floor().clamp(1, 4);
      final w = (box.maxWidth - 10 * (cols - 1)) / cols;
      return Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (final (i, item) in items.indexed)
            SizedBox(
              width: w,
              child: TapCard(
                padding: const EdgeInsets.fromLTRB(9, 10, 6, 10),
                onTap: item.$3,
                child: Row(
                  children: [
                    IconBox(item.$1, size: 36, color: Brand.three[i % 3]),
                    const SizedBox(width: 9),
                    Expanded(
                      child: SizedBox(
                        height: 50 * letters,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            item.$2,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              height: 1.25,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      );
    },
  );
}

class SearchField extends StatefulWidget {
  const SearchField({
    super.key,
    required this.hint,
    required this.onChanged,
    this.initial = '',
    this.autofocus = false,
  });
  final String hint;
  final String initial;
  final bool autofocus;
  final ValueChanged<String> onChanged;

  @override
  State<SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<SearchField> {
  late final _c = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
    child: TextField(
      controller: _c,
      autofocus: widget.autofocus,
      textInputAction: TextInputAction.search,
      style: const TextStyle(fontSize: 17),
      onChanged: (v) {
        setState(() {});
        widget.onChanged(v);
      },
      decoration: InputDecoration(
        hintText: widget.hint,
        prefixIcon: const Icon(Icons.search_rounded, color: Brand.main),
        suffixIcon: _c.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Clear',
                icon: const Icon(Icons.close_rounded),
                onPressed: () {
                  _c.clear();
                  setState(() {});
                  widget.onChanged('');
                },
              ),
      ),
    ),
  );
}

class SaveButton extends StatelessWidget {
  const SaveButton(this.col, this.id, {super.key});
  final String col;
  final String id;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      final on = store.isSaved(col, id);
      return IconButton(
        tooltip: on ? 'Remove from saved' : 'Save',
        icon: Icon(
          on ? Icons.favorite_rounded : Icons.favorite_border,
          color: on ? Brand.red : Brand.grey,
        ),
        onPressed: () => store.toggleSaved(col, id),
      );
    },
  );
}

/// Opens a guide, PDF, picture or video, and sometimes an ad after it.
Future<void> showFile(
  BuildContext context,
  Doc file, {
  String where = '',
}) async {
  await openFile(context, file, where: where);
  Ads.maybeFullScreen();
}

/// A row that opens a guide, PDF, picture or video.
class FileTile extends StatelessWidget {
  const FileTile(this.file, {super.key});
  final Doc file;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: TapCard(
      padding: const EdgeInsets.fromLTRB(14, 6, 4, 6),
      onTap: () => showFile(context, file),
      child: Row(
        children: [
          Icon(topicIcon(file), color: Brand.main, size: 28),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              file.s('title'),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
            ),
          ),
          SaveButton(Col.files, file.id),
        ],
      ),
    ),
  );
}

/// Cards side by side: two on a phone, more on a tablet, one when the letters
/// are very large. Rows are built as they scroll into view.
class CardGrid extends StatelessWidget {
  const CardGrid({
    super.key,
    required this.count,
    required this.card,
    this.top = const [],
    this.whole = true,
  });
  final int count;
  final Widget Function(int i) card;

  /// Shown above the cards.
  final List<Widget> top;

  /// True for a page that scrolls, false inside another scrolling page.
  final bool whole;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final letters = MediaQuery.textScalerOf(context).scale(1);
      final cols = (box.maxWidth / (155 * letters)).floor().clamp(1, 4);
      final rows = (count / cols).ceil();
      Widget row(int r) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var c = 0; c < cols; c++) ...[
                if (c > 0) const SizedBox(width: 12),
                Expanded(
                  child: r * cols + c < count
                      ? card(r * cols + c)
                      : const SizedBox(),
                ),
              ],
            ],
          ),
        ),
      );
      if (!whole) {
        return Column(children: [for (var r = 0; r < rows; r++) row(r)]);
      }
      return ListView.builder(
        padding: EdgeInsets.fromLTRB(16, 8, 16, 24 + menuRoom(context)),
        itemCount: top.length + rows,
        itemBuilder: (_, i) => i < top.length ? top[i] : row(i - top.length),
      );
    },
  );
}

/// A brand to choose: its logo tile with a count below.
class LogoCard extends StatelessWidget {
  const LogoCard({
    super.key,
    required this.logo,
    required this.sub,
    required this.onTap,
  });
  final BrandLogo logo;
  final String sub;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => TapCard(
    padding: const EdgeInsets.all(10),
    onTap: onTap,
    child: Column(
      children: [
        logo,
        const SizedBox(height: 8),
        Text(sub, style: const TextStyle(fontSize: 14, color: Brand.grey)),
      ],
    ),
  );
}

/// The card used on every step: picture on top, name, small line below.
class StepCard extends StatelessWidget {
  const StepCard({
    super.key,
    required this.picture,
    required this.title,
    this.sub = '',
    this.corner,
    required this.onTap,
  });
  final Widget picture;
  final String title;
  final String sub;
  final Widget? corner;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => TapCard(
    padding: EdgeInsets.zero,
    onTap: onTap,
    child: Stack(
      children: [
        Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              picture,
              const SizedBox(height: 12),
              Text(
                title,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 16,
                  height: 1.25,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (sub.isNotEmpty) ...[
                const SizedBox(height: 3),
                Text(
                  sub,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13.5, color: Brand.grey),
                ),
              ],
            ],
          ),
        ),
        if (corner != null) Positioned(top: 2, right: 2, child: corner!),
      ],
    ),
  );
}

/// "1 file", "2 files"
String countOf(int n, String one) => '$n $one${n == 1 ? '' : 's'}';

/// Call and WhatsApp buttons. Shows nothing when there is no phone number.
class ContactButtons extends StatelessWidget {
  const ContactButtons({super.key, required this.phone, required this.text});
  final String phone;
  final String text;

  @override
  Widget build(BuildContext context) {
    if (phone.trim().isEmpty) {
      return const Text(
        'No phone number was given.',
        style: TextStyle(fontSize: 15, color: Brand.grey),
      );
    }
    return Row(
      children: [
        Expanded(
          child: FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: Brand.whatsapp),
            onPressed: () => openWhatsApp(context, phone: phone, text: text),
            icon: const Icon(Icons.chat_rounded),
            label: const Text('WhatsApp'),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () => openLink(
              context,
              'tel:${phone.replaceAll(RegExp(r'[^\d+]'), '')}',
            ),
            icon: const Icon(Icons.call_rounded),
            label: const Text('Call'),
          ),
        ),
      ],
    );
  }
}
