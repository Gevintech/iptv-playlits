import 'package:material_ui/material_ui.dart';
import 'package:repair_core/repair_core.dart';

import 'common.dart';
import 'store.dart';

class MarketPage extends StatefulWidget {
  const MarketPage({super.key});

  @override
  State<MarketPage> createState() => _MarketPageState();
}

class _MarketPageState extends State<MarketPage> {
  String _q = '';

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Market'),
      actions: [
        TextButton(
          onPressed: () async {
            if (await requireUser(context) != null && context.mounted) {
              await go<void>(context, const MyListingsScreen());
            }
          },
          child: const Text(
            'My items',
            style: TextStyle(fontSize: 15, color: Brand.mainDark),
          ),
        ),
      ],
    ),
    floatingActionButton: Padding(
      padding: EdgeInsets.only(bottom: menuRoom(context)),
      child: FloatingActionButton.extended(
        heroTag: 'sell',
        backgroundColor: Brand.ink,
        foregroundColor: Colors.white,
        onPressed: () async {
          if (await requireUser(context) != null && context.mounted) {
            await go<void>(context, const SellScreen());
          }
        },
        icon: const Icon(Icons.add_rounded),
        label: const Text('Sell something', style: TextStyle(fontSize: 16)),
      ),
    ),
    body: Column(
      children: [
        SearchField(
          hint: 'What do you want to buy?',
          onChanged: (v) => setState(() => _q = v),
        ),
        Expanded(
          child: Watch(
            Col.listings,
            field: 'status',
            equals: 'approved',
            builder: (context, docs) {
              final found =
                  docs
                      .where(
                        (d) => phoneMatches(
                          '${d.s('title')} ${d.s('location')}',
                          _q,
                        ),
                      )
                      .toList()
                    ..sort(byNewest);
              if (found.isEmpty) {
                return EmptyState(
                  icon: Icons.storefront_outlined,
                  title: _q.isEmpty ? 'Nothing for sale yet' : 'Not found',
                  text: 'Tap "Sell something" to post the first item.',
                );
              }
              return ListView.builder(
                padding: EdgeInsets.fromLTRB(16, 4, 16, 90 + menuRoom(context)),
                itemCount: found.length,
                itemBuilder: (_, i) => ListingTile(found[i]),
              );
            },
          ),
        ),
      ],
    ),
  );
}

