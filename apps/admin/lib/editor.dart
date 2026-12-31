import 'package:material_ui/material_ui.dart';
import 'package:repair_core/repair_core.dart';

import 'schema.dart';

const _colors = [
  '1565D8',
  'D32F2F',
  '17181C',
  '0B4FA8',
  '1428A0',
  '0072BC',
  '12804A',
  '00925B', //
  'FFDD00', 'FF6900', 'D81E2C', '7A2BBF', '4A4D55',
];

/// Builds a form from a [Section] and saves one record.
class EditorScreen extends StatefulWidget {
  const EditorScreen(this.section, {super.key, this.doc, this.fixedId});
  final Section section;
  final Doc? doc;

  /// Always save to this record, e.g. the single settings record.
  final String? fixedId;

  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> {
  final _form = GlobalKey<FormState>();
  final _text = <String, TextEditingController>{};
  final _value = <String, dynamic>{};
  bool _uploading = false;

  static bool _typed(Kind k) => const {
    Kind.text,
    Kind.long,
    Kind.number,
    Kind.lines,
    Kind.file,
  }.contains(k);

  @override
  void initState() {
    super.initState();
    for (final f in widget.section.fields) {
      final v =
          (widget.doc?.data.containsKey(f.key) ?? false)
              ? widget.doc!.data[f.key]
              : f.start;
      if (_typed(f.kind)) {
        _text[f.key] = TextEditingController(
          text: v is List ? v.join('\n') : '${v ?? ''}',
        );
      } else {
        _value[f.key] = v ?? (f.kind == Kind.yesNo ? f.start ?? false : '');
      }
    }
  }

  @override
  void dispose() {
    for (final c in _text.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) {
      toast(context, 'Please fill in the red boxes.');
      return;
    }
    final data = <String, dynamic>{};
    for (final f in widget.section.fields) {
      final t = _text[f.key]?.text.trim() ?? '';
      data[f.key] = switch (f.kind) {
        Kind.number => t.isEmpty ? null : num.parse(t.replaceAll(',', '')),
        Kind.lines => [
          for (final l in t.split('\n'))
            if (l.trim().isNotEmpty) l.trim(),
        ],
        Kind.text || Kind.long || Kind.file => t,
        _ => _value[f.key],
      };
    }
    final id = widget.fixedId ?? widget.doc?.id;
    final ok = await attempt(
      context,
      () => id == null
          ? backend.add(widget.section.col, {...data, 'createdAt': nowMs()})
          : backend.set(widget.section.col, id, data),
      done: 'Saved',
    );
    if (ok && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        widget.fixedId != null
            ? widget.section.title
            : '${widget.doc == null ? 'Add' : 'Change'} ${widget.section.one}',
      ),
    ),
    bottomNavigationBar: SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          8,
          16,
          12 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: BusyButton(label: 'Save', onPressed: _uploading ? null : _save),
      ),
    ),
    body: Form(
      key: _form,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final f in widget.section.fields) ...[
              if (f.kind != Kind.yesNo) ...[
                Text(
                  f.label,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
              ],
              _input(f),
              const SizedBox(height: 20),
            ],
          ],
        ),
      ),
    ),
  );

  String? _check(F f, String? v) {
    final t = (v ?? '').trim();
    if (t.isEmpty) return f.need ? 'Please fill this in' : null;
    if (f.kind == Kind.number) {
      final n = num.tryParse(t.replaceAll(',', ''));
      if (n == null || n < 0) return 'Use numbers only';
    }
    if ((f.kind == Kind.file || f.key == 'link') &&
        !RegExp(r'^(https?://|data:|asset:)').hasMatch(t)) {
      return 'The link must start with https://';
    }
    return null;
  }

  Widget _input(F f) {
    switch (f.kind) {
      case Kind.text || Kind.long || Kind.number || Kind.lines:
        return TextFormField(
          key: ValueKey(f.key),
          controller: _text[f.key],
          minLines: f.kind == Kind.long
              ? 3
              : f.kind == Kind.lines
              ? 4
              : 1,
          maxLines: f.kind == Kind.long || f.kind == Kind.lines ? 14 : 1,
          keyboardType: f.kind == Kind.number ? TextInputType.number : null,
          style: const TextStyle(fontSize: 16),
          decoration: InputDecoration(hintText: f.hint),
          validator: (v) => _check(f, v),
        );
      case Kind.file:
        final c = _text[f.key]!;
        final uploaded = c.text.startsWith('data:');
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (uploaded)
              const Text('File added ✓', style: TextStyle(fontSize: 16))
            else
              TextFormField(
                key: ValueKey(f.key),
                controller: c,
                decoration: InputDecoration(hintText: f.hint),
                validator: (v) => _check(f, v),
              ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _uploading
                  ? null
                  : () async {
                      setState(() => _uploading = true);
                      await attempt(context, () async {
                        final url = await pickAndUploadFile();
                        if (url != null) c.text = url;
                      });
                      if (mounted) setState(() => _uploading = false);
                    },
              icon: const Icon(Icons.upload_file_rounded),
              label: Text(
                _uploading ? 'Uploading…' : 'Or choose a file from this phone',
              ),
            ),
          ],
        );
      case Kind.yesNo:
        return SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(
            f.label,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          value: _value[f.key] == true,
          onChanged: (v) => setState(() => _value[f.key] = v),
        );
      case Kind.image:
        return Column(
          children: [
            PhotoField(
              value: '${_value[f.key]}',
              onChanged: (v) {
                if (mounted) setState(() => _value[f.key] = v);
              },
            ),
            if ('${_value[f.key]}'.isNotEmpty)
              TextButton(
                onPressed: () => setState(() => _value[f.key] = ''),
                child: const Text('Remove photo'),
              ),
          ],
        );
      case Kind.color:
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final c in _colors)
              Semantics(
                button: true,
                selected: _value[f.key] == c,
                label: 'Colour $c',
                child: InkWell(
                  onTap: () => setState(() => _value[f.key] = c),
                  customBorder: const CircleBorder(),
                  child: CircleAvatar(
                    radius: 24,
                    backgroundColor: colorOf(c),
                    child: _value[f.key] == c
                        ? Icon(Icons.check_rounded, color: textOn(colorOf(c)))
                        : null,
                  ),
                ),
              ),
          ],
        );
      case Kind.icon:
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final e in appIcons.entries)
              IconButton(
                tooltip: e.key,
                isSelected: _value[f.key] == e.key,
                style: IconButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  backgroundColor: _value[f.key] == e.key
                      ? Brand.main
                      : Brand.paper,
                  foregroundColor: _value[f.key] == e.key
                      ? Colors.white
                      : Brand.ink,
                ),
                onPressed: () => setState(() => _value[f.key] = e.key),
                icon: Icon(e.value),
              ),
          ],
        );
      case Kind.choice:
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final e in f.options.entries)
              ChoiceChip(
                label: Text(e.value),
                selected: _value[f.key] == e.key,
                showCheckmark: false,
                selectedColor: Brand.mainDark,
                labelStyle: TextStyle(
                  fontSize: 15,
                  color: _value[f.key] == e.key ? Colors.white : Brand.ink,
                ),
                onSelected: (_) => setState(() => _value[f.key] = e.key),
              ),
          ],
        );
      case Kind.ref:
        return RefPicker(
          col: f.ref,
          value: '${_value[f.key]}',
          need: f.need,
          // A folder cannot be put inside itself.
          exclude: f.ref == widget.section.col ? widget.doc?.id : null,
          onChanged: (v) => setState(() => _value[f.key] = v),
        );
    }
  }
}

