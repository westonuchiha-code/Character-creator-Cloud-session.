// What is worn on the shin (crew socks, greaves: every part of the Socks
// slot with a mesh of its own) goes down into the shoe and bends at the
// ankle with it, just as the leg inside it does. All measured on the
// exported .glb, read back and played:
//  * every shoe with a collar on every base, standing and in a walk, run,
//    squat and kneel: how far a point under the shoe's rim lies outside
//    the shoe (lib/src/shoe_markers.dart). A sock is out only where the
//    leg in it is; what is out (the leg, or greaves over it) is in the
//    file's shoe marker;
//  * every frame of every move the .glb carries, on a spread of bases and
//    shoes: no further out than the bare leg is there (a sock to 0.1 mm,
//    greaves to 2.5).
//
//   flutter test test/sock_shoe_fit_test.dart
//     --dart-define=REPORT=true: prints the worst of each
//     --dart-define=ALL=true: every move on every base and every shoe
//     (over an hour)
import 'dart:math' as math;

import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_creator/src/shoe_markers.dart';
import 'package:character_kit/facet.dart';
import 'package:character_kit/src/facet/wardrobe/socks.dart' show legAt;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'equip_fit_common.dart' show equipBases;

const _report = bool.fromEnvironment('REPORT');
const _all = bool.fromEnvironment('ALL');

/// The parts of the Socks slot with a mesh of their own.
const _socks = ['socks_crew_white', 'armour_greaves'];

/// Shoes with no collar round the leg.
const _open = ['shoe_barefoot', 'shoe_heel_low'];

/// How far (mm) greaves may go through a shoe with the ankles bent: their
/// plate stands off the leg and ends at the rim, and its edge dips into a
/// snug collar as the shoe turns.
const _plate = 6.0;

/// Those over it, held to what they measure now: the shortest, fattest
/// legs are wider than the collar they stand over, and there the quilted
/// shaft comes up to the knee cop itself (a big child's nearly).
const _knownPlate = {
  'Mini frame, big · shoe_platform_hi_quilted': 6.5,
  'Extreme sliders, short · platform': 18.0,
  'Extreme sliders, short · skate': 20.0,
  'Extreme sliders, short · shoe_platform_hi_quilted': 109.0,
};

/// How much further out (mm) of a shoe a sock may be than the bare leg:
/// not at all (the measure's own grain). It lies just where the skin does.
const _sock = 0.1;

/// In every move, how much further out (mm) than the bare leg greaves are
/// on the shortest, fattest legs, which stand out of the same shoes
/// themselves (by up to 122 mm in a jump) and are marked. On every other
/// base: [shoeBentClearMm].
const _knownOverLeg = {'Extreme sliders, short · armour_greaves': 7.0};

CharacterDesign _worn(CharacterDesign d, String shoe, String socks) =>
    d.copyWith(bottom: 'skirt_pleated_mini', shoes: shoe, socks: socks);

