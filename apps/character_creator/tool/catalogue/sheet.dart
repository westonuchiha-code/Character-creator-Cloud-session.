// One file of the catalogue as it is written (catalogue.dart).
import 'package:character_creator/src/rows.dart';

import 'walk.dart';

/// What a kit's own lists call a choice: by the slot (a part's kind) and
/// the name on the page. Several may share a name.
class Names {
  final _by = <String, Map<String, List<(String, String)>>>{};

  void add(String slot, String label, String id, [String note = '']) =>
      ((_by[slot] ??= {})[label] ??= []).add((id, note));

  bool has(String slot) => _by.containsKey(slot);

  /// (id, note) of [label] in [slot]; [guess]: the id the design's JSON
  /// had.
  (String, String)? find(String? slot, String label, String? guess) {
    final all = _by[slot];
    if (all == null) return null;
    var name = label, at = 0;
    final twin = RegExp(r'^(.*) \((\d+)\)$').firstMatch(label);
    if (!all.containsKey(name) && twin != null) {
      name = twin[1]!;
      at = int.parse(twin[2]!) - 1;
    }
    final found = all[name];
    if (found == null) return null;
    for (final f in found) {
      if (f.$1 == guess) return f;
    }
    return at < found.length ? found[at] : null;
  }

  /// The things of [slot] not among [ids].
  Iterable<(String label, String id, String note)> left(
    String slot,
    Set<String> ids,
  ) sync* {
    for (final e in (_by[slot] ?? const {}).entries) {
      for (final (id, note) in e.value) {
        if (!ids.contains(id)) yield (e.key, id, note);
      }
    }
  }
}

/// A file being written: headings, one line a thing, and how many things.
class Sheet {
  Sheet(this.file, this.title, this.about);

  /// Its name in `catalogue/` and its title.
  final String file, title;

  /// What it covers (a line under the title).
  final String about;
  final _out = StringBuffer();
  int things = 0;

  String get text => '# $title\n\n$about\n$_out';

  void head(String s) => _out.write('\n## $s\n\n');
  void sub(String s) => _out.write('\n### $s\n\n');
  void line(String s) => _out.writeln('- $s');
  void say(String s) => _out.write('$s\n\n');

  /// A thing a game can take: its name, its id, and [more] about it.
  void thing(String label, String? id, [String more = '']) {
    things++;
    line('${_named(label, id)}${more.isEmpty ? '' : ': $more'}');
  }

  /// Several things on one line under [name].
  void together(String name, Iterable<(String, String?)> all) {
    if (all.isEmpty) return;
    things += all.length;
    line('**$name**: ${joined(all.map((a) => _named(a.$1, a.$2)))}');
  }

  // ---- the rows of a creator's pages

  final _lists = <String, String>{};
  final _wide = <(Set<String>, String)>[];

  /// Keeps [labels] as a list known by [name]: a long row of nothing but
  /// some of them says so instead of listing them again.
  void known(Iterable<String> labels, String name) =>
      _wide.add((labels.toSet(), name));

  String? _knownAs(Iterable<String> labels) {
    final plain = {
      for (final l in labels)
        if (!_nothing.contains(l)) l.replaceFirst(RegExp(r' \(\d+\)$'), ''),
    };
    if (plain.length < 10) return null;
    for (final (all, name) in _wide) {
      if (all.containsAll(plain)) return name;
    }
    return null;
  }

  static String _sign(Iterable<String> labels) =>
      (labels.where((l) => !_nothing.contains(l)).toSet().toList()..sort())
          .join('|');
  static const _nothing = {'None', 'As the track', 'As the room', 'No'};

