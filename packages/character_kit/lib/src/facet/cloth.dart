// Cloth that hangs, and the leg bends, as bones (docs/cloth_design.md).
//
// The same bones on the stage and in a character's .glb: a game plays the
// file's clips with plain linear skinning and gets what the creator shows.
//
//  * Cloth bones. Each piece of hanging cloth (a skirt or tassets, a long
//    coat's skirt, a top's tail: [ClothPanel]) is built as a grid of its
//    own rows and columns (`ClothAt` on its corners). Every other column is
//    a chain of bones hanging from the hips, a bone to every two rows (a
//    tail's: every row). A corner follows its row's bone in its column's
//    chain, or the two chains it lies between; a lining or a plate goes
//    with the cloth it is on.
//  * The solve ([ClothRig.solve]): where those bones are for a pose, from
//    the pose alone (the same pose gives the same cloth, at any frame
//    rate). Each chain is walked down from the hips, its links keeping
//    their length, leaning down the further the figure carries them off
//    it, pushed out of the legs, the feet, the seat and the floor; then
//    the chains are pulled together sideways (cloth bunches, it does not
//    split round a raised knee) with the links between them kept out of
//    the legs too (a knee cannot pass between two chains); then each chain
//    is walked down once more, its links their own length, out of the
//    shapes.
//  * Kneeling sat back on the legs, the whole sheet is laid out over them
//    and let fall instead ([ClothFold], cloth_fold.dart).
//  * Leg bends ([ClothRig.bends]): at each hip, knee and ankle, helper
//    joints turned part of the way the lower joint turns; a point that
//    follows both joints follows the helpers between them, so a knee bent
//    right up stays round (plain skinning folds it into a slab).
//  * A shirt tail's hinged front flap: a joint of its own, `tailHinge`,
//    swung up out of a lifted thigh's way ([tailSwing]).
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

import 'body.dart' show TailHinge, tailHingeMatrix, tailSwing;
import 'character.dart' show FacetModel;
import 'cloth_fold.dart';
import 'drape.dart';
import 'mesh.dart';
import 'spec.dart';

/// A helper joint of a leg bend: at [child]'s joint, a child of
/// [parent], turned [fraction] of the way [child] turns.
class LegBend {
  const LegBend(this.parent, this.child, this.fraction);
  final int parent, child;
  final double fraction;

  String get name => 'bend_${facetJoints[child]}_${(fraction * 100).round()}';
}

/// The leg bends: three helpers at the hips and the knees. (None at the
/// ankles: a turned helper there keeps the shoe's collar round, and a
/// pointed foot, kneeling, pushes it through the floor; the trouser hem
/// over the shoe is ankle.dart's.)
final List<LegBend> legBends = [
  for (final (p, c, fs) in const [
    (FJ.hips, 11, [0.25, 0.5, 0.75]),
    (11, 12, [0.25, 0.5, 0.75]),
    (FJ.hips, 14, [0.25, 0.5, 0.75]),
    (14, 15, [0.25, 0.5, 0.75]),
  ])
    for (final f in fs) LegBend(p, c, f),
];

/// The joints and weights [w] of a point (joint numbers of the 17) with
/// a point that follows a leg joint and its parent put onto the leg bends
/// between them ([legBends]: joint 17 + its index), by how far along it
/// is; other points as they are.
List<(int, double)> legBendWeights(List<(int, double)> w) {
  if (w.length < 2) return w;
  final s = [...w]..sort((a, b) => b.$2.compareTo(a.$2));
  final (a, wa) = s[0];
  final (b, wb) = s[1];
  if (wb < 0.02 || wa + wb < 0.98) return w;
  int parent, child;
  double wc;
  if (_legParent[a] == b) {
    (parent, child, wc) = (b, a, wa);
  } else if (_legParent[b] == a) {
    (parent, child, wc) = (a, b, wb);
  } else {
    return w;
  }
  final total = wa + wb;
  final f = wc / total;
  // The stops between them: the parent, its helpers, the child.
  final stops = <(int, double)>[(parent, 0.0)];
  for (final (i, lb) in legBends.indexed) {
    if (lb.child == child) {
      stops.add((facetJoints.length + i, lb.fraction));
    }
  }
  stops.add((child, 1.0));
  // (a knee only half on its bends, half blended as before: wholly on
  // them, a knee folded right down keeps all its round, and a chunky
  // figure's knee then reaches further down than its shin, through the
  // floor when it kneels)
  final rigid = _bendShare[child] ?? 1.0;
  final out = <(int, double)>[...s.skip(2)];
  if (rigid < 1) {
    out
      ..add((a, wa * (1 - rigid)))
      ..add((b, wb * (1 - rigid)));
  }
  for (var i = 0; i + 1 < stops.length; i++) {
    final (j0, f0) = stops[i];
    final (j1, f1) = stops[i + 1];
    if (f < f0 - 1e-9 || f > f1 + 1e-9) continue;
    final t = ((f - f0) / (f1 - f0)).clamp(0.0, 1.0);
    if (1 - t > 1e-6) out.add((j0, total * (1 - t) * rigid));
    if (t > 1e-6) out.add((j1, total * t * rigid));
    break;
  }
  return out;
}

const _legParent = {11: 0, 12: 11, 14: 0, 15: 14};

/// How much of a point between a joint and its parent the leg bends
/// carry, by the joint (the rest blends the two as plain skinning does).
const _bendShare = {12: 0.25, 15: 0.25};

/// How a [ClothPanel]'s grid becomes bones: columns per chain, rows per
/// bone, whether it goes all the way round, and its swing settings for a
/// game's own physics.
class ClothCut {
  const ClothCut({
    required this.colsPerChain,
    required this.rowsPerBone,
    required this.loop,
    required this.stiffness,
    required this.damping,
    required this.gravity,
    required this.drag,
    this.tents = false,
  });

  final int colsPerChain, rowsPerBone;
  final bool loop;

  /// Whether its rows give sideways when one leg is raised high over the
  /// other (soft cloth: a skirt, a coat; not plates).
  final bool tents;

  /// The chains (of [chains]) a corner in column [col] follows, and how
  /// much: the two it is between, by how near it is to each.
  List<(int, double)> share(int col, int chains) {
    final x = col / colsPerChain;
    var c0 = x.floor();
    var f = x - c0;
    if (!loop && c0 >= chains - 1) {
      c0 = chains - 1;
      f = 0;
    }
    return [(c0 % chains, 1 - f), if (f > 1e-6) ((c0 + 1) % chains, f)];
  }

  /// Spring settings (VRM / Godot SpringBone style): [stiffness] pulls
  /// back to the pose, [damping] and [drag] (0..1) slow it, [gravity] is
  /// how hard it is pulled down.
  final double stiffness, damping, gravity, drag;

  static ClothCut of(ClothPanel p, FacetSpec s) => switch (p) {
    ClothPanel.skirt when (s.legPart ?? '').startsWith('armour_') =>
      const ClothCut(
        colsPerChain: 2,
        rowsPerBone: 2,
        loop: true,
        stiffness: 2.0,
        damping: 0.7,
        gravity: 0.3,
        drag: 0.6,
      ),
    ClothPanel.skirt => const ClothCut(
      colsPerChain: 2,
      rowsPerBone: 2,
      loop: true,
      stiffness: 0.6,
      damping: 0.4,
      gravity: 0.6,
      drag: 0.4,
      tents: true,
    ),
    ClothPanel.coat => const ClothCut(
      colsPerChain: 2,
      rowsPerBone: 2,
      loop: false,
      stiffness: 0.5,
      damping: 0.45,
      gravity: 0.8,
      drag: 0.4,
      tents: true,
    ),
    ClothPanel.tail => const ClothCut(
      colsPerChain: 2,
      rowsPerBone: 1,
      loop: true,
      stiffness: 1.2,
      damping: 0.5,
      gravity: 0.4,
      drag: 0.5,
    ),
  };
}

/// One piece of hanging cloth as chains of bones.
class ClothGrid {
  ClothGrid._(
    this.panel,
    this.cut,
    this.chains,
    this.rows,
    this.bind,
    this.follow,
  ) {
    for (var c = 0; c < chains; c++) {
      down.add([
        for (var k = 0; k < rows; k++) (bind[c][k + 1] - bind[c][k]).length,
      ]);
    }
    final n = cut.loop ? chains : chains - 1;
    for (var c = 0; c < n; c++) {
      final c1 = (c + 1) % chains;
      across.add([
        for (var k = 0; k <= rows; k++) (bind[c1][k] - bind[c][k]).length,
      ]);
    }
    // (how far from straight down each link hangs, standing)
    for (var c = 0; c < chains; c++) {
      slant.add([
        for (var k = 0; k < rows; k++)
          math.acos(
            ((bind[c][k].y - bind[c][k + 1].y) / math.max(1e-9, down[c][k]))
                .clamp(-1.0, 1.0),
          ),
      ]);
    }
  }

  final ClothPanel panel;
  final ClothCut cut;

  /// Chains, and bone rows in each (the grid's points are rows 0 to
  /// [rows]: the last is the hem, the end of the last bone).
  final int chains, rows;

  /// The points in the bind pose, [chain][row], character space.
  final List<List<Vector3>> bind;

  /// The joints (of the 17, or the tail's hinge: 17) and weights the
  /// garment gave each point: where its skin alone would carry it.
  final List<List<List<(int, double)>>> follow;

  /// Rest lengths: down each chain ([chain][row]: row to row + 1), across
  /// to the next chain ([chain][row]).
  final down = <List<double>>[], across = <List<double>>[];
  final slant = <List<double>>[];

  /// How far each point keeps from the shapes ([chain][row]): its room
  /// standing, at most a little (below 0: it is in them that far,
  /// standing).
  List<List<double>> room = const [];

  /// Per point ([chain][row]), the legs near it standing and which way
  /// it is from each: (shape number, the way in the leg's own frame).
  List<List<List<(int, Vector3)>>> sides = const [];

  /// The same for the links: down each chain ([chain][row]: row to row +
  /// 1), across to the next chain ([chain][row]): the legs both ends (or
  /// either) keep to one side of, the way between theirs.
  List<List<List<(int, Vector3)>>> sidesDown = const [], sidesAcross = const [];

  /// Per point, the thighs it would follow once their side of it turns
  /// up ([sides], reaching higher: up to the waist above the hip joint, so
  /// the cloth there leads off along a thigh raised out sideways). Not the
  /// shins: a calf swung back walking would carry a skirt's back out.
  List<List<List<(int, Vector3)>>> leads = const [];

  /// The same for the links: down each chain ([chain][row]: row to row +
  /// 1), across to the next chain ([chain][row]).
  List<List<double>> roomDown = const [], roomAcross = const [];

  /// The same for the middle of each cell ([chain][row]: between chains
  /// c, c + 1 and rows row - 1, row).
  List<List<double>> roomCell = const [];

  /// How much higher than the floor each row's points stay ([row]): how
  /// far the garment's own corners stand off them.
  List<double> lift = const [];

  /// Each bone's corners ([chain * rows + row]), from its point in the
  /// bind pose: none may go under the floor.
  List<List<Vector3>> corners = const [];

  /// Every corner of the garment on this grid (each place once): the
  /// grid points it follows ([share]) and how far it stands off their
  /// net in the bind pose.
  List<(List<(int, int, double)>, Vector3)> mesh = const [];

  /// Per point ([chain][row]), the [mesh] corners it moves.
  List<List<List<int>>> meshOf = const [];

  /// Per [mesh] corner, the corners next to it on the garment's mesh
  /// grid (a column or a ring away) and how far from it they are in the
  /// bind pose.
  List<List<(int, double)>> meshNext = const [];

  /// Where this grid's first bone is among [ClothRig.extras].
  int first = 0;

  /// The grid points a corner in column [col], ring [row] of the mesh
  /// follows: (chain, point row, weight), the (up to) four round it, by
  /// how near it is to each. Its bones move it and turn it only as the
  /// hips turn (no chain of turns), so the cloth between the points is
  /// where theirs is, never stretched further.
  List<(int, int, double)> share(int col, int row) {
    final y = math.min(row / cut.rowsPerBone, rows.toDouble());
    var k0 = y.floor();
    var t = y - k0;
    if (k0 >= rows) {
      k0 = rows - 1;
      t = 1;
    }
    final out = <(int, int, double)>[];
    for (final (c, w) in cut.share(col, chains)) {
      if (1 - t > 1e-6) out.add((c, k0, w * (1 - t)));
      if (t > 1e-6) out.add((c, k0 + 1, w * t));
    }
    return out;
  }

  /// How much cloth lies between chains [c] and [j] in row [k], the
  /// shorter way round, and how far round the panel that is (0-1: 1 is
  /// the far side of a loop, or the other edge of an open panel).
  (double, double) arc(int c, int j, int k) {
    final a = math.min(c, j), b = math.max(c, j);
    var one = 0.0, all = 0.0;
    for (var i = 0; i < across.length; i++) {
      all += across[i][k];
      if (i >= a && i < b) one += across[i][k];
    }
    if (!cut.loop) return (one, all > 0 ? math.min(1.0, 2 * one / all) : 0);
    final short = math.min(one, all - one);
    return (short, all > 0 ? short / (all / 2) : 0);
  }

  /// Point (chain [c], row [k] + 1)'s bone among the extras.
  int bone(int c, int k) => first + c * rows + k;
  String boneName(int c, int k) => 'cloth_${panel.name}_${c}_$k';
}

