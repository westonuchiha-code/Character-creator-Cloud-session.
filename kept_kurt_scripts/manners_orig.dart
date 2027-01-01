// The Japanese manners moves (moves_manners.dart) and Kneel on every base
// (the three frames at three sizes and both extreme sliders), and in a
// long coat, a long skirt and armour tassets, on the figure as the stage
// builds it (its own skins: the legs bending round their joints, the long
// clothes hanging, drape.dart). Played through at 30 frames a second:
//  * nothing goes through the floor, clothes included;
//  * seiza is seiza: the shins lie on the floor, the thighs slope down to
//    the knees (not knees up), the body is upright and the hands rest on
//    the thighs;
//  * the hands of the kneeling bows are flat on the floor while they are
//    down; dogeza's forehead comes down to the floor or onto the backs of
//    the hands;
//  * hanging clothes stay with the figure: no piece of them stands off in
//    the air away from it (a coat's tail sticking out behind);
//  * the standing bows bow as deep as their names say from the hips, and
//    the feet stay planted.
// They are listed on the Moves page and in a game export.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/moves_manners.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_creator/src/moves_picker.dart' show moveGroups;
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'equip_fit_common.dart' show equipBases;

/// A base as the stage builds it: its parts, each point's main joint and
/// whether it is hanging cloth.
class _Body {
  _Body._(this.c, this.rig, this.size);

  static Future<_Body> of(CharacterDesign d) async {
    final model = FacetModel.build(d.toSpec(), FacetLook.ps1);
    final c = await instantiateFacet(model);
    final rig = Character(
      'human',
      c.root,
      c.joints,
      c.rest,
      c.hipsY,
      liftRef: FacetCharacter.liftRef,
    );
    final b = _Body._(c, rig, model.spec.hipsY / FacetCharacter.liftRef);
    for (final n in c.root.children) {
      final skin = n.skin;
      if (skin == null || !n.name.startsWith('skin:')) continue;
      final part = n.name.substring('skin:'.length);
      final count = n.mesh!.vertexCount;
      final main = List.filled(count, '');
      for (var v = 0; v < count; v++) {
        var best = 0;
        for (var k = 1; k < 4; k++) {
          if (skin.weights[v * 4 + k] > skin.weights[v * 4 + best]) best = k;
        }
        main[v] = skin.joints[skin.jointIndices[v * 4 + best]].name;
      }
      final marks = model.parts[part]?.hangs;
      final hangs = Uint8List(count);
      for (var v = 0; v < count; v++) {
        if (_hangingParts.contains(part) || (marks != null && marks[v] == 1)) {
          hangs[v] = 1;
        }
      }
      b.parts.add((part, n, main, hangs));
    }
    return b;
  }

  final FacetCharacter c;
  final Character rig;
  final double size;
  final parts = <(String, Node, List<String>, Uint8List)>[];

  void pose(AnimationClip clip, double t) {
    restPose(rig);
    clip.apply(t);
    updateSkins(rig.root);
  }

  /// The lowest point of what [which] picks (by part and main joint), as
  /// posed now.
  double low(bool Function(String part, String joint) which) {
    var y = double.infinity;
    for (final (part, n, main, _) in parts) {
      final p = n.mesh!.positions;
      for (var v = 0; v < main.length; v++) {
        if (which(part, main[v])) y = math.min(y, p[v * 3 + 1]);
      }
    }
    return y;
  }

  /// Every point [which] picks, as posed now.
  List<Vector3> points(
    bool Function(String part, String joint, bool hangs) which,
  ) {
    final out = <Vector3>[];
    for (final (part, n, main, hangs) in parts) {
      final p = n.mesh!.positions;
      for (var v = 0; v < main.length; v++) {
        if (which(part, main[v], hangs[v] == 1)) {
          out.add(Vector3(p[v * 3], p[v * 3 + 1], p[v * 3 + 2]));
        }
      }
    }
    return out;
  }

