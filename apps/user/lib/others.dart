import 'package:material_ui/material_ui.dart';
import 'package:repair_core/repair_core.dart';

import 'account.dart';
import 'common.dart';
import 'home.dart';
import 'ics.dart';
import 'market.dart';
import 'shop.dart';
import 'store.dart';
import 'universal.dart';

typedef _Link = (IconData, String, void Function(BuildContext));

final List<_Link> _links = [
  (Icons.favorite_rounded, 'Saved', (c) => go<void>(c, const SavedScreen())),
  (
    Icons.receipt_long_rounded,
    'My orders',
    (c) async {
      if (await requireUser(c) != null && c.mounted) {
        await go<void>(c, const OrdersScreen());
      }
    }
  ),
  (
    Icons.miscellaneous_services_rounded,
    'Services',
    (c) => go<void>(c, const ServicesScreen())
  ),
  (
    Icons.engineering_rounded,
    'Technicians',
    (c) => go<void>(c, const TechniciansScreen())
  ),
  (
    Icons.add_comment_rounded,
    'Ask for an item',
    (c) => go<void>(c, const RequestScreen())
  ),
  (
    Icons.notifications_rounded,
    'Notifications',
    (c) => go<void>(c, const NoticesScreen())
  ),
  (Icons.person_rounded, 'My account', (c) => go<void>(c, const AccountScreen())),
  (Icons.support_agent_rounded, 'Get help', openSupport),
];

void openSupport(BuildContext context) {
  final phone = store.settings.s('whatsapp');
  if (phone.isEmpty) {
    go<void>(context, const RequestScreen());
  } else {
    openWhatsApp(context, phone: phone, text: 'Hello Repair Link, I need help.');
  }
}

class OthersPage extends StatelessWidget {
  const OthersPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Others')),
        body: GridView.builder(
          padding: const EdgeInsets.all(16),
          gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 220,
              mainAxisExtent:
                  84 + MediaQuery.textScalerOf(context).scale(34),
              crossAxisSpacing: 12,
              mainAxisSpacing: 12),
          itemCount: _links.length,
          itemBuilder: (context, i) => TapCard(
            onTap: () => _links[i].$3(context),
            child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(_links[i].$1, size: 36, color: Brand.orange),
                  const SizedBox(height: 10),
                  Text(_links[i].$2,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w600)),
                ]),
          ),
        ),
      );
}

class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key, required this.onTab});
  final ValueChanged<int> onTab;

  @override
  Widget build(BuildContext context) => Drawer(
        backgroundColor: Colors.white,
        child: ListView(padding: EdgeInsets.zero, children: [
          Container(
            color: Brand.orange,
            padding: EdgeInsets.fromLTRB(
                20, MediaQuery.paddingOf(context).top + 24, 20, 24),
            child: const Logo(),
          ),
          for (final l in _links)
            ListTile(
              minTileHeight: 56,
              leading: Icon(l.$1, color: Brand.orange),
              title: Text(l.$2, style: const TextStyle(fontSize: 16.5)),
              onTap: () {
                // Close the drawer, then open the page from the shell below it.
                final shell = Navigator.of(context).context;
                Navigator.pop(context);
                l.$3(shell);
              },
            ),
          if (backend.isDemo)
            const Padding(
              padding: EdgeInsets.all(20),
              child: Text(
                  'Demo mode: example content, saved on this phone only.',
                  style: TextStyle(fontSize: 14, color: Brand.grey)),
            ),
        ]),
      );
}

class NoticesScreen extends StatefulWidget {
  const NoticesScreen({super.key});

  @override
  State<NoticesScreen> createState() => _NoticesScreenState();
}

class _NoticesScreenState extends State<NoticesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance
        .addPostFrameCallback((_) => store.markNoticesSeen());
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Notifications')),
        body: Watch(Col.notices, builder: (context, docs) {
          if (docs.isEmpty) {
            return const EmptyState(
                icon: Icons.notifications_none_rounded,
                title: 'No notifications');
          }
          docs.sort(byNewest);
          return ListView(padding: const EdgeInsets.all(16), children: [
            for (final d in docs)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: TapCard(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(d.s('title'),
                            style: const TextStyle(
                                fontSize: 17, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 4),
                        Text(d.s('body'),
                            style: const TextStyle(fontSize: 15.5)),
                        const SizedBox(height: 6),
                        Text(timeAgo(d.created),
                            style: const TextStyle(
                                fontSize: 13.5, color: Brand.grey)),
                      ]),
                ),
              ),
          ]);
        }),
      );
}

