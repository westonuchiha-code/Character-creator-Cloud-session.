// Writes GUIDE.md from the list of controls, so the two always agree.
// dart run tool/guide.dart
import 'dart:io';

import 'package:synth_engine/synth_engine.dart';

String _n(double v) => v == v.roundToDouble()
    ? '${v.round()}'
    : v.toStringAsFixed(3).replaceFirst(RegExp(r'0+$'), '');

String guide() {
  final b = StringBuffer(
    File('tool/guide_intro.md')
        .readAsStringSync()
        .trimRight()
        .replaceFirst('WIRINGS', _wirings())
        .replaceFirst('MOST', '${Link.most}')
        .replaceFirst('MOVERS', _movers())
        .replaceFirst('KINDS', soundKinds.join(', '))
        .replaceFirst('FIXED', _fixed()),
  )..writeln('\n\n## Every control\n');
  b.writeln(
    'Leave out what you don\'t need: a control that isn\'t in the file has its '
    'default.\n',
  );
  for (final s in sections.entries) {
    b
      ..writeln('### `${s.key}`: ${s.value}\n')
      ..writeln('| control | range | default | what it does |')
      ..writeln('|---|---|---|---|');
    // A row of steps is one list.
    final rows = {
      for (final row in listRows[s.key] ?? const <String>[])
        '${s.key}.${row}1': row,
    };
    for (final p in params.where((p) => p.section == s.key)) {
      if (rowOf(p) != null && !rows.containsKey(p.id)) continue;
      final range = p.choices != null
          ? p.choices!.map((c) => '`"$c"`').join(' ')
          : '${_n(p.min)} to ${_n(p.max)}'
                '${p.unit.isEmpty ? '' : ' ${_units[p.unit] ?? p.unit}'}'
                '${p.whole ? ', whole' : ''}';
      final def = p.choices != null
          ? '`"${p.choices![p.def.round()]}"`'
          : _n(p.def);
      b.writeln('| `${rows[p.id] ?? p.name}` | $range | $def | ${p.about} |');
    }
    b.writeln();
  }
  return '${b.toString().trimRight()}\n';
}

String _movers() => [
  for (final m in movers)
    '| `${m.id}` | ${m.bothWays ? '-1 to 1' : '0 to 1'} | ${m.about} |',
].join('\n');

String _fixed() => [
  for (final p in params)
    if (p.choices == null && !Link.canMove(p) && rowOf(p) == null) '`${p.id}`',
  'the rows of `seq`, `draw1` and `draw2`',
].join(', ');

String _wirings() => [
  for (final (i, w) in fmWiring.indexed)
    '  | `${fmWirings[i]}` | ${w.heard.map((o) => o + 1).join(', ')} | '
        '${[for (var o = 5; o >= 0; o--)
          for (var t = 0; t < 6; t++)
            if (w.into[t].contains(o)) '${o + 1} > ${t + 1}'].join(', ')} |',
].join('\n');

const _units = {
  'st': 'semitones',
  'ct': 'cents',
  'oct': 'octaves',
  's': 'seconds',
};

void main() => File('GUIDE.md').writeAsStringSync(guide());