class ListingTile extends StatelessWidget {
  const ListingTile(this.item, {super.key, this.footer});
  final Doc item;
  final Widget? footer;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TapCard(
      padding: EdgeInsets.zero,
      onTap: () => go<void>(context, ListingScreen(item)),
      child: Column(
        children: [
          Row(
            children: [
              SizedBox(
                width: 112,
                height: 112,
                child: AppImage(item.s('image'), icon: Icons.sell_outlined),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.s('title'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      store.money(item.n('price')),
                      style: const TextStyle(
                        fontSize: 17,
                        color: Brand.mainDark,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '${item.s('location')} · ${timeAgo(item.created)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13.5, color: Brand.grey),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
            ],
          ),
          ?footer,
        ],
      ),
    ),
  );
}

class ListingScreen extends StatelessWidget {
  const ListingScreen(this.item, {super.key});
  final Doc item;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Item')),
    body: ListView(
      children: [
        SizedBox(
          height: 280,
          child: AppImage(item.s('image'), icon: Icons.sell_outlined),
        ),
        Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.s('title'),
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                store.money(item.n('price')),
                style: const TextStyle(
                  fontSize: 22,
                  color: Brand.mainDark,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                '${item.s('condition')} · ${item.s('location')}',
                style: const TextStyle(fontSize: 16),
              ),
              Text(
                'Seller: ${item.s('ownerName')}',
                style: const TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 14),
              Text(
                item.s('details'),
                style: const TextStyle(fontSize: 16, height: 1.5),
              ),
              const SizedBox(height: 22),
              ContactButtons(
                phone: item.s('phone'),
                text:
                    'Hello, is "${item.s('title')}" still available? '
                    'I saw it on Repair Link.',
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Brand.tint,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'Stay safe: meet in a public place, check the item, and only then pay.',
                  style: TextStyle(fontSize: 15),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class SellScreen extends StatefulWidget {
  const SellScreen({super.key});

  @override
  State<SellScreen> createState() => _SellScreenState();
}

class _SellScreenState extends State<SellScreen> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _price = TextEditingController();
  final _place = TextEditingController();
  final _details = TextEditingController();
  late final _phone = TextEditingController(
    text: backend.user.value?.phone ?? '',
  );
  String _photo = '';
  String _condition = 'Used';

  @override
  void dispose() {
    for (final c in [_title, _price, _place, _details, _phone]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _post() async {
    if (!_form.currentState!.validate()) return;
    final u = await requireUser(context);
    if (u == null || !mounted) return;
    // Off by default: an admin approves each item first.
    final live = store.settings.b('autoApprove');
    final ok = await attempt(
      context,
      () => backend.add(Col.listings, {
        'title': _title.text.trim(),
        'price': num.parse(_price.text.replaceAll(',', '')),
        'location': _place.text.trim(),
        'details': _details.text.trim(),
        'phone': _phone.text.trim(),
        'condition': _condition,
        'image': _photo,
        'ownerId': u.uid,
        'ownerName': u.name,
        'status': live ? 'approved' : 'pending',
        'createdAt': nowMs(),
      }),
      done: live
          ? 'Your item is now for sale!'
          : 'Sent! It will show after we check it.',
    );
    if (ok && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Sell something')),
    body: Form(
      key: _form,
      child: FormBody([
        PhotoField(value: _photo, onChanged: (v) => setState(() => _photo = v)),
        const SizedBox(height: 18),
        Field(_title, 'What are you selling?', max: 80),
        Field(
          _price,
          'Price (${store.settings.s('currency', 'UGX')})',
          number: true,
        ),
        const Text(
          'Condition',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        SegmentedButton<String>(
          segments: const [
            ButtonSegment(value: 'New', label: Text('New')),
            ButtonSegment(value: 'Used', label: Text('Used')),
            ButtonSegment(value: 'For parts', label: Text('For parts')),
          ],
          selected: {_condition},
          showSelectedIcon: false,
          onSelectionChanged: (s) => setState(() => _condition = s.first),
        ),
        const SizedBox(height: 18),
        Field(_place, 'Where are you? (town)', max: 60),
        Field(_phone, 'Your phone number', phone: true),
        Field(_details, 'More details', lines: 4, needed: false, max: 1000),
        BusyButton(label: 'Post my item', onPressed: _post),
      ]),
    ),
  );
}

/// Scrolls a form while keeping every box alive. A ListView would drop boxes
/// that are off the screen, and then they would not be checked.
class FormBody extends StatelessWidget {
  const FormBody(this.children, {super.key});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.all(20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );
}

/// Labelled text box with simple checks.
class Field extends StatefulWidget {
  const Field(
    this.controller,
    this.label, {
    super.key,
    this.number = false,
    this.phone = false,
    this.email = false,
    this.hidden = false,
    this.needed = true,
    this.lines = 1,
    this.max = 200,
    this.icon,
  });
  final TextEditingController controller;
  final String label;
  final bool number, phone, email, hidden, needed;
  final int lines, max;
  final IconData? icon;

  @override
  State<Field> createState() => _FieldState();
}

class _FieldState extends State<Field> {
  late bool _dots = widget.hidden;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.label,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        TextFormField(
          key: ValueKey(widget.label),
          controller: widget.controller,
          obscureText: _dots,
          decoration: InputDecoration(
            prefixIcon: widget.icon == null
                ? null
                : Icon(widget.icon, color: Brand.main),
            suffixIcon: !widget.hidden
                ? null
                : IconButton(
                    tooltip: _dots ? 'Show password' : 'Hide password',
                    onPressed: () => setState(() => _dots = !_dots),
                    icon: Icon(
                      _dots
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  ),
          ),
          maxLines: widget.lines,
          style: const TextStyle(fontSize: 16),
          keyboardType: widget.number
              ? TextInputType.number
              : widget.phone
              ? TextInputType.phone
              : widget.email
              ? TextInputType.emailAddress
              : null,
          validator: (v) {
            final t = (v ?? '').trim();
            if (t.isEmpty) return widget.needed ? 'Please fill this in' : null;
            if (t.length > widget.max) return 'This is too long';
            if (widget.number) {
              final n = num.tryParse(t.replaceAll(',', ''));
              if (n == null || n < 0) return 'Use numbers only';
            }
            if (widget.phone && t.replaceAll(RegExp(r'\D'), '').length < 9) {
              return 'Enter the full widget.phone widget.number';
            }
            if (widget.email && !RegExp(r'^\S+@\S+\.\S+$').hasMatch(t)) {
              return 'Enter a correct widget.email';
            }
            if (widget.hidden && t.length < 6) return 'Use 6 letters or more';
            return null;
          },
        ),
      ],
    ),
  );
}

class MyListingsScreen extends StatelessWidget {
  const MyListingsScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('My items')),
    body: Watch(
      Col.listings,
      field: 'ownerId',
      equals: backend.user.value?.uid ?? '-',
      builder: (context, docs) {
        if (docs.isEmpty) {
          return EmptyState(
            icon: Icons.sell_outlined,
            title: 'You have no items',
            action: 'Sell something',
            onAction: () => go<void>(context, const SellScreen()),
          );
        }
        docs.sort(byNewest);
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            for (final d in docs)
              ListingTile(
                d,
                footer: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
                  child: Row(
                    children: [
                      StatusChip(d.s('status')),
                      const Spacer(),
                      if (d.s('status') == 'approved')
                        TextButton(
                          onPressed: () => attempt(
                            context,
                            () => backend.set(Col.listings, d.id, {
                              'status': 'sold',
                            }),
                            done: 'Marked as sold',
                          ),
                          child: const Text('Mark sold'),
                        ),
                      IconButton(
                        tooltip: 'Delete',
                        icon: const Icon(Icons.delete_outline_rounded),
                        onPressed: () async {
                          if (await confirm(
                                context,
                                'Delete this item?',
                                yes: 'Delete',
                              ) &&
                              context.mounted) {
                            await attempt(
                              context,
                              () => backend.delete(Col.listings, d.id),
                              done: 'Deleted',
                            );
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    ),
  );
}
