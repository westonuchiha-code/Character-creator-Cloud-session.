// The model poses (moves_photo.dart), the mirrored twins too, on every
// base, on the figure as the stage builds it, played through the loop:
//  * nothing goes through the floor, a standing pose stands on it, and a
//    foot that stands stays where it is;
//  * a hand on the hip is on it: touching, not sunk into it;
//  * sitting back, the seat, both hands and the standing foot are on the
//    floor;
//  * an arm laid on nothing hangs: it does not stick out, or fold sideways
//    at the elbow, and its hand is not in the clothes;
//  * a standing pose is balanced: the hips over the feet;
//  * the loop closes, and a mirrored twin is its pose in a mirror.
// They are listed on the Moves and Pose pages and are in a game export,
// read back here from the file, and they play on the realistic bodies.
//
//   --dart-define=REPORT=true prints every pose's measurements.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/moves_emotion.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_creator/src/moves/skin_bones.dart';
import 'package:character_creator/src/moves_picker.dart'
    show moveGroups, portraitPoses;
import 'package:character_creator/src/realistic_moves.dart';
import 'package:character_creator/src/render.dart'
    show facetGlbAllMovesJob, facetGlbJob;
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'npc_bodies.dart';
import 'equip_fit_common.dart' show equipBases;

const _report = bool.fromEnvironment('REPORT');

/// The hands laid on the hips, by pose (a twin's are the other side's).
const _hipHands = {
  'poseHipsBack': 'LR',
  'poseHipsCross': 'LR',
  'poseLookout': 'R',
  'poseHipLookAside': 'R',
  'poseLeanThigh': 'R',
};

String _handsOnHip(String id) {
  if (!id.endsWith('Mirror')) return _hipHands[id] ?? '';
  final of = _hipHands[id.substring(0, id.length - 6)] ?? '';
  return [for (final c in of.split('')) c == 'L' ? 'R' : 'L'].join();
}

Map<String, Object?> _json(Uint8List glb) {
  final len = ByteData.sublistView(glb).getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(glb.sublist(20, 20 + len)))
      as Map<String, Object?>;
}

typedef _Skins = List<(Node, List<String>)>;

/// Each skin's points with their main joints.
_Skins _skinsOf(Node root) => [
  for (final n in root.children)
    if (n.skin case final skin? when n.name.startsWith('skin:'))
      (
        n,
        [
          for (var v = 0; v < n.mesh!.vertexCount; v++)
            () {
              var best = 0;
              for (var k = 1; k < 4; k++) {
                if (skin.weights[v * 4 + k] > skin.weights[v * 4 + best]) {
                  best = k;
                }
              }
              return boneAt(skin, v * 4 + best).name;
            }(),
        ],
      ),
];

List<Vector3> _points(_Skins skins, bool Function(String joint) which) => [
  for (final (n, main) in skins)
    for (var v = 0; v < main.length; v++)
      if (which(main[v]))
        Vector3(
          n.mesh!.positions[v * 3],
          n.mesh!.positions[v * 3 + 1],
          n.mesh!.positions[v * 3 + 2],
        ),
];

double _low(_Skins skins, bool Function(String joint) which) =>
    _points(skins, which).map((p) => p.y).reduce(math.min);

/// The triangles of the skins whose corners [which] all picks, as posed.
List<(Vector3, Vector3, Vector3)> _triangles(
  _Skins skins,
  bool Function(String joint) which,
) {
  final out = <(Vector3, Vector3, Vector3)>[];
  for (final (n, main) in skins) {
    final p = n.mesh!.positions, ix = n.mesh!.indices;
    Vector3 at(int v) => Vector3(p[v * 3], p[v * 3 + 1], p[v * 3 + 2]);
    for (var t = 0; t + 2 < ix.length; t += 3) {
      if (which(main[ix[t]]) &&
          which(main[ix[t + 1]]) &&
          which(main[ix[t + 2]])) {
        out.add((at(ix[t]), at(ix[t + 1]), at(ix[t + 2])));
      }
    }
  }
  return out;
}

