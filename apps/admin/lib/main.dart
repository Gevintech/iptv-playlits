import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:repair_core/repair_core.dart';

import 'content.dart';
import 'editor.dart';
import 'people.dart';
import 'schema.dart';

Future<void> main() async {
  await launch(() async {
    await startBackend();
    return const AdminApp();
  });
}

class AdminApp extends StatelessWidget {
  const AdminApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Repair Link Admin',
        debugShowCheckedModeBanner: false,
        theme: repairLinkTheme(),
        home: ValueListenableBuilder(
          valueListenable: backend.user,
          builder: (_, u, _) => u == null
              ? const AdminLogin()
              : AdminGate(key: ValueKey(u.uid), uid: u.uid),
        ),
      );
}

class AdminLogin extends StatefulWidget {
  const AdminLogin({super.key});

  @override
  State<AdminLogin> createState() => _AdminLoginState();
}

class _AdminLoginState extends State<AdminLogin> {
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _go() async {
    if (!_email.text.contains('@') || _password.text.isEmpty) {
      toast(context, 'Type your email and password.');
      return;
    }
    await attempt(
        context, () => backend.signIn(_email.text, _password.text));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Repair Link Admin')),
        body: ListView(padding: const EdgeInsets.all(20), children: [
          const Text('Log in',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text(
              backend.isDemo
                  ? 'Demo mode: any email and password will work.'
                  : 'Use the same email and password as in the users app.',
              style: const TextStyle(fontSize: 16, color: Brand.grey)),
          const SizedBox(height: 22),
          TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email')),
          const SizedBox(height: 14),
          TextField(
              controller: _password,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Password')),
          const SizedBox(height: 20),
          BusyButton(label: 'Log in', onPressed: _go),
        ]),
      );
}

/// Lets only admins through. The database rules enforce the same thing; this
/// screen just explains it.
class AdminGate extends StatefulWidget {
  const AdminGate({super.key, required this.uid});
  final String uid;

  @override
  State<AdminGate> createState() => _AdminGateState();
}

class _AdminGateState extends State<AdminGate> {
  late Future<bool> _check = backend.isAdmin();

  void _again() => setState(() => _check = backend.isAdmin());

  @override
  Widget build(BuildContext context) => FutureBuilder(
        future: _check,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Scaffold(
                body: Center(child: CircularProgressIndicator()));
          }
          if (snap.data ?? false) return const Dashboard();
          return Scaffold(
            appBar: AppBar(title: const Text('Repair Link Admin')),
            body: snap.hasError
                ? EmptyState(
                    icon: Icons.wifi_off_rounded,
                    title: 'Could not check your account',
                    text: '${snap.error}',
                    action: 'Try again',
                    onAction: _again)
                : ListView(padding: const EdgeInsets.all(24), children: [
                    const Text('This account is not an admin yet',
                        style: TextStyle(
                            fontSize: 21, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 10),
                    const Text(
                        'In Firebase, open Firestore, make a collection called '
                        '"admins", and add a document with this ID:',
                        style: TextStyle(fontSize: 16)),
                    const SizedBox(height: 14),
                    SelectableText(widget.uid,
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 14),
                    OutlinedButton.icon(
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: widget.uid));
                          toast(context, 'Copied');
                        },
                        icon: const Icon(Icons.copy_rounded),
                        label: const Text('Copy ID')),
                    const SizedBox(height: 10),
                    FilledButton(
                        onPressed: _again, child: const Text('Check again')),
                    const SizedBox(height: 10),
                    TextButton(
                        onPressed: backend.signOut,
                        child: const Text('Log out')),
                  ]),
          );
        },
      );
}

class Dashboard extends StatelessWidget {
  const Dashboard({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Repair Link Admin'), actions: [
          IconButton(
              tooltip: 'Log out',
              onPressed: () async {
                if (await confirm(context, 'Log out?', yes: 'Log out')) {
                  await backend.signOut();
                }
              },
              icon: const Icon(Icons.logout_rounded)),
        ]),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          if (backend.isDemo)
            Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                  color: Brand.tint, borderRadius: BorderRadius.circular(12)),
              child: const Text(
                  'Demo mode. Changes stay on this phone and do not reach the users app.',
                  style: TextStyle(fontSize: 15)),
            ),
          const _StarterCard(),
          const _UpdateCard(),
          const _Head('Waiting for you'),
          const _Todo(Icons.receipt_long_rounded, 'New orders', Col.orders,
              'new', OrdersAdmin()),
          const _Todo(Icons.engineering_rounded, 'Technicians to approve',
              Col.technicians, 'pending', TechniciansAdmin()),
          const _Todo(Icons.chat_rounded, 'Questions to answer', Col.requests,
              'new', RequestsAdmin()),
          const _Head('Content'),
          GridView(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 210,
                mainAxisExtent:
                    70 + MediaQuery.textScalerOf(context).scale(46),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12),
            children: [
              for (final s in sections)
                _Tile(s.icon, s.title, () => go<void>(context, SectionScreen(s))),
              _Tile(Icons.people_rounded, 'Users',
                  () => go<void>(context, const UsersAdmin())),
              _Tile(Icons.settings_rounded, 'Settings & ads',
                  () => go<void>(context, const _SettingsLoader())),
            ],
          ),
          const SizedBox(height: 20),
        ]),
      );
}