/// The bones a model's clothes and legs get beyond the 17 joints, and the
/// solve that places them: made once per model ([ClothRig.of]).
class ClothRig {
  ClothRig._(this.spec, this.bindJoints, this.hinge, this.grids, [this._foot]) {
    var next = legBends.length + (hinge != null ? 1 : 0);
    for (final g in grids) {
      g.first = next;
      next += g.chains * g.rows;
    }
    extraCount = next;
    _drape = FacetDrape.of(spec);
    // How much room each point keeps from the shapes: as much as it has
    // standing, up to [_pointRoom] (the bind pose is the rest pose).
    final rest = _shapes([
      for (final n in facetJoints) Matrix4.translation(bindJoints[n]!),
    ]);
    for (final g in grids) {
      g.room = [
        for (var c = 0; c < g.chains; c++)
          [
            for (var k = 0; k <= g.rows; k++)
              math.min(_pointRoom, rest.clearance(g.bind[c][k]) - 0.0005),
          ],
      ];
      // Which side of each leg near it each point is on, standing (in the
      // leg's own frame: the bind pose has no turns): it stays on that
      // side however the leg moves (a raised knee lifts the cloth in
      // front of it, it does not pass through it).
      g.sides = [
        for (var c = 0; c < g.chains; c++)
          [
            for (var k = 0; k <= g.rows; k++)
              [
                for (final (i, cap) in rest.capsules.indexed)
                  if (cap.from != cap.to)
                    if (cap.sideOf(g.bind[c][k]) case final side?) (i, side),
              ],
          ],
      ];
      g.leads = [
        for (var c = 0; c < g.chains; c++)
          [
            for (var k = 0; k <= g.rows; k++)
              [
                for (final (i, cap) in rest.capsules.indexed)
                  if (_isThigh(cap.from))
                    if (cap.sideOf(g.bind[c][k], from: -_leadAbove)
                        case final side?)
                      (i, side),
              ],
          ],
      ];
      List<(int, Vector3)> both(
        List<(int, Vector3)> x,
        List<(int, Vector3)> y,
      ) {
        final sum = <int, Vector3>{};
        for (final (i, v) in [...x, ...y]) {
          (sum[i] ??= Vector3.zero()).add(v);
        }
        return [
          for (final e in sum.entries)
            if (e.value.length2 > 1e-9) (e.key, e.value.normalized()),
        ];
      }

      g.sidesDown = [
        for (var c = 0; c < g.chains; c++)
          [
            for (var k = 0; k < g.rows; k++)
              both(g.sides[c][k], g.sides[c][k + 1]),
          ],
      ];
      g.sidesAcross = [
        for (var c = 0; c < g.chains; c++)
          [
            for (var k = 0; k <= g.rows; k++)
              both(g.sides[c][k], g.sides[(c + 1) % g.chains][k]),
          ],
      ];
      g.roomDown = [
        for (var c = 0; c < g.chains; c++)
          [
            for (var k = 0; k < g.rows; k++)
              math.min(
                _linkRoom,
                rest.linkClearance(g.bind[c][k], g.bind[c][k + 1]) - 0.0005,
              ),
          ],
      ];
      g.roomCell = [
        for (var c = 0; c < g.across.length; c++)
          [
            for (var k = 0; k <= g.rows; k++)
              k == 0
                  ? 0.0
                  : math.min(
                      _linkRoom,
                      rest.clearance(
                            (g.bind[c][k - 1] +
                                    g.bind[(c + 1) % g.chains][k - 1] +
                                    g.bind[c][k] +
                                    g.bind[(c + 1) % g.chains][k]) *
                                0.25,
                          ) -
                          0.0005,
                    ),
          ],
      ];
      g.roomAcross = [
        for (var c = 0; c < g.across.length; c++)
          [
            for (var k = 0; k <= g.rows; k++)
              math.min(
                _linkRoom,
                rest.linkClearance(
                      g.bind[c][k],
                      g.bind[(c + 1) % g.chains][k],
                    ) -
                    0.0005,
              ),
          ],
      ];
    }
  }

  static final _cache = Expando<ClothRig>();

  /// [model]'s rig (made once and kept with the model).
  static ClothRig of(FacetModel model) =>
      _cache[model] ??= ClothRig._build(model);

  factory ClothRig._build(FacetModel model) {
    // Every corner on a cloth grid, by panel: its place, and the joints
    // its own skin follows.
    final own = <ClothPanel, Map<(int, int), (Vector3, List<(int, double)>)>>{};
    final cols = <ClothPanel, int>{}, rowsOf = <ClothPanel, int>{};
    final every = <ClothPanel, List<(int, int, Vector3)>>{};
    for (final fm in model.parts.values) {
      final cl = fm.cloth;
      if (cl == null) continue;
      final p = fm.mesh.positions;
      for (var i = 0; i < fm.mesh.vertexCount; i++) {
        if (cl[i * 4] < 0) continue;
        final panel = ClothPanel.values[cl[i * 4]];
        final col = cl[i * 4 + 1], row = cl[i * 4 + 2];
        cols[panel] = math.max(cols[panel] ?? 0, col);
        rowsOf[panel] = math.max(rowsOf[panel] ?? 0, row);
        (every[panel] ??= []).add((
          col,
          row,
          Vector3(p[i * 3], p[i * 3 + 1], p[i * 3 + 2]),
        ));
        if (cl[i * 4 + 3] == 0) continue;
        (own[panel] ??= {}).putIfAbsent(
          (col, row),
          () => (
            Vector3(p[i * 3], p[i * 3 + 1], p[i * 3 + 2]),
            [
              for (var k = 0; k < 4; k++)
                if (fm.weights[i * 4 + k] > 0)
                  (fm.joints[i * 4 + k], fm.weights[i * 4 + k].toDouble()),
            ],
          ),
        );
      }
    }
    final grids = <ClothGrid>[];
    for (final panel in ClothPanel.values) {
      final pts = own[panel];
      if (pts == null) continue;
      final cut = ClothCut.of(panel, model.spec);
      final maxCol = cols[panel]!, maxRow = rowsOf[panel]!;
      final chains = cut.loop
          ? (maxCol + 1) ~/ cut.colsPerChain
          : maxCol ~/ cut.colsPerChain + 1;
      // (as many bone rows as every chain's column has: a shirt tail cut
      // shorter in front keeps its longer back on its chains' last points)
      var rows = maxRow ~/ cut.rowsPerBone;
      for (var c = 0; c < chains; c++) {
        var r = 0;
        while (pts.containsKey((
          c * cut.colsPerChain,
          (r + 1) * cut.rowsPerBone,
        ))) {
          r++;
        }
        rows = math.min(rows, r);
      }
      if (chains < 2 || rows < 1) continue;
      final bind = <List<Vector3>>[], follow = <List<List<(int, double)>>>[];
      var whole = true;
      for (var c = 0; c < chains; c++) {
        final b = <Vector3>[], f = <List<(int, double)>>[];
        for (var k = 0; k <= rows; k++) {
          final q = pts[(c * cut.colsPerChain, k * cut.rowsPerBone)];
          if (q == null) {
            whole = false;
            break;
          }
          b.add(q.$1);
          f.add(q.$2);
        }
        bind.add(b);
        follow.add(f);
      }
      if (!whole) continue;
      final g = ClothGrid._(panel, cut, chains, rows, bind, follow);
      // How far the garment's corners stand off its points' net (the
      // cloth between two chains bows out round the body): kept that much
      // further over the floor, so none of it goes under.
      g.lift = List.filled(rows + 1, 0.0);
      for (final (col, row, v) in every[panel]!) {
        if (row == 0) continue;
        final x = col / cut.colsPerChain;
        var c0 = x.floor(), f = x - c0;
        if (!cut.loop && c0 >= chains - 1) {
          c0 = chains - 1;
          f = 0;
        }
        final c1 = (c0 + 1) % chains;
        final y = math.min(row / cut.rowsPerBone, rows.toDouble());
        final k0 = math.min(y.floor(), rows - 1), t = y - k0;
        Vector3 at(int c) =>
            bind[c % chains][k0] * (1 - t) + bind[c % chains][k0 + 1] * t;
        final net = at(c0) * (1 - f) + at(c1) * f;
        final off = (v - net).length;
        for (final k in [k0, k0 + 1]) {
          g.lift[k] = math.max(g.lift[k], off);
        }
      }
      // Each bone's corners, from the net of points they are skinned
      // between (bind pose): only how far they stand off the net, since
      // their place along it comes from the points themselves (a corner
      // half a row up a chain lying on the floor is not over it).
      final seen = <String>{};
      final places = <(int, int, Vector3)>[
        for (final (col, row, v) in every[panel]!)
          if (seen.add(
            '$col $row ${(v.x * 2000).round()} ${(v.y * 2000).round()} '
            '${(v.z * 2000).round()}',
          ))
            (col, row, v),
      ];
      g.mesh = [
        for (final (col, row, v) in places)
          () {
            final share = g.share(col, row);
            final net = Vector3.zero();
            for (final (c, k, w) in share) {
              net.add(bind[c][k] * w);
            }
            return (share, v - net);
          }(),
      ];
      final byPlace = <(int, int), List<int>>{};
      for (final (i, (col, row, _)) in places.indexed) {
        (byPlace[(col, row)] ??= []).add(i);
      }
      final ring = maxCol + 1;
      g.meshNext = [
        for (final (col, row, v) in places)
          [
            for (final (dc, dr) in const [(1, 0), (-1, 0), (0, 1), (0, -1)])
              for (final j
                  in byPlace[(
                        cut.loop ? (col + dc + ring) % ring : col + dc,
                        row + dr,
                      )] ??
                      const <int>[])
                (j, (places[j].$3 - v).length),
          ],
      ];
      g.meshOf = [
        for (var c = 0; c < chains; c++)
          [for (var k = 0; k <= rows; k++) <int>[]],
      ];
      for (final (i, (share, _)) in g.mesh.indexed) {
        for (final (c, k, w) in share) {
          if (w > 0) g.meshOf[c][k].add(i);
        }
      }
      g.corners = [for (var i = 0; i < chains * rows; i++) <Vector3>[]];
      for (final (col, row, v) in every[panel]!) {
        if (row == 0) continue;
        final share = g.share(col, row);
        final net = Vector3.zero();
        for (final (c, k, w) in share) {
          net.add(bind[c][k] * w);
        }
        for (final (c, k, w) in share) {
          if (k > 0 && w >= 0.25) g.corners[c * rows + k - 1].add(v - net);
        }
      }
      grids.add(g);
    }
    return ClothRig._(
      model.spec,
      model.bindJoints,
      model.tailHinge,
      grids,
      _fitFoot(model),
    );
  }

  final FacetSpec spec;
  final Map<String, Vector3> bindJoints;
  final TailHinge? hinge;
  final List<ClothGrid> grids;

  /// How many joints beyond the 17: the leg bends, the tail's hinge (if
  /// any), then every grid's bones.
  late final int extraCount;
  late final FacetDrape _drape;

  /// How round the thighs and the shins are along them ((t, radius)),
  /// trousers and all: what the cloth keeps out of.
  List<(double, double)> get thighProfile => _drape.thigh;
  List<(double, double)> get shinProfile => _drape.shin;

  /// The same with no step along them.
  List<(double, double)> get easedThigh => _drape.thighEased;
  List<(double, double)> get easedShin => _drape.shinEased;

  /// A foot's shape (the shoe), in the foot joint's own frame: from
  /// heel to toe, and its radius: round the shoe's own corners (its sole's
  /// edges, heel and toe), so a hem lying over it covers all of it.
  (List<double>, List<double>, double) get footCapsule {
    final f = _foot;
    if (f != null) return f;
    final s = spec;
    final r = 0.5 * math.max(s.shoeH, s.footW) * 0.95;
    final y = r - s.ankleY;
    return ([0, y, -s.footLen * 0.18], [0, y, s.footLen * 0.58], r);
  }

  final (List<double>, List<double>, double)? _foot;

  /// The capsule round [model]'s left shoe (what follows only the foot),
  /// in the foot's frame (the right one is its mirror: the capsule lies on
  /// the foot's middle line). Null: no shoe found.
  static (List<double>, List<double>, double)? _fitFoot(FacetModel model) {
    final at = model.bindJoints['footL']!;
    final foot = facetJoints.indexOf('footL');
    final pts = <Vector3>[];
    for (final fm in model.parts.values) {
      final p = fm.mesh.positions;
      for (var i = 0; i < fm.mesh.vertexCount; i++) {
        var w = 0.0;
        for (var k = 0; k < 4; k++) {
          if (fm.joints[i * 4 + k] == foot) w += fm.weights[i * 4 + k];
        }
        if (w < 0.99) continue;
        pts.add(Vector3(p[i * 3], p[i * 3 + 1], p[i * 3 + 2]) - at);
      }
    }
    if (pts.length < 8) return null;
    final lo = Vector3.all(1e9), hi = Vector3.all(-1e9);
    for (final q in pts) {
      lo.x = math.min(lo.x, q.x);
      lo.y = math.min(lo.y, q.y);
      lo.z = math.min(lo.z, q.z);
      hi.x = math.max(hi.x, q.x);
      hi.y = math.max(hi.y, q.y);
      hi.z = math.max(hi.z, q.z);
    }
    // (its middle line (x 0: one capsule for both feet), heel to toe, set in by half the shoe's height and
    // width each end; the radius reaches its furthest corner)
    const x = 0.0;
    final y = (lo.y + hi.y) / 2;
    final half = math.max(hi.x - lo.x, hi.y - lo.y) / 2;
    final a = Vector3(x, y, math.min(lo.z + half, (lo.z + hi.z) / 2));
    final b = Vector3(x, y, math.max(hi.z - half, (lo.z + hi.z) / 2));
    final ab = b - a;
    var r = 0.0;
    for (final q in pts) {
      final t = ab.length2 < 1e-12
          ? 0.0
          : ((q - a).dot(ab) / ab.length2).clamp(0.0, 1.0);
      r = math.max(r, (q - (a + ab * t)).length);
    }
    double round(double v) => (v * 10000).round() / 10000;
    return (
      [round(a.x), round(a.y), round(a.z)],
      [round(b.x), round(b.y), round(b.z)],
      round(r),
    );
  }