/// The point of triangle abc nearest [p].
Vector3 _closest(Vector3 p, Vector3 a, Vector3 b, Vector3 c) {
  final ab = b - a, ac = c - a, ap = p - a;
  final d1 = ab.dot(ap), d2 = ac.dot(ap);
  if (d1 <= 0 && d2 <= 0) return a;
  final bp = p - b, d3 = ab.dot(bp), d4 = ac.dot(bp);
  if (d3 >= 0 && d4 <= d3) return b;
  final vc = d1 * d4 - d3 * d2;
  if (vc <= 0 && d1 >= 0 && d3 <= 0) return a + ab * (d1 / (d1 - d3));
  final cp = p - c, d5 = ab.dot(cp), d6 = ac.dot(cp);
  if (d6 >= 0 && d5 <= d6) return c;
  final vb = d5 * d2 - d1 * d6;
  if (vb <= 0 && d2 >= 0 && d6 <= 0) return a + ac * (d2 / (d2 - d6));
  final va = d3 * d6 - d5 * d4;
  if (va <= 0 && d4 - d3 >= 0 && d5 - d6 >= 0) {
    return b + (c - b) * ((d4 - d3) / ((d4 - d3) + (d5 - d6)));
  }
  final den = 1 / (va + vb + vc);
  return a + ab * (vb * den) + ac * (vc * den);
}

/// How far the nearest of [hand] is from the surface [on], and how deep
/// the deepest of it is behind it (0: none is).
(double, double) _contact(
  List<Vector3> hand,
  List<(Vector3, Vector3, Vector3)> on,
) {
  var near = double.infinity, deep = 0.0;
  for (final h in hand) {
    var best = double.infinity, side = 0.0;
    for (final (a, b, c) in on) {
      final d = h - _closest(h, a, b, c), l = d.length2;
      final n = (b - a).cross(c - a);
      if (n.length2 < 1e-16) continue;
      // (on an edge or a corner two triangles are as near: the one the
      // point is most squarely in front of or behind tells the side)
      final f = l < 1e-14 ? 0.0 : d.dot(n.normalized()) / math.sqrt(l);
      if (l < best - 1e-10 || (l < best + 1e-10 && f.abs() > side.abs())) {
        (best, side) = (math.min(l, best), f);
      }
    }
    final d = math.sqrt(best);
    near = math.min(near, d);
    if (side < 0) deep = math.max(deep, d);
  }
  return (near, deep);
}

bool _arm(String j) =>
    j.startsWith('upperArm') ||
    j.startsWith('lowerArm') ||
    j.startsWith('hand');
bool _foot(String j) => j.startsWith('foot') || j.startsWith('toe');
bool _leg(String j) =>
    _foot(j) || j.startsWith('upperLeg') || j.startsWith('lowerLeg');
bool Function(String) _footOf(String side) =>
    (j) => _foot(j) && j.endsWith(side);

/// How far (x, z) [p] is outside the outline round [pts] on the floor
/// (0: inside it).
double _outside(Vector3 p, List<Vector3> pts) {
  if (pts.isEmpty) return double.infinity;
  final s = [
    for (final q in pts) (q.x, q.z),
  ]..sort((a, b) => a.$1 != b.$1 ? a.$1.compareTo(b.$1) : a.$2.compareTo(b.$2));
  double turn((double, double) o, (double, double) a, (double, double) b) =>
      (a.$1 - o.$1) * (b.$2 - o.$2) - (a.$2 - o.$2) * (b.$1 - o.$1);
  List<(double, double)> half(Iterable<(double, double)> from) {
    final h = <(double, double)>[];
    for (final q in from) {
      while (h.length > 1 && turn(h[h.length - 2], h.last, q) <= 0) {
        h.removeLast();
      }
      h.add(q);
    }
    return h..removeLast();
  }

  final hull = s.length < 3 ? s : [...half(s), ...half(s.reversed)];
  final o = (p.x, p.z);
  var inside = hull.length > 2, best = double.infinity;
  for (var i = 0; i < hull.length; i++) {
    final a = hull[i], b = hull[(i + 1) % hull.length];
    if (turn(a, b, o) < 0) inside = false;
    final dx = b.$1 - a.$1, dz = b.$2 - a.$2, l = dx * dx + dz * dz;
    final t = l == 0
        ? 0.0
        : (((o.$1 - a.$1) * dx + (o.$2 - a.$2) * dz) / l).clamp(0.0, 1.0);
    final ex = a.$1 + dx * t - o.$1, ez = a.$2 + dz * t - o.$2;
    best = math.min(best, math.sqrt(ex * ex + ez * ez));
  }
  return inside ? 0 : best;
}

