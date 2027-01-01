// Cloth markers: how well a character's hanging clothes (a long skirt,
// tassets) work in each move, written into its .glb
// (extras `clothMarkers`; EXPORTS.md, Cloth markers) so a game can choose.
// Nothing is refused: a move where a leg shows through the cloth, or
// where the cloth stands off the floor kneeling, is marked.
//
// The two measures are the tests' own (skirt_legs_test,
// manners_moves_test read them from here): one ruler.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';

import 'glb_moves.dart' show facetRig;
import 'moves/moves.dart';
import 'moves/skin_bones.dart';

/// The legs' bones: (joint, the joint it runs to).
const _bones = [
  ('upperLegL', 'lowerLegL'),
  ('lowerLegL', 'footL'),
  ('upperLegR', 'lowerLegR'),
  ('lowerLegR', 'footR'),
];

/// The parts that are hanging cloth through and through.
const _hangingParts = {'skirt', 'tail', 'shade', 'clear:bottom'};

/// Where segment [p]-[q] passes through triangle [a] [b] [c] (0-1 along
/// it), or null.
double? _cross(Vector3 p, Vector3 q, Vector3 a, Vector3 b, Vector3 c) {
  final d = q - p, e1 = b - a, e2 = c - a;
  final h = d.cross(e2);
  final det = e1.dot(h);
  if (det.abs() < 1e-12) return null;
  final f = 1 / det, s = p - a;
  final u = f * s.dot(h);
  if (u < 0 || u > 1) return null;
  final qv = s.cross(e1);
  final v = f * d.dot(qv);
  if (v < 0 || u + v > 1) return null;
  final t = f * e2.dot(qv);
  return t >= 0 && t <= 1 ? t : null;
}

/// A figure's hanging cloth measured as it is posed now: [root] holds its
/// skinned parts (`skin:<part>`, as the stage's character and the
/// export's rig have them), [model] is what it was built from.
class ClothCheck {
  ClothCheck(Node root, FacetModel model)
    : this.on(
        root,
        size: model.spec.hipsY / FacetCharacter.liftRef,
        grids: ClothRig.of(model).grids,
        marks: (part) => model.parts[part]?.hangs,
      );