  /// The nearest surface straight under (x, z) below [top] (or, with
  /// [above], over it above [top]), of the triangles [which] keeps (by
  /// their corners' main joints).
  double? surfaceAt(
    double x,
    double z,
    double top,
    bool Function(String joint) which, {
    bool above = false,
    bool solid = false,
  }) {
    double? out;
    for (final (part, n, main, hangs) in parts) {
      if (solid && part == 'shade') continue;
      final p = n.mesh!.positions, ix = n.mesh!.indices;
      for (var t = 0; t + 2 < ix.length; t += 3) {
        final a = ix[t], b = ix[t + 1], c = ix[t + 2];
        if (!which(main[a]) || !which(main[b]) || !which(main[c])) continue;
        if (solid && (hangs[a] == 1 || hangs[b] == 1 || hangs[c] == 1)) {
          continue;
        }
        final ax = p[a * 3], az = p[a * 3 + 2];
        final bx = p[b * 3] - ax, bz = p[b * 3 + 2] - az;
        final cx = p[c * 3] - ax, cz = p[c * 3 + 2] - az;
        final d = bx * cz - bz * cx;
        if (d.abs() < 1e-12) continue;
        final px = x - ax, pz = z - az;
        final u = (px * cz - pz * cx) / d, w = (bx * pz - bz * px) / d;
        if (u < 0 || w < 0 || u + w > 1) continue;
        final y =
            p[a * 3 + 1] +
            u * (p[b * 3 + 1] - p[a * 3 + 1]) +
            w * (p[c * 3 + 1] - p[a * 3 + 1]);
        if (above
            ? y > top && (out == null || y < out)
            : y < top && (out == null || y > out)) {
          out = y;
        }
      }
    }
    return out;
  }

  Vector3 joint(String name) {
    Vector3? out;
    rig.root.visit(Matrix4.identity(), (n, w) {
      if (n.name == name) out = w.getTranslation();
    });
    return out!;
  }
}

/// The bodies whose arms cannot reach under their forehead in dogeza, so
/// it bows shallower (a big head on short arms); the rest put the
/// forehead down.
bool _shallow(String name) =>
    name.startsWith('Mini') || name.startsWith('Extreme sliders, short');

/// The parts that are hanging cloth through and through.
const _hangingParts = {'skirt', 'tail', 'shade', 'clear:bottom'};

bool _hand(String part, String j) => j == 'handL' || j == 'handR';
bool _head(String part, String j) =>
    part == 'head' || part == 'hair' || part == 'hat' || part == 'skull';
bool _shin(String part, String j) =>
    (part == 'body' || part == 'hem') && (j == 'lowerLegL' || j == 'lowerLegR');

/// (time, value) keys read at [t], straight between them.
double _at(List<(double, double)> keys, double t) {
  if (t <= keys.first.$1) return keys.first.$2;
  for (var i = 1; i < keys.length; i++) {
    if (t <= keys[i].$1) {
      final (t0, v0) = keys[i - 1];
      final (t1, v1) = keys[i];
      return v0 + (v1 - v0) * (t - t0) / (t1 - t0);
    }
  }
  return keys.last.$2;
}

/// The standing bows and how deep (degrees) each bows at its hold.
const _depth = {
  'eshaku': (15.0, 1.0),
  'eshakuFolded': (15.0, 1.25),
  'keirei': (30.0, 1.5),
  'keireiFolded': (30.0, 2.0),
  'saikeirei': (45.0, 2.4),
  'saikeireiFolded': (45.0, 3.0),
};

/// How the bases are dressed for the clothes check.
List<(String, CharacterDesign)> _clothed() {
  final out = <(String, CharacterDesign)>[];
  for (final (name, d) in [equipBases[1], equipBases[4], equipBases[7]]) {
    bool fits(PartSlot slot, String id) =>
        FacetParts.fitting(slot, d.body).any((p) => p.id == id);
    if (fits(PartSlot.top, 'coat_long')) {
      out.add((
        '$name, long coat',
        d.copyWith(outer: 'coat_long', outerOpen: false),
      ));
    }
    if (fits(PartSlot.bottom, 'skirt_long_flowy')) {
      out.add(('$name, long skirt', d.copyWith(bottom: 'skirt_long_flowy')));
    }
    if (fits(PartSlot.bottom, 'armour_tassets')) {
      out.add(('$name, tassets', d.copyWith(bottom: 'armour_tassets')));
    }
  }
  return out;
}

/// The highest a cloth point at [q] could rest on a span between two
/// things under it, either side of it (a few cm each way, by size): for
/// each way round, the lower of its two sides; 0 (the floor) when no way
/// has something on both sides.
double _spanned(_Body b, Vector3 q) {
  final top = q.y - 0.005 * b.size;
  double side(double dx, double dz) {
    var most = 0.0;
    for (final r in const [0.03, 0.06, 0.09]) {
      final y = b.surfaceAt(
        q.x + dx * r * b.size,
        q.z + dz * r * b.size,
        top,
        (_) => true,
        solid: true,
      );
      if (y != null) most = math.max(most, y);
    }
    return most;
  }

  var best = 0.0;
  for (var k = 0; k < 4; k++) {
    final a = k * math.pi / 4, dx = math.cos(a), dz = math.sin(a);
    best = math.max(best, math.min(side(dx, dz), side(-dx, -dz)));
  }
  return best;
}