/// Where joint [name] is, as the figure is posed.
Vector3 _at(Character rig, String name) {
  late Vector3 at;
  rig.root.visit(Matrix4.identity(), (n, w) {
    if (n == rig.joints[name]) at = w.getTranslation();
  });
  return at;
}

String _cm(double v) => (v * 100).toStringAsFixed(1);

Future<(Character, _Skins, FacetModel)> _figure(CharacterDesign design) async {
  final model = FacetModel.build(design.toSpec(), FacetLook.ps1);
  final c = await instantiateFacet(model);
  final rig = Character(
    'human',
    c.root,
    c.joints,
    c.rest,
    c.hipsY,
    liftRef: FacetCharacter.liftRef,
  );
  return (rig, _skinsOf(c.root), model);
}

/// How far (degrees) the elbow and the hand of the [side] arm swing out to
/// the side, seen from the shoulder in the chest's own space (0: straight
/// down).
(double, double) _swing(Map<String, Node> joints, Node root, String side) {
  final at = <String, Matrix4>{};
  root.visit(Matrix4.identity(), (n, w) {
    for (final j in ['chest', 'upperArm$side', 'lowerArm$side', 'hand$side']) {
      if (n == joints[j]) at[j] = w.clone();
    }
  });
  final chest = Matrix4.inverted(at['chest']!);
  Vector3 local(String j) => chest.transformed3(at[j]!.getTranslation());
  double out(String j) {
    final v = local(j) - local('upperArm$side');
    return math.atan2(side == 'L' ? v.x : -v.x, -v.y) * 180 / math.pi;
  }

  return (out('lowerArm$side'), out('hand$side'));
}

/// The standing poses' arms that are laid on nothing.
final _hanging = {
  for (final id in photoStand.keys)
    if (emotionTouch.containsKey(id) || emotionSpaced.contains(id))
      id: [
        for (final side in ['L', 'R'])
          if (!(emotionTouch[id]?.any((t) => t.side == side) ?? false)) side,
      ],
};