  /// Where `tailHinge` is among the extras (-1: none).
  int get hingeIndex => hinge == null ? -1 : legBends.length;

  /// The extra joints' names, in order.
  late final List<String> extraNames = [
    for (final b in legBends) b.name,
    if (hinge != null) 'tailHinge',
    for (final g in grids)
      for (var c = 0; c < g.chains; c++)
        for (var k = 0; k < g.rows; k++) g.boneName(c, k),
  ];

  /// Each extra joint's place in the bind pose (no turn: its inverse bind
  /// matrix is the translation back from it).
  late final List<Vector3> extraBind = [
    for (final b in legBends) bindJoints[facetJoints[b.child]]!,
    if (hinge != null) bindJoints['hips']!,
    for (final g in grids)
      for (var c = 0; c < g.chains; c++)
        for (var k = 0; k < g.rows; k++) g.bind[c][k + 1],
  ];

  /// Each extra joint's parent: a joint's name, or another extra's.
  late final List<String> extraParents = [
    for (final b in legBends) facetJoints[b.parent],
    if (hinge != null) 'hips',
    for (final g in grids)
      for (var c = 0; c < g.chains; c++)
        for (var k = 0; k < g.rows; k++) k == 0 ? 'hips' : g.boneName(c, k - 1),
  ];

  /// The joints and weights (4 per corner, joint numbers among the 17
  /// then the extras) part [part] of the model ([fm]) is skinned with.
  (Uint16List, Float32List) weightsFor(String part, FacetMesh fm) {
    final n = fm.mesh.vertexCount;
    final joints = Uint16List(n * 4), weights = Float32List(n * 4);
    final cl = fm.cloth;
    final bendLegs = part == 'body' || part == 'hem';
    for (var i = 0; i < n; i++) {
      var w = <(int, double)>[
        for (var k = 0; k < 4; k++)
          if (fm.weights[i * 4 + k] > 0)
            (
              fm.joints[i * 4 + k] == FJ.tailHinge
                  ? facetJoints.length + hingeIndex
                  : fm.joints[i * 4 + k],
              fm.weights[i * 4 + k].toDouble(),
            ),
      ];
      final g = cl == null || cl[i * 4] < 0
          ? null
          : grids.where((g) => g.panel.index == cl[i * 4]).firstOrNull;
      if (g != null && cl![i * 4 + 2] > 0) {
        w = _clothWeights(g, cl[i * 4 + 1], cl[i * 4 + 2]);
      } else if (bendLegs) {
        w = legBendWeights(w);
      }
      w.sort((a, b) => b.$2.compareTo(a.$2));
      final use = w.take(4).toList();
      final sum = use.fold(0.0, (s, e) => s + e.$2);
      for (var k = 0; k < use.length; k++) {
        joints[i * 4 + k] = use[k].$1;
        weights[i * 4 + k] = use[k].$2 / sum;
      }
    }
    return (joints, weights);
  }

  List<(int, double)> _clothWeights(ClothGrid g, int col, int row) {
    final out = <int, double>{};
    for (final (c, k, w) in g.share(col, row)) {
      final j = k == 0 ? FJ.hips : facetJoints.length + g.bone(c, k - 1);
      out[j] = (out[j] ?? 0) + w;
    }
    return [for (final e in out.entries) (e.key, e.value)];
  }

  // ------------------------------------------------------------- solve

  /// Where every extra joint is (character space) for the 17 joints at
  /// [joints] (character space, by [facetJoints] order), with hanging
  /// cloth lying on the floor at [floorY] (up, in the character's own
  /// space). Also fills [lastPoints] (every grid's points).
  List<Matrix4> solve(List<Matrix4> pose, {double floorY = clothFloor}) {
    // (the stage and the export reach the same pose by different sums,
    // the file in single precision, a hair apart: every step below moves
    // the cloth smoothly with the pose, with nothing that flips at an
    // edge, so they place it the same)
    final joints = pose;
    final out = <Matrix4>[];
    // Leg bends.
    for (final b in legBends) {
      final parent = joints[b.parent], child = joints[b.child];
      final local = Matrix4.inverted(parent) * child as Matrix4;
      final q = Quaternion.fromRotation(local.getRotation())..normalize();
      final turn = _slerp(Quaternion.identity(), q, b.fraction);
      final at =
          bindJoints[facetJoints[b.child]]! -
          bindJoints[facetJoints[b.parent]]!;
      out.add(parent * Matrix4.compose(at, turn, Vector3.all(1)) as Matrix4);
    }
    // The tail's hinge.
    final h = hinge;
    if (h != null) {
      final hw = joints[FJ.hips];
      final toHips = Matrix4.inverted(hw);
      final hipsBind = bindJoints['hips']!;
      final posed = <(Vector3, Vector3, double)>[];
      for (final n in const ['L', 'R']) {
        final leg = facetJoints.indexOf('upperLeg$n');
        final bone = bindJoints['lowerLeg$n']! - bindJoints['upperLeg$n']!;
        final m = toHips * joints[leg] as Matrix4;
        final j = m.getTranslation() + hipsBind;
        final d = m.getRotation() * bone
          ..normalize();
        posed.add((j, d, bone.length));
      }
      final (lift, ride) = tailSwing(h, posed);
      out.add(hw * tailHingeMatrix(h, hipsBind, lift, ride) as Matrix4);
    }
    // The cloth.
    final legs = _shapes(joints, floorY);
    final kneeling = _kneeling(joints, floorY);
    final points = <List<List<Vector3>>>[];
    // (every cloth bone turned as the hips are: the cloth round a point
    // faces the way the body does, turning round or lying down, while the
    // chains themselves only move)
    final turn = Quaternion.fromRotation(joints[FJ.hips].getRotation())
      ..normalize();
    final facing = Matrix4.compose(Vector3.zero(), turn, Vector3.all(1));
    for (final g in grids) {
      // (kneeling, it is let fall over the legs folded under the figure
      // instead; going down and up again, the one turns into the other)
      final lays = _lays(g);
      final fold = lays ? kneeling * (1 - (legs.seat?.sure ?? 0)) : 0.0;
      // (what is not laid hangs, kneeling, as in any other pose)
      final shapes = lays || kneeling <= 0
          ? legs
          : _shapes(joints, floorY, 1 - kneeling);
      final p = _solveGrid(g, joints, shapes, floorY);
      if (fold > 0) {
        final over = (_folds[g] ??= ClothFold(this, g)).solve(joints, [
          for (var c = 0; c < g.chains; c++) _targetOf(g, joints, c, 0),
        ], floorY);
        final lay = [for (final w in _laid(g)) w * fold];
        for (var c = 0; c < g.chains; c++) {
          for (var k = 0; k <= g.rows; k++) {
            p[c][k].add((over[c][k] - p[c][k]) * lay[c]);
          }
        }
        _clearLaid(g, p, shapes, lay, floorY, turn);
      }
      points.add(p);
      for (var c = 0; c < g.chains; c++) {
        for (var k = 0; k < g.rows; k++) {
          final m = Matrix4.translation(p[c][k + 1]) * facing as Matrix4;
          // (none of its corners under the floor: lifted that much)
          var low = double.infinity;
          for (final v in g.corners[c * g.rows + k]) {
            final y = turn.rotated(v).y;
            low = math.min(
              low,
              p[c][k + 1].y + y + (_turnBy(turn, v).y - y) * fold,
            );
          }
          if (low < floorY) {
            m.setTranslation(m.getTranslation()..y += floorY - low);
          }
          out.add(m);
        }
      }
    }
    lastPoints = points;
    return out;
  }

  /// Grid [g]'s points [p] moved until the garment's own corners (not only
  /// its points: cloth between two of them bows in) are out of the legs, as
  /// far as each point is laid ([lay], per chain). A corner in a folded knee,
  /// in a thigh and its own shin at once, has no way out and is left.
  void _clearLaid(
    ClothGrid g,
    List<List<Vector3>> p,
    _Shapes shapes,
    List<double> lay,
    double floorY,
    Quaternion turn,
  ) {
    final caps = shapes.capsules;
    final depth = Float64List(caps.length);
    final way = [for (final _ in caps) Vector3.zero()];
    final turned = [for (final (_, off) in g.mesh) turn.rotated(off)];
    final rest = _restDeep[g] ??= () {
      final still = _shapes([
        for (final j in facetJoints) Matrix4.translation(bindJoints[j]!),
      ]);
      return [
        for (final (share, off) in g.mesh)
          () {
            final x = off.clone();
            for (final (c, k, w) in share) {
              x.add(g.bind[c][k] * w);
            }
            return math.max(0.0, -still.clearance(x));
          }(),
      ];
    }();
    void clear(int m) {
      final (share, _) = g.mesh[m];
      final x = turned[m].clone();
      var loose = 0.0;
      for (final (c, k, w) in share) {
        x.add(p[c][k] * w);
        if (k > 0) loose += w * w;
      }
      if (loose < 1e-6) return;
      var any = false;
      for (final (i, c) in caps.indexed) {
        depth[i] = 0;
        final t = c.len2 < 1e-12
            ? 0.0
            : ((x - c.a).dot(c.ab) / c.len2).clamp(0.0, 1.0);
        final on = c.a + c.ab * t;
        final off = x - on;
        final r = c.radius(t) - _laidIn - rest[m];
        final l = off.length;
        if (l >= r) continue;
        any = true;
        depth[i] = r - l;
        if (off.y < 0) off.y *= _smooth((on.y - r - floorY) / 0.03);
        way[i] = off / math.max(off.length, r * 0.3);
      }
      if (!any) return;
      final by = Vector3.zero();
      for (final (i, a) in caps.indexed) {
        if (depth[i] <= 0) continue;
        var free = 1.0;
        for (final (k, b) in caps.indexed) {
          if (k == i || depth[k] <= 0) continue;
          if ((a.to == b.from || b.to == a.from) && a.ab.dot(b.ab) < 0) {
            free *= 1 - _smooth(depth[k] / 0.02);
          }
        }
        by.add(way[i] * (depth[i] * free));
      }
      final far = by.length;
      if (far > _clearMost) by.scale(_clearMost / far);
      for (final (c, k, w) in share) {
        if (k > 0) p[c][k].add(by * (lay[c] * w / math.max(loose, 0.3)));
      }
    }

    for (var it = 0; it < _clearPasses; it++) {
      for (var m = 0; m < g.mesh.length; m++) {
        clear(it.isOdd ? g.mesh.length - 1 - m : m);
      }
    }
    for (final ch in p) {
      for (var k = 1; k <= g.rows; k++) {
        ch[k].y += math.max(ch[k].y, floorY + 0.003) - ch[k].y;
      }
    }
  }

  final _restDeep = <ClothGrid, List<double>>{};

  /// How much each chain of [g] is laid over the legs folded under a
  /// kneeling figure ([ClothFold]): the back and the sides are; those in
  /// front hang over the thighs and the knees as they always do.
  List<double> _laid(ClothGrid g) => _laidOf[g] ??= [
    for (final chain in g.bind)
      () {
        final b = chain[0] - bindJoints['hips']!
          ..y = 0
          ..normalize();
        return 1 - _smooth((b.z - _laidFrom) / (_laidTo - _laidFrom));
      }(),
  ];
  final _laidOf = <ClothGrid, List<double>>{};

  /// Whether [g] is laid over folded legs at all: a skirt that ends over the
  /// knees is not.
  bool _lays(ClothGrid g) {
    if (g.panel == ClothPanel.tail) return false;
    if (!g.cut.tents || !g.cut.loop) return true;
    final knee = bindJoints['lowerLegL']!.y;
    return g.bind.any((chain) => chain.last.y <= knee);
  }

  /// Every grid's points as the last [solve] put them ([grid][chain][row],
  /// character space).
  List<List<List<Vector3>>> lastPoints = const [];

  /// The extras' places as glTF keys: each one's translation and
  /// rotation in its parent's frame ([extraParents]), from [solve]'s
  /// [worlds] and the 17 [joints].
  List<(Vector3, Quaternion)> localKeys(
    List<Matrix4> joints,
    List<Matrix4> worlds,
  ) {
    final names = extraNames;
    final index = {for (final (i, n) in names.indexed) n: i};
    return [
      for (var i = 0; i < worlds.length; i++)
        () {
          final pn = extraParents[i];
          final pj = facetJoints.indexOf(pn);
          final parent = pj >= 0 ? joints[pj] : worlds[index[pn]!];
          final local = Matrix4.inverted(parent) * worlds[i] as Matrix4;
          return (
            local.getTranslation(),
            Quaternion.fromRotation(local.getRotation())..normalize(),
          );
        }(),
    ];
  }

