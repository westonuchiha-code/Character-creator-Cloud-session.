// Flush-surface check (package:engine3d/flush_check.dart) for every
// container with every cap it takes (with a label, liquid and floaties),
// every book type with every spine it takes (at its size extremes),
// every box type in every state it takes (contents, sizes),
// every spiky ball's spike type, layout and fitting (sizes, bodies),
// every orb shape in every material and pattern (sizes, stands, piles),
// every chest kind with every lid, state, trim and lock it takes (bodies,
// contents and sizes in turn),
// and every ready-made item: each drawn alone from 16 turns at 3 heights
// (48 views), the engine's order against a depth-buffered drawing of the
// same triangles. Wrong pixels per 10000 must stay under [_limit], and no
// two triangles may lie flat on each other (docs/MODEL_RULES.md).
// FLUSH_OUT=<file> writes the numbers (name, per 10000, worst view,
// coplanar cm²) there too.
// FLUSH_ONLY=<part of a name> checks only those; FLUSH_PART=2/4 the second
// quarter of what is picked (run the four side by side: the whole takes
// long). All three are environment variables, not --dart-define.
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

/// Books: every type with every spine, cover material and page edge it
/// takes (rotating), at the slider extremes too; every type with each
/// corner, closure and ribbon it takes, art and titles rotating; and
/// each extra (obi, tabs, clear jacket, sticker, library label, tape)
/// alone and all together on every spine.
Iterable<GameItemDesign> bookCombos() sync* {
  var i = 0;
  for (final t in ItemKit.slot('bookType')!.options) {
    final probe = ItemKit.repair(
      GameItemDesign(family: 'book', parts: {'bookType': t.id}),
    );
    final mats = ItemKit.slot('bookMaterial')!.optionsFor(probe);
    final edges = ItemKit.slot('bookEdges')!.optionsFor(probe);
    final layouts = ItemKit.slot('bookLayout')!.optionsFor(probe);
    final emblems = ItemKit.slot('bookEmblem')!.options;
    for (final s in ItemKit.slot('bookSpine')!.optionsFor(probe)) {
      for (final v in const [-1.0, 0.0, 1.0]) {
        i++;
        yield ItemKit.repair(
          GameItemDesign(
            name: 'book:${t.id}+${s.id}+$v',
            family: 'book',
            parts: {
              'bookType': t.id,
              'bookSpine': s.id,
              'bookMaterial': mats[i % mats.length].id,
              'bookEdges': edges[i % edges.length].id,
              'bookLayout': layouts[i % layouts.length].id,
              'bookEmblem': emblems[i % emblems.length].id,
            },
            sliders: {
              'bookThick': v,
              'bookHeight': -v * 0.5,
              'bookWidth': v * 0.7,
            },
          ),
        );
      }
    }
    // The new parts: each corner, closure and ribbon the type takes, on
    // each spine, at a thin and a thick size.
    for (final c in ItemKit.slot('bookCorners')!.optionsFor(probe)) {
      for (final cl in ItemKit.slot('bookClosure')!.optionsFor(probe)) {
        for (final r in ItemKit.slot('bookRibbon')!.optionsFor(probe)) {
          if (c.id == 'plain' && cl.id == 'none' && r.id == 'none') continue;
          i++;
          final spines = ItemKit.slot('bookSpine')!.optionsFor(probe);
          yield ItemKit.repair(
            GameItemDesign(
              name: 'book:${t.id}+${c.id}+${cl.id}+${r.id}',
              family: 'book',
              parts: {
                'bookType': t.id,
                'bookCorners': c.id,
                'bookClosure': cl.id,
                'bookRibbon': r.id,
                'bookSpine': spines[i % spines.length].id,
                'bookBorder': i.isEven ? 'double' : 'line',
              },
              sliders: {
                'bookThick': (i % 3 - 1).toDouble(),
                'bookWidth': (i % 2) * 0.8 - 0.4,
              },
            ),
          );
        }
      }
    }
    // Step 2's parts: each extra alone on every spine the type takes (at
    // a thin and a thick size), then all of them at once.
    const extras = {
      'bookObi': 'obi',
      'bookTabs': 'tabs',
      'bookJacket': 'clear',
      'bookSticker': 'price',
      'bookLabel': 'library',
      'bookTape': 'tape',
    };
    for (final s in ItemKit.slot('bookSpine')!.optionsFor(probe)) {
      final onSpine = probe.withPart('bookSpine', s.id);
      for (final e in extras.entries) {
        if (!ItemKit.slot(e.key)!
            .optionsFor(onSpine)
            .any((o) => o.id == e.value)) {
          continue;
        }
        i++;
        yield ItemKit.repair(
          GameItemDesign(
            name: 'book:${t.id}+${s.id}+${e.value}',
            family: 'book',
            parts: {'bookType': t.id, 'bookSpine': s.id, e.key: e.value},
            sliders: {
              'bookThick': i.isEven ? -1 : 1,
              'bookHeight': (i % 3 - 1) * 0.5,
            },
          ),
        );
      }
      i++;
      yield ItemKit.repair(
        GameItemDesign(
          name: 'book:${t.id}+${s.id}+all extras',
          family: 'book',
          parts: {'bookType': t.id, 'bookSpine': s.id, ...extras},
          sliders: {'bookThick': (i % 3 - 1).toDouble()},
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
  List<String> ids(String slot) => [
    for (final o in ItemKit.slot(slot)!.options) o.id,
  ];
  final bows = ids('bow'), shafts = ids('shaft'), bits = ids('bit');
  final collars = ids('collar'),
      covers = ids('bowCover'),
      extras = ids('keyExtra');
  var i = 0;
  GameItemDesign key(Map<String, String> parts) => ItemKit.repair(
    GameItemDesign(
      name: 'key:${parts.values.join('+')}',
      family: 'key',
      parts: parts,
      sliders: {'keyCut': (i % 9) / 4 - 1},
    ),
  );
  for (final b in bows) {
    for (final s in shafts) {
      i++;
      yield key({
        'bow': b,
        'shaft': s,
        'bit': bits[i % bits.length],
        'collar': collars[i % collars.length],
        'bowCover': covers[i % covers.length],
        'keyExtra': extras[i % extras.length],
      });
    }
  }
  for (final s in shafts) {
    for (final b in bits) {
      i++;
      yield key({
        'bow': bows[i % bows.length],
        'shaft': s,
        'bit': b,
        'collar': collars[i % collars.length],
      });
    }
  }
  final coinExtras = ids('coinExtra');
  for (final sh in ids('coinShape')) {
    final probe = ItemKit.repair(
      GameItemDesign(family: 'coin', parts: {'coinShape': sh}),
    );
    for (final r in ItemKit.slot('rim')!.optionsFor(probe)) {
      i++;
      yield ItemKit.repair(
        GameItemDesign(
          name: 'coin:$sh+${r.id}',
          family: 'coin',
          parts: {
            'coinShape': sh,
            'rim': r.id,
            'coinExtra': coinExtras[i % coinExtras.length],
          },
          sliders: {'stackCount': 4.0 + i % 8},
        ),
      );
    }
  }
  for (final c in ids('cut')) {
    final probe = ItemKit.repair(
      GameItemDesign(family: 'gem', parts: {'cut': c}),
    );
    for (final s in ItemKit.slot('setting')!.optionsFor(probe)) {
      i++;
      yield ItemKit.repair(
        GameItemDesign(
          name: 'gem:$c+${s.id}',
          family: 'gem',
          parts: {
            'cut': c,
            'setting': s.id,
            'gemGlow': i.isEven ? 'on' : 'off',
          },
        ),
      );
    }
  }
}

/// Boxes: every type in every state it takes, with each kind of
/// contents where it is open, at three sizes (materials, markings and
/// wear rotating).
Iterable<GameItemDesign> boxCombos() sync* {
  const materials = ['kraft', 'white', 'board', 'printed'];
  const scribbles = ['none', 'arrow', 'word'];
  var i = 0;
  for (final b in boxSpecs) {
    for (final st in b.states) {
      final shows = st == 'open' || st == 'half';
      for (final fill in shows ? b.fills : [b.fills.first]) {
        for (final v in const [-1.0, 0.0, 1.0]) {
          i++;
          yield ItemKit.repair(
            GameItemDesign(
              name: 'box:${b.id}+$st+$fill+$v',
              family: 'box',
              parts: {
                'boxType': b.id,
                'boxState': st,
                'boxFill': fill,
                'boxMaterial': materials[i % 4],
                'boxPrint': i.isEven ? 'sparkle' : 'none',
                'boxLabel': i % 3 == 0 ? 'none' : 'label',
                'boxIcons': i % 3 == 1 ? 'none' : 'icons',
                'boxScribble': scribbles[i % 3],
              },
              sliders: {
                'boxWidth': v,
                'boxHeight': -v * 0.6,
                'boxDepth': v * 0.8,
                'boxWear': (i % 3) / 2,
              },
            ),
          );
          // (A tall, narrow one too.)
          if (v == 0) {
            yield ItemKit.repair(
              GameItemDesign(
                name: 'box:${b.id}+$st+$fill+tall',
                family: 'box',
                parts: {'boxType': b.id, 'boxState': st, 'boxFill': fill},
                sliders: {
                  'boxWidth': -1,
                  'boxHeight': 1,
                  'boxDepth': -1,
                  'boxWear': 1,
                },
              ),
            );
          }
        }
      }
    }
  }
}

/// Spiky balls: every spike type with every layout, on each body (in
/// turn), at the size, length and thickness extremes; and every fitting
/// with every layout and type it can meet.
Iterable<GameItemDesign> spikeCombos() sync* {
  const bodies = ['smooth', 'emboss', 'ridges', 'halves'];
  const finishes = ['gloss', 'soft', 'rusty', 'military', 'cast'];
  const mixes = ['one', 'two', 'four'];
  var i = 0;
  for (final t in ItemKit.slot('spikeType')!.options) {
    for (final l in spikeLayouts) {
      for (final v in const [-1.0, 0.0, 1.0]) {
        i++;
        yield ItemKit.repair(
          GameItemDesign(
            name: 'spike:${t.id}+$l+$v',
            family: 'spikeball',
            parts: {
              'spikeKind': 'toy',
              'spikeType': t.id,
              'spikeLayout': l,
              'spikeBody': bodies[i % 4],
              'spikeFinish': finishes[i % 5],
              'spikeMix': mixes[i % 3],
            },
            sliders: {
              'spikeSize': v,
              'spikeLength': i.isEven ? v : -v,
              'spikeThick': v,
              'spikeWear': (i % 3) / 2,
            },
          ),
        );
      }
    }
  }
  for (final f in ItemKit.slot('spikeFitting')!.options) {
    if (f.id == 'none') continue;
    for (final l in spikeLayouts) {
      for (final v in const [-1.0, 1.0]) {
        i++;
        final t = ItemKit.slot('spikeType')!.options[i % 5].id;
        yield ItemKit.repair(
          GameItemDesign(
            name: 'spike:${f.id}+$t+$l+$v',
            family: 'spikeball',
            parts: {
              'spikeKind': 'bomb',
              'spikeFitting': f.id,
              'spikeType': t,
              'spikeLayout': l,
              'spikeBody': bodies[i % 4],
            },
            sliders: {'spikeSize': v, 'spikeLength': v, 'spikeThick': v},
          ),
        );
      }
    }
  }
}

/// Orbs: every shape in every material (patterns and sparkle in turn)
/// at the size and squash extremes; every pattern in clear glass and
/// solid; every stand under every shape; a jar and a bowl of each
/// material.
Iterable<GameItemDesign> orbCombos() sync* {
  final shapes = ItemKit.slot('orbShape')!.options;
  final patterns = ItemKit.slot('orbPattern')!.options;
  final materials = ItemKit.slot('orbMaterial')!.options;
  const sparkles = ['none', 'glitter', 'aventurine'];
  const mixes = ['one', 'two', 'three'];
  const kinds = ['bead', 'marble', 'crystal'];
  GameItemDesign orb(
    String name,
    String kind,
    Map<String, String> parts, [
    Map<String, double> sliders = const {},
  ]) => ItemKit.repair(
    GameItemDesign(
      name: 'orb:$name',
      family: 'orb',
      parts: {'orbKind': kind, 'orbStand': 'none', ...parts},
      sliders: sliders,
    ),
  );
  var i = 0;
  for (final s in shapes) {
    for (final m in materials) {
      i++;
      final v = const [-1.0, 0.0, 1.0][i % 3];
      yield orb(
        '${s.id}+${m.id}+$v',
        kinds[i % 3],
        {
          'orbShape': s.id,
          'orbMaterial': m.id,
          'orbPattern': patterns[i % patterns.length].id,
          'orbSparkle': sparkles[i % 3],
          'orbMix': mixes[i % 3],
        },
        {'orbSize': v, 'orbSquash': i.isEven ? v : -v, 'orbTwist': v},
      );
    }
  }
  for (final p in patterns) {
    for (final m in const ['core', 'tinted', 'gloss', 'glow']) {
      i++;
      yield orb(
        '${p.id}+$m',
        const ['marble', 'shooter', 'eye'][i % 3],
        {'orbPattern': p.id, 'orbMaterial': m, 'orbMix': 'three'},
        {'orbTwist': i.isEven ? 1 : -1, 'orbDetail': i % 3 - 1},
      );
    }
  }
  for (final st in const ['ring', 'cup', 'claw']) {
    for (final s in shapes) {
      for (final v in const [-1.0, 1.0]) {
        i++;
        yield orb(
          '$st+${s.id}+$v',
          kinds[i % 3],
          {
            'orbStand': st,
            'orbShape': s.id,
            'orbMaterial': materials[i % materials.length].id,
            'orbPattern': patterns[i % patterns.length].id,
          },
          {'orbSize': v, 'orbSquash': i % 4 == 0 ? -v : 0},
        );
      }
    }
  }
  for (final g in const ['jar', 'bowl']) {
    for (final m in materials) {
      i++;
      yield orb(
        '$g+${m.id}',
        const ['bead', 'marble', 'bouncy'][i % 3],
        {
          'orbGroup': g,
          'orbMaterial': m.id,
          'orbShape': shapes[i % shapes.length].id,
          'orbPattern': patterns[i % patterns.length].id,
        },
        {
          'orbSize': const [-1.0, 0.0, 1.0][i % 3],
        },
      );
    }
  }
}

/// Every chest kind with every lid, state, trim and lock it takes.
Iterable<GameItemDesign> chestCombos() sync* {
  var i = 0;
  for (final k in chestSpecs) {
    for (final lid in k.lids) {
      for (final state in const ['closed', 'ajar', 'open']) {
        for (final trim in k.trims) {
          i++;
          final lock = k.locks[i % k.locks.length];
          yield ItemKit.repair(
            GameItemDesign(
              name: 'chest:${k.id}+$lid+$state+$trim+$lock',
              family: 'chest',
              parts: {
                'chestType': k.id,
                'chestLid': lid,
                'chestState': state,
                'chestTrim': trim,
                'chestLock': lock,
                'chestBody': k.bodies[i % k.bodies.length],
                'chestLoot': const ['gold', 'gems', 'empty'][i % 3],
              },
              sliders: {
                'chestWidth': const [-1.0, 0.0, 1.0][i % 3],
                'chestHeight': const [1.0, -1.0, 0.0][i % 3],
                'chestDepth': const [0.0, 1.0, -1.0][i % 3],
              },
            ),
          );
        }
      }
    }
  }
}

/// Every plain item (healing and cures, repairs and supplies, key
/// items, scrap) in every colourway, new and worn in turn.
Iterable<GameItemDesign> plainCombos() sync* {
  var i = 0;
  for (final k in plainKinds) {
    for (final w in k.ways) {
      i++;
      yield ItemKit.repair(
        GameItemDesign(
          name: 'plain:${k.id}+${w.id}',
          family: k.family,
          parts: {'${k.family}Kind': k.id, '${k.family}Way': '${k.id}.${w.id}'},
          sliders: {'${k.family}Wear': i.isEven ? 0 : 1},
        ),
      );
    }
  }
}

/// The designs to check: those whose name holds [only] (null: all), and of
/// those part [part] ("2/4": the second quarter, every fourth one; null:
/// all). Throws when that leaves nothing to check, so a mistyped filter
/// can't pass for a clean run.
List<GameItemDesign> flushPick(
  List<GameItemDesign> all, {
  String? only,
  String? part,
}) {
  var picked = [
    for (final d in all)
      if (only == null || d.name.contains(only)) d,
  ];
  if (picked.isEmpty) {
    throw ArgumentError('FLUSH_ONLY="$only" matches no item');
  }
  if (part != null) {
    final m = RegExp(r'^(\d+)/(\d+)$').firstMatch(part);
    final i = int.parse(m?.group(1) ?? '0'), n = int.parse(m?.group(2) ?? '0');
    if (i < 1 || i > n) {
      throw ArgumentError('FLUSH_PART="$part" is not a part such as 2/4');
    }
    picked = [for (var k = i - 1; k < picked.length; k += n) picked[k]];
    if (picked.isEmpty) throw ArgumentError('FLUSH_PART="$part" is empty');
  }
  return picked;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('a filter that would check nothing, or is not read, says so', () {
    GameItemDesign named(String n) =>
        GameItemDesign(name: n, family: 'scrap', parts: const {});
    final all = [
      for (final n in ['a1', 'a2', 'a3', 'b1']) named(n),
    ];
    List<String> pick({String? only, String? part}) => [
      for (final d in flushPick(all, only: only, part: part)) d.name,
    ];
    expect(pick(), ['a1', 'a2', 'a3', 'b1']);
    expect(pick(only: 'a'), ['a1', 'a2', 'a3']);
    expect(pick(only: 'a', part: '1/2'), ['a1', 'a3']);
    expect(pick(only: 'a', part: '2/2'), ['a2']);
    expect(() => pick(only: 'nothing'), throwsArgumentError);
    for (final bad in ['3/2', '0/2', '2', 'x', '4/4']) {
      expect(
        () => pick(only: 'a', part: bad),
        throwsArgumentError,
        reason: bad,
      );
    }
    // (These are read from the environment: FLUSH_ONLY=... flutter test.)
    expect(
      const bool.hasEnvironment('FLUSH_ONLY') ||
          const bool.hasEnvironment('FLUSH_PART') ||
          const bool.hasEnvironment('FLUSH_OUT'),
      isFalse,
      reason:
          'FLUSH_ONLY, FLUSH_PART and FLUSH_OUT are environment '
          'variables: put them before "flutter test", not in --dart-define',
    );
  });
  test(
    'every container and cap, and the ready-made items, draw in order',
    () async {
      final out = StringBuffer();
      final bad = <String>[];
      final picked = flushPick(
        [
          ...everyCombo(),
          ...familyCombos(),
          ...bookCombos(),
          ...boxCombos(),
          ...spikeCombos(),
          ...orbCombos(),
          ...chestCombos(),
          ...plainCombos(),
          ...gameItemPresets,
        ],
        only: Platform.environment['FLUSH_ONLY'],
        part: Platform.environment['FLUSH_PART'],
      );
      // ignore: avoid_print
      print('Checking ${picked.length} items');
      for (final d in picked) {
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
    },
    timeout: const Timeout(Duration(minutes: 30)),
  );
}
