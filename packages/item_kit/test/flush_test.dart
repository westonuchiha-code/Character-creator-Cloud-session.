// Flush-surface check (package:engine3d/flush_check.dart) for every
// container with every cap it takes (with a label, liquid and floaties),
// and every ready-made item: each drawn alone from 16 turns at 3 heights
// (48 views), the engine's order against a depth-buffered drawing of the
// same triangles. Wrong pixels per 10000 must stay under [_limit], and no
// two triangles may lie flat on each other (docs/MODEL_RULES.md).
// FLUSH_OUT=<file> writes the numbers (name, per 10000, worst view,
// coplanar cm²) there too.
import 'dart:io';

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_kit/item_kit.dart';

/// Wrong pixels per 10000 an item may have (as weapons and vehicles).
const _limit = 15;

/// Every container with every cap it takes.
Iterable<GameItemDesign> everyCombo() sync* {
  for (final c in containerSpecs) {
    for (final cap in c.caps) {
      yield ItemKit.repair(
        GameItemDesign(
          name: '${c.id}+$cap',
          parts: {
            'container': c.id,
            'cap': cap,
            'material': c.material == 'opaque' || c.material == 'paper'
                ? 'plastic'
                : c.material,
            'label': 'wrap',
            'neckLabel': 'band',
            'floaties': 'orbitz',
            'fizz': 'on',
            'smoke': 'on',
          },
        ),
      );
    }
  }
}

/// Keys, coins and gems: every bow with every shaft, every bit on every
/// shaft (collars, bow finishes and extras rotating through them), every
/// coin shape with every rim it takes (extras rotating), every gem cut
/// with every setting it takes.
Iterable<GameItemDesign> familyCombos() sync* {
  List<String> ids(String slot) => [for (final o in ItemKit.slot(slot)!.options) o.id];
  final bows = ids('bow'), shafts = ids('shaft'), bits = ids('bit');
  final collars = ids('collar'), covers = ids('bowCover'), extras = ids('keyExtra');
  var i = 0;
  GameItemDesign key(Map<String, String> parts) => ItemKit.repair(GameItemDesign(
      name: 'key:${parts.values.join('+')}', family: 'key', parts: parts,
      sliders: {'keyCut': (i % 9) / 4 - 1}));
  for (final b in bows) {
    for (final s in shafts) {
      i++;
      yield key({'bow': b, 'shaft': s, 'bit': bits[i % bits.length],
        'collar': collars[i % collars.length], 'bowCover': covers[i % covers.length],
        'keyExtra': extras[i % extras.length]});
    }
  }
  for (final s in shafts) {
    for (final b in bits) {
      i++;
      yield key({'bow': bows[i % bows.length], 'shaft': s, 'bit': b,
        'collar': collars[i % collars.length]});
    }
  }
  final coinExtras = ids('coinExtra');
  for (final sh in ids('coinShape')) {
    final probe = ItemKit.repair(GameItemDesign(family: 'coin', parts: {'coinShape': sh}));
    for (final r in ItemKit.slot('rim')!.optionsFor(probe)) {
      i++;
      yield ItemKit.repair(GameItemDesign(name: 'coin:$sh+${r.id}', family: 'coin',
          parts: {'coinShape': sh, 'rim': r.id, 'coinExtra': coinExtras[i % coinExtras.length]},
          sliders: {'stackCount': 4.0 + i % 8}));
    }
  }
  for (final c in ids('cut')) {
    final probe = ItemKit.repair(GameItemDesign(family: 'gem', parts: {'cut': c}));
    for (final s in ItemKit.slot('setting')!.optionsFor(probe)) {
      i++;
      yield ItemKit.repair(GameItemDesign(name: 'gem:$c+${s.id}', family: 'gem',
          parts: {'cut': c, 'setting': s.id, 'gemGlow': i.isEven ? 'on' : 'off'}));
    }
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('every container and cap, and the ready-made items, draw in order', () async {
    final out = StringBuffer();
    final bad = <String>[];
    final only = Platform.environment['FLUSH_ONLY'];
    for (final d in [...everyCombo(), ...familyCombos(), ...gameItemPresets]) {
      if (only != null && !d.name.contains(only)) continue;
      final v = await buildItemNode(d);
      final scene = Scene(sky: 0xFF000000)..root.add(v.root);
      final r = flushCheck(d.name, scene, subject: v.root);
      r.coplanar = coplanarLayers(v.root).values.fold(0.0, (a, b) => a + b);
      out.writeln(
        '${d.name}\t${r.per10k.toStringAsFixed(1)}\t'
        '${r.worst.toStringAsFixed(0)}\t'
        '${(r.coplanar * 1e4).toStringAsFixed(2)}',
      );
      if (r.per10k > _limit || r.coplanar * 1e4 > 0) {
        bad.add('$r ${coplanarLayers(v.root)}');
      }
      v.dispose();
    }
    final path = Platform.environment['FLUSH_OUT'];
    if (path != null) File(path).writeAsStringSync(out.toString());
    expect(bad, isEmpty);
  }, timeout: const Timeout(Duration(minutes: 30)));
}