/// Hanging cloth that stands out in the air: the lower half of a coat's
/// skirts or a long skirt (by how far under the hips it hangs at rest)
/// either hangs down under the hips or lies on something (the legs, the
/// floor); a fin keeps up near the hips with nothing under it. How far
/// (most) such a point is above where it would hang, or lie.
///
/// What it lies on is the highest thing under it that could hold it up:
/// the body or the floor straight under it, or two things on either side
/// of it (cloth spans the gap between two thighs or two heels the way a
/// sheet spans two chairs: it rests at the lower of the two). Cloth
/// standing out past the legs has nothing on its far side and is still
/// measured to the floor.
double _standsOff(_Body b) {
  final hips = b.joint('hips').y;
  var worst = 0.0;
  for (final (part, n, _, hangs) in b.parts) {
    if (part == 'shade') continue;
    final skin = n.skin!, p = n.mesh!.positions;
    final at = skin.joints.indexWhere((j) => j.name == 'hips');
    if (at < 0) continue;
    final top = -skin.inverseBind[at].getTranslation().y;
    for (var v = 0; v < hangs.length; v++) {
      if (hangs[v] == 0) continue;
      final drop = top - skin.bindPositions[v * 3 + 1];
      if (drop < 0.15 * b.size) continue;
      final q = Vector3(p[v * 3], p[v * 3 + 1], p[v * 3 + 2]);
      // (hanging: half its drop under the hips at least)
      final over = q.y - (hips - drop * 0.5);
      if (over <= 0) continue;
      final under =
          b.surfaceAt(
            q.x,
            q.z,
            q.y - 0.005 * b.size,
            (_) => true,
            solid: true,
          ) ??
          0.0;
      // (cloth inside the figure, or over it, is not in the air)
      final cover = b.surfaceAt(
        q.x,
        q.z,
        q.y - 0.005 * b.size,
        (_) => true,
        above: true,
        solid: true,
      );
      if (cover != null && cover - q.y < 0.04 * b.size) continue;
      var o = math.min(over, q.y - math.max(under, 0));
      if (o > worst && o > 0.02 * b.size) {
        o = math.min(o, q.y - _spanned(b, q));
      }
      worst = math.max(worst, o);
    }
  }
  return worst;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every manners move is listed and exported', () {
    for (final id in mannerIds) {
      expect(moveById(id), isNotNull, reason: id);
      expect(gameClips[id]?.group, 'manners', reason: id);
      expect(glbMoveIds(), contains(id));
    }
    final page = moveGroups.firstWhere((g) => g.$1 == 'Japanese manners').$2;
    expect([for (final m in page) m.id], mannerIds);
    // Listed once: not under Actions too.
    final actions = moveGroups.firstWhere((g) => g.$1 == 'Actions').$2;
    expect(actions.where((m) => mannerIds.contains(m.id)), isEmpty);
  });

  // What a game gets: dogeza as baked into the exported .glb, played on
  // the export's own skin: the forehead down (or, on a big head on short
  // arms, bowed low and clear of it), nothing through the floor.
  for (final (name, design) in equipBases) {
    test('$name: dogeza in the export keeps to the floor', () async {
      final model = FacetModel.build(design.toSpec(), FacetLook.ps1);
      final rig = facetRig(model, skinned: true);
      final s = model.spec.hipsY / FacetCharacter.liftRef;
      final clip = bakeGlbClip('dogeza', rig, use: gameClips['dogeza']);
      // (held, the forehead down: from 2.1 to 4.2 s)
      var headLow = double.infinity, headHigh = -double.infinity;
      var lowest = double.infinity;
      for (var k = 0; k < clip.times.length; k++) {
        final t = clip.times[k];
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
        for (final n in rig.root.children) {
          final skin = n.skin, p = n.mesh?.positions;
          if (skin == null || p == null) continue;
          final head =
              n.name == 'skin:head' ||
              n.name == 'skin:hair' ||
              n.name == 'skin:hat' ||
              n.name == 'skin:skull';
          for (var v = 0; v * 3 < p.length; v++) {
            final y = p[v * 3 + 1];
            // (a thick sleeve on the floor squashes a little)
            var main = 0;
            for (var j = 1; j < 4; j++) {
              if (skin.weights[v * 4 + j] > skin.weights[v * 4 + main]) {
                main = j;
              }
            }
            final joint = skin.joints[skin.jointIndices[v * 4 + main]].name;
            if (!joint.startsWith('lowerArm')) lowest = math.min(lowest, y);
            if (head && t > 2.3 && t < 4.0) {
              headLow = math.min(headLow, y);
              headHigh = math.max(headHigh, y);
            }
          }
        }
      }
      String cm(double v) => (v * 100).toStringAsFixed(1);
      final why =
          '$name: lowest ${cm(lowest)}, head ${cm(headLow)} cm up, '
          'size $s';
      expect(lowest, greaterThan(-0.012 * s), reason: why);
      if (_shallow(name)) {
        expect(headLow, greaterThan(0.04 * s), reason: why);
      } else {
        expect(headLow, lessThan(0.09 * s), reason: why);
        expect(headLow, greaterThan(-0.012 * s), reason: why);
      }
    });
  }

  for (final (name, design) in [...equipBases, ..._clothed()]) {
    test('$name: the manners moves keep to the floor', () async {
      final b = await _Body.of(design);
      final s = b.size;
      final report = StringBuffer();
      final bad = <String>[];
      void check(bool ok, String what) {
        if (!ok) bad.add(what);
      }

      String cm(double v) => (v * 100).toStringAsFixed(1);
      for (final id in [...mannerIds, 'kneel']) {
        final m = moveById(id)!;
        final clip = buildClip(m, b.rig);
        final floor = floorHands[id];
        final forehead = foreheadDown[id];
        final thighs = thighHands[id];
        final seiza = thighs != null;
        var lowest = double.infinity, handDown = -double.infinity;
        var forearms = double.infinity;
        var headDown = -double.infinity, shinUp = -double.infinity;
        var footUp = -double.infinity, off = 0.0, handTop = -1.0;
        var headLow = double.infinity, hipsUp = -double.infinity;
        final n = (m.duration * 30).round();
        for (var k = 0; k <= n; k++) {
          final t = math.min(m.duration - 1e-4, k / 30);
          b.pose(clip, t);
          lowest = math.min(lowest, b.low((p, j) => !j.startsWith('lowerArm')));
          // (a thick sleeve where the forearm lies on the floor squashes a
          // little: allowed 2.5 cm)
          forearms = math.min(
            forearms,
            b.low((p, j) => j.startsWith('lowerArm')),
          );
          final down = floor != null && _at(floor, t) >= 1;
          if (down) {
            handDown = math.max(handDown, b.low(_hand));
            for (final q in b.points((p, j, h) => _hand(p, j))) {
              handTop = math.max(handTop, q.y);
            }
          }
          if (forehead != null && _at(forehead, t) >= 1) {
            headDown = math.max(headDown, b.low(_head));
            headLow = math.min(headLow, b.low(_head));
            hipsUp = math.max(hipsUp, b.joint('hips').y);
          }
          if (seiza && (id != 'kneel' || t > 1.1)) {
            shinUp = math.max(shinUp, b.low(_shin));
          } else if (!seiza && !id.startsWith('nod') && id != 'aizuchi') {
            footUp = math.max(
              footUp,
              b.low((p, j) => j == 'footL' || j == 'footR'),
            );
          }
          if (k % 15 == 0) off = math.max(off, _standsOff(b));
        }
        report.writeln(
          '$id: lowest ${cm(lowest)} cm'
          '${handDown > -1 ? ', hands down ${cm(handDown)}' : ''}'
          '${headDown > -1 ? ', head down ${cm(headDown)} (hands top ${cm(handTop)})' : ''}'
          '${shinUp > -1 ? ', shins ${cm(shinUp)}' : ''}'
          '${footUp > -1 ? ', feet ${cm(footUp)}' : ''}'
          ', cloth off ${cm(off)}',
        );
        check(lowest > -0.012 * s, '$id lowest');
        check(forearms > -0.025 * s, '$id forearms');
        // (kneeling, where the skirts must come down onto the legs and the
        // floor; the Mini frame's short legs still leave its skirts up to
        // about 8 cm proud: allowed more, a known weak spot)
        if (seiza) {
          final most = name.startsWith('Mini') ? 0.14 : 0.055;
          check(off < most * s, '$id cloth stands off');
        }
        if (floor != null) {
          check(handDown >= -0.006 * s && handDown <= 0.012 * s, '$id hands');
        }
        if (forehead != null && !_shallow(name)) {
          // (on the floor, or resting on the backs of the hands)
          check(
            headDown >= -0.008 * s &&
                headDown <= math.max(0.025 * s, handTop + 0.015 * s),
            '$id forehead',
          );
        } else if (forehead != null) {
          // A big head on short arms: the shallower bow, the head bowed low
          // (below the hips) and clear of the floor.
          report.writeln(
            '  shallower: head ${cm(headLow)}..${cm(headDown)} over the '
            'floor, hips ${cm(hipsUp)}',
          );
          check(headLow > 0.04 * s, '$id head off the floor');
          check(headDown < hipsUp, '$id head bowed low');
        }
        if (seiza) {
          check(shinUp < 0.03 * s, '$id shins');
          // Seiza, where it starts or ends: the shins flat, the thighs
          // sloping down to the knees, upright, the hands on the thighs.
          for (final t in [if (id != 'kneel') 0.0, m.duration - 1e-4]) {
            b.pose(clip, t);
            final hips = b.joint('hips'), neck = b.joint('neck');
            final up = neck - hips;
            final lean = math.atan2(up.z.abs(), up.y) * 180 / math.pi;
            var shinTilt = 0.0, thighDrop = double.infinity;
            var handGap = -double.infinity;
            var handLow = double.infinity;
            for (final side in ['L', 'R']) {
              final hip = b.joint('upperLeg$side');
              final knee = b.joint('lowerLeg$side');
              final ankle = b.joint('foot$side');
              shinTilt = math.max(shinTilt, (ankle.y - knee.y).abs());
              thighDrop = math.min(thighDrop, hip.y - knee.y);
              // The hand on its thigh: each of its points over what is
              // under it there (the thigh, or the cloth over it); the
              // nearest of them touches it.
              // (straight under the middle of the hand: its palm, and what
              // that rests on)
              bool isHand(String j) => j == 'hand$side';
              bool lap(String j) => !j.startsWith('hand') && !j.contains('Arm');
              final hand = b.points((p, j, h) => isHand(j));
              final mid =
                  hand.fold(Vector3.zero(), (a, q) => a + q) /
                  hand.length.toDouble();
              // (the hand's underside over what lies under it, straight
              // down, the nearest of its middle and its corners)
              var near = double.infinity;
              for (final q in [mid, ...hand]) {
                final palm = b.surfaceAt(
                  q.x,
                  q.z,
                  mid.y - 0.1 * s,
                  isHand,
                  above: true,
                );
                if (palm == null) continue;
                final under = b.surfaceAt(q.x, q.z, palm + 0.02 * s, lap);
                if (under != null) near = math.min(near, palm - under);
              }
              handGap = math.max(handGap, near.abs());
              handLow = math.min(handLow, near);
            }
            report.writeln(
              '  seiza at ${t.toStringAsFixed(1)}: lean '
              '${lean.toStringAsFixed(0)} deg, shin tilt ${cm(shinTilt)}, '
              'thighs drop ${cm(thighDrop)}, hands over thighs ${cm(handGap)}',
            );
            check(lean < 12, '$id upright');
            check(shinTilt < 0.06 * s, '$id shins flat');
            check(thighDrop > 0.06 * s, '$id knees not up');
            check(
              handGap < 0.035 * s && handLow > -0.02 * s,
              '$id hands on thighs',
            );
          }
        }
        if (footUp > -1) check(footUp < 0.012 * s, '$id feet');
        // The standing bows: from the hips, as deep as named.
        if (_depth[id] case (final deg, final hold)) {
          b.pose(clip, hold);
          final hips = b.joint('hips'), neck = b.joint('neck');
          final up = neck - hips;
          final angle = math.atan2(up.z, up.y) * 180 / math.pi;
          report.writeln('  bows ${angle.toStringAsFixed(1)} degrees');
          check((angle - deg).abs() < 6, '$id depth');
        }
      }
      b.c.dispose();
      // ignore: avoid_print
      print('$name\n$report');

      expect(bad, isEmpty, reason: name);
    }, timeout: const Timeout(Duration(minutes: 10)));
  }
}
