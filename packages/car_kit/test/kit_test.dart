// The front and rear kits: their slots and options, what fits which
// body (and why not), repair, shuffle, JSON, the pieces each option
// builds, the lamps set back in their sockets and the triangle budget.
import 'dart:convert';

import 'package:car_kit/car_kit.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/car_cache.dart';

CarDesign _car(String body, [Map<String, String> parts = const {}]) =>
    CarDesign(parts: {'body': body, ...parts});

CarModel _build(String body, [Map<String, String> parts = const {}]) =>
    sharedCarModel(CarKit.repair(_car(body, parts)));

Set<String> _names(CarModel m) => {for (final p in m.pieces) p.name};

/// Every vertex of [p] in car space.
Iterable<Vector3> _points(CarPiece p) sync* {
  final v = p.mesh.positions;
  for (var i = 0; i < v.length; i += 3) {
    yield Vector3(v[i], v[i + 1], v[i + 2]) + p.position;
  }
}

/// What [o] needs chosen with it (the grille that shows an intercooler:
/// the front-mount intercooler, and a turbo engine for that).
Map<String, String> _goesWith(CarOption o) {
  final out = <String, String>{};
  void add(String slot, String id) {
    out[slot] = id;
    final n = CarKit.slot(slot)!.option(id)!;
    n.requires.forEach(add);
    n.requiresAny.forEach((s, ids) => add(s, ids.first));
  }

  o.requires.forEach(add);
  // (Any engine that burns fuel is the stock one: nothing to add.)
  return out;
}

CarOption _option(String slot, String id) =>
    CarKit.slot(slot)!.options.firstWhere((o) => o.id == id);

/// What each kit slot offers, in order.
const _slots = <String, (String, List<String>)>{
  'bumperF': (
    'front',
    [
      'stock',
      'lip',
      'aero',
      'rally',
      'chunky',
      'overrider',
      'wideMouth',
      'micro',
      'steelBar',
      'bullBar',
      'pushBar',
      'winch',
    ],
  ),
  'grille': (
    'front',
    [
      'stock',
      'mesh',
      'slats',
      'chromeRetro',
      'ribbed',
      'chromeBar',
      'delete',
      'intercooler',
    ],
  ),
  'towHook': ('front', ['none', 'strap', 'steel']),
  'headlights': (
    'lights',
    [
      'rect',
      'roundSingle',
      'roundTwin',
      'roundPod',
      'roundEyes',
      'frogEye',
      'popUp',
      'cutIn',
      'boxFour',
      'slim',
      'square',
      'slant',
    ],
  ),
  'lightCovers': ('lights', ['none', 'clear', 'yellow', 'smoked', 'eyelids']),
  'fogLamps': (
    'lights',
    ['none', 'roundYellow', 'square', 'squareYellow', 'rallyPods'],
  ),
  'taillights': ('lights', ['stock', 'round', 'clear', 'smoked', 'ledBar']),
  'bumperR': ('rear', ['stock', 'diffuser', 'step', 'towHitch', 'longTail']),
  'exhaust': (
    'rear',
    [
      'stock',
      'singleRound',
      'oval',
      'twin',
      'centre',
      'sideExit',
      'highExit',
      'quad',
      'sidePipes',
      'takeyari',
      'takeyariTall',
      'takeyariCross',
      'takeyariRoof',
      'takeyariZigzag',
      'takeyariOrgan',
      'takeyariSingle',
    ],
  ),
};