  /// How far [q] (character space) is outside the legs and feet cloth
  /// keeps out of, for the 17 joints at [joints] (below 0: in one that
  /// deep). For checks.
  double legClearance(List<Matrix4> joints, Vector3 q) =>
      (identical(joints, _lastJoints)
              ? _lastShapes!
              : (_lastShapes = _shapes(_lastJoints = joints)))
          .clearance(q);
  List<Matrix4>? _lastJoints;
  _Shapes? _lastShapes;

  /// How deep [q] is in the legs and feet (below 0: outside, that far),
  /// leaving out where cloth is caught and has nowhere else to be: under
  /// a leg that lies on the floor [floorY], or in a folded knee (in a
  /// thigh and its own shin at once). For checks.
  double legDepth(
    List<Matrix4> joints,
    Vector3 q, {
    double floorY = clothFloor,
  }) {
    final shapes = identical(joints, _lastJoints)
        ? _lastShapes!
        : (_lastShapes = _shapes(_lastJoints = joints));
    final cs = shapes.capsules;
    final depth = <double>[], low = <bool>[];
    for (final c in cs) {
      final t = c.len2 < 1e-12
          ? 0.0
          : ((q - c.a).dot(c.ab) / c.len2).clamp(0.0, 1.0);
      final on = c.a + c.ab * t;
      final r = c.radius(t);
      depth.add(r - (q - on).length);
      low.add(on.y - r <= floorY + 0.02 && q.y <= on.y);
    }
    var most = double.negativeInfinity;
    for (var i = 0; i < cs.length; i++) {
      final d = depth[i];
      if (d > 0) {
        if (low[i]) continue;
        var folded = false;
        for (var k = 0; k < cs.length; k++) {
          final a = cs[i], b = cs[k];
          final bone = a.from != a.to && b.from != b.to;
          // (a knee bent past square: thigh and shin fold onto each other)
          if (bone &&
              depth[k] > 0 &&
              (a.to == b.from || b.to == a.from) &&
              a.ab.dot(b.ab) < 0) {
            folded = true;
          }
        }
        if (folded) continue;
      }
      most = math.max(most, d);
    }
    return most;
  }

  /// How far both knees are folded up ([_Shapes.bent]): the less folded
  /// one's.
  static double _bentOf(List<Matrix4> j) {
    var least = 1.0;
    for (final hip in const [FJ.upperLegL, 14]) {
      final knee = j[hip + 1].getTranslation();
      final thigh = knee - j[hip].getTranslation();
      final shin = j[hip + 2].getTranslation() - knee;
      final long = thigh.length * shin.length;
      if (long < 1e-9) return 0;
      least = math.min(
        least,
        _fade((thigh.dot(shin) / long - _bentTo) / (_bentFrom - _bentTo)),
      );
    }
    return least;
  }

  /// The shapes cloth stays out of, for the pose [j].
  _Shapes _shapes(List<Matrix4> j, [double? floorY, double gently = 1]) {
    final legs = <_Capsule>[];
    final bent = _bentOf(j) * gently;
    for (final (hip, knee, foot) in const [(11, 12, 13), (14, 15, 16)]) {
      final a = j[hip].getTranslation(),
          b = j[knee].getTranslation(),
          c = j[foot].getTranslation();
      Vector3 stood(int x, int y) =>
          (bindJoints[facetJoints[y]]! - bindJoints[facetJoints[x]]!)
            ..normalize();
      legs.add(_Capsule(a, b, _drape.thigh, hip, knee, stood(hip, knee)));
      legs.add(_Capsule(b, c, _drape.shin, knee, foot, stood(knee, foot)));
      // The foot (the shoe), heel to toe.
      final (h, t, r) = footCapsule;
      final heel = j[foot].transformed3(Vector3(h[0], h[1], h[2]));
      final toe = j[foot].transformed3(Vector3(t[0], t[1], t[2]));
      legs.add(_Capsule(heel, toe, [(0, r), (1, r)], foot, foot));
    }
    return _Shapes(legs, j[FJ.hips], j, _seatOf(j, floorY), floorY, bent);
  }

  /// What the figure sits on, when it sits (its thighs about level, its
  /// feet down on the floor [floorY]): a seat at the underside of its seat, from
  /// behind it to just behind the knees, as wide as the thighs. Cloth
  /// there is sat on: it lies on it, drawn forward under the thighs (a
  /// chair, a bench, a car seat: whatever holds the figure up).
  _Seat? _seatOf(List<Matrix4> j, double? floorY) {
    if (floorY == null) return null;
    final r = _drape.thigh.first.$2;
    // (how surely it sits, fading in and out over a little way, so the
    // seat never appears under cloth all at once)
    // (lying or bowed down, it is not sitting)
    final spine = j[FJ.chest].getTranslation() - j[FJ.hips].getTranslation();
    if (spine.length2 < 1e-12) return null;
    var sure = _fade((0.7 - spine.y / spine.length) / 0.1);
    // (feet up, it is not sitting: a jump, a climb)
    for (final foot in const [13, 16]) {
      final up = j[foot].getTranslation().y - (floorY + spec.ankleY + 0.07);
      sure = math.min(sure, _fade(up / 0.05));
    }
    // (hips down below the knees, it squats: there is nothing under it)
    final hipsY = j[FJ.hips].getTranslation().y;
    for (final knee in const [12, 15]) {
      final low = j[knee].getTranslation().y - hipsY;
      sure = math.min(sure, _fade((low - 0.03) / 0.06));
    }
    final hips = j[FJ.hips], toHips = Matrix4.inverted(hips);
    var y = 0.0, side = 0.0, front = 0.0;
    // (with the thighs pointing apart, it faces the way the hips do)
    final forward = hips.getRotation().transformed(Vector3(0, 0, 0.05))
      ..y = 0.0;
    for (final (hip, knee) in const [(11, 12), (14, 15)]) {
      final a = j[hip].getTranslation(), b = j[knee].getTranslation();
      final d = b - a;
      if (d.length2 < 1e-9) return null;
      d.normalize();
      // (thighs more than about 50 degrees up from hanging)
      sure = math.min(sure, _fade((-0.54 - d.y) / 0.1));
      // (shins hanging down from the knees: kneeling, sat back on the
      // heels with the shins along the floor, it sits on its own legs,
      // and cloth beside them falls to the floor)
      final shin = j[knee + 1].getTranslation() - b;
      if (shin.length2 > 1e-12) {
        sure = math.min(sure, _fade((shin.y / shin.length + 0.5) / 0.2));
      }

      y += (a.y + b.y) / 2 - r;
      final la = toHips.transformed3(a), lb = toHips.transformed3(b);
      side = math.max(side, math.max(la.x.abs(), lb.x.abs()));
      front += lb.z;
      forward.add(Vector3(d.x, 0, d.z));
    }
    if (sure <= 0) return null;
    if (forward.length2 < 1e-12) forward.setValues(0, 0, 1);
    return _Seat(
      y / 2,
      toHips,
      side + r * 1.2,
      front / 2 - _drape.shin.first.$2 * 1.5,
      forward.normalized(),
    )..sure = sure;
  }

  final _folds = <ClothGrid, ClothFold>{};

  Vector3 _targetOf(ClothGrid g, List<Matrix4> j, int c, int k) {
    final b = g.bind[c][k];
    final out = Vector3.zero();
    var sum = 0.0;
    for (final (jt, w) in g.follow[c][k]) {
      final hinge = jt == FJ.tailHinge;
      final at = bindJoints[hinge ? 'hips' : facetJoints[jt]]!;
      out.add(j[hinge ? FJ.hips : jt].transformed3(b - at) * w);
      sum += w;
    }
    return sum > 0 ? out / sum : out;
  }