class RequestScreen extends StatefulWidget {
  const RequestScreen({super.key, this.text = ''});
  final String text;

  @override
  State<RequestScreen> createState() => _RequestScreenState();
}

class _RequestScreenState extends State<RequestScreen> {
  final _form = GlobalKey<FormState>();
  late final _text = TextEditingController(text: widget.text.trim());

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!_form.currentState!.validate()) return;
    final u = await requireUser(context);
    if (u == null || !mounted) return;
    final ok = await attempt(
        context,
        () => backend.add(Col.requests, {
              'text': _text.text.trim(),
              'userId': u.uid,
              'name': u.name,
              'phone': u.phone,
              'status': 'new',
              'reply': '',
              'createdAt': nowMs(),
            }),
        done: 'Sent! Our answer will show on this page.');
    if (ok) {
      _text.clear();
      _form.currentState?.reset();
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Ask us')),
        body: Form(
          key: _form,
          child: FormBody([
            Field(_text, 'What are you looking for?', lines: 4, max: 1000),
            BusyButton(label: 'Send', onPressed: _send),
            ValueListenableBuilder(
              valueListenable: backend.user,
              builder: (_, u, _) => u == null
                  ? const SizedBox.shrink()
                  : Watch(Col.requests, field: 'userId', equals: u.uid,
                      builder: (context, docs) {
                      if (docs.isEmpty) return const SizedBox.shrink();
                      docs.sort(byNewest);
                      return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Padding(
                              padding: EdgeInsets.only(top: 30, bottom: 12),
                              child: Text('Your questions',
                                  style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700)),
                            ),
                            for (final d in docs)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: TapCard(
                                  child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        Text(d.s('text'),
                                            style: const TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w600)),
                                        const SizedBox(height: 6),
                                        Text(
                                            d.s('reply').isEmpty
                                                ? 'We are looking for it.'
                                                : 'Answer: ${d.s('reply')}',
                                            style:
                                                const TextStyle(fontSize: 15)),
                                      ]),
                                ),
                              ),
                          ]);
                    }),
            ),
          ]),
        ),
      );
}

class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('My orders')),
        body: Watch(Col.orders,
            field: 'userId', equals: backend.user.value?.uid ?? '-',
            builder: (context, docs) {
          if (docs.isEmpty) {
            return const EmptyState(
                icon: Icons.receipt_long_outlined,
                title: 'No orders yet',
                text: 'Things you order will show here.');
          }
          docs.sort(byNewest);
          return ListView(padding: const EdgeInsets.all(16), children: [
            for (final d in docs)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: TapCard(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          StatusChip(d.s('status')),
                          const Spacer(),
                          Text(timeAgo(d.created),
                              style: const TextStyle(
                                  fontSize: 14, color: Brand.grey)),
                        ]),
                        const SizedBox(height: 10),
                        for (final i in d.maps('items'))
                          Text('${i['qty']} × ${i['name']}',
                              style: const TextStyle(fontSize: 16)),
                        const SizedBox(height: 6),
                        Text(store.money(d.n('total')),
                            style: const TextStyle(
                                fontSize: 17, fontWeight: FontWeight.w700)),
                      ]),
                ),
              ),
          ]);
        }),
      );
}

class ServicesScreen extends StatelessWidget {
  const ServicesScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Services')),
        body: Watch(Col.services, builder: (context, docs) {
          if (docs.isEmpty) {
            return const EmptyState(
                icon: Icons.miscellaneous_services_rounded,
                title: 'No services yet');
          }
          docs.sort(byOrder);
          return ListView(padding: const EdgeInsets.all(16), children: [
            for (final d in docs)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: TapCard(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(d.s('name'),
                            style: const TextStyle(
                                fontSize: 18, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 4),
                        Text(d.s('details'),
                            style: const TextStyle(fontSize: 15.5)),
                        const SizedBox(height: 10),
                        Text(
                            '${store.money(d.n('price'))}   ·   ${d.s('time')}',
                            style: const TextStyle(
                                fontSize: 16,
                                color: Brand.orangeDark,
                                fontWeight: FontWeight.w600)),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: () async {
                            if (await requireUser(context) != null &&
                                context.mounted) {
                              await go<bool>(
                                  context,
                                  OrderScreen(type: 'service', items: [
                                    {
                                      'id': d.id,
                                      'name': d.s('name'),
                                      'price': d.n('price'),
                                      'qty': 1,
                                    },
                                  ]));
                            }
                          },
                          child: const Text('Ask for this'),
                        ),
                      ]),
                ),
              ),
          ]);
        }),
      );
}