/// Shows the chosen record of [col] and opens a page of cards to change it.
class RefPicker extends StatelessWidget {
  const RefPicker({
    super.key,
    required this.col,
    required this.value,
    required this.onChanged,
    this.need = false,
    this.exclude,
  });
  final String col;
  final String value;
  final bool need;
  final String? exclude;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => Watch(
    col,
    builder: (context, docs) {
      docs
        ..removeWhere((d) => d.id == exclude)
        ..sort(byOrder);
      final chosen = docs.where((d) => d.id == value).firstOrNull;
      return FormField<String>(
        validator: (_) => need && chosen == null ? 'Please choose one' : null,
        builder: (field) => Semantics(
          button: true,
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () async {
              final id = await Navigator.push<String>(
                context,
                MaterialPageRoute(
                  builder: (_) => _ChooseScreen(docs, value, need),
                ),
              );
              if (id != null) onChanged(id);
            },
            child: InputDecorator(
              decoration: InputDecoration(
                errorText: field.errorText,
                suffixIcon: const Icon(Icons.chevron_right_rounded),
              ),
              child: Text(
                chosen?.s('name') ?? 'Tap to choose',
                style: TextStyle(
                  fontSize: 16,
                  color: chosen == null ? Brand.grey : Brand.ink,
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _ChooseScreen extends StatefulWidget {
  const _ChooseScreen(this.docs, this.value, this.need);
  final List<Doc> docs;
  final String value;
  final bool need;

  @override
  State<_ChooseScreen> createState() => _ChooseScreenState();
}

class _ChooseScreenState extends State<_ChooseScreen> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final found = [
      for (final d in widget.docs)
        if (phoneMatches('${d.s('name')} ${d.s('code')}', _q)) d,
    ];
    final none = !widget.need && _q.isEmpty;
    Widget card(String id, String name, String sub) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TapCard(
        onTap: () => Navigator.pop(context, id),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (sub.isNotEmpty)
                    Text(
                      sub,
                      style: const TextStyle(fontSize: 14, color: Brand.grey),
                    ),
                ],
              ),
            ),
            if (id == widget.value)
              const Icon(Icons.check_circle_rounded, color: Brand.main),
          ],
        ),
      ),
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Choose one')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: TextField(
              onChanged: (v) => setState(() => _q = v),
              decoration: const InputDecoration(
                hintText: 'Search',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
          ),
          Expanded(
            child: found.isEmpty && !none
                ? const EmptyState(
                    icon: Icons.search_off_rounded,
                    title: 'Not found',
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: found.length + (none ? 1 : 0),
                    itemBuilder: (_, i) {
                      if (none && i == 0) return card('', 'None', '');
                      final d = found[none ? i - 1 : i];
                      return card(d.id, d.s('name'), d.s('code'));
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