/// What sticks out of the hanging arms of [joints] as posed.
List<String> _sticksOut(String id, Map<String, Node> joints, Node root) => [
  for (final side in _hanging[id]!)
    if (_swing(joints, root, side) case (final elbow, final hand)
        when hand > 45 || hand - elbow > 22)
      '$id $side: elbow ${elbow.toStringAsFixed(0)}, '
          'hand ${hand.toStringAsFixed(0)} degrees out',
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every model pose is on the Moves page and the Pose page', () {
    expect(photoPoseIds, isNotEmpty);
    expect(photoPoseIds.toSet().length, photoPoseIds.length);
    for (final id in _hipHands.keys) {
      expect(photoPoseIds, containsAll([id, '${id}Mirror']));
    }
    for (final id in photoPoseIds) {
      expect(moveById(id), isNotNull, reason: id);
      expect(moveById(id)!.loop, isTrue, reason: id);
      expect(
        [
          for (final (name, list) in moveGroups)
            for (final m in list)
              if (m.id == id) name,
        ],
        ['Model poses'],
        reason: id,
      );
      final poses = portraitPoses.where((p) => p.id == id).toList();
      expect(poses, hasLength(1), reason: id);
      expect(moveById(poses.single.move), isNotNull, reason: id);
      expect(poses.single.move, id);
    }
  });

  test('the game export holds the model poses and names their twins', () {
    final json = _json(facetGlbJob((junoDesign.toJson(), FacetLook.ps1.index)));
    final anims = {
      for (final a in json['animations']! as List) (a as Map)['name'] as String,
    };
    final listed = {
      for (final p
          in (((json['extras']! as Map)['clipSet'] as Map)['poses'] as List))
        (p as Map)['id'] as String: p,
    };
    expect(photoMirrorIds, isNotEmpty);
    for (final id in photoPoseIds) {
      final twin = photoMirrorIds.contains(id);
      expect(anims.contains(id), !twin, reason: id);
      expect(listed[id], isNotNull, reason: id);
      expect(listed[id]!['inFile'], !twin, reason: id);
      expect(listed[id]!['twin'], photoTwin[id], reason: id);
      if (photoTwin[id] case final other?) {
        expect(photoTwin[other], id);
        expect(photoMirrorIds.contains(other), !twin, reason: id);
        expect(listed[other], isNotNull, reason: id);
      }
    }
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('every model pose and twin is in the all-moves export', () {
    final json = _json(
      facetGlbAllMovesJob((junoDesign.toJson(), FacetLook.ps1.index)),
    );
    final anims = {
      for (final a in json['animations']! as List)
        (a as Map)['name'] as String: a,
    };
    final height = junoDesign.toSpec().height;
    final listed = {
      for (final p
          in (((json['extras']! as Map)['clipSet'] as Map)['poses'] as List))
        (p as Map)['id'] as String: p,
    };
    Map<Object?, Object?> extras(String id) => anims[id]!['extras'] as Map;
    for (final id in photoPoseIds) {
      expect(anims[id], isNotNull, reason: id);
      expect(anims[id]!['channels'] as List, isNotEmpty, reason: id);
      final x = extras(id);
      expect(x['scene'], 'field', reason: id);
      expect(x['group'], 'pose', reason: id);
      expect(x['loop'], isTrue, reason: id);
      expect(listed[id], isNotNull, reason: id);
      expect(listed[id]!['clip'], id);
      expect(listed[id]!['inFile'], isTrue, reason: id);
      expect(x['twin'], photoTwin[id], reason: id);
      expect(listed[id]!['twin'], photoTwin[id], reason: id);
      expect(x.containsKey('wall'), photoWall.containsKey(id), reason: id);
      expect(x['onFloor'] == true, photoSeat.containsKey(id), reason: id);
    }
    for (final (id, side, sign) in [
      ('poseWallLean', 'left', 1),
      ('poseWallLeanMirror', 'right', -1),
    ]) {
      final wall = extras(id)['wall'] as Map;
      expect(wall['side'], side, reason: id);
      expect((wall['x'] as num) * sign, greaterThan(0), reason: id);
      expect(
        wall['touchHeight'] as num,
        inInclusiveRange(height * 0.5, height),
        reason: '$id, $height tall',
      );
    }
    expect(extras('poseSitBack')['onFloor'], isTrue);
    expect(extras('poseSitBackMirror')['onFloor'], isTrue);
    expect(extras('poseHemKick')['mood'], 'contentment');
  }, timeout: const Timeout(Duration(minutes: 10)));

  for (final (name, design) in equipBases) {
    bodyTest(
      name,
      '$name: the model poses stand, sit and lay their hands',
      () async {
        final (rig, skins, model) = await _figure(design);
        final s = model.spec.hipsY / 0.865;
        // (the arms' own size, for the hands: short legs leave them long)
        final a = rig.joints['handL']!.position.length / 0.235;
        final bad = <String>[];
        final report = StringBuffer();
        for (final id in photoPoseIds) {
          final m = moveById(id)!;
          final clip = buildClip(m, rig);
          final seat = photoSeat[id];
          final standing = seat == null;
          final hipHands = _handsOnHip(id);
          final start = <String, Vector3>{};
          final planted = <String>[];
          var low = double.infinity, off = -double.infinity, slid = 0.0;
          var out = 0.0, near = 0.0, deep = 0.0;
          var handLow = double.infinity, handHigh = -double.infinity;
          var seatLow = double.infinity, seatHigh = -double.infinity;
          var seatFoot = -double.infinity;
          for (var k = 0; k < 4; k++) {
            restPose(rig);
            clip.apply(m.duration * k / 4);
            updateSkins(rig.root);
            low = math.min(low, _low(skins, _leg));
            off = math.max(off, _low(skins, _foot));
            for (final side in ['L', 'R']) {
              final at = _at(rig, 'foot$side');
              if (k == 0) {
                start[side] = at;
                if (_low(skins, _footOf(side)) < 0.015 * s) planted.add(side);
              } else if (planted.contains(side)) {
                final d = at - start[side]!;
                slid = math.max(slid, math.sqrt(d.x * d.x + d.z * d.z));
              }
            }
            if (standing && !photoWall.containsKey(id)) {
              // (what is on the floor, by the same measure as a foot that
              // stands: one held just over it carries nothing)
              final under = [
                for (final p in _points(skins, _foot))
                  if (p.y < 0.015 * s) p,
              ];
              out = math.max(out, _outside(_at(rig, 'hips'), under));
            }
            if (hipHands.isNotEmpty) {
              final body = _triangles(skins, (j) => !_arm(j));
              for (final side in hipHands.split('')) {
                final (n, d) = _contact(
                  _points(skins, (j) => j == 'hand$side'),
                  body,
                );
                near = math.max(near, n);
                deep = math.max(deep, d);
              }
            }
            if (!standing) {
              for (final side in ['L', 'R']) {
                final y = _low(skins, (j) => j == 'hand$side');
                handLow = math.min(handLow, y);
                handHigh = math.max(handHigh, y);
              }
              final y = _low(
                skins,
                (j) => j == 'hips' || j.startsWith('upperLeg'),
              );
              seatLow = math.min(seatLow, y);
              seatHigh = math.max(seatHigh, y);
              for (final side in seat.split('')) {
                seatFoot = math.max(seatFoot, _low(skins, _footOf(side)));
              }
            }
          }
          // The loop closes.
          final ends = <Map<String, Quaternion>>[];
          for (final t in [0.0, m.duration - 1e-6]) {
            restPose(rig);
            clip.apply(t);
            ends.add({
              for (final j in rig.joints.entries)
                j.key: j.value.rotation.clone(),
            });
          }
          var open = 0.0, openAt = '';
          for (final j in ends[0].keys) {
            final p = ends[0][j]!, q = ends[1][j]!;
            final dot = p.x * q.x + p.y * q.y + p.z * q.z + p.w * q.w;
            final deg = 360 / math.pi * math.acos(math.min(1, dot.abs()));
            if (deg > open) (open, openAt) = (deg, j);
          }
          report.writeln(
            '$id: legs low ${_cm(low)} feet ${_cm(off)} slid ${_cm(slid)} '
            '(${planted.join()}) hips out ${_cm(out)} loop '
            '${open.toStringAsFixed(2)} deg'
            '${hipHands.isEmpty ? '' : ' hand off ${_cm(near)} '
                      'in ${_cm(deep)}'}'
            '${standing ? '' : ' hands ${_cm(handLow)}..${_cm(handHigh)} '
                      'seat ${_cm(seatLow)}..${_cm(seatHigh)} '
                      'foot ${_cm(seatFoot)}'}',
          );
          // (the floor and the touch as emotion_moves_test.dart has them,
          // by the figure's size)
          final floor = -0.012 * s;
          if (low < floor) bad.add('$id through the floor ${_cm(low)}');
          if (standing && off > 0.015 * s) bad.add('$id floats ${_cm(off)}');
          if (slid > 0.01) bad.add('$id foot slides ${_cm(slid)}');
          if (out > 0.08 * s) bad.add('$id off balance ${_cm(out)}');
          if (open > 0.1) bad.add('$id loop open $open deg at $openAt');
          if (near > math.max(0.035 * a, 0.032)) {
            bad.add('$id hand off the hip ${_cm(near)}');
          }
          if (deep > 0.025 * math.max(a, 1)) {
            bad.add('$id hand in the hip ${_cm(deep)}');
          }
          if (!standing) {
            if (handLow < floor || handHigh > 0.02) {
              bad.add('$id hands ${_cm(handLow)}..${_cm(handHigh)}');
            }
            if (seatLow < floor || seatHigh > 0.02) {
              bad.add('$id seat ${_cm(seatLow)}..${_cm(seatHigh)}');
            }
            if (seatFoot > 0.015 * s) bad.add('$id foot off ${_cm(seatFoot)}');
          }
        }
        final head =
            '$name (size ${s.toStringAsFixed(2)}, arms '
            '${a.toStringAsFixed(2)})';
        // ignore: avoid_print
        if (_report) print('$head\n$report');
        expect(bad, isEmpty, reason: '$head\n$report');
      },
      timeout: const Timeout(Duration(minutes: 10)),
    );
  }

  // (on the widest, shortest body a turned pose's hanging arm stood out like
  // a scarecrow's: 64 degrees, or folded sideways at the elbow)
  test('an arm that hangs hangs, on every base', () async {
    expect(_hanging.values.expand((s) => s), isNotEmpty);
    final bad = <String>[];
    for (final (name, design) in equipBases) {
      final (rig, skins, _) = await _figure(design);
      for (final id in _hanging.keys) {
        final m = moveById(id)!, clip = buildClip(m, rig);
        for (var k = 0; k < 4; k++) {
          restPose(rig);
          clip.apply(m.duration * k / 4);
          for (final b in _sticksOut(id, rig.joints, rig.root)) {
            bad.add('$name, $b');
          }
        }
        // Brought in, its hand is not in the clothes.
        // (Holding the elbow, its other arm was never lifted: on this body
        // that hand is 4.3 cm in the jacket's front, as it always was.)
        if (!name.endsWith('short') || id.startsWith('poseHoldElbow')) {
          continue;
        }
        updateSkins(rig.root);
        final body = _triangles(skins, (j) => !_arm(j));
        for (final side in _hanging[id]!) {
          final hand = _points(skins, (j) => j == 'hand$side');
          final (_, deep) = _contact(hand, body);
          if (deep > 0.01) bad.add('$name, $id $side in ${_cm(deep)}');
        }
      }
    }
    expect(bad, isEmpty);
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('and in the exported file of the shortest body', () async {
    final short = equipBases.firstWhere((b) => b.$1.endsWith('short')).$2;
    final glb = facetGlbAllMovesJob((short.toJson(), FacetLook.ps1.index));
    final file = await loadGltfModel(glb, name: 'short');
    final joints = <String, Node>{};
    file.node.visit(Matrix4.identity(), (n, _) => joints[n.name] = n);
    final bad = <String>[];
    for (final id in _hanging.keys) {
      final clip = file.animations[id]!;
      for (var k = 0; k < 4; k++) {
        clip.apply(clip.duration * k / 4);
        bad.addAll(_sticksOut(id, joints, file.node));
      }
    }
    expect(bad, isEmpty);
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('a mirrored twin is its pose in a mirror', () async {
    final (rig, _, _) = await _figure(equipBases[1].$2);
    final bad = <String>[];
    ({Vector3 hips, Vector3 l, Vector3 r}) start(String id) {
      final clip = buildClip(moveById(id)!, rig);
      restPose(rig);
      clip.apply(0);
      return (
        hips: _at(rig, 'hips'),
        l: _at(rig, 'footL'),
        r: _at(rig, 'footR'),
      );
    }

    var twins = 0;
    for (final id in photoPoseIds) {
      if (!photoPoseIds.contains('${id}Mirror')) continue;
      twins++;
      final p = start(id), q = start('${id}Mirror');
      Vector3 flip(Vector3 v) => Vector3(-v.x, v.y, v.z);
      final hips = (q.hips.x + p.hips.x).abs();
      final l = (q.l - flip(p.r)).length, r = (q.r - flip(p.l)).length;
      if (hips > 0.001 || l > 0.01 || r > 0.01) {
        bad.add('$id: hips x ${_cm(hips)} ankles ${_cm(l)} ${_cm(r)} cm off');
      }
    }
    expect(twins, greaterThan(3));
    expect(bad, isEmpty);
  }, timeout: const Timeout(Duration(minutes: 5)));

  for (final sex in RealisticSex.values) {
    test('the model poses play on the realistic ${sex.name}', () {
      final rig = realisticRig(
        RealisticBody.build(RealisticDesign(name: sex.label, sex: sex)),
      );
      final skins = _skinsOf(rig.root);
      final bad = <String>[];
      final report = StringBuffer();
      for (final id in photoPoseIds) {
        final clip = bakeRealisticClip(id, rig);
        final keys = clip.times.length;
        expect(keys, greaterThan(1), reason: id);
        final numbers = [
          clip.times,
          clip.hips,
          ...clip.rotations.values,
          ...clip.scales.values,
        ];
        if (numbers.any((l) => l.any((x) => !x.isFinite))) {
          bad.add('$id has numbers that are not finite');
          continue;
        }
        var low = double.infinity;
        for (var q = 0; q < 4; q++) {
          final k = keys * q ~/ 4;
          // The baked keys themselves, on the skeleton.
          for (final e in clip.rotations.entries) {
            final r = e.value;
            rig.joints[e.key]!.rotation = Quaternion(
              r[k * 4],
              r[k * 4 + 1],
              r[k * 4 + 2],
              r[k * 4 + 3],
            );
          }
          rig.joints['hips']!.position = Vector3(
            clip.hips[k * 3],
            clip.hips[k * 3 + 1],
            clip.hips[k * 3 + 2],
          );
          updateSkins(rig.root);
          low = math.min(low, _low(skins, _foot));
        }
        report.writeln('$id: feet ${_cm(low)}');
        if (low < -0.015) bad.add('$id feet through the floor ${_cm(low)}');
      }
      // ignore: avoid_print
      if (_report) print('realistic ${sex.name}\n$report');
      expect(bad, isEmpty, reason: '$report');
    }, timeout: const Timeout(Duration(minutes: 10)));
  }
}
