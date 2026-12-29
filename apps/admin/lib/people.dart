import 'package:material_ui/material_ui.dart';
import 'package:repair_core/repair_core.dart';

/// Tabs that split a collection by its `status`.
class StatusTabs extends StatelessWidget {
  const StatusTabs(
      {super.key,
      required this.title,
      required this.col,
      required this.tabs,
      required this.card});
  final String title;
  final String col;

  /// Label -> the statuses shown under it.
  final Map<String, Set<String>> tabs;
  final Widget Function(BuildContext context, Doc doc) card;

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: tabs.length,
        child: Scaffold(
          appBar: AppBar(
            title: Text(title),
            bottom: TabBar(
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white,
              indicatorColor: Colors.white,
              indicatorWeight: 4,
              labelStyle: const TextStyle(
                  fontFamily: 'packages/repair_core/Poppins',
                  fontSize: 15,
                  fontWeight: FontWeight.w600),
              tabs: [for (final t in tabs.keys) Tab(text: t)],
            ),
          ),
          body: Watch(col, builder: (context, docs) {
            docs.sort(byNewest);
            return TabBarView(children: [
              for (final states in tabs.values)
                Builder(builder: (context) {
                  final found = docs
                      .where((d) => states.contains(d.s('status')))
                      .toList();
                  if (found.isEmpty) {
                    return const EmptyState(
                        icon: Icons.inbox_outlined, title: 'Nothing here');
                  }
                  return ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: found.length,
                    itemBuilder: (context, i) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: TapCard(child: card(context, found[i])),
                    ),
                  );
                }),
            ]);
          }),
        ),
      );
}

const _title = TextStyle(fontSize: 17, fontWeight: FontWeight.w700);
const _body = TextStyle(fontSize: 15.5, height: 1.4);

Widget _contact(BuildContext context, Doc d) => d.s('phone').isEmpty
    ? const SizedBox.shrink()
    : Row(children: [
        TextButton.icon(
            onPressed: () => openLink(context,
                'tel:${d.s('phone').replaceAll(RegExp(r'[^\d+]'), '')}'),
            icon: const Icon(Icons.call_rounded),
            label: Text(d.s('phone'))),
        TextButton(
            style: TextButton.styleFrom(foregroundColor: Brand.whatsapp),
            onPressed: () => openWhatsApp(context, phone: d.s('phone')),
            child: const Text('WhatsApp')),
      ]);

class OrdersAdmin extends StatelessWidget {
  const OrdersAdmin({super.key});

  static const _next = {
    'new': ('confirmed', 'Confirm order'),
    'confirmed': ('sent', 'Mark as on the way'),
    'sent': ('done', 'Mark as done'),
  };

  @override
  Widget build(BuildContext context) => StatusTabs(
        title: 'Orders',
        col: Col.orders,
        tabs: const {
          'New': {'new'},
          'Working on': {'confirmed', 'sent'},
          'Finished': {'done', 'cancelled'},
        },
        card: (context, d) {
          final next = _next[d.s('status')];
          final service = d.s('type') == 'service';
          return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(children: [
                  StatusChip(d.s('status')),
                  const Spacer(),
                  Text(timeAgo(d.created),
                      style: const TextStyle(color: Brand.grey)),
                ]),
                const SizedBox(height: 10),
                for (final i in d.maps('items'))
                  Text('${i['qty']} × ${i['name']}', style: _title),
                Text('Total: ${thousands(d.n('total'))}', style: _title),
                PriceCheck(d),
                const SizedBox(height: 6),
                Text(
                    [
                      d.s('name'),
                      if (d.s('address').isNotEmpty) d.s('address'),
                      if (d.s('note').isNotEmpty)
                        '${service ? 'Needs' : 'Note'}: ${d.s('note')}',
                    ].join('\n'),
                    style: _body),
                _contact(context, d),
                if (next != null) ...[
                  const SizedBox(height: 6),
                  BusyButton(
                      label: next.$2,
                      onPressed: () => attempt(
                          context,
                          () => backend
                              .set(Col.orders, d.id, {'status': next.$1}))),
                  TextButton(
                    onPressed: () async {
                      if (await confirm(context, 'Cancel this order?',
                              yes: 'Cancel order') &&
                          context.mounted) {
                        await attempt(
                            context,
                            () => backend.set(
                                Col.orders, d.id, {'status': 'cancelled'}));
                      }
                    },
                    child: const Text('Cancel order'),
                  ),
                ],
              ]);
        },
      );
}

/// The total comes from the customer's phone, so compare it with the prices
/// in the shop today and warn when they differ.
class PriceCheck extends StatelessWidget {
  const PriceCheck(this.order, {super.key});
  final Doc order;

  @override
  Widget build(BuildContext context) => order.s('status') != 'new'
      ? const SizedBox.shrink()
      : Watch(
          order.s('type') == 'service' ? Col.services : Col.products,
          builder: (context, docs) {
            final price = {for (final d in docs) d.id: d.n('price')};
            num total = 0;
            for (final i in order.maps('items')) {
              final q = i['qty'];
              total += (price['${i['id']}'] ?? 0) * (q is num ? q : 0);
            }
            if (total == order.n('total')) return const SizedBox.shrink();
            return Container(
              margin: const EdgeInsets.only(top: 6),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                  color: Brand.tint, borderRadius: BorderRadius.circular(10)),
              child: Text(
                  'Check the price: the shop total today is ${thousands(total)}.',
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w600)),
            );
          });
}