class _SettingsLoader extends StatelessWidget {
  const _SettingsLoader();

  @override
  Widget build(BuildContext context) => FutureBuilder(
        future: backend.watch(Col.settings).first,
        builder: (context, snap) {
          final docs = snap.data;
          if (docs == null) {
            return Scaffold(
                appBar: AppBar(title: const Text('Settings')),
                body: snap.hasError
                    ? const EmptyState(
                        icon: Icons.wifi_off_rounded,
                        title: 'Could not load this')
                    : const Center(child: CircularProgressIndicator()));
          }
          return EditorScreen(settingsSection,
              doc: docs.where((d) => d.id == 'app').firstOrNull,
              fixedId: 'app');
        },
      );
}

class _Head extends StatelessWidget {
  const _Head(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.fromLTRB(2, 12, 0, 12),
      child: Text(text,
          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700)));
}

class _Todo extends StatelessWidget {
  const _Todo(this.icon, this.label, this.col, this.status, this.page);
  final IconData icon;
  final String label;
  final String col;
  final String status;
  final Widget page;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: TapCard(
          onTap: () => go<void>(context, page),
          child: Row(children: [
            Icon(icon, color: Brand.main, size: 28),
            const SizedBox(width: 14),
            Expanded(
                child: Text(label,
                    style: const TextStyle(
                        fontSize: 16.5, fontWeight: FontWeight.w600))),
            StreamBuilder(
              stream: backend.watch(col, field: 'status', equals: status),
              builder: (_, snap) {
                final n = snap.data?.length;
                return Container(
                  constraints: const BoxConstraints(minWidth: 36),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                      color: (n ?? 0) > 0 ? Brand.mainDark : Brand.paper,
                      borderRadius: BorderRadius.circular(20)),
                  child: Text(n == null ? '–' : '$n',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: (n ?? 0) > 0 ? Colors.white : Brand.ink)),
                );
              },
            ),
          ]),
        ),
      );
}

class _Tile extends StatelessWidget {
  const _Tile(this.icon, this.label, this.onTap);
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => TapCard(
        onTap: onTap,
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, color: Brand.main, size: 32),
          const SizedBox(height: 8),
          Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style:
                  const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
        ]),
      );
}

/// Shown while the project is empty: fills in brands, parts and guides.
class _StarterCard extends StatelessWidget {
  const _StarterCard();

  @override
  Widget build(BuildContext context) => StreamBuilder(
        stream: backend.watch(Col.parts),
        builder: (context, snap) => (snap.data?.isNotEmpty ?? true)
            ? const SizedBox.shrink()
            : TapCard(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text('Your app is empty',
                          style: TextStyle(
                              fontSize: 18, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 6),
                      const Text(
                          'Add the usual brands, part types, folders and basic '
                          'guides. You can change or delete all of them later.',
                          style: TextStyle(fontSize: 15.5)),
                      const SizedBox(height: 14),
                      BusyButton(
                        label: 'Fill my app',
                        onPressed: () => attempt(context, () async {
                          final data = starterData();
                          // Parts go last: once they exist this card hides.
                          final parts = data.remove(Col.parts)!;
                          for (final c in [
                            ...data.entries,
                            MapEntry(Col.parts, parts),
                          ]) {
                            await Future.wait([
                              for (final e in c.value.entries)
                                backend.set(c.key, e.key, e.value),
                            ]);
                          }
                        }, done: 'Done! Your app is ready.'),
                      ),
                    ]),
              ),
      );
}

/// Shown when the project was filled by an older version: adds the new brands,
/// part types and groups. Nothing the admin made is changed.
class _UpdateCard extends StatelessWidget {
  const _UpdateCard();

  static Future<void> _update() async {
    final changes = catalogChanges(
        brands: await backend.watch(Col.brands).first,
        parts: await backend.watch(Col.parts).first);
    await Future.wait([
      for (final c in changes.entries)
        for (final e in c.value.entries) backend.set(c.key, e.key, e.value),
    ]);
    // Last, so that a lost connection leaves the card to try again.
    await backend.set(Col.settings, 'app', {'catalog': catalogVersion});
  }

  @override
  Widget build(BuildContext context) => StreamBuilder(
        stream: backend.watch(Col.settings),
        builder: (context, snap) {
          final docs = snap.data;
          final app = docs?.where((d) => d.id == 'app').firstOrNull;
          if (docs == null || (app?.n('catalog') ?? 0) >= catalogVersion) {
            return const SizedBox.shrink();
          }
          return _card(context);
        },
      );

  // An empty project gets the other card first.
  Widget _card(BuildContext context) => StreamBuilder(
        stream: backend.watch(Col.parts),
        builder: (context, snap) {
          if (snap.data?.isEmpty ?? true) return const SizedBox.shrink();
          return TapCard(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('New parts and brands',
                      style: TextStyle(
                          fontSize: 18, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  const Text(
                      'Add the new part types, groups and phone brands. What '
                      'you added yourself stays as it is.',
                      style: TextStyle(fontSize: 15.5)),
                  const SizedBox(height: 14),
                  BusyButton(
                      label: 'Update my app',
                      onPressed: () => attempt(context, _update,
                          done: 'Done! Your app is up to date.')),
                ]),
          );
        },
      );
}
