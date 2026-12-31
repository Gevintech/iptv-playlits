import 'package:material_ui/material_ui.dart';
import 'package:repair_core/repair_core.dart';
import 'package:share_plus/share_plus.dart';

import 'account.dart';
import 'common.dart';
import 'ics.dart';
import 'forms.dart';
import 'shop.dart';
import 'store.dart';
import 'universal.dart';

void openSupport(BuildContext context) {
  final phone = store.settings.s('whatsapp');
  if (phone.isEmpty) {
    go<void>(context, const RequestScreen());
  } else {
    openWhatsApp(
      context,
      phone: phone,
      text: 'Hello Repair Link, I need help.',
    );
  }
}

/// Opens the Telegram chat for help, or our own form when there is none.
void openTelegram(BuildContext context) {
  final t = store.settings.s('telegram').trim();
  if (t.isEmpty) {
    go<void>(context, const RequestScreen());
  } else {
    openLink(
      context,
      t.startsWith('http')
          ? t
          : 'https://t.me/${t.replaceFirst('@', '').replaceFirst('t.me/', '')}',
    );
  }
}

/// Opens the store page. Without one (or with [stars] and no store page) the
/// user can write to us instead.
void rateApp(BuildContext context, {int stars = 0}) {
  final link = store.settings.s('appLink').trim();
  if (link.isNotEmpty) {
    openLink(context, link);
  } else {
    go<void>(
      context,
      RequestScreen(
        title: 'Rate the app',
        label: 'How do you like the app?',
        text: stars > 0 ? 'My rating: ${countOf(stars, 'star')}. ' : '',
      ),
    );
  }
}

Future<void> shareApp(BuildContext context) async {
  final link = store.settings.s('appLink').trim();
  // Tablets show the share menu next to what was tapped.
  final box = context.findRenderObject() as RenderBox?;
  await attempt(
    context,
    () => SharePlus.instance.share(
      ShareParams(
        text:
            'Repair Link: find parts that fit, codes and guides for phone '
                    'repair. $link'
                .trim(),
        sharePositionOrigin: box == null
            ? null
            : box.localToGlobal(Offset.zero) & box.size,
      ),
    ),
  );
}

class OthersPage extends StatelessWidget {
  const OthersPage({super.key});

  static Future<void> _orders(BuildContext c) async {
    if (await requireUser(c) != null && c.mounted) {
      await go<void>(c, const OrdersScreen());
    }
  }