  /// The same of any figure, not only a base-set one: [grids] its cloth's
  /// chains, their bones among [root]'s nodes by name; [marks] which points
  /// of a part hang besides the parts that do all through; [outside]
  /// whether a triangle of the skirt (its corners) is its outside (a skirt
  /// with a lining is one cloth, not two).
  ClothCheck.on(
    this.root, {
    required this.size,
    required this.grids,
    List<int>? Function(String part)? marks,
    bool Function(Mesh mesh, int a, int b, int c)? outside,
  }) {
    for (final n in root.children) {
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
        main[v] = boneAt(skin, v * 4 + best).name;
      }
      final marked = marks?.call(part);
      // (hanging, as the floor check counts it, and as the legs check
      // does: a coat's tail and the shade under a hem are no cloth a leg
      // comes through)
      final hangs = Uint8List(count), drapes = Uint8List(count);
      for (var v = 0; v < count; v++) {
        final own = marked != null && marked[v] == 1;
        if (_hangingParts.contains(part) || own) hangs[v] = 1;
        if (part == 'skirt' || part == 'clear:bottom' || own) {
          drapes[v] = 1;
        }
      }
      parts.add((part, n, main, hangs));
      if (part == 'shade') continue;
      final ix = n.mesh!.indices, tris = <int>[];
      for (var t = 0; t + 2 < ix.length; t += 3) {
        if (drapes[ix[t]] == 1 &&
            drapes[ix[t + 1]] == 1 &&
            drapes[ix[t + 2]] == 1 &&
            (outside?.call(n.mesh!, ix[t], ix[t + 1], ix[t + 2]) ?? true)) {
          tris.addAll([ix[t], ix[t + 1], ix[t + 2]]);
        }
      }
      if (tris.isNotEmpty) cloth.add((n, tris));
      if (part != 'body' && part != 'under' && part != 'hem') continue;
      final pts = <(int, int)>[];
      for (var v = 0; v < count; v++) {
        if (drapes[v] == 1) continue;
        for (final (i, (from, _)) in _bones.indexed) {
          if (main[v] == from || main[v].startsWith('bend_$from')) {
            pts.add((v, i));
          }
        }
      }
      if (pts.isNotEmpty) legs.add((n, pts));
    }
    for (final g in grids) {
      for (final chain in g.down) {
        reach = math.max(reach, chain.fold(0.0, (a, b) => a + b));
      }
    }
  }

  final Node root;

  /// The figure's size (1: the reference height).
  final double size;
  final List<ClothGrid> grids;

  /// Every skinned part: its name, node, each point's main joint and
  /// whether it is hanging cloth.
  final parts = <(String, Node, List<String>, Uint8List)>[];

  /// The cloth a leg could come through (its triangles' corners), and the
  /// legs' own points ((point, which of the legs' bones)).
  final cloth = <(Node, List<int>)>[];
  final legs = <(Node, List<(int, int)>)>[];

  /// How far the cloth hangs from the hips: its longest chain.
  double reach = 0;

  /// Whether there is hanging cloth and legs to check under it.
  bool get any => cloth.isNotEmpty && legs.isNotEmpty && grids.isNotEmpty;

  Map<String, Vector3> _joints() {
    final at = <String, Vector3>{};
    root.visit(Matrix4.identity(), (n, w) {
      at[n.name] = w.getTranslation();
    });
    return at;
  }

  /// How far (most) a leg is out through the cloth as posed now, and
  /// what of it. A leg may come out from under the hem; it may not pass
  /// through the cloth: no leg point lies outside a piece of cloth that
  /// is between it and its own bone.
  (double, String) legsOut() {
    final at = _joints();
    final tris = <(Vector3, Vector3, Vector3)>[];
    for (final (n, ix) in cloth) {
      final p = n.mesh!.positions;
      Vector3 v(int i) => Vector3(p[i * 3], p[i * 3 + 1], p[i * 3 + 2]);
      for (var i = 0; i < ix.length; i += 3) {
        tris.add((v(ix[i]), v(ix[i + 1]), v(ix[i + 2])));
      }
    }
    // (each triangle's box, to pass by those a segment cannot reach)
    final box = Float32List(tris.length * 6);
    for (final (i, (t0, t1, t2)) in tris.indexed) {
      box[i * 6] = math.min(t0.x, math.min(t1.x, t2.x));
      box[i * 6 + 1] = math.min(t0.y, math.min(t1.y, t2.y));
      box[i * 6 + 2] = math.min(t0.z, math.min(t1.z, t2.z));
      box[i * 6 + 3] = math.max(t0.x, math.max(t1.x, t2.x));
      box[i * 6 + 4] = math.max(t0.y, math.max(t1.y, t2.y));
      box[i * 6 + 5] = math.max(t0.z, math.max(t1.z, t2.z));
    }
    const e = 1e-4;
    double? crossAt(int i, Vector3 a, Vector3 b) {
      final o = i * 6;
      if ((a.x < box[o] - e && b.x < box[o] - e) ||
          (a.x > box[o + 3] + e && b.x > box[o + 3] + e) ||
          (a.y < box[o + 1] - e && b.y < box[o + 1] - e) ||
          (a.y > box[o + 4] + e && b.y > box[o + 4] + e) ||
          (a.z < box[o + 2] - e && b.z < box[o + 2] - e) ||
          (a.z > box[o + 5] + e && b.z > box[o + 5] + e)) {
        return null;
      }
      final (t0, t1, t2) = tris[i];
      return _cross(a, b, t0, t1, t2);
    }

    bool hit(Vector3 a, Vector3 b) {
      for (var i = 0; i < tris.length; i++) {
        if (crossAt(i, a, b) != null) return true;
      }
      return false;
    }

    var worst = 0.0, worstWhat = '';
    void worse(double out, String what) {
      if (out <= worst) return;
      worst = out;
      worstWhat = what;
    }

    // (the opening at the hem of each piece, filled in: a leg that comes
    // out through it comes out from under the cloth)
    final caps = <(Vector3, Vector3, Vector3)>[];
    // (A base-set figure's cloth bones are placed by its skin; any other's
    // are nodes of its own.)
    final skin = cloth.first.$1.skin!;
    final bone = skin is FacetSkin
        ? <String, Vector3>{
            for (final (i, n) in skin.cloth.extras.indexed)
              n.name: skin.cloth.placed[i].getTranslation(),
          }
        : at;
    for (final g in grids) {
      final hem = [
        for (var ch = 0; ch < g.chains; ch++) bone[g.boneName(ch, g.rows - 1)]!,
      ];
      final mid =
          hem.fold(Vector3.zero(), (a, b) => a + b) / hem.length.toDouble();
      for (var ch = 0; ch < hem.length; ch++) {
        caps.add((mid, hem[ch], hem[(ch + 1) % hem.length]));
      }
    }
    // 1. The knees and thighs inside the cloth, within its reach of the
    // hips: inside, each way out level passes once through the cloth or
    // the opening at its hem (a hem lifted on one side leaves a leg on
    // the other side as much inside as before). Out, the leg must have
    // come out under the hem.
    final hips = at['hips']!;
    for (final side in const ['L', 'R']) {
      final hip = at['upperLeg$side']!, knee = at['lowerLeg$side']!;
      for (final (what, q) in [('knee', knee), ('thigh', (hip + knee) / 2)]) {
        if ((q - hips).length > 0.8 * reach) continue;
        var odd = 0;
        for (var k = 0; k < 8; k++) {
          final a = k * math.pi / 4;
          final far = q + Vector3(math.cos(a), 0, math.sin(a));
          var n = 0;
          for (var i = 0; i < tris.length; i++) {
            if (crossAt(i, q, far) != null) n++;
          }
          for (final (t0, t1, t2) in caps) {
            if (_cross(q, far, t0, t1, t2) != null) n++;
          }
          if (n.isOdd) odd++;
        }
        if (odd >= 5) continue;
        if (caps.any((t) => _cross(hip, q, t.$1, t.$2, t.$3) != null)) {
          continue;
        }
        var near = double.infinity;
        for (final (t0, t1, t2) in tris) {
          near = math.min(near, (q - (t0 + t1 + t2) / 3).length);
        }
        worse(near, '$side $what');
      }
    }
    // 2. No leg point out past cloth that lies between it and its bone,
    // with nothing over it.
    for (final (n, pts) in legs) {
      final p = n.mesh!.positions;
      for (final (v, i) in pts) {
        final (from, to) = _bones[i];
        final a = at[from]!, b = at[to]!;
        final q = Vector3(p[v * 3], p[v * 3 + 1], p[v * 3 + 2]);
        final ab = b - a;
        final s = ab.length2 < 1e-12
            ? 0.0
            : ((q - a).dot(ab) / ab.length2).clamp(0.0, 1.0);
        final on = a + ab * s;
        final way = q - on;
        if (way.length2 < 1e-12) continue;
        var cut = -1.0;
        for (var i = 0; i < tris.length; i++) {
          final u = crossAt(i, on, q);
          if (u != null) cut = math.max(cut, u);
        }
        if (cut < 0) continue;
        if (hit(q, q + way.normalized() * 0.3)) continue;
        worse(way.length * (1 - cut), 'point $v $from');
      }
    }
    return (worst, worstWhat);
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

  /// The highest a cloth point at [q] could rest on a span between two
  /// things under it, either side of it (a few cm each way, by size): for
  /// each way round, the lower of its two sides; 0 (the floor) when no
  /// way has something on both sides.
  double _spanned(Vector3 q) {
    final top = q.y - 0.005 * size;
    double side(double dx, double dz) {
      var most = 0.0;
      for (final r in const [0.03, 0.06, 0.09]) {
        final y = surfaceAt(
          q.x + dx * r * size,
          q.z + dz * r * size,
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
  /// the body or the floor straight under it, or two things on either
  /// side of it (cloth spans the gap between two thighs or two heels the
  /// way a sheet spans two chairs: it rests at the lower of the two).
  /// Cloth standing out past the legs has nothing on its far side and is
  /// still measured to the floor.
  double standsOff() {
    final hips = _joints()['hips']!.y;
    var worst = 0.0;
    for (final (part, n, _, hangs) in parts) {
      if (part == 'shade') continue;
      final skin = n.skin!, p = n.mesh!.positions;
      final at = skin.joints.indexWhere((j) => j.name == 'hips');
      if (at < 0) continue;
      final top = -skin.inverseBind[at].getTranslation().y;
      for (var v = 0; v < hangs.length; v++) {
        if (hangs[v] == 0) continue;
        final drop = top - skin.bindPositions[v * 3 + 1];
        if (drop < 0.15 * size) continue;
        final q = Vector3(p[v * 3], p[v * 3 + 1], p[v * 3 + 2]);
        // (hanging: half its drop under the hips at least)
        final over = q.y - (hips - drop * 0.5);
        if (over <= 0) continue;
        final under =
            surfaceAt(q.x, q.z, q.y - 0.005 * size, (_) => true, solid: true) ??
            0.0;
        // (cloth inside the figure, or over it, is not in the air)
        final cover = surfaceAt(
          q.x,
          q.z,
          q.y - 0.005 * size,
          (_) => true,
          above: true,
          solid: true,
        );
        if (cover != null && cover - q.y < 0.04 * size) continue;
        var o = math.min(over, q.y - math.max(under, 0));
        if (o > worst && o > 0.02 * size) {
          o = math.min(o, q.y - _spanned(q));
        }
        worst = math.max(worst, o);
      }
    }
    return worst;
  }
}

/// The moments of each move the markers are measured at.
const clothMarkerMoments = 12;

/// A leg out through the cloth by up to this much (mm, at the reference
/// height; by the figure's size) is nothing; up to [clothYellowMm],
/// yellow; deeper, red.
const clothClearMm = 10.0, clothYellowMm = 50.0;

/// Kneeling, cloth standing off the floor by more than this (mm, by
/// size) is marked yellow; [clothOffFloorMiniMm] on the Mini frame, whose
/// short legs leave its skirts further up (manners_moves_test's limits).
const clothOffFloorMm = 55.0, clothOffFloorMiniMm = 140.0;

/// How [model]'s hanging cloth works in each of the moves [ids]: every
/// move that is not green (id: its marker and why), nothing when it wears
/// none. [mini]: the Mini frame. [part] of [parts]: only every
/// [parts]-th move, from the [part]-th (to measure them on several
/// isolates at once; each move is measured alone).
Map<String, Object?> clothMarkerMoves(
  FacetModel model,
  List<String> ids, {
  bool mini = false,
  int part = 0,
  int parts = 1,
}) {
  if (ClothRig.of(model).grids.isEmpty) return const {};
  final rig = facetRig(model, skinned: true);
  final check = ClothCheck(rig.root, model);
  if (!check.any) return const {};
  final measure = ClothMeasure(
    check,
    stand: model.bindJoints['hips']!.y,
    mini: mini,
  );
  final moves = <String, Object?>{};
  for (var i = part; i < ids.length; i += parts) {
    final id = ids[i];
    final m = moveById(id);
    if (m == null) continue;
    final clip = buildClip(m, rig);
    final found = measure.move(m.duration, (t) {
      restPose(rig);
      clip.apply(t);
      updateSkins(rig.root);
    });
    if (found != null) moves[id] = found;
  }
  return moves;
}

/// The cut-offs in millimetres on a figure of [size].
({int clear, int yellow, int offFloor}) _cutoffs(double size, bool mini) {
  int mm(double v) => (v / 1000 * size * 1000).round();
  return (
    clear: mm(clothClearMm),
    yellow: mm(clothYellowMm),
    offFloor: mm(mini ? clothOffFloorMiniMm : clothOffFloorMm),
  );
}

/// Measures a figure's hanging cloth ([check]) through a move. [stand]: how
/// high its hips are standing; [mini]: the Mini frame.
class ClothMeasure {
  ClothMeasure(this.check, {required this.stand, this.mini = false});

  final ClothCheck check;
  final double stand;
  final bool mini;

  /// The marker of a move of [duration] seconds and why; null when it is
  /// green. [pose] sets the figure as it is at a time of it.
  Map<String, Object?>? move(double duration, void Function(double t) pose) {
    int mm(double v) => (v * 1000).round();
    final cut = _cutoffs(check.size, mini);
    var out = 0.0, outAt = 0.0, outWhat = '';
    var off = 0.0, offAt = 0.0;
    for (var k = 0; k < clothMarkerMoments; k++) {
      final t = duration * (k + 0.5) / clothMarkerMoments;
      pose(t);
      final (o, what) = check.legsOut();
      if (o > out) {
        out = o;
        outAt = t;
        outWhat = what;
      }
      // (on its knees: the hips low but off the floor, a knee and both
      // feet down by it; lying, the hips are on the floor)
      final at = check._joints();
      final knee = math.min(at['lowerLegL']!.y, at['lowerLegR']!.y);
      final foot = math.max(at['footL']!.y, at['footR']!.y);
      final h = at['hips']!.y;
      if (h > 0.25 * stand &&
          h < 0.55 * stand &&
          knee < 0.2 * stand &&
          foot < 0.25 * stand) {
        final f = check.standsOff();
        if (f > off) {
          off = f;
          offAt = t;
        }
      }
    }
    final conflicts = <Map<String, Object?>>[];
    if (mm(out) > cut.clear) {
      final part = outWhat.startsWith('point')
          ? (outWhat.contains('upperLeg') ? 'thigh' : 'shin')
          : outWhat.substring(2);
      final side = outWhat.startsWith('L ') || outWhat.endsWith('L')
          ? 'left'
          : 'right';
      conflicts.add({
        'code': 'legThroughCloth',
        'level': mm(out) > cut.yellow ? 'red' : 'yellow',
        'part': '$side $part',
        'mm': mm(out),
        'time': (outAt * 1000).round() / 1000,
        'says': 'the $side $part shows ${mm(out)} mm through the cloth',
      });
    }
    if (mm(off) > cut.offFloor) {
      conflicts.add({
        'code': 'clothOffFloor',
        'level': 'yellow',
        'part': 'hem',
        'mm': mm(off),
        'time': (offAt * 1000).round() / 1000,
        'says':
            'on its knees, cloth rests up to ${mm(off)} mm off the '
            'floor (tucked under the body or against the legs)',
      });
    }
    if (conflicts.isEmpty) return null;
    return {
      'marker': conflicts.any((c) => c['level'] == 'red') ? 'red' : 'yellow',
      'conflicts': conflicts,
    };
  }
}

/// The file extras that say how [model]'s hanging cloth works in each of
/// the moves [ids] (`clothMarkers`; nothing when it wears none): every
/// move that is not green, with why and by how much. [mini]: the Mini
/// frame. [measured]: [clothMarkerMoves] of them, made ahead.
Map<String, Object?> clothMarkers(
  FacetModel model,
  List<String> ids, {
  bool mini = false,
  Map<String, Object?>? measured,
}) {
  if (ClothRig.of(model).grids.isEmpty) return const {};
  final found = measured ?? clothMarkerMoves(model, ids, mini: mini);
  return clothMarkersBlock(
    found,
    [
      for (final id in ids)
        if (moveById(id) != null) id,
    ],
    size: model.spec.hipsY / FacetCharacter.liftRef,
    mini: mini,
  );
}

/// The block itself: [found] by move, of the moves [ids], on a figure of
/// [size].
Map<String, Object?> clothMarkersBlock(
  Map<String, Object?> found,
  List<String> ids, {
  required double size,
  bool mini = false,
}) {
  final cut = _cutoffs(size, mini);
  return {
    'clothMarkers': {
      'version': 'cloth-markers/1',
      'blocks': false,
      'about':
          'How the hanging clothes (a long skirt, tassets) '
          'work in each move: green, nothing shows; yellow, something '
          'small; red, a leg clearly shows through the cloth. Moves not '
          'listed are green. Nothing is refused.',
      'cutoffs': {
        'clearMm': cut.clear,
        'yellowMm': cut.yellow,
        'offFloorMm': cut.offFloor,
      },
      'moments': clothMarkerMoments,
      'checked': ids.length,
      'moves': {
        for (final id in ids)
          if (found[id] != null) id: found[id],
      },
    },
  };
}