class _Approve extends StatelessWidget {
  const _Approve(this.col, this.d);
  final String col;
  final Doc d;

  @override
  Widget build(BuildContext context) {
    void move(String status) =>
        attempt(context, () => backend.set(col, d.id, {'status': status}));
    return Row(children: [
      if (d.s('status') != 'approved')
        Expanded(
            child: FilledButton(
                onPressed: () => move('approved'),
                child: const Text('Approve'))),
      if (d.s('status') == 'pending') const SizedBox(width: 10),
      if (d.s('status') != 'rejected')
        Expanded(
            child: OutlinedButton(
                onPressed: () => move('rejected'),
                child: Text(
                    d.s('status') == 'approved' ? 'Take down' : 'Reject'))),
    ]);
  }
}

class ListingsAdmin extends StatelessWidget {
  const ListingsAdmin({super.key});

  @override
  Widget build(BuildContext context) => StatusTabs(
        title: 'Items for sale',
        col: Col.listings,
        tabs: const {
          'Waiting': {'pending'},
          'Live': {'approved'},
          'Closed': {'rejected', 'sold'},
        },
        card: (context, d) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (d.s('image').isNotEmpty) ...[
                ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child:
                        SizedBox(height: 180, child: AppImage(d.s('image')))),
                const SizedBox(height: 10),
              ],
              Text(d.s('title'), style: _title),
              Text('${thousands(d.n('price'))} · ${d.s('condition')}',
                  style: _title),
              Text('${d.s('details')}\n${d.s('ownerName')}, ${d.s('location')}',
                  style: _body),
              _contact(context, d),
              const SizedBox(height: 8),
              if (d.s('status') != 'sold') _Approve(Col.listings, d),
            ]),
      );
}

class TechniciansAdmin extends StatelessWidget {
  const TechniciansAdmin({super.key});

  @override
  Widget build(BuildContext context) => StatusTabs(
        title: 'Technicians',
        col: Col.technicians,
        tabs: const {
          'Waiting': {'pending'},
          'Live': {'approved'},
          'Closed': {'rejected'},
        },
        card: (context, d) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(d.s('name'), style: _title),
              Text('${d.s('skill')}\n${d.s('location')}', style: _body),
              _contact(context, d),
              const SizedBox(height: 8),
              _Approve(Col.technicians, d),
            ]),
      );
}

class RequestsAdmin extends StatelessWidget {
  const RequestsAdmin({super.key});

  Future<void> _reply(BuildContext context, Doc d) async {
    final c = TextEditingController(text: d.s('reply'));
    final send = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Your answer'),
        content: TextField(controller: c, minLines: 3, maxLines: 6),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Close')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Send')),
        ],
      ),
    );
    if (send != true || c.text.trim().isEmpty || !context.mounted) return;
    await attempt(
        context,
        () => backend.set(Col.requests, d.id,
            {'reply': c.text.trim(), 'status': 'done'}),
        done: 'Answer sent');
  }

  @override
  Widget build(BuildContext context) => StatusTabs(
        title: 'Questions',
        col: Col.requests,
        tabs: const {
          'New': {'new'},
          'Answered': {'done'},
        },
        card: (context, d) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(d.s('text'), style: _title),
              Text('${d.s('name')} · ${timeAgo(d.created)}', style: _body),
              if (d.s('reply').isNotEmpty)
                Text('Answer: ${d.s('reply')}', style: _body),
              _contact(context, d),
              const SizedBox(height: 6),
              OutlinedButton(
                  onPressed: () => _reply(context, d),
                  child: Text(
                      d.s('reply').isEmpty ? 'Answer' : 'Change answer')),
            ]),
      );
}

class UsersAdmin extends StatefulWidget {
  const UsersAdmin({super.key});

  @override
  State<UsersAdmin> createState() => _UsersAdminState();
}

class _UsersAdminState extends State<UsersAdmin> {
  String _q = '';

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Users')),
        body: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: TextField(
              onChanged: (v) => setState(() => _q = v),
              decoration: const InputDecoration(
                  hintText: 'Name, phone or email',
                  prefixIcon: Icon(Icons.search_rounded)),
            ),
          ),
          Expanded(
            child: Watch(Col.users, builder: (context, docs) {
              final found = docs
                  .where((d) => phoneMatches(
                      '${d.s('name')} ${d.s('phone')} ${d.s('email')}', _q))
                  .toList()
                ..sort(byNewest);
              if (found.isEmpty) {
                return const EmptyState(
                    icon: Icons.people_outline_rounded, title: 'No users');
              }
              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: found.length,
                itemBuilder: (context, i) {
                  final d = found[i];
                  final blocked = d.b('blocked');
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: TapCard(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(d.s('name', 'No name'), style: _title),
                            Text(d.s('email'), style: _body),
                            _contact(context, d),
                            Align(
                              alignment: Alignment.centerRight,
                              child: OutlinedButton(
                                onPressed: () async {
                                  if (!blocked &&
                                      !await confirm(
                                          context, 'Block ${d.s('name')}?',
                                          text:
                                              'They will not be able to order, sell or ask questions.',
                                          yes: 'Block')) {
                                    return;
                                  }
                                  if (!context.mounted) return;
                                  await attempt(
                                      context,
                                      () => backend.set(Col.users, d.id,
                                          {'blocked': !blocked}));
                                },
                                child: Text(blocked ? 'Unblock' : 'Block'),
                              ),
                            ),
                          ]),
                    ),
                  );
                },
              );
            }),
          ),
        ]),
      );
}