  static void _text(BuildContext c, String title, String key, String text) {
    final own = store.settings.s(key).trim();
    go<void>(
      c,
      FileScreen(
        Doc('', {
          'title': title,
          'kind': 'text',
          'text': own.isEmpty ? text.trim() : own,
        }),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Brand.paper,
    appBar: AppBar(backgroundColor: Brand.paper, title: const Text('More')),
    body: ListView(
      padding: EdgeInsets.fromLTRB(16, 8, 16, 16 + menuRoom(context)),
      children: [
        const _ExpertsCard(),
        const SizedBox(height: 16),
        _Group([
          (
            Icons.add_shopping_cart_rounded,
            0xFF4A90F0,
            'Ask for an item',
            (c) => go<void>(c, const RequestScreen()),
          ),
          (
            Icons.warning_rounded,
            0xFFF28C38,
            'Report an issue',
            (c) => go<void>(c, const RequestScreen.issue()),
          ),
          (
            Icons.notifications_rounded,
            0xFF9575E0,
            'Notifications',
            (c) => go<void>(c, const NoticesScreen()),
          ),
        ]),
        _Group([
          (
            Icons.bookmark_rounded,
            0xFFEC5F93,
            'Saved',
            (c) => go<void>(c, const SavedScreen()),
          ),
          (Icons.inventory_2_rounded, 0xFF43B05C, 'My orders', _orders),
          (
            Icons.tune_rounded,
            0xFF3FA0E8,
            'Services',
            (c) => go<void>(c, const ServicesScreen()),
          ),
        ]),
        const _Group([
          (Icons.star_rounded, 0xFFF0AE1B, 'Rate App', rateApp),
          (Icons.ios_share_rounded, 0xFF35B384, 'Share App', shareApp),
        ]),
        _Group([
          (Icons.mail_rounded, 0xFF4A90F0, 'Contact us', openSupport),
          (
            Icons.description_rounded,
            0xFF6478E8,
            'Terms and conditions',
            (c) => _text(c, 'Terms and conditions', 'terms', termsText),
          ),
          (
            Icons.verified_user_rounded,
            0xFF1F9E98,
            'Privacy Policy',
            (c) => _text(c, 'Privacy Policy', 'privacy', privacyText),
          ),
        ]),
        _Group([
          (
            Icons.person_rounded,
            0xFF1565D8,
            'My account',
            (c) => go<void>(c, const AccountScreen()),
          ),
        ]),
        if (backend.isDemo)
          const Padding(
            padding: EdgeInsets.all(8),
            child: Text(
              'Demo mode: example content, saved on this phone only.',
              style: TextStyle(fontSize: 14, color: Brand.grey),
            ),
          ),
      ],
    ),
  );
}

class _ExpertsCard extends StatelessWidget {
  const _ExpertsCard();

  @override
  Widget build(BuildContext context) => Material(
    borderRadius: BorderRadius.circular(18),
    clipBehavior: Clip.antiAlias,
    child: Ink(
      decoration: const BoxDecoration(
        gradient: LinearGradient(colors: [Brand.mainDark, Color(0xFF2F7DE9)]),
      ),
      child: InkWell(
        onTap: () => go<void>(context, const TechniciansScreen()),
        child: const Padding(
          padding: EdgeInsets.all(14),
          child: Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: Color(0x33FFFFFF),
                child: Icon(
                  Icons.people_rounded,
                  color: Colors.white,
                  size: 30,
                ),
              ),
              SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Experts',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'Find a technician near you',
                      style: TextStyle(color: Colors.white, fontSize: 14),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: Colors.white, size: 28),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Several links in one card: icon, its colour, name, what it opens.
class _Group extends StatelessWidget {
  const _Group(this.links);
  final List<(IconData, int, String, void Function(BuildContext))> links;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 16),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(18),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0F000000),
          blurRadius: 12,
          offset: Offset(0, 3),
        ),
      ],
    ),
    child: Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Column(
          children: [
            for (final (i, l) in links.indexed) ...[
              if (i > 0) const Divider(indent: 74),
              Builder(
                builder: (context) => ListRow(
                  icon: _ColorIcon(l.$1, Color(l.$2)),
                  text: l.$3,
                  onTap: () => l.$4(context),
                ),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

class _ColorIcon extends StatelessWidget {
  const _ColorIcon(this.icon, this.color);
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 38,
    height: 38,
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color.lerp(color, Colors.white, .3)!, color],
      ),
      borderRadius: BorderRadius.circular(11),
    ),
    child: Icon(icon, color: Colors.white, size: 22),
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
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => store.markNoticesSeen(),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Notifications')),
    body: Watch(
      Col.notices,
      builder: (context, docs) {
        if (docs.isEmpty) {
          return const EmptyState(
            icon: Icons.notifications_none_rounded,
            title: 'No notifications',
          );
        }
        docs.sort(byNewest);
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            for (final d in docs)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: TapCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        d.s('title'),
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(d.s('body'), style: const TextStyle(fontSize: 15.5)),
                      const SizedBox(height: 6),
                      Text(
                        timeAgo(d.created),
                        style: const TextStyle(
                          fontSize: 13.5,
                          color: Brand.grey,
                        ),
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

class RequestScreen extends StatefulWidget {
  const RequestScreen({
    super.key,
    this.text = '',
    this.title = 'Ask us',
    this.label = 'What are you looking for?',
  }) : mark = '';

  /// Something in the app or an order went wrong.
  const RequestScreen.issue({super.key})
    : text = '',
      title = 'Report an issue',
      label = 'What went wrong?',
      mark = 'Issue: ';

  final String text;
  final String title;
  final String label;

  /// Put before the text, so the admin sees what it is about.
  final String mark;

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
        'text': '${widget.mark}${_text.text.trim()}',
        'userId': u.uid,
        'name': u.name,
        'phone': u.phone,
        'status': 'new',
        'reply': '',
        'createdAt': nowMs(),
      }),
      done: 'Sent! Our answer will show on this page.',
    );
    if (ok) {
      _text.clear();
      _form.currentState?.reset();
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.title)),
    body: Form(
      key: _form,
      child: FormBody([
        Field(_text, widget.label, lines: 4, max: 980),
        BusyButton(label: 'Send', onPressed: _send),
        ValueListenableBuilder(
          valueListenable: backend.user,
          builder: (_, u, _) => u == null
              ? const SizedBox.shrink()
              : Watch(
                  Col.requests,
                  field: 'userId',
                  equals: u.uid,
                  builder: (context, docs) {
                    if (docs.isEmpty) return const SizedBox.shrink();
                    docs.sort(byNewest);
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 30, bottom: 12),
                          child: Text(
                            'Your messages',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        for (final d in docs)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: TapCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    d.s('text'),
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    d.s('reply').isEmpty
                                        ? 'We will answer you here.'
                                        : 'Answer: ${d.s('reply')}',
                                    style: const TextStyle(fontSize: 15),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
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
    body: Watch(
      Col.orders,
      field: 'userId',
      equals: backend.user.value?.uid ?? '-',
      builder: (context, docs) {
        if (docs.isEmpty) {
          return const EmptyState(
            icon: Icons.receipt_long_outlined,
            title: 'No orders yet',
            text: 'Things you order will show here.',
          );
        }
        docs.sort(byNewest);
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            for (final d in docs)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: TapCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          StatusChip(d.s('status')),
                          const Spacer(),
                          Text(
                            timeAgo(d.created),
                            style: const TextStyle(
                              fontSize: 14,
                              color: Brand.grey,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      for (final i in d.maps('items'))
                        Text(
                          '${i['qty']} × ${i['name']}',
                          style: const TextStyle(fontSize: 16),
                        ),
                      const SizedBox(height: 6),
                      Text(
                        store.money(d.n('total')),
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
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

class ServicesScreen extends StatelessWidget {
  const ServicesScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Services')),
    body: Watch(
      Col.services,
      builder: (context, docs) {
        if (docs.isEmpty) {
          return const EmptyState(
            icon: Icons.miscellaneous_services_rounded,
            title: 'No services yet',
          );
        }
        docs.sort(byOrder);
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            for (final d in docs)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: TapCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        d.s('name'),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        d.s('details'),
                        style: const TextStyle(fontSize: 15.5),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '${store.money(d.n('price'))}   ·   ${d.s('time')}',
                        style: const TextStyle(
                          fontSize: 16,
                          color: Brand.mainDark,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: () async {
                          if (await requireUser(context) != null &&
                              context.mounted) {
                            await go<bool>(
                              context,
                              OrderScreen(
                                type: 'service',
                                items: [
                                  {
                                    'id': d.id,
                                    'name': d.s('name'),
                                    'price': d.n('price'),
                                    'qty': 1,
                                  },
                                ],
                              ),
                            );
                          }
                        },
                        child: const Text('Ask for this'),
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

class TechniciansScreen extends StatefulWidget {
  const TechniciansScreen({super.key});

  @override
  State<TechniciansScreen> createState() => _TechniciansScreenState();
}

class _TechniciansScreenState extends State<TechniciansScreen> {
  String _q = '';

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Experts')),
    bottomNavigationBar: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: OutlinedButton(
          onPressed: () async {
            if (await requireUser(context) != null && context.mounted) {
              await go<void>(context, const JoinScreen());
            }
          },
          child: const Text('I am an expert. Add me'),
        ),
      ),
    ),
    body: Column(
      children: [
        SearchField(
          hint: 'Town or type of repair',
          onChanged: (v) => setState(() => _q = v),
        ),
        Expanded(
          child: Watch(
            Col.technicians,
            field: 'status',
            equals: 'approved',
            builder: (context, docs) {
              final found =
                  docs
                      .where(
                        (d) => phoneMatches(
                          '${d.s('name')} ${d.s('location')} ${d.s('skill')}',
                          _q,
                        ),
                      )
                      .toList()
                    ..sort((a, b) => a.s('name').compareTo(b.s('name')));
              if (found.isEmpty) {
                return const EmptyState(
                  icon: Icons.engineering_outlined,
                  title: 'No technician found',
                );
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
                            Text(
                              d.s('name'),
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              d.s('location'),
                              style: const TextStyle(
                                fontSize: 15,
                                color: Brand.grey,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              d.s('skill'),
                              style: const TextStyle(fontSize: 15.5),
                            ),
                            const SizedBox(height: 12),
                            ContactButtons(
                              phone: d.s('phone'),
                              text: 'Hello, I found you on Repair Link.',
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ],
    ),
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
      done: 'Sent! You will show after we check it.',
    );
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
    body: Watch(
      Col.parts,
      builder: (_, parts) => Watch(
        Col.compat,
        builder: (_, compat) => Watch(
          Col.files,
          builder: (_, files) => Watch(
            Col.ics,
            builder: (_, ics) => ListenableBuilder(
              listenable: store,
              builder: (context, _) {
                final names = {for (final p in parts) p.id: p.s('name')};
                final items = <Widget>[
                  for (final d in compat)
                    if (store.isSaved(Col.compat, d.id))
                      CompatCard(d, partName: names[d.s('partId')] ?? 'Part'),
                  for (final d in files)
                    if (store.isSaved(Col.files, d.id)) FileTile(d),
                  for (final d in ics)
                    if (store.isSaved(Col.ics, d.id)) IcTile(d),
                ];
                return items.isEmpty
                    ? const EmptyState(
                        icon: Icons.favorite_border_rounded,
                        title: 'Nothing saved yet',
                        text: 'Tap the heart on any item to keep it here.',
                      )
                    : ListView(
                        padding: const EdgeInsets.all(16),
                        children: items,
                      );
              },
            ),
          ),
        ),
      ),
    ),
  );
}