  /// Every row of [rows], page by page. [names]: the kit's own ids, by
  /// slot; [slotOf]: which slot a row is (the default: a part's row id,
  /// else the last word of where it is kept). [about]: more to say of an
  /// id of a slot. [skip]: rows listed somewhere else.
  void pages(
    List<SeenRow> rows, {
    Names? names,
    String? Function(SeenRow r)? slotOf,
    String Function(String slot, String id)? about,
    bool Function(SeenRow r)? skip,
    bool leftovers = true,
  }) {
    final n = names ?? Names();
    final by = <String, List<SeenRow>>{};
    for (final r in rows) {
      if (!(skip?.call(r) ?? false)) (by[r.page] ??= []).add(r);
    }
    final met = <String, Set<String>>{};
    for (final MapEntry(key: page, value: list) in by.entries) {
      final colours = <String>{}, sliders = <String>{}, more = <String>{};
      final shorts = <String>{};
      final longs = <(SeenRow, String, List<(String, String?, String)>)>[];
      for (final r in list) {
        final row = r.row;
        switch (row) {
          case ColourRow():
            colours.add(row.label);
          case NumberRow():
            final f = row.format ?? metres;
            sliders.add('${row.label} ${f(row.min)} to ${f(row.max)}');
          case SwitchRow() || ActionRow():
            more.add(row.label);
          case ChoiceRow():
            final slot = slotOf != null ? slotOf(r) : _slot(r);
            final got = <(String, String?, String)>[];
            for (final c in r.choices.values) {
              final guess = r.idOf(c);
              final own = n.find(slot, c.label, guess);
              if (own != null) (met[slot!] ??= {}).add(own.$1);
              final id = own?.$1 ?? (n.has(slot ?? '') ? null : guess);
              final say = [
                if (own != null && own.$2.isNotEmpty) own.$2,
                if (id != null && slot != null)
                  if (about?.call(slot, id) case final a? when a.isNotEmpty) a,
              ].join('; ');
              got.add((c.label, id, say));
            }
            if (got.isEmpty) continue;
            final sign = _sign(got.map((g) => g.$1));
            final again = _lists[sign] ?? _knownAs(got.map((g) => g.$1));
            final where = _where(r);
            if (again == 'the same as ${row.label} on $page') continue;
            if (again != null && got.length > 4) {
              shorts.add('**${row.label}**$where: $again');
              continue;
            }
            if (got.length > 4) {
              _lists[sign] = 'the same as ${row.label} on $page';
            }
            if (got.any((g) => g.$3.isNotEmpty) ||
                got.length > 14 && got.any((g) => g.$2 != null)) {
              longs.add((r, where, got));
            } else {
              final fresh = shorts.add(
                '**${row.label}**$where: '
                '${joined(got.map((g) => _named(g.$1, g.$2)))}',
              );
              if (fresh) things += got.length;
            }
          default:
        }
      }
      head(page);
      for (final s in shorts) {
        line(s);
      }
      if (sliders.isNotEmpty) line('**Sliders**: ${sliders.join(', ')}');
      if (colours.isNotEmpty) {
        line('**Colours of your own**: ${colours.join(', ')}');
      }
      if (more.isNotEmpty) line('**Also**: ${more.join(', ')}');
      for (final (r, where, got) in longs) {
        sub('$page: ${r.row.label}$where');
        for (final (label, id, more) in got) {
          thing(label, id, more);
        }
      }
    }
    if (!leftovers) return;
    for (final slot in met.keys) {
      final rest = n.left(slot, met[slot]!).toList();
      if (rest.isEmpty) continue;
      sub('$slot: more in the kit, not offered on the pages');
      for (final (label, id, note) in rest) {
        thing(label, id, note);
      }
    }
  }

  static String? _slot(SeenRow r) {
    final id = r.row.id;
    if (id.startsWith('part:')) return id.substring(5);
    return r.place?.split('.').last;
  }

  static String _where(SeenRow r) {
    final p = r.place?.replaceAll(RegExp(r'\.\d+(?=\.|$)'), '[]');
    return [
      if (p != null) ' (`$p`)',
      if (r.shownWith != null) ' [with ${r.shownWith}]',
    ].join();
  }

  /// [v] with no more figures than it needs.
  static String metres(double v) => v == v.roundToDouble()
      ? '${v.round()}'
      : v.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '');

  /// Names on one line, told apart even when one has a comma in it.
  static String joined(Iterable<String> names) =>
      names.join(names.any((n) => n.contains(',')) ? ' / ' : ', ');

  static String _named(String label, String? id) =>
      id == null ? label : '$label `$id`';
}
