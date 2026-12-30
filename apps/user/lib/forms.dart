import 'package:material_ui/material_ui.dart';
import 'package:repair_core/repair_core.dart';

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
              return 'Enter the full phone number';
            }
            if (widget.email && !RegExp(r'^\S+@\S+\.\S+$').hasMatch(t)) {
              return 'Enter a correct email';
            }
            if (widget.hidden && t.length < 6) return 'Use 6 letters or more';
            return null;
          },
        ),
      ],
    ),
  );
}