  List<List<Vector3>> _solveGrid(
    ClothGrid g,
    List<Matrix4> j,
    _Shapes shapes,
    double floorY,
  ) {
    final hipsBind = bindJoints['hips']!;
    final bent = shapes.bent;
    Matrix4 skinOf(int joint) {
      if (joint == FJ.tailHinge) return j[FJ.hips];
      return j[joint];
    }

    // Where the garment's own skin carries each point.
    final target = [
      for (var c = 0; c < g.chains; c++)
        [
          for (var k = 0; k <= g.rows; k++)
            () {
              final b = g.bind[c][k];
              final out = Vector3.zero();
              var sum = 0.0;
              for (final (jt, w) in g.follow[c][k]) {
                final at = jt == FJ.tailHinge
                    ? hipsBind
                    : bindJoints[facetJoints[jt]]!;
                out.add(skinOf(jt).transformed3(b - at) * w);
                sum += w;
              }
              return sum > 0 ? out / sum : out;
            }(),
        ],
    ];
    final down = Vector3(0, -1, 0);
    final p = [
      for (var c = 0; c < g.chains; c++) [target[c][0].clone()],
    ];
    // (how much each point lies on top of a leg it was in front of: the
    // leg holds it there, so the cloth either side is drawn to it rather
    // than it to them, and it does not sag off it)
    final on = [
      for (var c = 0; c < g.chains; c++) List.filled(g.rows + 1, 0.0),
    ];
    // (and the way along that leg: pulled that way, it slides along it)
    final runs = [
      for (var c = 0; c < g.chains; c++)
        List<Vector3?>.filled(g.rows + 1, null),
    ];
    // (how much each row is tented over a leg raised high: that much its
    // links across give, so the cloth round the other leg stays down)
    final tents = List.filled(g.rows + 1, 0.0);
    final rideHigh = List.filled(g.rows + 1, 0.0);
    final slips = [
      for (var c = 0; c < g.chains; c++) List.filled(g.rows + 1, 0.0),
    ];
    // 1. Each chain walked down from the hips.
    // (anchors: where the cloth round a leg that hangs is, once the first
    // walk has placed it, and how much it counts)
    List<List<Vector3>>? hung;
    List<List<double>>? hangs;
    var reachShare = 0.0;
    // (how much each point is cloth round a leg that hangs: its weight
    // is on it, it is not lifted while what lies on a leg can slide)
    final heavy = [
      for (var c = 0; c < g.chains; c++) List.filled(g.rows + 1, 0.0),
    ];
    void walk(int c) {
      p[c].length = 1;
      var lying = 0.0;
      for (var k = 1; k <= g.rows; k++) {
        var dir = target[c][k] - target[c][k - 1];
        if (dir.length2 < 1e-12) dir = down.clone();
        dir.normalize();
        // Cloth the body carries out sideways falls: the further from
        // straight down (beyond how it hangs standing), the more; resting
        // on a leg, a little.
        final from = math.acos((-dir.y).clamp(-1.0, 1.0)) - g.slant[c][k - 1];
        final u = ((from - 0.61) / (1.31 - 0.61)).clamp(0.0, 1.0);
        var grav = 4 * u * u * (3 - 2 * u);
        grav += (math.min(grav, 0.6) - grav) * lying;
        if (grav > 0) dir = (dir + down * grav)..normalize();
        // (cloth that was in front of a leg now raised, on its top side:
        // it runs along the leg, out over the knee, and falls from there,
        // the way a skirt tents over a raised knee or lies on a lap; it
        // never falls through the leg or under it)
        var (lead, along, slip, tent, past) = shapes.lead(
          g.leads[c][k],
          p[c][k - 1],
        );
        final (rides, way, high) = shapes.ride(p[c][k - 1], g.room[c][k - 1]);
        if (way != null && rides > 0) {
          // (both: between the two ways, by how much each leads)
          final both = (along ?? Vector3.zero()) * lead + way * rides;
          along = both / math.max(both.length, _sureWay * bent + 1e-9);
          // (lying on a leg no thigh leads it along: past the knee)
          past = math.max(past, 1 - lead);
          lead = math.max(lead, rides);
          if (high > rideHigh[k]) rideHigh[k] = high;
        }
        if (tent > tents[k]) tents[k] = tent;
        if (along != null && lead > 0) {
          dir = dir * (1 - lead) + along * lead;
          dir.scale(1 / math.max(dir.length, _sureWay * bent + 1e-9));
        }
        on[c][k] = lead;
        if (lead > 0 && along != null) {
          runs[c][k] = along;
          slips[c][k] = slip;
        }
        final prev = p[c][k - 1];
        // (cloth led out along a raised leg goes only as far as the cloth
        // round the other leg, hanging, lets it: the skirt stays down
        // round a standing leg while its front lifts over a kicked one)
        var len = g.down[c][k - 1];
        if (hung != null && lead > 0 && along != null) {
          var t = 1.0;
          for (var j = 0; j < g.chains; j++) {
            final a = hangs![j][k];
            if (j == c || a <= 0) continue;
            final (arc, far) = g.arc(c, j, k);
            final w = a * lead * reachShare * _smooth((far - 0.75) / 0.25);
            if (w <= 0) continue;
            final reach = arc * _reach;
            final o = prev - hung[j][k];
            double tj;
            if ((o + dir * len).length <= reach) {
              continue;
            } else {
              final b = o.dot(dir) * len, a2 = len * len;
              final disc = b * b - a2 * (o.length2 - reach * reach);
              tj = disc <= 0
                  ? 0.0
                  : ((-b + math.sqrt(disc)) / a2).clamp(0.0, 1.0);
            }
            t = math.min(t, 1 - w * (1 - tj));
          }
          // (what lies on the thigh stays on it, out to the knee: only
          // past the knee does it give)
          len *= math.max(t, 1 - past * (1 - _reachLeast));
        }
        var q = prev + dir * len;
        lying = 0.0;
        final room = g.room[c][k];
        var open = 1.0;
        for (var it = 0; it < 3; it++) {
          shapes.pushPoint(q, room, g.sides[c][k], (pushed) {
            // (by how far it was pushed, too: a graze is not lying on)
            final l = pushed.length;
            final on = 1 - _fade((pushed.y / l - 0.3) / 0.4);
            lying = math.max(lying, on * math.min(1.0, l / 0.01));
          });
          q = _onFloor(prev, q, len, floorY + g.lift[k], shapes);
          q = _onSeat(prev, q, len, shapes, g.lift[k]);
          // (its own length again; folded up on itself, only partly: which
          // way it would go is not sure. How far it opens is settled once:
          // opened again each time, a hair would grow a thousandfold)
          final d = q - prev;
          final l = d.length;
          open = math.min(open, l / (len * _foldsAt * bent + 1e-9));
          final most = len * open;
          q = prev + d * (most / math.max(l, most * _foldsAt * bent + 1e-9));
        }
        shapes.pushPoint(q, room, g.sides[c][k]);
        p[c].add(q);
      }
    }

    for (var c = 0; c < g.chains; c++) {
      walk(c);
    }
    // (how much the cloth is shared between a leg raised high and one
    // that hangs: only then does any of this differ from cloth that just
    // follows its legs)
    var shared = 0.0;
    final high = g.cut.tents ? tents.fold(0.0, math.max) : 0.0;
    // (past the knee of such a leg, lying on its shin, too)
    for (var k = 0; k <= g.rows; k++) {
      tents[k] = math.max(tents[k], rideHigh[k] * high);
    }
    if (high > 0) {
      final first = [
        for (final ch in p) [for (final v in ch) v.clone()],
      ];
      final count = [
        for (var c = 0; c < g.chains; c++)
          [
            for (var k = 0; k <= g.rows; k++)
              (1 - on[c][k]) * shapes.hanging(g.sides[c][k]),
          ],
      ];
      var most = 0.0;
      for (final ch in count) {
        most = ch.fold(most, math.max);
      }
      shared = high * most;
      if (shared > 0) {
        hung = first;
        hangs = count;
        reachShare = shared;
        for (var c = 0; c < g.chains; c++) {
          for (var k = 0; k <= g.rows; k++) {
            heavy[c][k] = count[c][k] * shared;
          }
        }
        for (var c = 0; c < g.chains; c++) {
          if (on[c].any((h) => h > 0)) walk(c);
        }
      }
    }
    for (var k = 0; k <= g.rows; k++) {
      tents[k] *= shared > 0 ? shared / high : 0;
    }
    // 2. Pulled together sideways, the links kept out of the shapes.
    final n = g.cut.loop ? g.chains : g.chains - 1;
    for (var it = 0; it < _iterations; it++) {
      // (each pass moves the cloth less than the one before, so it
      // settles instead of see-sawing between the shapes: the same pose
      // nudged gives the same cloth nudged)
      final calm = 1 - it / _iterations;
      final old = [
        for (final ch in p) [for (final v in ch) v.clone()],
      ];
      // (gravity: a point its link holds out further from straight down
      // than it hangs as built sags a little; the links, the shapes and
      // the floor hold it where something does, so what nothing holds up
      // hangs: a hem off a raised knee falls beside the leg instead of
      // standing out level with it. Hanging as built, nothing changes.)
      for (var c = 0; c < g.chains; c++) {
        for (var k = 1; k <= g.rows; k++) {
          final d = p[c][k] - p[c][k - 1];
          final l = d.length;
          if (l < 1e-9) continue;
          final from = math.acos((-d.y / l).clamp(-1.0, 1.0));
          // (folded up on itself, it has no sure way)
          final out =
              (1 - _fade((from - g.slant[c][k - 1]) / 0.4)) *
              math.min(1.0, l / (g.down[c][k - 1] * _foldsAt * bent + 1e-9));
          if (out > 0) {
            p[c][k].y -=
                _sag *
                (1 + _bentMore * bent) *
                (1 + shared * _sagMore) *
                out *
                (1 - on[c][k]) *
                g.down[c][k - 1];
          }
        }
      }
      if (shared > 0) {
        for (var c = 0; c < g.chains; c++) {
          for (var k = 1; k <= g.rows; k++) {
            shapes.shelf(p[c][k], g.sides[c][k], g.room[c][k], shared);
          }
        }
      }
      _pullAcross(g, p, n, on, runs, slips, tents, heavy, shared, bent);
      for (var c = 0; c < n; c++) {
        final c1 = (c + 1) % g.chains;
        for (var k = 1; k <= g.rows; k++) {
          final a = p[c][k], b = p[c1][k];
          final rest = g.across[c][k];
          final d = b - a;
          final l = d.length;
          final close = _tooFar(l, rest, tents[k]);
          if (close > 0 && l > 1e-9) {
            _pull(
              a,
              b,
              d * (close / l),
              on[c][k],
              on[c1][k],
              runs[c][k],
              runs[c1][k],
              slips[c][k],
              slips[c1][k],
              heavy[c][k],
              heavy[c1][k],
              shared,
              bent,
            );
          }
          shapes.pushSegment(
            a,
            b,
            g.roomAcross[c][k],
            sides: g.sidesAcross[c][k],
          );
        }
      }
      // (each cell of cloth between two chains and two rows out of the
      // legs as well as its edges: a leg is never left poking through the
      // middle of one)
      for (var c = 0; c < n; c++) {
        final c1 = (c + 1) % g.chains;
        for (var k = 1; k <= g.rows; k++) {
          final mid = (p[c][k - 1] + p[c1][k - 1] + p[c][k] + p[c1][k]) * 0.25;
          final was = mid.clone();
          shapes.pushPoint(mid, g.roomCell[c][k], g.sidesAcross[c][k]);
          final push = mid - was;
          if (push.length2 < 1e-12) continue;
          if (k > 1) {
            p[c][k - 1].add(push);
            p[c1][k - 1].add(push);
          }
          p[c][k].add(push);
          p[c1][k].add(push);
        }
      }
      for (var c = 0; c < g.chains; c++) {
        for (var k = 1; k <= g.rows; k++) {
          final a = p[c][k - 1], b = p[c][k];
          final len = g.down[c][k - 1];
          final d = b - a;
          final l = d.length;
          if (l > len && l > 1e-9) b.sub(d * ((l - len) / l));
          shapes.pushSegment(
            a,
            b,
            g.roomDown[c][k - 1],
            a: k > 1,
            sides: g.sidesDown[c][k - 1],
          );
          shapes.pushPoint(b, g.room[c][k], g.sides[c][k]);
          final low = floorY + _floorRoom + g.lift[k];
          if (b.y < low) b.y = low;
          final seat = shapes.seat;
          if (seat != null) {
            final top = seat.topAt(b) + _floorRoom + g.lift[k];
            if (b.y < top) b.y = top;
          }
        }
      }
      for (var c = 0; c < g.chains; c++) {
        for (var k = 1; k <= g.rows; k++) {
          final o = old[c][k];
          p[c][k].setFrom(o + (p[c][k] - o) * calm);
        }
      }
    }
    // 3. Pulled together sideways once more, then each chain from the
    // top: no link longer than its own length (cloth may bunch up, it
    // does not stretch), out of the shapes, the floor and a seat.
    final last = [
      for (final ch in on) [for (final h in ch) h * _lastHold],
    ];
    for (var pass = 0; pass < 3; pass++) {
      _pullAcross(g, p, n, last, runs, slips, tents, heavy, shared, bent);
      // (a link across that the pulls have laid through a leg comes back
      // out of it: the cloth goes round the leg, not through it)
      if (shared > 0) {
        for (var c = 0; c < n; c++) {
          final c1 = (c + 1) % g.chains;
          for (var k = 1; k <= g.rows; k++) {
            shapes.pushSegment(
              p[c][k],
              p[c1][k],
              g.roomAcross[c][k],
              sides: g.sidesAcross[c][k],
            );
          }
        }
      }
      for (var c = 0; c < g.chains; c++) {
        for (var k = 1; k <= g.rows; k++) {
          final prev = p[c][k - 1];
          final len = g.down[c][k - 1];
          var q = p[c][k];
          Vector3 most(Vector3 q) {
            final d = q - prev;
            return d.length > len ? prev + d.normalized() * len : q;
          }

          q = most(q);
          shapes.pushPoint(q, g.room[c][k], g.sides[c][k]);
          q = _onFloor(prev, most(q), len, floorY + g.lift[k], shapes);
          q = most(_onSeat(prev, q, len, shapes, g.lift[k]));
          if (shared > 0) {
            shapes.shelf(q, g.sides[c][k], g.room[c][k], shared);
            q = most(q);
          }
          p[c][k] = q;
        }
      }
    }
    // (cloth a leg holds lies on it: where the pushes above have stood
    // it up off the leg in a peak, it comes back down to it)
    if (shared > 0) {
      for (var c = 0; c < g.chains; c++) {
        for (var k = 1; k <= g.rows; k++) {
          if (on[c][k] <= 0) continue;
          final (clear, way) = shapes.nearest(p[c][k]);
          final off = clear - g.room[c][k] - _peak;
          if (off > 0 && clear.isFinite) {
            p[c][k].sub(way * (off * on[c][k] * shared));
          }
        }
      }
    }
    // 4. Kneeling (the hips down near the heels, a knee by the floor, no
    // seat), cloth below the hips that nothing holds up comes down: onto
    // what is under it, the legs or the floor, as far as its link above
    // lets it (it swings down from there), and only as far as no link,
    // cell or edge of the garment goes further into a leg or stretches
    // more than it did. Standing, walking, running, kicking, squatting:
    // the hips or knees are too high for any of it.
    final low = _lowness(j, floorY);
    if (low > 0 && shapes.seat == null) {
      final hipsTurn = Quaternion.fromRotation(j[FJ.hips].getRotation())
        ..normalize();
      final nn = g.cut.loop ? g.chains : g.chains - 1;
      for (var c = 0; c < g.chains; c++) {
        for (var k = 1; k <= g.rows; k++) {
          if (on[c][k] > 0) continue;
          final prev = p[c][k - 1], q = p[c][k];
          final len = g.down[c][k - 1];
          final rest = math.max(
            shapes.topUnder(q) + g.room[c][k],
            floorY + _floorRoom + g.lift[k],
          );
          if (q.y <= rest) continue;
          // (the links and cells it is in: none may go further into a leg
          // than it was)
          final links = <Vector3>[
            prev,
            if (k < g.rows) p[c][k + 1],
            if (g.cut.loop || c > 0) p[(c + g.chains - 1) % g.chains][k],
            if (g.cut.loop || c < nn) p[(c + 1) % g.chains][k],
          ];
          final cells = <List<Vector3>>[
            for (final c1 in [
              if (g.cut.loop || c > 0) (c + g.chains - 1) % g.chains,
              if (g.cut.loop || c < nn) (c + 1) % g.chains,
            ])
              for (final k1 in [k - 1, if (k < g.rows) k + 1])
                [p[c][k1], p[c1][k], p[c1][k1]],
          ];
          // (the garment's corners it moves, where its bones put them:
          // their points' net, and their own way off it turned as the
          // hips are)
          Vector3 corner(int i, Vector3 x) {
            final (share, off) = g.mesh[i];
            final at = _turnBy(hipsTurn, off);
            for (final (cc, kk, w) in share) {
              at.add((cc == c && kk == k ? x : p[cc][kk]) * w);
            }
            return at;
          }

          final mine = g.meshOf[c][k];
          // (no edge of the garment's mesh by them longer than it was or
          // than its own length)
          final edges = <(int, int, double)>[
            for (final i in mine)
              for (final (j, l) in g.meshNext[i])
                (i, j, math.max(l, (corner(i, q) - corner(j, q)).length)),
          ];
          List<double> clear(Vector3 x) => [
            shapes.clearance(x),
            for (final i in mine) shapes.clearance(corner(i, x)),
            for (final o in links) shapes.linkClearance(x, o),
            for (final cell in cells)
              shapes.clearance((x + cell[0] + cell[1] + cell[2]) * 0.25),
          ];
          // (what was clear of the legs keeps a link's room from them: the
          // garment's corners between its points stand off their links)
          final was = [for (final v in clear(q)) math.min(v, 0.0)];
          // (nor any link across further than it was or than cloth
          // stretches)
          final across = <(Vector3, double)>[
            if (g.cut.loop || c > 0)
              (
                p[(c + g.chains - 1) % g.chains][k],
                math.max(
                  g.across[(c + g.chains - 1) % g.chains][k] * _stretch,
                  (p[(c + g.chains - 1) % g.chains][k] - q).length,
                ),
              ),
            if (g.cut.loop || c < nn)
              (
                p[(c + 1) % g.chains][k],
                math.max(
                  g.across[c][k] * _stretch,
                  (p[(c + 1) % g.chains][k] - q).length,
                ),
              ),
          ];
          // (and the link down from it no longer than it was or its own
          // length)
          final below = k < g.rows ? p[c][k + 1] : null;
          final downMost = below == null
              ? 0.0
              : math.max(g.down[c][k], (below - q).length);
          bool ok(Vector3 x) {
            if (x.y > q.y) return false;
            for (final (i, j, most) in edges) {
              if ((corner(i, x) - corner(j, x)).length > most + 1e-6) {
                return false;
              }
            }
            if (below != null && (below - x).length > downMost + 1e-6) {
              return false;
            }
            if (!across.every((e) => (e.$1 - x).length <= e.$2 + 1e-6)) {
              return false;
            }
            final now = clear(x);
            for (var i = 0; i < now.length; i++) {
              if (now[i] < was[i]) return false;
            }
            return true;
          }

          Vector3 at(double a) {
            final want = Vector3(q.x, q.y - (q.y - rest) * low * a, q.z);
            final d = want - prev;
            var x = d.length > len ? prev + d.normalized() * len : want;
            x = _onFloor(prev, x, len, floorY + g.lift[k], shapes);
            shapes.pushPoint(x, g.room[c][k], g.sides[c][k]);
            return x;
          }

          var best = q;
          var lo = 0.0, hi = 1.0;
          final full = at(1);
          if (ok(full)) {
            best = full;
          } else {
            for (var it = 0; it < 5; it++) {
              final mid = (lo + hi) / 2;
              final x = at(mid);
              if (ok(x)) {
                lo = mid;
                best = x;
              } else {
                hi = mid;
              }
            }
          }
          p[c][k] = best;
        }
      }
    }
    return p;
  }

