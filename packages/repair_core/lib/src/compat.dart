/// Tools for "which phones share this part" lists.
library;

final _notWord = RegExp(r'[^\p{L}\p{N}+]+', unicode: true);
final _numbered = RegExp(r'^\s*\d{1,4}\s*[.)]\s*');

/// `Tecno  SPARK-7` -> `tecnospark7`, so spacing and case never matter.
String compact(String text) => text.toLowerCase().replaceAll(_notWord, '');

List<String> _words(String text) => text
    .toLowerCase()
    .split(_notWord)
    .where((w) => w.isNotEmpty)
    .toList();

/// True when [query] describes [text]: "spark7", "SPARK 7" and "7 spark"
/// all match "Tecno Spark 7".
bool phoneMatches(String text, String query) {
  final q = compact(query);
  if (q.isEmpty) return true;
  if (compact(text).contains(q)) return true;
  final words = _words(text);
  return _words(query).every((w) => words.any((t) => t.startsWith(w)));
}

/// 0 is the best match. Used to put "Spark 7" before "Spark 7T".
int matchRank(Iterable<String> texts, String query) {
  final q = compact(query);
  var best = 3;
  for (final t in texts) {
    final c = compact(t);
    final rank = c == q
        ? 0
        : c.endsWith(q)
            ? 1
            : phoneMatches(t, query)
                ? 2
                : 3;
    if (rank < best) best = rank;
  }
  return best;
}

/// Turns pasted text into groups of phones that share a part.
///
/// Understands the way technicians share lists: phones joined by `=`, each
/// group on its own line or starting with a number ("3. Tecno KE5 = ..."),
/// long groups wrapped over several lines, and trailing ticks or emoji.
/// Duplicates inside a group are dropped. Groups with one phone are ignored.
List<List<String>> parseCompatText(String text) {
  final chunks = <String>[];
  var open = false; // the last chunk may still continue on the next line
  var openNumbered = false;
  for (final raw in text.split('\n')) {
    final line = raw.trim();
    if (line.isEmpty) {
      open = false;
      continue;
    }
    final numbered = _numbered.hasMatch(line);
    final joins = open &&
        !numbered &&
        (openNumbered || line.startsWith('=') || chunks.last.endsWith('='));
    if (joins) {
      chunks.last = '${chunks.last} $line';
    } else {
      chunks.add(line);
      openNumbered = numbered;
    }
    open = true;
  }

  final groups = <List<String>>[];
  for (final chunk in chunks) {
    final seen = <String>{};
    final phones = <String>[];
    for (final part in chunk.replaceFirst(_numbered, '').split('=')) {
      final name = part
          .replaceAll(RegExp(r'[^\p{L}\p{N}+\-/(). ]', unicode: true), ' ')
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
      final key = compact(name);
      if (key.isNotEmpty && seen.add(key)) phones.add(name);
    }
    if (phones.length > 1) groups.add(phones);
  }
  return groups;
}

/// Google Drive "share" links open a web page, not the file. This returns the
/// address of the file itself and leaves every other link alone.
String directLink(String url) {
  final u = Uri.tryParse(url.trim());
  if (u == null || u.host != 'drive.google.com') return url.trim();
  final m = RegExp(r'/file/d/([\w-]+)').firstMatch(u.path);
  final id = m?.group(1) ?? u.queryParameters['id'];
  return id == null
      ? url.trim()
      : 'https://drive.google.com/uc?export=download&id=$id';
}

/// `1250000` -> `1,250,000`
String thousands(num value) => value.round().toString().replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},');