/// How far (mm, the most of the feet) what goes down into the shoes is
/// outside them, and how deep what ends over them (the plate of greaves)
/// sinks in.
(double, double) _measure(Node root, FacetSpec s, {int? side}) {
  var out = 0.0, sunk = 0.0;
  for (final (i, f) in shoeFeet(root, s, socksUnder: s.shoeH).indexed) {
    if (side != null && side != i) continue;
    out = math.max(out, f.outside * 1000);
    sunk = math.max(sunk, f.sunk * 1000);
  }
  return (out, sunk);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every part of the Socks slot with a mesh is measured here', () {
    final d = _worn(equipBases[1].$2, 'skate', 'plain');
    for (final p in FacetParts.inSlot(PartSlot.socks)) {
      final b = FacetBuilder(Tex.page.toDouble());
      (p as SockPart).build?.call(b, d.copyWith(socks: p.id).toSpec(), 1);
      expect(b.triangleCount > 0, _socks.contains(p.id), reason: p.id);
    }
  });

  test('a crew sock stands off the leg over the collar, to its cuff', () {
    for (final (name, d) in equipBases) {
      for (final p in FacetParts.inSlot(PartSlot.shoes)) {
        final s = _worn(d, p.id, 'socks_crew_white').toSpec();
        final b = FacetBuilder(Tex.page.toDouble());
        FacetParts.sockOf(s)!.build!(b, s, 1);
        if (b.triangleCount == 0) continue; // (legs too thick for socks)
        // (A shaft up to the knee has all of the sock in it.)
        if (s.shoeH > s.ankleY + 0.5 * (s.kneeY - s.ankleY)) continue;
        final m = b.build().mesh.positions;
        final why = '${p.id} on $name';
        double t(int i) => 2 - (m[i + 1] - s.ankleY) / (s.kneeY - s.ankleY);
        final cuff = [
          for (var i = 0; i < m.length; i += 3)
            if ((t(i) - 1.45).abs() < 1e-4) i,
        ];
        expect(cuff, isNotEmpty, reason: why);
        final wide = cuff.map((i) => m[i]).reduce(math.max);
        final legs = legAt(s, 1.45);
        final x = s.legX + s.stance * 1.45 / 2 + legs.x;
        expect(wide - x, closeTo(legs.rx + 0.006, 1e-4), reason: why);
      }
    }
  });

  test('socks bend with every shoe on every base, in the .glb', () async {
    final rows = <String>[], wrong = <String>[];
    for (final (name, d) in equipBases) {
      for (final p in FacetParts.inSlot(PartSlot.shoes)) {
        if (_open.contains(p.id)) continue;
        final legs = legOutOfShoe(_worn(d, p.id, 'plain'));
        for (final socks in _socks) {
          final worn = _worn(d, p.id, socks);
          final model = FacetModel.build(worn.toSpec());
          final rig = facetRig(model);
          final glb = exportFacetGlb(
            model,
            clips: [
              for (final m in {for (final (m, _) in shoeMarkerPoses) ?m})
                bakeGlbClip(m, rig),
            ],
            extras: shoeMarkers(worn),
            faces: false,
          );
          final block =
              (glbJson(glb)!['extras']! as Map)['shoeMarkers'] as Map?;
          final file = await loadGltfModel(glb, name: 'file');
          for (final (i, (move, at)) in shoeMarkerPoses.indexed) {
            if (move != null) {
              file.animations[move]!.apply(shoePoseTime(move, at));
            }
            updateSkins(file.node);
            final (mm, sunk) = _measure(file.node, model.spec);
            final why =
                '$name · ${p.id} · $socks, ${move ?? 'standing'} $at: '
                '${mm.toStringAsFixed(1)} mm (leg ${legs[i].toStringAsFixed(1)}), sunk ${sunk.toStringAsFixed(1)}';
            if (mm > 0.05 || sunk > 0.05) rows.add(why);
            final clear = shoeClearOf(move);
            final Object? marked = move == null
                ? block
                : (block?['moves'] as Map?)?[move];
            final said = {
              for (final c in ((marked as Map?)?['conflicts'] as List?) ?? [])
                (c as Map)['code']: c['mm'] as int,
            };
            final plate = socks == 'armour_greaves';
            final more = mm > legs[i] + clear;
            if (!plate && mm > legs[i] + _sock) wrong.add('$why: over the leg');
            final through = math.max(more ? mm : 0.0, plate ? sunk : 0.0);
            // Out where the leg is: the file says so (half a mm for its
            // rounding).
            if (mm > clear + 0.5 && !more) {
              if ((said['shinOutOfShoe'] ?? 0) < mm - 1.5) wrong.add(why);
            }
            // Through on its own: greaves only, a little, or known; and
            // the file says that too.
            if (through > clear + 0.5) {
              final pair = '$name · ${p.id}';
              if (!plate || through > (_knownPlate[pair] ?? _plate)) {
                wrong.add('$why: through');
              }
              if ((said['legwearThroughShoe'] ?? 0) < through - 1) {
                wrong.add('$why: no marker');
              }
            }
          }
        }
      }
    }
    // ignore: avoid_print
    if (_report) print(rows.join('\n'));
    expect(wrong, isEmpty, reason: wrong.join('\n'));
  }, timeout: const Timeout(Duration(minutes: 20)));

  test('in every move of the .glb socks are no further out than the '
      'leg', () async {
    final wrong = <String>[];
    // (One size of each frame and both ends of the sliders.)
    for (final base
        in _all
            ? equipBases
            : [
                for (final i in [1, 4, 7, 9, 10]) equipBases[i],
              ]) {
      final (name, d) = base;
      // The character's own file, with every clip it carries.
      final first = _worn(d, 'shoe_work_boot_timber', 'socks_crew_white');
      final file = await loadGltfModel(
        facetGlbJob((first.toJson(), FacetLook.ps1.index)),
        name: 'file',
      );
      for (final id in glbMoveIds()) {
        expect(file.animations, contains(id), reason: name);
      }
      Map<String, Node> joints(Node root) {
        final out = <String, Node>{};
        root.visit(Matrix4.identity(), (n, _) => out[n.name] ??= n);
        return out;
      }

      // Every different bend of a knee and ankle in any frame of them.
      final from = joints(file.node);
      final poses = <String, (int, Quaternion, Quaternion, String)>{};
      var frames = 0;
      for (final e in file.animations.entries) {
        final n = (e.value.duration * 30).round();
        for (var i = 0; i <= n; i++) {
          e.value.apply(math.min(i / 30, e.value.duration));
          frames++;
          for (final (side, x) in ['L', 'R'].indexed) {
            final foot = from['foot$x']!.rotation;
            final shin = from['lowerLeg$x']!.rotation;
            final key = [
              side,
              for (final v in foot.storage) (v * 30).round(),
              for (final v in shin.storage) (v * 10).round(),
            ].join(' ');
            poses[key] ??= (
              side,
              foot.clone(),
              shin.clone(),
              '${e.key} ${(i / 30).toStringAsFixed(2)} s',
            );
          }
        }
      }
      for (final shoe in [
        for (final p in FacetParts.inSlot(PartSlot.shoes))
          if (!_open.contains(p.id) &&
              (_all ||
                  const [
                    'skate',
                    'highTop',
                    'shoe_work_boot_timber',
                  ].contains(p.id)))
            p.id,
      ]) {
        Future<(Node, FacetSpec, Map<String, Node>)> of(String socks) async {
          final model = FacetModel.build(_worn(d, shoe, socks).toSpec());
          final m = await loadGltfModel(
            exportFacetGlb(model, faces: false),
            name: 'file',
          );
          return (m.node, model.spec, joints(m.node));
        }

        double posed(
          (Node, FacetSpec, Map<String, Node>) m,
          (int, Quaternion, Quaternion, String) p,
        ) {
          final (side, foot, shin, _) = p;
          final x = 'LR'[side];
          m.$3['foot$x']!.rotation = foot;
          m.$3['lowerLeg$x']!.rotation = shin;
          updateSkins(m.$1);
          return _measure(m.$1, m.$2, side: side).$1;
        }

        final bare = await of('plain');
        final legs = <Object, double>{};
        for (final socks in _socks) {
          final worn = await of(socks);
          final limit = socks == 'armour_greaves'
              ? _knownOverLeg['$name · $socks'] ?? shoeBentClearMm
              : _sock;
          var most = 0.0, more = 0.0, at = '', moreAt = '';
          for (final p in poses.values) {
            final mm = posed(worn, p);
            if (mm > most) (most, at) = (mm, p.$4);
            if (mm <= _sock) continue;
            final over = mm - (legs[p] ??= posed(bare, p));
            if (over > more) (more, moreAt) = (over, p.$4);
            if (over > limit && mm > limit) {
              wrong.add(
                '$name · $shoe · $socks, ${p.$4}: ${mm.toStringAsFixed(1)} '
                'mm, ${over.toStringAsFixed(2)} more than the leg',
              );
            }
          }
          if (_report) {
            // ignore: avoid_print
            print(
              '$name · $shoe · $socks: ${file.animations.length} clips, '
              '$frames frames, ${poses.length} bends: most '
              '${most.toStringAsFixed(1)} mm ($at), over the leg '
              '${more.toStringAsFixed(2)} mm ($moreAt)',
            );
          }
        }
      }
    }
    expect(wrong, isEmpty, reason: wrong.join('\n'));
  }, timeout: const Timeout(Duration(hours: _all ? 4 : 1)));
}