  /// Neighbouring chains' points pulled together where they are further
  /// apart than their rest length lets ([_stretch]): each moves half.
  static void _pullAcross(
    ClothGrid g,
    List<List<Vector3>> p,
    int n,
    List<List<double>> on,
    List<List<Vector3?>> runs,
    List<List<double>> slips,
    List<double> tents,
    List<List<double>> heavy,
    double shared,
    double bent,
  ) {
    for (var c = 0; c < n; c++) {
      final c1 = (c + 1) % g.chains;
      for (var k = 1; k <= g.rows; k++) {
        final a = p[c][k], b = p[c1][k];
        final d = b - a;
        final l = d.length;
        final close = _tooFar(l, g.across[c][k], tents[k]);
        if (close > 0 && l > 1e-9) {
          _pull(
            a,
            b,
            d * (close / l),
            on[c][k],
            on[c1][k],
            runs[c][k],
            runs[c1][k],
            slips[c][k],
            slips[c1][k],
            heavy[c][k],
            heavy[c1][k],
            shared,
            bent,
          );
        }
      }
    }
  }

  /// How much of a link across, [l] long and [rest] at rest, is taken up:
  /// what is past [_stretch], or in a row tented over a raised leg
  /// ([tent], 0-1) past as much as [_stretchMost].
  static double _tooFar(double l, double rest, double tent) {
    final most = rest * (_stretch + (_stretchMost - _stretch) * tent);
    return l <= most ? 0 : l - most;
  }

  /// [a] and [b] drawn together by [fix] (all of it moves [a] to [b]).
  /// Each end moves by how freely it can: a point no leg holds, any way; a
  /// point lying on a leg ([ha], [hb]: how much; [ua], [ub]: the way the
  /// leg runs; [sa], [sb]: how freely it slips there) only along the leg,
  /// and that more freely than hanging cloth is lifted: a leg holds cloth
  /// up, it does not hold it from sliding along it (a hem on a leg kicked
  /// high slides back up it; the skirt round the standing leg stays down).
  static void _pull(
    Vector3 a,
    Vector3 b,
    Vector3 fix,
    double ha,
    double hb,
    Vector3? ua,
    Vector3? ub,
    double sa,
    double sb,
    double heavyA,
    double heavyB,
    double share,
    double bent,
  ) {
    // (as shared when no leg is raised high over one that hangs: half
    // each, or all on the end no leg holds, an end on a leg that slips
    // sliding along it)
    final (oa, ob) = _shares(ha, hb, bent);
    Vector3 plain(Vector3 f, double w, Vector3? u, double slip) {
      if (u == null || slip < 1e-3) return f * w;
      final along = u * f.dot(u);
      return (f - along) * w + along * (slip * 0.5 + (1 - slip) * w);
    }

    final pa = plain(fix, oa, ua, sa), pb = plain(-fix, ob, ub, sb);
    if (share <= 0) {
      a.add(pa);
      b.add(pb);
      return;
    }
    final l = fix.length;
    if (l < 1e-12) return;
    final d = fix / l;
    // (how freely each end goes: any way, but cloth round a leg that
    // hangs has its weight on it and is lifted less; and along its leg)
    final wa = 1 - ha + _holdGive, wb = 1 - hb + _holdGive;
    final fa = d.clone(), fb = d.clone();
    if (d.y > 0) fa.y *= 1 - heavyA * (1 - _liftGive);
    if (d.y < 0) fb.y *= 1 - heavyB * (1 - _liftGive);
    fa.scale(wa);
    fb.scale(wb);
    if (ua != null) {
      final g = ha * _slide * sa;
      fa.add(ua * (g * ua.dot(d)));
    }
    if (ub != null) {
      final g = hb * _slide * sb;
      fb.add(ub * (g * ub.dot(d)));
    }
    final den = fa.dot(d) + fb.dot(d);
    if (den < 1e-9) {
      a.add(pa);
      b.add(pb);
      return;
    }
    a.add(pa * (1 - share) + fa * (share * l / den));
    b.add(pb * (1 - share) - fb * (share * l / den));
  }

  /// How a link's two ends share a pull ([ha], [hb]: how much a leg holds
  /// each): half each, or all on the end no leg holds.
  static (double, double) _shares(double ha, double hb, double bent) {
    final give = _heldGive * bent + 1e-9;
    final fa = 1 - ha + give, fb = 1 - hb + give;
    return (fa / (fa + fb), fb / (fa + fb));
  }

  /// How low the hips are, 0 (as high as a crouch, or higher) to 1 (on
  /// the heels): smooth between.
  double _lowness(List<Matrix4> j, double floorY) {
    final stand = bindJoints['hips']!.y;
    final h = (j[FJ.hips].getTranslation().y - floorY) / stand;
    // (and kneeling: a knee down by the floor; squatting, the knees are
    // up and the cloth hangs from them)
    final knee =
        math.min(
          j[FJ.lowerLegL].getTranslation().y,
          j[FJ.mirror(FJ.lowerLegL)].getTranslation().y,
        ) -
        floorY;
    return (1 - _smooth((h - _lowFrom) / (_lowTo - _lowFrom))) *
        (1 - _smooth((knee / stand - _kneeFrom) / (_kneeTo - _kneeFrom)));
  }

  /// How much it kneels sat back on its legs, 0 to 1: both shins folded back
  /// under their thighs and lying level or knee down (squatting, the knees are
  /// up; on its back with its legs drawn up, over the hips), the legs down on
  /// the floor (not tucked up in a jump). By the legs' own angles, so it starts
  /// at the same moment on short legs as on long: on the way down onto the
  /// heels the cloth already lies on the folded legs.
  double _kneeling(List<Matrix4> j, double floorY) {
    final (heel, toe, sole) = footCapsule;
    final round = FacetDrape.round(shinProfile, 0);
    var most = 1.0;
    for (final hip in const [FJ.upperLegL, 14]) {
      final top = j[hip].getTranslation();
      final knee = j[hip + 1].getTranslation();
      final foot = j[hip + 2].getTranslation();
      final thigh = knee - top, shin = foot - knee;
      final long = thigh.length, low = shin.length;
      if (long * low < 1e-9) return 0;
      // (how far off the floor the lowest of it is, with its thickness)
      final down = math.min(
        knee.y - round,
        math.min(
              j[hip + 2].transformed3(Vector3(heel[0], heel[1], heel[2])).y,
              j[hip + 2].transformed3(Vector3(toe[0], toe[1], toe[2])).y,
            ) -
            sole,
      );
      most *=
          _fade(
            (thigh.dot(shin) / (long * low) - _foldFrom) /
                (_foldTo - _foldFrom),
          ) *
          _fade((-shin.y / low - _shinFrom) / (_shinTo - _shinFrom)) *
          _fade(thigh.y / long / _kneeOver) *
          _fade(((down - floorY) / low - _legFrom) / (_legTo - _legFrom));
      if (most <= 0) return 0;
    }
    return most;
  }

  /// [q], a link from [prev], kept on or over the floor: what would go
  /// under it lies along it, away from the figure.
  static Vector3 _onFloor(
    Vector3 prev,
    Vector3 q,
    double len,
    double floorY,
    _Shapes shapes,
  ) {
    final floor = floorY + _floorRoom;
    if (q.y >= floor) return q;
    // (away from the figure, the deeper it would go the more: a link
    // hanging straight down has no way of its own; right by the hips,
    // less, so it never flips from one side to the other)
    final h = shapes.hips.getTranslation();
    final away = Vector3(q.x - h.x, 0, q.z - h.z);
    away.scale(1 / math.max(away.length, 0.1));
    return _lieOn(prev, q, floor, away, len, shapes.bent);
  }

  /// [q], a link from [prev], kept on or over [seat]: what would go into
  /// it lies along it, drawn forward.
  static Vector3 _onSeat(
    Vector3 prev,
    Vector3 q,
    double len,
    _Shapes shapes,
    double lift,
  ) {
    final seat = shapes.seat;
    if (seat == null) return q;
    final top = seat.topAt(q) + _floorRoom + lift;
    if (q.y >= top) return q;
    // (a link coming up from under the seat, in front of it, is not sat
    // on: the further under its top it starts, the less)
    final under = _fade((top - prev.y) / 0.03);
    if (under <= 0) return q;
    return q +
        (_lieOn(prev, q, top, seat.forward, len, shapes.bent) - q) * under;
  }

  /// [q] (under [top]), a link from [prev], laid at [top] as long as it
  /// is, its way across turned towards [pull] the deeper it was. Just
  /// under, it is where it was: the same pose nudged gives the same
  /// cloth nudged (the stage and the file must agree).
  static Vector3 _lieOn(
    Vector3 prev,
    Vector3 q,
    double top,
    Vector3 pull,
    double len,
    double bent,
  ) {
    final depth = top - q.y;
    final drawn = pull * (depth * 2).clamp(0.0, 0.25 * len);
    final flat = Vector3(q.x - prev.x, 0, q.z - prev.z)..add(drawn);
    // (coming in under the figure, against the way it is drawn: between
    // the two ways it folds up on itself, it does not flip from the one
    // to the other)
    final most = math.max(flat.length, drawn.length * bent);
    if (most < 1e-6) {
      flat.setFrom(pull);
    } else {
      flat.scale(1 / most);
    }
    final l = math.min((q - prev).length, len);
    final dy = prev.y - top;
    // (its own way across, and what its length leaves on top of that: the
    // first of it eased in, or a link hanging straight down onto the floor
    // would slide off to the side at the first touch)
    if (bent <= 0) {
      return Vector3(prev.x, top, prev.z) +
          flat * math.sqrt(math.max(0.0, l * l - dy * dy));
    }
    final across =
        (q.x - prev.x) * (q.x - prev.x) + (q.z - prev.z) * (q.z - prev.z);
    final reach = l * l - dy * dy, more = reach - across;
    double left;
    if (more >= 0) {
      left = math.sqrt(across + more * more / (more + _touch));
    } else {
      // (too short for its own way across: down to nothing where it only
      // just reaches)
      final share = math.max(0.0, reach / across);
      left = math.sqrt(across) * share * (1.5 - 0.5 * share);
    }
    left += (math.sqrt(math.max(0.0, reach)) - left) * (1 - bent);
    return Vector3(prev.x, top, prev.z) + flat * left;
  }
}

/// Room left between cloth and what it lies on: its points, and the
/// links between them.
const _pointRoom = 0.012, _linkRoom = 0.008, _floorRoom = 0.003;

/// 1 at or below 0, falling smoothly to 0 at 1.
double _fade(double x) {
  if (x <= 0) return 1;
  if (x >= 1) return 0;
  return 1 - x * x * (3 - 2 * x);
}

/// How far a link across may stretch (cloth bunches; it may only give a
/// little).
const _stretch = 1.12;

/// How far a link across gives in a row tented over a leg raised high
/// ([ClothRig._tooFar]): the cloth there is drawn out into the fold
/// between the raised leg and the one that hangs.
const _stretchMost = 3.0;

/// How far a thigh is raised (radians from hanging) before the cloth
/// tents over it, and over how much more it does so fully: above the
/// highest knee of a run (about 66 degrees), where the cloth still
/// follows both legs.
const _tentFrom = 1.19, _tentOver = 0.21;

/// With cloth shared between a raised leg and one that hangs: how freely
/// a point a leg holds goes any way (of a free point's 1), and how freely
/// it slides along the leg.
const _holdGive = 0.02, _slide = 0.15;

/// How upright a thigh is (its way down, 0-1) before it counts as a leg
/// that hangs, and over how much more it fully does.
const _standFrom = 0.9, _standOver = 0.07;

/// How far off a leg cloth it holds may stand after the last passes.
const _peak = 0.025;

/// How far beside a level leg cloth is still drawn up to its widest
/// ([_Shapes.shelf]).
const _shelfReach = 0.06;

/// How much more the cloth sags while shared (times [_sag] more).
const _sagMore = 2.0;

/// How much of a lift cloth round a leg that hangs takes (0-1).
const _liftGive = 0.1;

/// How far cloth led out along a raised leg may be from cloth hanging on
/// the far side (times the cloth between them), and the least of its
/// link it keeps past the knee.
const _reach = 1.6, _reachLeast = 0.25;

/// How many times the points are drawn together (and out of the shapes).
const _iterations = 16;

/// Where round the hips a kneeling figure's cloth is laid over its legs
/// ([ClothRig._laid]; how far to the front, 0 beside it, 1 straight ahead):
/// wholly up to the first, not at all from the second.
const _laidFrom = 0.3, _laidTo = 0.95;

/// How far into a leg laid cloth may still lie (m: a leg is rounder than its
/// own facets), how far it is moved out of one at a time and how often.
const _laidIn = 0.02, _clearMost = 0.008, _clearPasses = 3;