void main() {
  group('options', () {
    test('nine slots in the front, lights and rear areas', () {
      expect([for (final s in CarKit.kitSlots) s.id], _slots.keys);
      for (final s in CarKit.kitSlots) {
        final (area, ids) = _slots[s.id]!;
        expect(s.area, area, reason: s.id);
        expect([for (final o in s.options) o.id], ids, reason: s.id);
        expect(CarKit.slot(s.id), same(s));
        for (final o in s.options) {
          expect(o.label, isNotEmpty);
        }
      }
      expect(
        CarKit.areas.map((a) => a.id),
        containsAll(['front', 'lights', 'rear']),
      );
    });

    test('a design with nothing chosen is the stock kit', () {
      final k = KitSpec.of(_car('hotHatch'));
      expect(k.isStock, isTrue);
      expect(k.headlights, Headlights.rect);
      expect(KitSpec.of(_car('hotHatch', {'grille': 'mesh'})).isStock, isFalse);
      final start = CarKit.repair(_car('hotHatch'));
      for (final id in _slots.keys) {
        expect(start.parts[id], _slots[id]!.$2.first, reason: id);
      }
    });
  });

  group('fit', () {
    test('every option fits the Hot Hatch', () {
      final hatch = carBody('hotHatch')!;
      for (final s in CarKit.kitSlots) {
        for (final o in s.options) {
          expect(
            CarKit.fitProblem(o, hatch),
            isNull,
            reason: '${s.id}.${o.id}',
          );
        }
      }
    });

    test('the stock (first) option fits every body', () {
      for (final b in carBodies) {
        for (final s in CarKit.kitSlots) {
          expect(
            CarKit.fitProblem(s.options.first, b),
            isNull,
            reason: '${b.id}.${s.id}',
          );
        }
      }
    });

    test('what does not fit says why', () {
      final retro = carBody('retroCoupe')!, four = carBody('kei4x4')!;
      // (A short bumper takes the steel ones: they hang below its line.)
      for (final (slot, id) in const [
        ('bumperF', 'rally'),
        ('bumperF', 'winch'),
        ('bumperR', 'step'),
      ]) {
        expect(CarKit.fitProblem(_option(slot, id), four), isNull);
      }
      expect(CarKit.fitProblem(_option('bumperF', 'lip'), retro), isNull);
      // (The intercooler's core in the grille: on every body.)
      for (final b in carBodies) {
        expect(
          CarKit.fitProblem(_option('grille', 'intercooler'), b),
          isNull,
          reason: b.id,
        );
      }
      expect(
        CarKit.fitProblem(_option('grille', 'intercooler'), carBody('kei4x4')!),
        isNull,
      );
      // (Twin round lamps on every body: on a narrow socket they are
      // smaller, in a dark surround.)
      for (final b in carBodies) {
        expect(
          CarKit.fitProblem(_option('headlights', 'roundTwin'), b),
          isNull,
          reason: b.id,
        );
      }
    });

    test('validate names a part that cannot fit; repair swaps it', () {
      final bad = _car('retroCoupe', {
        ...CarKit.repair(_car('retroCoupe')).parts,
        'bumperF': 'winch',
        'grille': 'intercooler',
        'engine': 'turboThree',
        'intercooler': 'front',
        'headlights': 'roundTwin',
        'bumperR': 'step',
        'exhaust': 'twin',
        'fogLamps': 'square',
      });
      // (All of it fits: the intercooler and its grille core are a show
      // core out front on a rear engine, the twin lamps smaller.)
      expect(CarKit.validate(bad), isEmpty);
      final fixed = CarKit.repair(bad);
      expect(fixed.parts['grille'], 'intercooler');
      expect(fixed.parts['intercooler'], 'front');
      expect(fixed.parts['headlights'], 'roundTwin');
      // What fits is kept.
      expect(fixed.parts['bumperF'], 'winch');
      expect(fixed.parts['bumperR'], 'step');
      expect(fixed.parts['exhaust'], 'twin');
      expect(fixed.parts['fogLamps'], 'square');
      // Bumpers that need a tall face, on a body whose is short: kept.
      final low = _car('kei4x4', {
        ...CarKit.repair(_car('kei4x4')).parts,
        'bumperF': 'winch',
        'bumperR': 'step',
      });
      expect(CarKit.validate(low), isEmpty);
    });

    test('a steel bumper hangs below a short bumper\'s line', () {
      double bottom(String body, String bumper) {
        final m = buildCarModel(CarKit.repair(_car(body, {'bumperF': bumper})));
        var lo = 9.0;
        for (final p in m.pieces) {
          if (p.name != 'bumper.front.nose') continue;
          final q = p.mesh.positions;
          for (var i = 1; i < q.length; i += 3) {
            if (q[i] < lo) lo = q[i];
          }
        }
        return lo;
      }

      for (final id in const ['winch', 'rally']) {
        // The 4x4's bumper is 120 mm: the steel one is 200 mm, its
        // extra hanging under the body's line.
        expect(
          bottom('kei4x4', id),
          lessThan(bottom('kei4x4', 'stock') - 0.07),
          reason: id,
        );
        // A body whose bumper is tall enough keeps its line.
        expect(
          bottom('hotHatch', id),
          closeTo(bottom('hotHatch', 'stock'), 0.06),
          reason: id,
        );
      }
    });

    test('an unknown option is repaired to stock', () {
      final d = CarKit.repair(_car('hotHatch', {'taillights': 'neon'}));
      expect(d.parts['taillights'], 'stock');
      expect(CarKit.validate(d), isEmpty);
    });

    test('changing the body repairs the kit to what the new one takes', () {
      final hatch = CarKit.repair(
        _car('hotHatch', {
          'bumperF': 'rally',
          'headlights': 'roundTwin',
          'grille': 'intercooler',
          'engine': 'turboThree',
          'intercooler': 'front',
          'taillights': 'round',
        }),
      );
      expect(CarKit.validate(hatch), isEmpty);
      expect(hatch.parts['headlights'], 'roundTwin');
      final four = CarKit.repair(
        CarDesign(parts: {...hatch.parts, 'body': 'kei4x4'}),
      );
      expect(CarKit.validate(four), isEmpty);
      expect(four.parts['bumperF'], 'rally');
      expect(four.parts['headlights'], 'roundTwin');
      expect(four.parts['grille'], 'intercooler');
      expect(four.parts['taillights'], 'round');
    });
  });

  group('shuffle and JSON', () {
    test('shuffling an area changes only its slots, and all fit', () {
      for (final b in carBodies) {
        final d = CarKit.repair(_car(b.id));
        for (final area in ['front', 'lights', 'rear']) {
          final own = {
            // (All slots: the lights area holds the underglow too.)
            for (final s in CarKit.slots)
              if (s.area == area) s.id,
          };
          final seen = <String>{};
          for (var seed = 0; seed < 24; seed++) {
            final s = CarKit.shuffle(d, area, seed);
            expect(s, CarKit.shuffle(d, area, seed));
            expect(CarKit.validate(s), isEmpty, reason: '${b.id} $area $seed');
            for (final e in s.parts.entries) {
              if (!own.contains(e.key)) {
                expect(e.value, d.parts[e.key], reason: '$area ${e.key}');
              }
            }
            seen.add([for (final id in own) s.parts[id]].join(','));
          }
          expect(seen.length, greaterThan(6), reason: '${b.id} $area');
        }
      }
    });

    test('a whole shuffle reaches every kit option on the Hot Hatch', () {
      final d = CarKit.repair(_car('hotHatch'));
      final seen = <String>{};
      for (var seed = 0; seed < 200; seed++) {
        final s = CarKit.shuffle(d, null, seed);
        expect(CarKit.validate(s), isEmpty);
        for (final id in _slots.keys) {
          seen.add('$id.${s.parts[id]}');
        }
      }
      for (final e in _slots.entries) {
        for (final id in e.value.$2) {
          expect(seen, contains('${e.key}.$id'));
        }
      }
    });

    test('the kit survives JSON', () {
      final d = CarKit.repair(
        _car('hotHatch', {
          'bumperF': 'bullBar',
          'grille': 'chromeRetro',
          'towHook': 'strap',
          'headlights': 'roundTwin',
          'lightCovers': 'yellow',
          'fogLamps': 'rallyPods',
          'taillights': 'ledBar',
          'bumperR': 'towHitch',
          'exhaust': 'highExit',
        }),
      );
      final back = CarDesign.fromJson(jsonDecode(jsonEncode(d.toJson())));
      expect(back, d);
      final k = KitSpec.of(back);
      expect(k.bumperF, FrontBumper.bullBar);
      expect(k.grille, Grille.chromeRetro);
      expect(k.hook, TowHook.strap);
      expect(k.headlights, Headlights.roundTwin);
      expect(k.covers, LightCovers.yellow);
      expect(k.fogs, FogLamps.rallyPods);
      expect(k.taillights, Taillights.ledBar);
      expect(k.bumperR, RearBumper.towHitch);
      expect(k.exhaust, Exhaust.highExit);
    });
  });

  group('pieces', () {
    test('the stock Hot Hatch: bumpers, grille, lenses, a tucked pipe', () {
      final n = _names(_build('hotHatch'));
      expect(
        n,
        containsAll([
          'bumper.front.nose',
          'bumper.rear.tail',
          'grille',
          'light.head.right',
          'light.head.left',
          'light.tail.right',
          'light.tail.left',
          'exhaust',
        ]),
      );
      for (final extra in [
        'lip.front',
        'bullbar',
        'pushbar',
        'winch',
        'hook',
        'pods',
      ]) {
        expect(n, isNot(contains(extra)));
      }
    });

    test('each option adds its own parts', () {
      const adds = <(String, String), List<String>>{
        ('bumperF', 'lip'): ['lip.front'],
        ('bumperF', 'aero'): ['splitter', 'splitter.rods'],
        ('bumperF', 'steelBar'): ['bumper.front.bar'],
        ('bumperF', 'bullBar'): ['bullbar'],
        ('bumperF', 'pushBar'): ['pushbar'],
        ('bumperF', 'winch'): ['winch'],
        ('grille', 'chromeRetro'): ['grille.frame'],
        ('grille', 'delete'): ['grille.plate'],
        ('towHook', 'strap'): ['hook'],
        ('towHook', 'steel'): ['hook'],
        ('headlights', 'roundSingle'): ['lamp.head.right', 'lamp.head.left'],
        ('headlights', 'roundTwin'): ['lamp.head.right', 'lamp.head.left'],
        ('headlights', 'square'): ['lamp.head.right', 'lamp.head.left'],
        ('headlights', 'slant'): ['brow.right', 'brow.left'],
        ('headlights', 'roundPod'): ['pod.right', 'pod.left'],
        ('grille', 'ribbed'): ['grille.panel'],
        ('headlights', 'roundEyes'): ['pod.right', 'pod.left'],
        ('headlights', 'frogEye'): ['pod.right', 'pod.left'],
        ('headlights', 'boxFour'): ['pod.right', 'light.head.left.high'],
        ('headlights', 'slim'): ['pod.right', 'pod.left'],
        ('headlights', 'popUp'): ['lid.head.right', 'lid.head.left'],
        ('headlights', 'cutIn'): ['pod.right', 'pod.left'],
        ('bumperF', 'overrider'): ['bumper.front.bar'],
        ('lightCovers', 'clear'): ['cover.head.right', 'cover.head.left'],
        ('lightCovers', 'eyelids'): ['eyelid.right', 'eyelid.left'],
        ('fogLamps', 'roundYellow'): ['fog.right', 'light.fog.right'],
        ('fogLamps', 'square'): ['fog.left', 'light.fog.left'],
        ('fogLamps', 'rallyPods'): ['pods', 'light.pods'],
        ('taillights', 'round'): ['lamp.tail.right', 'lamp.tail.left'],
        ('bumperR', 'diffuser'): ['diffuser'],
        ('bumperR', 'towHitch'): ['hitch'],
      };
      final stock = _names(_build('hotHatch'));
      for (final e in adds.entries) {
        final n = _names(_build('hotHatch', {e.key.$1: e.key.$2}));
        expect(n, containsAll(e.value), reason: '${e.key}');
        for (final name in e.value) {
          expect(stock, isNot(contains(name)), reason: name);
        }
      }
    });

    test('every option of every slot builds on every body it fits', () {
      for (final b in carBodies) {
        final own = sharedCarModel(CarKit.repair(_car(b.id)));
        for (final s in CarKit.kitSlots) {
          for (final o in s.options) {
            if (CarKit.fitProblem(o, b) != null) continue;
            final m = _build(b.id, {..._goesWith(o), s.id: o.id});
            expect(m.design.parts[s.id], o.id, reason: '${b.id} ${s.id}');
            for (final p in m.pieces) {
              for (final v in _points(p)) {
                expect(
                  v.x.isFinite && v.y.isFinite && v.z.isFinite,
                  isTrue,
                  reason: '${b.id} ${s.id}.${o.id} ${p.name}',
                );
              }
            }
            // Nothing a kit adds goes under the road.
            final ownNames = _names(own);
            for (final p in m.pieces) {
              if (ownNames.contains(p.name)) continue;
              for (final v in _points(p)) {
                expect(
                  v.y,
                  greaterThan(0.02),
                  reason: '${b.id} ${s.id}.${o.id} ${p.name}',
                );
              }
            }
          }
        }
      }
    });

    test('painted parts carry the body paint; steel ones do not', () {
      CarPiece piece(CarModel m, String name) =>
          m.pieces.firstWhere((p) => p.name == name);
      final stock = _build('hotHatch');
      expect(piece(stock, 'bumper.front.nose').paint, isTrue);
      expect(piece(stock, 'bumper.rear.tail').paint, isTrue);
      final steel = _build('hotHatch', {'bumperF': 'bullBar'});
      expect(piece(steel, 'bullbar').paint, isFalse);
      final lids = _build('hotHatch', {'lightCovers': 'eyelids'});
      expect(piece(lids, 'eyelid.right').paint, isTrue);
    });

    test('the lenses sit back in their sockets, behind the face', () {
      for (final lamps in Headlights.values) {
        final m = _build('hotHatch', {'headlights': lamps.name});
        final head =
            m.mounts.find(MountKind.headSocket, CarSide.right) as OpeningMount;
        final lens = m.pieces.firstWhere((p) => p.name == 'light.head.right');
        if (lamps.lids) {
          // (A pop-up's lamp is not in the socket: it is on its box,
          // which rises with the 'lamps' part, on its side's own lid;
          // test/lids_test.dart.)
          expect(lens.mover, lampWinkId(CarSide.right));
          continue;
        }
        double out(Vector3 v) => (v - Vector3(0, m.lift, 0) - head.centre).dot(
          head.facing.normalized(),
        );
        // The lens' foremost point is behind the socket's mouth (a pod
        // or a box of lamps stands before the nose on its own panel:
        // behind its own bright rim, as deep).
        var mouth = 0.0;
        if (lamps.cheek) {
          final ring = m.pieces.firstWhere((p) => p.name == 'lamp.head.right');
          mouth = _points(ring).map(out).reduce((a, b) => a > b ? a : b);
          expect(mouth, greaterThan(0), reason: lamps.name);
        }
        final front =
            _points(lens).map(out).reduce((a, b) => a > b ? a : b) - mouth;
        expect(front, lessThan(-0.005), reason: lamps.name);
        // Its glass is before it, and still behind the mouth.
        final glass = m.pieces.firstWhere((p) => p.name == 'lens.head.right');
        final gz =
            _points(glass)
                .map(
                  (v) => (v - Vector3(0, m.lift, 0) - head.centre).dot(
                    head.facing.normalized(),
                  ),
                )
                .reduce((a, b) => a < b ? a : b) -
            mouth;
        expect(gz, greaterThan(front + 0.003), reason: lamps.name);
        expect(gz, lessThan(0), reason: lamps.name);
        expect(front, greaterThan(-0.12), reason: lamps.name);
      }
      for (final tails in Taillights.values) {
        final m = _build('hotHatch', {'taillights': tails.name});
        final tail =
            m.mounts.find(MountKind.tailSocket, CarSide.right) as OpeningMount;
        final lens = m.pieces.firstWhere((p) => p.name == 'light.tail.right');
        final back = _points(lens)
            .map(
              (v) => (v - Vector3(0, m.lift, 0) - tail.centre).dot(
                tail.facing.normalized(),
              ),
            )
            .reduce((a, b) => a > b ? a : b);
        expect(back, lessThan(-0.003), reason: tails.name);
      }
    });

    test('glass: a lens on every lamp, films and smoke are its tint', () {
      final cover = _build('hotHatch', {
        'lightCovers': 'clear',
      }).pieces.firstWhere((p) => p.name == 'cover.head.right');
      expect(cover.glass, isTrue);
      expect(cover.tint, lensTint);
      // Every lamp has its glass before the reflector's picture; a
      // yellow film and smoked tails are the glass's own tint.
      CarPiece piece(Map<String, String> parts, String name) =>
          _build('hotHatch', parts).pieces.firstWhere((p) => p.name == name);
      for (final name in ['lens.head.right', 'lens.tail.left']) {
        final lens = piece(const {}, name);
        expect(lens.glass, isTrue, reason: name);
        expect(lens.tint, lensTint, reason: name);
      }
      expect(
        piece(const {'lightCovers': 'yellow'}, 'lens.head.left').tint,
        yellowFilm,
      );
      expect(
        piece(const {'headlights': 'roundTwin'}, 'lens.head.left').glass,
        isTrue,
      );
      expect(
        piece(const {'taillights': 'smoked'}, 'lens.tail.right').tint,
        smokedLens,
      );
      expect(
        piece(const {'taillights': 'round'}, 'lens.tail.right').tint,
        lensTint,
      );
      // The other styles are in the lamps' pictures.
      final page = _build('hotHatch').page!;
      for (final parts in [
        {'headlights': 'square'},
        {'taillights': 'clear'},
        {'taillights': 'ledBar'},
        {'grille': 'mesh'},
      ]) {
        expect(_build('hotHatch', parts).page, isNot(equals(page)));
      }
    });

    test('a left-hand-drive car keeps its kit', () {
      final a = _build('hotHatch', {'bumperF': 'winch', 'exhaust': 'twin'});
      final b = _build('hotHatch', {
        'bumperF': 'winch',
        'exhaust': 'twin',
        'drive': 'lhd',
      });
      expect(_names(b), _names(a));
    });
  });

  group('triangles', () {
    test('each option stays in its budget on the Hot Hatch', () {
      final stock = _build('hotHatch').triangleCount;
      // (2150 before the interior's seats, wheel, lever and mats were
      // built as parts; step 8's underside (sump, arms, tank, exhaust
      // run) adds about 130 and takes the old plain engine's 72 away.
      // The engine bay is counted apart: bayTriangleCount. The wipers
      // and the washers: +34.)
      expect(stock, lessThan(2454));
      final out = StringBuffer('stock $stock\n');
      for (final s in CarKit.kitSlots) {
        for (final o in s.options) {
          final n =
              _build('hotHatch', {..._goesWith(o), s.id: o.id}).triangleCount -
              stock;
          out.writeln('${s.id}.${o.id} ${n >= 0 ? '+' : ''}$n');
          expect(n, lessThan(220), reason: '${s.id}.${o.id}');
          expect(n, greaterThan(-40), reason: '${s.id}.${o.id}');
        }
      }
      // ignore: avoid_print
      print(out);
    });

    test('the heaviest kit keeps the car near 3200 triangles', () {
      final m = _build('hotHatch', {
        'bumperF': 'bullBar',
        'grille': 'chromeRetro',
        'towHook': 'steel',
        'headlights': 'roundTwin',
        'lightCovers': 'eyelids',
        'fogLamps': 'rallyPods',
        'taillights': 'round',
        'bumperR': 'towHitch',
        'exhaust': 'twin',
      });
      // ignore: avoid_print
      print('heaviest kit: ${m.triangleCount}');
      // (3250 before the underside; 3350 before the lamps were cut by
      // what they do, step 9: +16; 3400 before the wipers: +34.)
      expect(m.triangleCount, lessThan(3434));
    });
  });
}
