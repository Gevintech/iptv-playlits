import 'package:material_ui/material_ui.dart';
import 'package:repair_core/repair_core.dart';

import 'market.dart';
import 'store.dart';

/// Sign up and log in. It is the first page for new people, and it is also
/// opened on top of a page that needs an account; then it closes itself.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.startNew = false});
  final bool startNew;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  late bool _new = widget.startNew;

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
    store.rememberAccount();
    // Firebase announces the new user just after the sign-in call returns.
    for (var i = 0; i < 50 && backend.user.value == null; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    // As the first page there is nothing to close: the gate opens the app.
    if (mounted && Navigator.canPop(context)) Navigator.pop(context);
  }

  void _forgot() {
    if (!_email.text.contains('@')) {
      toast(context, 'Type your email first, then tap again.');
      return;
    }
    attempt(context, () => backend.resetPassword(_email.text),
        done: 'Check your email for a link.');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SingleChildScrollView(
          child: Column(children: [
            _AuthHeader(
                title: _new ? 'Create your account' : 'Welcome back',
                text: _new
                    ? 'It is free and takes one minute'
                    : 'Log in to continue'),
            Padding(
              padding: EdgeInsets.fromLTRB(
                  20, 24, 20, 24 + MediaQuery.paddingOf(context).bottom),
              child: Form(
                key: _form,
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_new) ...[
                        Field(_name, 'Your name',
                            max: 60, icon: Icons.person_outline_rounded),
                        Field(_phone, 'Phone number',
                            phone: true, icon: Icons.call_outlined),
                      ],
                      Field(_email, 'Email',
                          email: true, icon: Icons.mail_outline_rounded),
                      Field(_password, 'Password',
                          hidden: true, icon: Icons.lock_outline_rounded),
                      if (!_new)
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: _forgot,
                            child: const Text('I forgot my password',
                                style: TextStyle(
                                    fontSize: 15, color: Brand.orangeDark)),
                          ),
                        ),
                      const SizedBox(height: 6),
                      BusyButton(
                          key: ValueKey(_new),
                          label: _new ? 'Sign up' : 'Log in',
                          onPressed: _go),
                      const SizedBox(height: 20),
                      Text(
                          _new
                              ? 'Already have an account?'
                              : 'New to Repair Link?',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: 15, color: Brand.grey)),
                      const SizedBox(height: 10),
                      OutlinedButton(
                        onPressed: () => setState(() => _new = !_new),
                        child: Text(
                            _new ? 'Log in instead' : 'Create an account'),
                      ),
                    ]),
              ),
            ),
          ]),
        ),
      );
}

/// Curved orange top, the same shape as on the Home page.
class _AuthHeader extends StatelessWidget {
  const _AuthHeader({required this.title, required this.text});
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        clipBehavior: Clip.antiAlias,
        decoration: const BoxDecoration(
          color: Brand.orange,
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
        ),
        child: Stack(children: [
          Positioned(
            right: -24,
            bottom: -30,
            child: Icon(Icons.phone_android_rounded,
                size: 170, color: Colors.white.withValues(alpha: .16)),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
                20, MediaQuery.paddingOf(context).top + 18, 20, 28),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (Navigator.canPop(context))
                const BackButton(color: Colors.white),
              const RepairLinkName(size: 24),
              const SizedBox(height: 26),
              Text(title,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      height: 1.2,
                      fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(text,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16.5,
                      fontWeight: FontWeight.w500)),
            ]),
          ),
        ]),
      );
}

class RepairLinkName extends StatelessWidget {
  const RepairLinkName({super.key, required this.size});
  final double size;

  @override
  Widget build(BuildContext context) => Text.rich(
        const TextSpan(children: [
          TextSpan(text: 'Repair'),
          TextSpan(text: 'Link', style: TextStyle(color: Color(0xFFFFE14A))),
        ]),
        style: TextStyle(
            color: Colors.white,
            fontSize: size,
            height: 1.1,
            letterSpacing: -.5,
            fontWeight: FontWeight.w700),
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
    if (ok && context.mounted) {
      Navigator.popUntil(context, (r) => r.isFirst);
    }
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
              onPressed: () {
                // Close every open page so the login page is what is left.
                Navigator.popUntil(context, (r) => r.isFirst);
                backend.signOut();
              },
              child: const Text('Log out')),
          const SizedBox(height: 28),
          TextButton(
            onPressed: widget.onDelete,
            child: const Text('Delete my account',
                style: TextStyle(color: Color(0xFFB3261E), fontSize: 15)),
          ),
        ]),
      );
}
