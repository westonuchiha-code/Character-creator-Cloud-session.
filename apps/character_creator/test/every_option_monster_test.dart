// Every option of the Monster Creator reaches the monster's file: each
// choice, size and colour of every page's own rows (every kind of
// monster's) is made on a monster it can be made on, exported through
// the app's own job, and the files must differ in what they draw or
// play. The design's JSON in the file does not count. A new option or
// kind is covered the day it is added. One page alone: --plain-name
// 'Bat Wings / Wings'.
import 'dart:typed_data';

import 'package:character_creator/src/monsters/monster_controller.dart';
import 'package:character_creator/src/monsters/monster_render.dart';
import 'package:character_creator/src/monsters/monster_tabs.dart';
import 'package:character_kit/facet.dart' show FacetLook;
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';

import 'every_option_common.dart';

Uint8List _glb(Map<String, Object?> design) =>
    monsterGlbJob((design, FacetLook.ps1.index));

class _Monsters extends EveryOption<MonsterDesign> {
  _Monsters(this.type);
  final MonsterType type;

  @override
  late final bench = ExportBench(_glb);

  final _thumbs = MonsterThumbs(MonsterFactory(inline: true), enabled: false);

  late final _pages = [
    for (final c in monsterCategoriesOf(type))
      for (final p in c.pages) (c, p),
  ];

  @override
  late final pages = [for (final (c, p) in _pages) '${c.label} / ${p.label}'];

  @override
  OpenPage<MonsterDesign> open(int page, MonsterDesign d) {
    final ctl = MonsterController(d);
    var showed = false;
    return (
      rows: _pages[page].$2.rows(
        MonsterCtx(ctl, FacetLook.ps1, _thumbs, onMove: (_) => showed = true),
      ),
      design: () => ctl.design,
      showed: () => showed,
    );
  }

  final _statePages = <int>[];

  @override
  int statePage(int i) => _statePages[i];

  @override
  late final int plain = 1 + type.presets.length;

  @override
  late final List<MonsterDesign> states = () {
    final out = [
      for (final r in [type.start, ...type.presets]) MonsterKit.repair(r),
    ];
    _statePages.addAll([for (final _ in out) -1]);
    // (Which page each slot is on.)
    final on = <String, int>{
      for (var p = 0; p < pages.length; p++)
        for (final r in open(p, out.first).rows) r.id: p,
    };
    for (final s in type.slots) {
      for (final o in s.options) {
        for (final d in out.sublist(0, plain)) {
          if (s.whyNot(d, o.id) != null) continue;
          out.add(MonsterKit.repair(s.setIn(d, o.id)));
          _statePages.add(on['part:${s.id}'] ?? -1);
          break;
        }
      }
    }
    for (var i = 0; i < 40; i++) {
      out.add(MonsterKit.shuffle(out[i % plain], null, i));
      _statePages.add(-1);
    }
    return out;
  }();

  // (One name for all: a ready-made one's own would tell them apart.)
  @override
  Map<String, Object?> json(MonsterDesign d) =>
      d.copyWith(name: 'Monster').toJson();

  @override
  MonsterDesign? alone(MonsterDesign from, MonsterDesign picked, String id) {
    if (!id.startsWith('part:')) return picked;
    final slot = type.slot(id.substring('part:'.length).split('#').first)!;
    final only = slot.setIn(from, slot.valueIn(picked));
    return only == picked ? picked : null;
  }

  @override
  Uint8List file(MonsterDesign d) => _glb(json(d));

  @override
  Map<String, (String, bool Function(Map<String, Object?>))> get previews => {
    'move': (
      'the move on show; the file has every one as a clip',
      (f) {
        final clips = {
          for (final a in f['animations'] as List)
            (a as Map)['name']: (a['channels'] as List).length,
        };
        return type.moves.isNotEmpty &&
            type.moves.every((m) => (clips[m.id] ?? 0) > 0);
      },
    ),
  };

  @override
  Map<String, String> get dataOnly => {
    // (A vfx_kit effect a game plays on it: monster_element_test.dart
    // checks the pack brings it.)
    if (type.slot('elementEffect') != null)
      'part:elementEffect':
          'extras `effects`: the effect that stays on it, where, how wide '
          'and in what colour',
  };

  @override
  Map<String, String> get missing => const {};
}

/// What clip [name] of [glb] plays: its curves' own bytes.
String _played(Uint8List glb, String name) {
  final f = glbHead(glb), body = glbBody(glb);
  final a = (f['animations'] as List).cast<Map>().firstWhere(
    (a) => a['name'] == name,
  );
  String of(int accessor) {
    final v =
        (f['bufferViews'] as List)[((f['accessors'] as List)[accessor]
                    as Map)['bufferView']
                as int]
            as Map;
    final at = v['byteOffset'] as int? ?? 0;
    return body.sublist(at, at + (v['byteLength'] as int)).join(',');
  }

  return [
    for (final c in (a['channels'] as List).cast<Map>())
      () {
        final s = (a['samplers'] as List)[c['sampler'] as int] as Map;
        return '${c['target']} ${of(s['input'] as int)} '
            '${of(s['output'] as int)}';
      }(),
  ].join('\n');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final type in MonsterKit.types.values) {
    group(type.label, () {
      final monsters = _Monsters(type);
      tearDownAll(() {
        // ignore: avoid_print
        print('${monsters.bench.files} files compared');
        monsters.bench.close();
      });

      test('every part, size, colour and move of the kit is a row', () {
        final rows = {
          for (var p = 0; p < monsters.pages.length; p++) ...monsters.rowsOf(p),
        };
        for (final s in type.slots) {
          expect(rows, contains('part:${s.id}'));
        }
        for (final s in type.sliders) {
          expect(rows, contains('size:${s.id}'));
        }
        for (final c in type.channels) {
          expect(rows, contains('colour:${c.id}'));
        }
        expect(rows, contains('move'));
        expect(monsters.staleRules, isEmpty, reason: 'listed, but no such row');
      });

      test('the same design is the same file', () async {
        final d = monsters.json(monsters.states.last);
        expect(
          (await monsters.bench.export(d)).drawn,
          printOfGlb(_glb(d)).drawn,
        );
      });

      test('its name is in the file', () {
        final f = glbHead(
          _glb(type.start.copyWith(name: 'Moon Beast').toJson()),
        );
        expect((f['extras'] as Map)['monster'], 'Moon Beast');
        expect(((f['nodes'] as List).first as Map)['name'], 'Moon Beast');
      });

      test('each move is a clip of its own', () {
        final glb = monsters.file(monsters.states.first);
        final seen = <String, String>{};
        for (final m in type.moves) {
          final before = seen[_played(glb, m.id)];
          expect(before, isNull, reason: '${m.id} plays the same as $before');
          seen[_played(glb, m.id)] = m.id;
        }
      });

      for (var p = 0; p < monsters.pages.length; p++) {
        test(
          monsters.pages[p],
          () => monsters.check(p),
          timeout: const Timeout(Duration(minutes: 10)),
        );
      }
    });
  }
}
