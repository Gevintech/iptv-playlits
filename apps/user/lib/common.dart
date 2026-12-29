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

/// Icon on a soft orange square.
class IconBox extends StatelessWidget {
  const IconBox(this.icon, {super.key, this.size = 48});
  final IconData icon;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
            color: Brand.tint, borderRadius: BorderRadius.circular(12)),
        child: Icon(icon, color: Brand.main, size: size * .56),
      );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.action, this.onAction});
  final String text;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 26, 12, 10),
        child: Row(children: [
          Expanded(
            child: Text(text,
                style:
                    const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
          ),
          if (action != null)
            TextButton(
              onPressed: onAction,
              child: Text(action!,
                  style: const TextStyle(
                      fontSize: 15,
                      color: Brand.mainDark,
                      fontWeight: FontWeight.w600)),
            ),
        ]),
      );
}

class SearchField extends StatefulWidget {
  const SearchField(
      {super.key,
      required this.hint,
      required this.onChanged,
      this.initial = '',
      this.autofocus = false});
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
            icon: Icon(on ? Icons.favorite_rounded : Icons.favorite_border,
                color: on ? Brand.main : Brand.grey),
            onPressed: () => store.toggleSaved(col, id),
          );
        },
      );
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
          onTap: () async {
            await openFile(context, file);
            Ads.maybeFullScreen();
          },
          child: Row(children: [
            Icon(fileIcon(file.s('kind')), color: Brand.main, size: 28),
            const SizedBox(width: 14),
            Expanded(
                child: Text(file.s('title'),
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w500))),
            SaveButton(Col.files, file.id),
          ]),
        ),
      );
}

/// Call and WhatsApp buttons. Shows nothing when there is no phone number.
class ContactButtons extends StatelessWidget {
  const ContactButtons({super.key, required this.phone, required this.text});
  final String phone;
  final String text;

  @override
  Widget build(BuildContext context) {
    if (phone.trim().isEmpty) {
      return const Text('No phone number was given.',
          style: TextStyle(fontSize: 15, color: Brand.grey));
    }
    return Row(children: [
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
          onPressed: () => openLink(context,
              'tel:${phone.replaceAll(RegExp(r'[^\d+]'), '')}'),
          icon: const Icon(Icons.call_rounded),
          label: const Text('Call'),
        ),
      ),
    ]);
  }
}