class TechniciansScreen extends StatefulWidget {
  const TechniciansScreen({super.key});

  @override
  State<TechniciansScreen> createState() => _TechniciansScreenState();
}

class _TechniciansScreenState extends State<TechniciansScreen> {
  String _q = '';

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Technicians')),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: OutlinedButton(
              onPressed: () async {
                if (await requireUser(context) != null && context.mounted) {
                  await go<void>(context, const JoinScreen());
                }
              },
              child: const Text('I am a technician. Add me'),
            ),
          ),
        ),
        body: Column(children: [
          SearchField(
              hint: 'Town or type of repair',
              onChanged: (v) => setState(() => _q = v)),
          Expanded(
            child: Watch(Col.technicians, field: 'status', equals: 'approved',
                builder: (context, docs) {
              final found = docs
                  .where((d) => phoneMatches(
                      '${d.s('name')} ${d.s('location')} ${d.s('skill')}', _q))
                  .toList()
                ..sort((a, b) => a.s('name').compareTo(b.s('name')));
              if (found.isEmpty) {
                return const EmptyState(
                    icon: Icons.engineering_outlined,
                    title: 'No technician found');
              }
              return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  children: [
                    for (final d in found)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: TapCard(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(d.s('name'),
                                    style: const TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w700)),
                                Text(d.s('location'),
                                    style: const TextStyle(
                                        fontSize: 15, color: Brand.grey)),
                                const SizedBox(height: 6),
                                Text(d.s('skill'),
                                    style: const TextStyle(fontSize: 15.5)),
                                const SizedBox(height: 12),
                                ContactButtons(
                                    phone: d.s('phone'),
                                    text:
                                        'Hello, I found you on Repair Link.'),
                              ]),
                        ),
                      ),
                  ]);
            }),
          ),
        ]),
      );
}

class JoinScreen extends StatefulWidget {
  const JoinScreen({super.key});

  @override
  State<JoinScreen> createState() => _JoinScreenState();
}

class _JoinScreenState extends State<JoinScreen> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: backend.user.value?.name);
  late final _phone = TextEditingController(text: backend.user.value?.phone);
  final _place = TextEditingController();
  final _skill = TextEditingController();

  @override
  void dispose() {
    for (final c in [_name, _phone, _place, _skill]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _send() async {
    if (!_form.currentState!.validate()) return;
    final u = await requireUser(context);
    if (u == null || !mounted) return;
    final ok = await attempt(
        context,
        () => backend.set(Col.technicians, u.uid, {
              'name': _name.text.trim(),
              'phone': _phone.text.trim(),
              'location': _place.text.trim(),
              'skill': _skill.text.trim(),
              'status': 'pending',
              'createdAt': nowMs(),
            }),
        done: 'Sent! You will show after we check it.');
    if (ok && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Add me as a technician')),
        body: Form(
          key: _form,
          child: FormBody([
            Field(_name, 'Your name or shop name', max: 60),
            Field(_phone, 'Phone number', phone: true),
            Field(_place, 'Town and street', max: 100),
            Field(_skill, 'What do you repair?', lines: 3, max: 300),
            BusyButton(label: 'Send', onPressed: _send),
          ]),
        ),
      );
}

class SavedScreen extends StatelessWidget {
  const SavedScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Saved')),
        body: Watch(Col.parts,
            builder: (_, parts) => Watch(Col.compat,
                builder: (_, compat) => Watch(Col.files,
                    builder: (_, files) => Watch(Col.ics,
                        builder: (_, ics) => ListenableBuilder(
                            listenable: store,
                            builder: (context, _) {
                              final names = {
                                for (final p in parts) p.id: p.s('name'),
                              };
                              final items = <Widget>[
                                for (final d in compat)
                                  if (store.isSaved(Col.compat, d.id))
                                    CompatCard(d,
                                        partName:
                                            names[d.s('partId')] ?? 'Part'),
                                for (final d in files)
                                  if (store.isSaved(Col.files, d.id))
                                    FileTile(d),
                                for (final d in ics)
                                  if (store.isSaved(Col.ics, d.id)) IcTile(d),
                              ];
                              return items.isEmpty
                                  ? const EmptyState(
                                      icon: Icons.favorite_border_rounded,
                                      title: 'Nothing saved yet',
                                      text:
                                          'Tap the heart on any item to keep it here.')
                                  : ListView(
                                      padding: const EdgeInsets.all(16),
                                      children: items);
                            }))))),
      );
}