/// How short (of its length) a link is folded up on itself as it falls.
const _foldsAt = 0.1;

/// How far each point sags in each of those times (of its link's length).
const _sag = 0.2;

/// How much more of that in a deep squat ([_Shapes.bent]): cloth pushed
/// off a raised knee comes down beside it.
const _bentMore = 0.06;

Quaternion _slerp(Quaternion a, Quaternion b, double t) {
  var cos = a.x * b.x + a.y * b.y + a.z * b.z + a.w * b.w;
  var bb = b;
  if (cos < 0) {
    bb = Quaternion(-b.x, -b.y, -b.z, -b.w);
    cos = -cos;
  }
  if (cos > 0.9995) {
    final q = Quaternion(
      a.x + (bb.x - a.x) * t,
      a.y + (bb.y - a.y) * t,
      a.z + (bb.z - a.z) * t,
      a.w + (bb.w - a.w) * t,
    );
    return q..normalize();
  }
  final th = math.acos(cos), s = math.sin(th);
  final wa = math.sin((1 - t) * th) / s, wb = math.sin(t * th) / s;
  return Quaternion(
    a.x * wa + bb.x * wb,
    a.y * wa + bb.y * wb,
    a.z * wa + bb.z * wb,
    a.w * wa + bb.w * wb,
  );
}

/// A round shape along a bone: from [a] (0) to [b] (1), as round as
/// [profile] says along it ((t, radius)), between joints [from] and [to].
class _Capsule {
  _Capsule(this.a, this.b, this.profile, this.from, this.to, [this.bindAxis])
    : ab = b - a,
      most = profile.fold(0.0, (m, e) => math.max(m, e.$2)) {
    len2 = ab.length2;
  }
  final Vector3 a, b, ab;
  final List<(double, double)> profile;
  final int from, to;
  final double most;
  late final double len2;

  /// Which way it ran standing (unit), if it is a bone.
  final Vector3? bindAxis;

  double radius(double t) => FacetDrape.round(profile, t);

  /// The way [q] is from this leg's axis, across it (unit), if [q] is
  /// beside it and near ([_sideReach] of its surface); null if not.
  ///
  /// [from]: how far before its start (a share of its length) still
  /// counts.
  Vector3? sideOf(Vector3 q, {double from = -0.1}) {
    if (len2 < 1e-12) return null;
    final t = (q - a).dot(ab) / len2;
    if (t < from || t > 1.1) return null;
    final on = a + ab * t.clamp(0.0, 1.0);
    final off = q - on;
    final l = off.length;
    if (l < 1e-6 || l - radius(t) > _sideReach) return null;
    return off / l;
  }
}

/// How far both knees are folded (the cosine from thigh to shin: -1, shin
/// along the thigh) for cloth to take the gentle ways ([_Shapes.bent]):
/// none by the first, wholly from the second. In a deep squat every fold
/// of cloth has a leg on both sides of it, and a solve that picks one of
/// two about equal ways jumps; standing, walking, climbing, sitting it is
/// never asked to.
const _bentFrom = -0.7, _bentTo = -0.75;

/// Two ways that all but cancel (cloth on two legs spread apart) lead only as
/// far as what is left of them, below this much: which way is not sure.
const _sureWay = 0.1;

/// What a point a leg holds wholly still gives in a pull, so two of them
/// share it evenly.
const _heldGive = 0.0005;

/// How gently a link coming straight down lies down along what it lands on
/// (a length, squared: 4 cm).
const _touch = 0.0016;

/// How near a leg's middle (of its width) cloth in it is pushed out only
/// part of the way: right on it, which way is out is not sure.
const _middle = 0.2;

/// Cloth on the wrong side of a leg (up to [_wrongReach] of its width from
/// its middle) is brought this much of the way level with the middle at a
/// time ([_level]), wholly right across the leg from its own side, not at
/// all where it is already on its way round: from [_midFrom] to [_midTo]
/// of the leg's width beside that line.
const _wrongReach = 1.3, _level = 0.85, _midFrom = 0.1, _midTo = 0.5;

/// How near a leg cloth must be, standing, to keep to its side of it.
const _sideReach = 0.2;

/// How much room under a leg cloth needs to be held there (m).
const _underRoom = 0.06;

/// How far up a leg's side must have turned (its height, 0-1) before the
/// cloth on it follows the leg rather than hanging.
const _leadFrom = 0.15;

/// Whether [joint] starts a thigh.
bool _isThigh(int joint) => joint == FJ.upperLegL || joint == 14;

/// How far above a leg's start (a share of its length) cloth still
/// follows it up: the waist, over the hip joint.
const _leadAbove = 0.5;

/// How much further up it must turn for the cloth to follow it all the
/// way: a side half up is the leg's top as far as cloth lying on it goes.
const _leadOver = 0.35;

/// How near a leg (beyond its surface) cloth must be to be led by it.
const _leadNear = 0.05;

/// How firmly a leg holds the cloth on it in the last passes (0-1): a
/// little less than in the relaxation, so the cloth either side is drawn
/// back to it and no edge is torn across a raised knee.
const _lastHold = 0.8;

/// The hips' height (of their height standing) below which cloth that
/// nothing holds up comes down ([ClothRig._lowness]): all of it by
/// [_lowFrom], none from [_lowTo] up.
const _lowFrom = 0.45, _lowTo = 0.65;

/// The same for the lower knee's height: all of it by [_kneeFrom], none
/// from [_kneeTo] up.
const _kneeFrom = 0.12, _kneeTo = 0.25;

/// How far a knee is folded (the cosine from its thigh to its shin: -1,
/// shin along the thigh) for the figure to sit on its heels.
const _foldFrom = -0.5, _foldTo = -0.15;

/// How far its shin leans up from the ankle to the knee (of its length):
/// level or less, kneeling.
const _shinFrom = 0.0, _shinTo = 0.3;

/// How far a knee may be over its hip (of the thigh's length).
const _kneeOver = 0.3;

/// How far off the floor the lowest of a leg may be (of the shin's length).
const _legFrom = 0.25, _legTo = 0.6;

/// How far out from a leg's middle (of its width) its top holds cloth
/// lying on it ([_Shapes.topUnder]): about 45 degrees.
const _holdsOn = 0.7;

