import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:repair_core/repair_core.dart';

import 'common.dart';
import 'market.dart';
import 'store.dart';

class ShopPage extends StatefulWidget {
  const ShopPage({super.key});

  @override
  State<ShopPage> createState() => _ShopPageState();
}

class _ShopPageState extends State<ShopPage> {
  String _q = '';
  String _cat = '';

  @override
  Widget build(BuildContext context) {
    final room = menuRoom(context);
    return Scaffold(
      extendBody: true,
      appBar: AppBar(title: const Text('Shop')),
      bottomNavigationBar: ListenableBuilder(
        listenable: store,
        builder: (context, _) => store.cartCount == 0
            ? const SizedBox.shrink()
            : Padding(
                padding: EdgeInsets.fromLTRB(16, 8, 16, 10 + room),
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: Brand.ink),
                  onPressed: () => go<void>(context, const CartScreen()),
                  icon: const Icon(Icons.shopping_cart_rounded),
                  label: Text('Open cart (${store.cartCount})'),
                ),
              ),
      ),
      body: Watch(
        Col.products,
        builder: (context, docs) {
          docs.sort(byOrder);
          final cats = {
            for (final d in docs)
              if (d.s('category').isNotEmpty) d.s('category'),
          };
          final found = [
            for (final d in docs)
              if ((_cat.isEmpty || d.s('category') == _cat) &&
                  phoneMatches(d.s('name'), _q))
                d,
          ];
          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: SearchField(
                  hint: 'Search the shop',
                  onChanged: (v) => setState(() => _q = v),
                ),
              ),
              if (cats.length > 1)
                SliverToBoxAdapter(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        for (final c in ['', ...cats])
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(c.isEmpty ? 'All' : c),
                              selected: _cat == c,
                              showCheckmark: false,
                              selectedColor: Brand.mainDark,
                              labelStyle: TextStyle(
                                fontSize: 15,
                                color: _cat == c ? Colors.white : Brand.ink,
                              ),
                              onSelected: (_) => setState(() => _cat = c),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              if (found.isEmpty)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: EmptyState(
                    icon: Icons.shopping_bag_outlined,
                    title: 'Nothing found',
                  ),
                )
              else
                SliverPadding(
                  // Behind the menu, and behind the cart button when it shows.
                  padding: EdgeInsets.fromLTRB(
                    16,
                    16,
                    16,
                    16 + math.max(room, menuRoom(context)),
                  ),
                  sliver: SliverGrid.builder(
                    gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 220,
                      mainAxisExtent:
                          210 + MediaQuery.textScalerOf(context).scale(76),
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                    ),
                    itemCount: found.length,
                    itemBuilder: (_, i) => _ProductCard(found[i]),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard(this.p);
  final Doc p;

  @override
  Widget build(BuildContext context) => TapCard(
    padding: EdgeInsets.zero,
    onTap: () => go<void>(context, ProductScreen(p)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 126,
          width: double.infinity,
          child: AppImage(p.s('image'), icon: iconOf(p.s('icon'))),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  p.s('name'),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    height: 1.25,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                FittedBox(
                  child: Text(
                    store.money(p.n('price')),
                    style: const TextStyle(
                      fontSize: 16,
                      color: Brand.mainDark,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                AddToCart(p, small: true),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

class AddToCart extends StatelessWidget {
  const AddToCart(this.p, {super.key, this.small = false});
  final Doc p;
  final bool small;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      final style = FilledButton.styleFrom(
        minimumSize: Size(double.infinity, small ? 44 : 54),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        textStyle: TextStyle(
          fontFamily: 'packages/repair_core/Poppins',
          fontSize: small ? 15 : 17,
          fontWeight: FontWeight.w600,
        ),
      );
      if (!p.b('inStock', true)) {
        return FilledButton(
          style: style,
          onPressed: null,
          child: const Text('Sold out'),
        );
      }
      final qty = store.cart[p.id] ?? 0;
      return qty == 0
          ? FilledButton(
              style: style,
              onPressed: () => store.setQty(p.id, 1),
              child: const Text('Add to cart'),
            )
          : QtyPicker(p.id);
    },
  );
}

class QtyPicker extends StatelessWidget {
  const QtyPicker(this.id, {super.key});
  final String id;

  @override
  Widget build(BuildContext context) {
    final qty = store.cart[id] ?? 0;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton.filledTonal(
          tooltip: 'Less',
          onPressed: () => store.setQty(id, qty - 1),
          icon: Icon(qty == 1 ? Icons.delete_outline : Icons.remove),
        ),
        SizedBox(
          width: 36,
          child: Text(
            '$qty',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
        ),
        IconButton.filledTonal(
          tooltip: 'More',
          onPressed: qty >= 99 ? null : () => store.setQty(id, qty + 1),
          icon: const Icon(Icons.add),
        ),
      ],
    );
  }
}

class ProductScreen extends StatelessWidget {
  const ProductScreen(this.p, {super.key});
  final Doc p;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(p.s('name'))),
    body: ListView(
      children: [
        SizedBox(
          height: 280,
          child: AppImage(p.s('image'), icon: iconOf(p.s('icon'))),
        ),
        Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                p.s('name'),
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                store.money(p.n('price')),
                style: const TextStyle(
                  fontSize: 22,
                  color: Brand.mainDark,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                p.s('details'),
                style: const TextStyle(fontSize: 16, height: 1.5),
              ),
              const SizedBox(height: 24),
              AddToCart(p),
              const SizedBox(height: 10),
              ListenableBuilder(
                listenable: store,
                builder: (context, _) => store.cartCount == 0
                    ? const SizedBox.shrink()
                    : SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          onPressed: () =>
                              go<void>(context, const CartScreen()),
                          child: const Text('Open cart'),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('My cart')),
    body: Watch(
      Col.products,
      builder: (context, docs) => ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final items = docs
              .where(
                (d) => store.cart.containsKey(d.id) && d.b('inStock', true),
              )
              .toList();
          if (items.isEmpty) {
            return const EmptyState(
              icon: Icons.shopping_cart_outlined,
              title: 'Your cart is empty',
              text: 'Add something from the shop first.',
            );
          }
          final total = items.fold<num>(
            0,
            (s, d) => s + d.n('price') * store.cart[d.id]!,
          );
          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    for (final d in items)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: TapCard(
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      d.s('name'),
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      store.money(d.n('price')),
                                      style: const TextStyle(
                                        fontSize: 15,
                                        color: Brand.grey,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              QtyPicker(d.id),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Total',
                              style: TextStyle(fontSize: 17),
                            ),
                          ),
                          Text(
                            store.money(total),
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: () async {
                            if (await requireUser(context) == null ||
                                !context.mounted) {
                              return;
                            }
                            final ok = await go<bool>(
                              context,
                              OrderScreen(
                                type: 'product',
                                items: [
                                  for (final d in items)
                                    {
                                      'id': d.id,
                                      'name': d.s('name'),
                                      'price': d.n('price'),
                                      'qty': store.cart[d.id]!,
                                    },
                                ],
                              ),
                            );
                            if (ok ?? false) {
                              store.clearCart();
                              if (context.mounted) Navigator.pop(context);
                            }
                          },
                          child: const Text('Order now'),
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
    ),
  );
}

/// Last step for products and for services. Pops `true` once it is sent.
class OrderScreen extends StatefulWidget {
  const OrderScreen({super.key, required this.type, required this.items});
  final String type;
  final List<Map<String, dynamic>> items;

  @override
  State<OrderScreen> createState() => _OrderScreenState();
}

class _OrderScreenState extends State<OrderScreen> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: backend.user.value?.name);
  late final _phone = TextEditingController(text: backend.user.value?.phone);
  final _address = TextEditingController();
  final _note = TextEditingController();

  bool get _service => widget.type == 'service';

  num get _total => widget.items.fold<num>(
    0,
    (s, i) => s + (i['price'] as num) * (i['qty'] as num),
  );

  @override
  void dispose() {
    for (final c in [_name, _phone, _address, _note]) {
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
      () => backend.add(Col.orders, {
        'type': widget.type,
        'items': widget.items,
        'total': _total,
        'name': _name.text.trim(),
        'phone': _phone.text.trim(),
        'address': _address.text.trim(),
        'note': _note.text.trim(),
        'userId': u.uid,
        'status': 'new',
        'createdAt': nowMs(),
      }),
      done: 'Order sent! We will call you.',
    );
    if (ok && mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Finish your order')),
    body: Form(
      key: _form,
      child: FormBody([
        for (final i in widget.items)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _service ? '${i['name']}' : '${i['qty']} × ${i['name']}',
                    style: const TextStyle(fontSize: 16),
                  ),
                ),
                Text(
                  store.money((i['price'] as num) * (i['qty'] as num)),
                  style: const TextStyle(fontSize: 16),
                ),
              ],
            ),
          ),
        const Divider(height: 24),
        Row(
          children: [
            const Expanded(
              child: Text(
                'Total',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
              ),
            ),
            Text(
              store.money(_total),
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
            ),
          ],
        ),
        const SizedBox(height: 22),
        Field(_name, 'Your name'),
        Field(_phone, 'Phone number', phone: true),
        if (!_service) Field(_address, 'Where should we bring it?'),
        Field(
          _note,
          _service ? 'Phone model and what you need' : 'Note (optional)',
          lines: 3,
          needed: _service,
          max: 1000,
        ),
        if (store.settings.s('paymentNote').isNotEmpty) ...[
          Text(
            store.settings.s('paymentNote'),
            style: const TextStyle(fontSize: 15.5),
          ),
          const SizedBox(height: 16),
        ],
        BusyButton(label: 'Send order', onPressed: _send),
      ]),
    ),
  );
}
