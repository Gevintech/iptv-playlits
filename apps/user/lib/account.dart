import 'package:material_ui/material_ui.dart';
import 'package:repair_core/repair_core.dart';

import 'market.dart';

/// Closes itself once the user is logged in.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _new = false;

  @override
  void dispose() {
    for (final c in [_name, _phone, _email, _password]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _go() async {
    if (!_form.currentState!.validate()) return;
    final ok = await attempt(
        context,
        () => _new
            ? backend.signUp(
                name: _name.text.trim(),
                phone: _phone.text.trim(),
                email: _email.text,
                password: _password.text)
            : backend.signIn(_email.text, _password.text));
    if (!ok) return;
    // Firebase announces the new user just after the sign-in call returns.
    for (var i = 0; i < 50 && backend.user.value == null; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(_new ? 'Create account' : 'Log in')),
        body: Form(
          key: _form,
          child: FormBody([
            Text(
                _new
                    ? 'It is free and takes one minute.'
                    : 'Log in to order, sell and ask for items.',
                style: const TextStyle(fontSize: 16, color: Brand.grey)),
            const SizedBox(height: 20),
            if (_new) ...[
              Field(_name, 'Your name', max: 60),
              Field(_phone, 'Phone number', phone: true),
            ],
            Field(_email, 'Email', email: true),
            Field(_password, 'Password', hidden: true),
            BusyButton(
                key: ValueKey(_new),
                label: _new ? 'Create account' : 'Log in',
                onPressed: _go),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () => setState(() => _new = !_new),
              child: Text(_new
                  ? 'I already have an account'
                  : 'I am new. Create an account'),
            ),
            if (!_new)
              TextButton(
                onPressed: () {
                  if (!_email.text.contains('@')) {
                    toast(context, 'Type your email first, then tap again.');
                    return;
                  }
                  attempt(context, () => backend.resetPassword(_email.text),
                      done: 'Check your email for a link.');
                },
                child: const Text('I forgot my password',
                    style: TextStyle(fontSize: 15, color: Brand.orangeDark)),
              ),
          ]),
        ),
      );
}

class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  Future<void> _delete(BuildContext context) async {
    final password = TextEditingController();
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete your account?'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text(
              'Your profile and your items for sale will be removed for ever. '
              'Type your password to continue.'),
          const SizedBox(height: 14),
          TextField(
              controller: password,
              obscureText: true,
              decoration: const InputDecoration(hintText: 'Password')),
        ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Keep my account')),
          FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (yes != true || !context.mounted) return;
    final ok = await attempt(
        context, () => backend.deleteAccount(password.text),
        done: 'Your account was deleted.');
    if (ok && context.mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('My account')),
        body: ValueListenableBuilder(
          valueListenable: backend.user,
          builder: (context, u, _) {
            if (u == null) {
              return EmptyState(
                  icon: Icons.person_outline_rounded,
                  title: 'You are not logged in',
                  action: 'Log in',
                  onAction: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                          builder: (_) => const LoginScreen())));
            }
            return _Profile(
                key: ValueKey('${u.uid}${u.name}${u.phone}'),
                user: u,
                onDelete: () => _delete(context));
          },
        ),
      );
}

class _Profile extends StatefulWidget {
  const _Profile({super.key, required this.user, required this.onDelete});
  final AppUser user;
  final VoidCallback onDelete;

  @override
  State<_Profile> createState() => _ProfileState();
}

class _ProfileState extends State<_Profile> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.user.name);
  late final _phone = TextEditingController(text: widget.user.phone);

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Form(
        key: _form,
        child: FormBody([
          Text(widget.user.email,
              style: const TextStyle(fontSize: 16, color: Brand.grey)),
          const SizedBox(height: 18),
          Field(_name, 'Your name', max: 60),
          Field(_phone, 'Phone number', phone: true),
          BusyButton(
            label: 'Save',
            onPressed: () async {
              if (!_form.currentState!.validate()) return;
              await attempt(
                  context,
                  () => backend.set(Col.users, widget.user.uid, {
                        'name': _name.text.trim(),
                        'phone': _phone.text.trim(),
                        'email': widget.user.email,
                      }),
                  done: 'Saved');
            },
          ),
          const SizedBox(height: 12),
          OutlinedButton(
              onPressed: backend.signOut, child: const Text('Log out')),
          const SizedBox(height: 28),
          TextButton(
            onPressed: widget.onDelete,
            child: const Text('Delete my account',
                style: TextStyle(color: Color(0xFFB3261E), fontSize: 15)),
          ),
        ]),
      );
}