double _smooth(double x) {
  final t = x.clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

/// What cloth stays out of: the legs and feet, and the seat and waist (an
/// upright oval round the hips).
/// A seat under a sitting figure (see [ClothRig._seatOf]).
class _Seat {
  _Seat(this.y, this.toHips, this.side, this.front, this.forward);

  /// Its top (character space).
  final double y;

  /// Into the hips' own frame, where it is [side] wide each way and ends
  /// at [front] (forward is +z).
  final Matrix4 toHips;
  final double side, front;

  /// Which way the thighs point, level: what lies on it is drawn that way.
  final Vector3 forward;

  /// How sat on it is (0-1): a figure only nearly sitting has a seat
  /// that is sunk out of the way, so nothing jumps as it sits down.
  double sure = 1;

  /// Its top under [q]: past its edges it falls away steeply, so cloth
  /// sliding off it is never thrown.
  double topAt(Vector3 q) {
    final l = toHips.transformed3(q);
    final out = math.max(0.0, math.max(l.x.abs() - side, l.z - front));
    return y - out * 3 - (1 - sure) * 2;
  }
}

class _Shapes {
  _Shapes(
    this.capsules,
    this.hips,
    this.joints, [
    this.seat,
    this.floorY,
    this.bent = 0,
  ]);

  /// How far both knees are folded up (0-1): a deep squat, where cloth has
  /// legs on every side, takes the gentle ways ([_bentFrom]).
  final double bent;
  final List<_Capsule> capsules;

  /// The floor, if there is one.
  final double? floorY;
  final Matrix4 hips;
  final List<Matrix4> joints;
  final _Seat? seat;

  late final _hipsTurn = hips.getRotation();

  /// [side], a way from [c]'s axis standing, where it is now: carried as
  /// the hips are, then swung as the leg is from where the hips carry it
  /// to where it points. A leg's twist about its own length does not take
  /// the cloth round with it (cloth beside a thigh turned out stays
  /// beside it, it is not wound round to the back).
  Vector3 turned(_Capsule c, Vector3 side) {
    final bind = c.bindAxis;
    if (bind == null || c.len2 < 1e-12) {
      return joints[c.from].getRotation() * side;
    }
    final carried = (_hipsTurn * bind)..normalize();
    final v = _hipsTurn * side;
    final axis = c.ab / math.sqrt(c.len2);
    final k = carried.cross(axis);
    final sin = k.length, cos = carried.dot(axis);
    if (sin < 1e-9) {
      return cos > 0 ? v : joints[c.from].getRotation() * side;
    }
    k.scale(1 / sin);
    // (turned about k from where the hips carry the leg to where it is)
    return v * cos + k.cross(v) * sin + k * (k.dot(v) * (1 - cos));
  }

  /// How far [q] is outside every shape (below 0: inside one).
  double clearance(Vector3 q) {
    var most = double.infinity;
    for (final c in capsules) {
      final t = c.len2 < 1e-12
          ? 0.0
          : ((q - c.a).dot(c.ab) / c.len2).clamp(0.0, 1.0);
      final l = (q - (c.a + c.ab * t)).length;
      most = math.min(most, l - c.radius(t));
    }
    return most;
  }

  /// How far [q] is outside the nearest shape, and the way out of it
  /// there.
  (double, Vector3) nearest(Vector3 q) {
    var most = double.infinity;
    var way = Vector3(0, 1, 0);
    for (final c in capsules) {
      final t = c.len2 < 1e-12
          ? 0.0
          : ((q - c.a).dot(c.ab) / c.len2).clamp(0.0, 1.0);
      final off = q - (c.a + c.ab * t);
      final l = off.length;
      if (l - c.radius(t) < most && l > 1e-9) {
        most = l - c.radius(t);
        way = off / l;
      }
    }
    return (most, way);
  }

  /// The top of the highest shape straight under [q] (a leg or foot it
  /// would come down on), or -infinity if none is.
  double topUnder(Vector3 q) {
    var top = double.negativeInfinity;
    for (final c in capsules) {
      final (_, t) = _closest(q, Vector3(q.x, q.y - 4, q.z), c.a, c.b);
      final on = c.a + c.ab * t;
      final dx = q.x - on.x, dz = q.z - on.z;
      final r = c.radius(t);
      // (only over its top, where it is level enough to hold cloth: off
      // the steep side cloth slides down past it)
      final g = r * _holdsOn;
      if (dx * dx + dz * dz >= g * g) continue;
      final h2 = r * r - dx * dx - dz * dz;
      final y = on.y + math.sqrt(h2);
      if (y < q.y && y > top) top = y;
    }
    return top;
  }

  /// How far the link [p0]-[p1] is outside every shape at its nearest.
  double linkClearance(Vector3 p0, Vector3 p1) {
    var most = double.infinity;
    for (final c in capsules) {
      final (s, t) = _closest(p0, p1, c.a, c.b);
      final l = (p0 + (p1 - p0) * s - (c.a + c.ab * t)).length;
      most = math.min(most, l - c.radius(t));
    }
    return most;
  }

  /// Pushes [q] (in place) out of every shape, with [room] to spare;
  /// tells [pushed] each push.
  ///
  /// [sides]: the legs [q] keeps to one side of ((shape, the way in its
  /// leg's own frame)): beside such a leg (across it, within its width)
  /// it is pushed out that way, whichever side it is on now.
  void pushPoint(
    Vector3 q,
    double room, [
    List<(int, Vector3)> sides = const [],
    void Function(Vector3 push)? pushed,
  ]) {
    for (final (i, c) in capsules.indexed) {
      Vector3? side;
      for (final (k, d) in sides) {
        if (k == i) side = d;
      }
      // (how much the leg's side holds it: all along the leg, fading out
      // just past its ends, where it is pushed straight out instead; so
      // a point moving there is never thrown: the same pose nudged gives
      // the same cloth nudged)
      var held = 0.0;
      if (side != null && c.len2 > 1e-12) {
        final t = (q - c.a).dot(c.ab) / c.len2;
        held = _fade((-t) / 0.1) * _fade((t - 1) / 0.1);
        if (held > 0) {
          final tc = t.clamp(0.0, 1.0);
          final axis = c.ab / math.sqrt(c.len2);
          var s = turned(c, side);
          s = s - axis * s.dot(axis);
          if (s.length2 > 1e-9) {
            s.normalize();
            final on = c.a + c.ab * tc;
            // (held under a leg that lies too near the floor for cloth to
            // be under it: not held there, pushed straight out instead)
            final floor = floorY;
            if (floor != null && s.y < 0) {
              final gap = on.y - c.radius(tc) - floor;
              final fits = _fade((_underRoom - gap) / _underRoom);
              held *= 1 - math.min(1.0, -s.y) * (1 - fits);
            }
            final off = q - on;
            final along = off.dot(s);
            final across = (off - s * along).length;
            final r = c.radius(tc) + room;
            // (and beside it, out of its width, less and less: cloth
            // between two legs falls between them)
            final w = _fade((across - r) / r) * held;
            if (w > 0 && along < r) {
              final push = s * ((r - along) * w);
              q.add(push);
              pushed?.call(push);
            }
          }
        }
        if (held >= 1) continue;
      }
      final t = c.len2 < 1e-12
          ? 0.0
          : ((q - c.a).dot(c.ab) / c.len2).clamp(0.0, 1.0);
      final on = c.a + c.ab * t;
      final off = q - on;
      final l = off.length;
      final r = c.radius(t) + room;
      if (l >= r) continue;
      // (near its middle only part of the way, as [pushSegment])
      final push =
          off * ((r - l) / math.max(l, r * _middle * bent + 1e-9) * (1 - held));
      q.add(push);
      pushed?.call(push);
    }
  }

  /// Lifts [q] (in place) to the height of the middle of a leg raised
  /// level that it is beside ([sides]: the legs it keeps to a side of),
  /// [share] of the way: cloth draped over a level leg touches it down to
  /// its widest and hangs from there, so the cloth between the leg's top
  /// and its side wraps it instead of cutting through it.
  void shelf(Vector3 q, List<(int, Vector3)> sides, double room, double share) {
    if (share <= 0) return;
    for (final (i, _) in sides) {
      final c = capsules[i];
      if (c.bindAxis == null || c.len2 < 1e-12) continue;
      final t = (q - c.a).dot(c.ab) / c.len2;
      final along = _fade((-t) / 0.1) * _fade((t - 1) / 0.1);
      if (along <= 0) continue;
      final axis = c.ab / math.sqrt(c.len2);
      final level = _smooth((axis.y + 0.65) / 0.3);
      if (level <= 0) continue;
      final on = c.a + c.ab * t.clamp(0.0, 1.0);
      if (q.y >= on.y) continue;
      // (beside it: within reach of its side, level)
      final flat = Vector3(q.x - on.x, 0, q.z - on.z);
      final out = flat - axis * flat.dot(axis);
      final r = c.radius(t.clamp(0.0, 1.0)) + room;
      final near = _fade((out.length - r - _shelfReach) / _shelfReach);
      final w = share * along * level * near;
      if (w > 0) q.y += (on.y - q.y) * w;
    }
  }

  /// How much the legs [sides] names hang (0-1): straight down from the
  /// hips, as standing (a shin only if its thigh does too). Cloth beside
  /// such a leg has it to cover.
  double hanging(List<(int, Vector3)> sides) {
    double of(int i) {
      final c = capsules[i];
      final bind = c.bindAxis;
      if (bind == null || c.len2 < 1e-12) return 0;
      final axis = c.ab / math.sqrt(c.len2);
      // (a thigh: upright, a leg stood on; mid-stride it slopes)
      return _isThigh(c.from)
          ? _smooth((-axis.y - _standFrom) / _standOver)
          : _smooth((-axis.y - 0.5) / 0.3);
    }

    var most = 0.0;
    for (final (i, _) in sides) {
      var h = of(i);
      if (h > 0 && i > 0 && !_isThigh(capsules[i].from)) {
        h = math.min(h, of(i - 1));
      }
      if (h > most) most = h;
    }
    return most;
  }

  /// How much [q] lies on top of a leg now (0-1: above its axis, on or
  /// near its surface, short of its far end), and which way that leg
  /// runs: cloth lying on a thigh raised out sideways runs along it to
  /// the knee. A leg standing has no top: nothing lies on it.
  (double, Vector3?, double) ride(Vector3 q, double room) {
    var most = 0.0, high = 0.0;
    final way = Vector3.zero();
    for (final c in capsules) {
      if (c.from == c.to || c.len2 < 1e-12) continue;
      final t = (q - c.a).dot(c.ab) / c.len2;
      final before = 0.1 * bent;
      if (t < -before || t > 1) continue;
      final axis = c.ab / math.sqrt(c.len2);
      final rel = q - c.a;
      final off = rel - axis * rel.dot(axis);
      final l = off.length;
      if (l < 1e-6) continue;
      final up = _fade((0.7 - off.y / l) / 0.4);
      final near = _fade((l - c.radius(t.clamp(0.0, 1.0)) - room) / 0.05);
      final end = _fade((t - 0.85) / 0.15) * _fade(-t / math.max(before, 1e-9));
      final w = up * near * end;
      if (w <= 0) continue;
      // (on two legs at once: between their ways)
      most = math.max(most, w);
      high = math.max(high, w * _smooth((axis.y + 0.8) / 0.4));
      way.add(axis * w);
    }
    if (most <= 0 || way.length2 < 1e-12) return (0.0, null, 0.0);
    return (
      most,
      way / math.max(way.length, most * _sureWay * bent + 1e-9),
      high,
    );
  }

  /// How much the legs [sides] names have turned the side a point keeps
  /// to upwards (0-1: it lies on top of that leg now), which way that leg
  /// runs (hip to knee, knee to foot) and how freely cloth slips along it
  /// (0-1).
  ///
  /// [from]: where the cloth comes from (the point above it): only a leg
  /// it is on or near leads it (cloth between two legs, on neither, is
  /// not held up between them).
  (double, Vector3?, double, double, double) lead(
    List<(int, Vector3)> sides,
    Vector3 from,
  ) {
    var most = 0.0, slip = 0.0, weigh = 0.0, tent = 0.0, past = 0.0;
    final way = Vector3.zero();
    for (final (i, side) in sides) {
      final c = capsules[i];
      if (c.len2 < 1e-12) continue;
      final tf = ((from - c.a).dot(c.ab) / c.len2).clamp(0.0, 1.0);
      final gap = (from - (c.a + c.ab * tf)).length - c.radius(tf);
      final near = _fade((gap - _leadNear) / _leadNear);
      if (near <= 0) continue;
      final axis = c.ab / math.sqrt(c.len2);
      var s = turned(c, side);
      s = s - axis * s.dot(axis);
      if (s.length2 < 1e-9) continue;
      s.normalize();
      // (a leg standing, its sides level or only a little tilted by its
      // slant, leads nothing: the cloth at rest hangs as it was built)
      final up = 1 - _fade((s.y - _leadFrom) / _leadOver);
      if (up <= 0) continue;
      // (between two legs on top of both: between their ways)
      most = math.max(most, up * near);
      way.add(axis * (up * near));
      // (it slips along a thigh whose knee is straight; over a bent knee
      // the cloth hooks on it)
      var free = 1.0;
      if (_isThigh(c.from) && i + 1 < capsules.length) {
        final shin = capsules[i + 1];
        if (shin.len2 > 1e-12) {
          final bend = axis.dot(shin.ab / math.sqrt(shin.len2));
          free = 1 - _fade((bend - 0.5) / 0.4);
        }
      }
      // (a thigh raised higher than a run's knee tents the cloth: the
      // front lifts over it and the rest hangs round the other leg)
      if (_isThigh(c.from)) {
        tent = math.max(
          tent,
          _smooth(near / 0.3) *
              _smooth(
                (math.acos((-axis.y).clamp(-1.0, 1.0)) - _tentFrom) / _tentOver,
              ),
        );
      }
      slip += free * up * near;
      past += _smooth((tf - 0.75) / 0.25) * up * near;
      weigh += up * near;
    }
    if (most <= 0 || way.length2 < 1e-12) return (0.0, null, 0.0, 0.0, 1.0);
    return (
      most,
      way / math.max(way.length, most * _sureWay * bent + 1e-9),
      slip / weigh,
      tent,
      past / weigh,
    );
  }

  /// Pushes the link [p0]-[p1] (in place) out of every shape: the ends
  /// that may move ([a], [b]) go, shared by how near each is.
  ///
  /// [sides]: the legs the link keeps to one side of (as [pushPoint]'s):
  /// in such a leg, it goes out that way, never round the other side (a
  /// skirt over a raised thigh stays over it).
  void pushSegment(
    Vector3 p0,
    Vector3 p1,
    double room, {
    bool a = true,
    bool b = true,
    List<(int, Vector3)> sides = const [],
  }) {
    if (!a && !b) return;
    for (final (i, c) in capsules.indexed) {
      final (s, t) = _closest(p0, p1, c.a, c.b);
      final on = c.a + c.ab * t;
      final at = p0 + (p1 - p0) * s;
      final off = at - on;
      final r = c.radius(t) + room;
      Vector3? w;
      for (final (k, side) in sides) {
        if (k != i || c.len2 < 1e-12) continue;
        final axis = c.ab / math.sqrt(c.len2);
        final v = turned(c, side);
        final flat = v - axis * v.dot(axis);
        if (flat.length2 < 1e-9) break;
        w = flat..normalize();
        break;
      }
      // (on the wrong side of the leg it is first brought level with the
      // leg's middle, inside it or just beside it alike: which way it goes
      // is never decided at the leg's skin, where the way out and the way
      // round pull against each other)
      final back = Vector3.zero();
      final straight = bent < 1 ? _outOf(off, r, w) : null;
      if (w != null) {
        final along = off.dot(w);
        if (bent > 0 && along < 0 && off.length < r * _wrongReach) {
          final axis = c.ab / math.sqrt(c.len2);
          final up = off.dot(axis);
          final across = (off - w * along - axis * up).length;
          final sure =
              _fade((across - r * _midFrom) / (r * (_midTo - _midFrom))) *
              _fade(up.abs() / r);
          back.setFrom(w * (-along * sure * _level));
          off.add(back);
        }
      }
      final l = off.length;
      if (l >= r && back.length2 < 1e-14 && straight == null) continue;
      // (straight out; near its middle, where which way is out turns with
      // a hair's move, only part of the way)
      var push =
          off * (math.max(0.0, r - l) / math.max(l, r * _middle * bent + 1e-9));
      // (sinking in, it turns from straight out to its own way: at the
      // surface it is pushed nowhere, as the plain push is)
      if (w != null && l < r) {
        final m = math.min(1.0, (r - l) / (0.3 * r));
        push =
            off * ((r - l) / math.max(l, 1e-6) * (1 - m)) +
            w * ((r - off.dot(w)) * m);
      }
      push.add(back);
      if (bent < 1) {
        push = push * bent + (straight ?? Vector3.zero()) * (1 - bent);
      }
      final wa = a ? 1 - s : 0.0, wb = b ? s : 0.0;
      // (one end held: near that end the free one would have to move
      // far to clear it, so it only goes part of the way, never thrown)
      final k = math.max(wa * wa + wb * wb, 0.25);
      if (wa + wb < 1e-9) continue;
      if (a) p0.add(push * (wa / k));
      if (b) p1.add(push * (wb / k));
    }
  }

  /// The way out of a leg [r] wide for a link [off] its middle: straight
  /// out, turning to its own way [w] the deeper it is in.
  static Vector3? _outOf(Vector3 off, double r, Vector3? w) {
    final l = off.length;
    if (l >= r) return null;
    var out = l < 1e-6 ? Vector3(0, 1, 0) : off / l;
    var need = r - l;
    if (w != null) {
      final m = math.min(1.0, (r - l) / (0.3 * r));
      out = out * (1 - m) + w * m;
      if (out.length2 < 1e-9) out = w;
      out = out.normalized();
      need = (r - l) * (1 - m) + (r - off.dot(w)) * m;
    }
    return out * need;
  }

  /// The nearest points of segments [p0]-[p1] and [q0]-[q1]: (s, t).
  static (double, double) _closest(
    Vector3 p0,
    Vector3 p1,
    Vector3 q0,
    Vector3 q1,
  ) {
    final d1 = p1 - p0, d2 = q1 - q0, r = p0 - q0;
    final a = d1.length2, e = d2.length2, f = d2.dot(r);
    if (a < 1e-12 && e < 1e-12) return (0, 0);
    double s, t;
    if (a < 1e-12) {
      s = 0;
      t = (f / e).clamp(0.0, 1.0);
    } else {
      final c = d1.dot(r);
      if (e < 1e-12) {
        t = 0;
        s = (-c / a).clamp(0.0, 1.0);
      } else {
        final b = d1.dot(d2);
        final den = a * e - b * b;
        s = den > 1e-12 ? ((b * f - c * e) / den).clamp(0.0, 1.0) : 0.0;
        t = (b * s + f) / e;
        if (t < 0) {
          t = 0;
          s = (-c / a).clamp(0.0, 1.0);
        } else if (t > 1) {
          t = 1;
          s = ((b - c) / a).clamp(0.0, 1.0);
        }
      }
    }
    return (s, t);
  }
}

/// The 17 joints' places (character space) for a pose given as each
/// joint's own turn ([rotations], by name; none: as bound) and the hips'
/// place [hips]: as a clip keys them.
List<Matrix4> facetJointWorlds(
  Map<String, Vector3> bind,
  Map<String, Quaternion> rotations,
  Vector3 hips,
) {
  const parents = {
    'spine': 'hips', 'chest': 'spine', 'neck': 'chest', 'head': 'neck', //
    'upperArmL': 'chest', 'lowerArmL': 'upperArmL', 'handL': 'lowerArmL',
    'upperArmR': 'chest', 'lowerArmR': 'upperArmR', 'handR': 'lowerArmR',
    'upperLegL': 'hips', 'lowerLegL': 'upperLegL', 'footL': 'lowerLegL',
    'upperLegR': 'hips', 'lowerLegR': 'upperLegR', 'footR': 'lowerLegR',
  };
  final out = <String, Matrix4>{};
  for (final n in facetJoints) {
    final up = parents[n];
    final at = up == null ? hips : bind[n]! - bind[up]!;
    final m = Matrix4.compose(
      at,
      rotations[n] ?? Quaternion.identity(),
      Vector3.all(1),
    );
    out[n] = up == null ? m : out[up]! * m as Matrix4;
  }
  return [for (final n in facetJoints) out[n]!];
}

/// [v] turned by [q] the way [q]'s own matrix turns it (its
/// `rotated` turns it the other way round).
Vector3 _turnBy(Quaternion q, Vector3 v) => q.conjugated().rotated(v);
