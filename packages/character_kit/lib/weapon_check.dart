/// Fit checks for the mix-and-match weapons: every part with every
/// neighbour and every option at its ends, measured for what the eye
/// catches. The engine draws sorted triangles without a depth buffer, so
/// each weapon is drawn the engine's way (its triangles in the order the
/// renderer sorts them) and the true way (nearest surface wins) at many
/// angles, a turn, a tilt and a swing, and the two pictures compared
/// piece by piece:
///
/// * wrong pixels: a piece drawn over one that is nearer (clipping);
/// * vanishing: a small piece (a jewel, a stud, a band) that is in view
///   but drawn over all but a few of its pixels;
/// * flicker: a wrong overlap that comes and goes from one frame to the
///   next of a slow turn (a pattern that changes as it moves);
/// * holes: background showing through the weapon (a gap between parts,
///   a wall facing the wrong way).
///
/// And on the mesh: parts that should touch and float apart, grip ends
/// left open, small pieces buried in another part, studs off the rim.
library;

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';

import 'facet.dart';

/// One weapon to check and what it is called in the report.
class FitCase {
  const FitCase(this.label, this.design);
  final String label;
  final WeaponDesign design;
  WeaponKind get kind => design.weaponTypeOf!.kind;
}

/// A way of looking at a weapon: frames in order (a slow turn, a tilt, a
/// swing). Each frame is the camera's yaw and pitch round the weapon and
/// a turn of the weapon itself.
class FitView {
  const FitView(this.yaw, this.pitch, this.turn);
  final double yaw, pitch;
  final Quaternion turn;
}

/// The frame sequences a [kind] of weapon is looked at in ([dense]: twice
/// as many frames).
Map<String, List<FitView>> fitSequences(WeaponKind kind, {bool dense = false}) {
  final k = dense ? 2 : 1;
  final id = Quaternion.identity();
  List<FitView> turn(double pitch, int n, {double from = 0, double to = 2}) => [
    for (var i = 0; i < n * k; i++)
      FitView(from * math.pi + (to - from) * math.pi * i / (n * k), pitch, id),
  ];
  // (A paintbrush is swung as a sword is.)
  if (kind == WeaponKind.sword || kind == WeaponKind.brush) {
    return {
      'turn': turn(-0.15, 48),
      'high': turn(0.7, 24),
      'low': turn(-0.75, 24),
      // A cut: the blade sweeping through its own plane, seen from the
      // side and a little in front.
      'swing': [
        for (var i = 0; i <= 24 * k; i++)
          FitView(
            0.5,
            -0.2,
            Quaternion.axisAngle(Vector3(1, 0, 0), -1.4 + 2.8 * i / (24 * k)),
          ),
      ],
    };
  }
  return {
    'turn': turn(-0.15, 48),
    'high': turn(0.7, 24),
    'low': turn(-0.75, 24),
    // On the arm as it moves: rolled round the fore arm and raised.
    'arm': [
      for (var i = 0; i <= 24 * k; i++)
        FitView(
          -0.6,
          -0.15,
          Quaternion.axisAngle(Vector3(0, 1, 0), -0.9 + 1.8 * i / (24 * k)) *
              Quaternion.axisAngle(Vector3(0, 0, 1), 0.8 * math.sin(i / 4)),
        ),
    ],
  };
}

// ---- the cases

List<double> _ends(WeaponOption o) => [o.min, o.max];

/// Every part with each of its neighbours, every option of every part at
/// both ends, every choice of a choice option. ([quick]: a smaller set
/// that still has every part and every neighbour pair.)
List<FitCase> weaponFitCases({bool quick = false}) {
  final out = <FitCase>[];
  final blades = weaponPartsOf(WeaponSlot.blade);
  final guards = weaponPartsOf(WeaponSlot.guard);
  final grips = weaponPartsOf(WeaponSlot.grip);
  final pommels = weaponPartsOf(WeaponSlot.pommel);

  FitCase sword(
    WeaponPart bl,
    WeaponPart gu,
    WeaponPart gr,
    WeaponPart po, [
    Map<String, double> opts = const {},
    String note = '',
  ]) => FitCase(
    '${bl.id}/${gu.id}/${gr.id}/${po.id}${note.isEmpty ? '' : ' $note'}',
    WeaponDesign('shortSword', '', '', {
      'blade': bl.id,
      'guard': gu.id,
      'grip': gr.id,
      'pommel': po.id,
    }, opts).normalized,
  );

  // Blade x guard (the grip and pommel turn about so grip x pommel is
  // covered too), then grip x pommel on its own.
  for (var i = 0; i < blades.length; i++) {
    for (var j = 0; j < guards.length; j++) {
      if (quick && (i + j) % 3 != 0) continue;
      out.add(
        sword(
          blades[i],
          guards[j],
          grips[(i + j) % grips.length],
          pommels[(i * 3 + j) % pommels.length],
        ),
      );
    }
  }
  for (final g in grips) {
    for (final p in pommels) {
      out.add(sword(blades[1], guards[0], g, p));
    }
  }
  // Every option at its ends (on plain neighbours), and everything at
  // once at both ends.
  for (final slot in weaponSlotsOf(WeaponKind.sword)) {
    for (final part in weaponPartsOf(slot)) {
      final parts = {
        WeaponSlot.blade: blades[1],
        WeaponSlot.guard: guards[1],
        WeaponSlot.grip: grips[1],
        WeaponSlot.pommel: pommels[2],
        slot: part,
      };
      WeaponPart p(WeaponSlot s) => parts[s]!;
      for (final o in part.options) {
        if (o.material) continue;
        final values = o.isChoice
            ? [for (var c = 1; c < o.labels.length; c++) c.toDouble()]
            : _ends(o);
        for (final v in values) {
          if (quick && !o.isChoice && v == o.min && slot != WeaponSlot.blade) {
            continue;
          }
          out.add(
            sword(
              p(WeaponSlot.blade),
              p(WeaponSlot.guard),
              p(WeaponSlot.grip),
              p(WeaponSlot.pommel),
              {'${slot.name}.${o.id}': v},
              '${o.id}=${o.format(v)}',
            ),
          );
        }
      }
    }
  }
  for (final bl in blades) {
    if (quick && blades.indexOf(bl).isOdd) continue;
    for (final hi in [false, true]) {
      final opts = <String, double>{};
      final parts = {
        WeaponSlot.blade: bl,
        WeaponSlot.guard: guards[blades.indexOf(bl) % guards.length],
        WeaponSlot.grip: grips[blades.indexOf(bl) % grips.length],
        WeaponSlot.pommel: pommels[blades.indexOf(bl) % pommels.length],
      };
      for (final e in parts.entries) {
        for (final o in e.value.options) {
          if (o.isChoice) continue;
          opts['${e.key.name}.${o.id}'] = hi ? o.max : o.min;
        }
      }
      out.add(
        sword(
          parts[WeaponSlot.blade]!,
          parts[WeaponSlot.guard]!,
          parts[WeaponSlot.grip]!,
          parts[WeaponSlot.pommel]!,
          opts,
          hi ? 'all max' : 'all min',
        ),
      );
    }
  }

  // Shields: shape x face (the rim, boss and extras turn about, so every
  // shape meets every rim, boss and extra), then the options' ends.
  final shapes = weaponPartsOf(WeaponSlot.shape);
  final faces = weaponPartsOf(WeaponSlot.face);
  final rims = weaponPartsOf(WeaponSlot.rim);
  final bosses = weaponPartsOf(WeaponSlot.boss);
  final extras = weaponPartsOf(WeaponSlot.extras);
  final extraSets = [
    '',
    for (final e in extras) e.id,
    extras.map((e) => e.id).join(','),
  ];
  FitCase shield(
    WeaponPart sh,
    WeaponPart fa,
    WeaponPart ri,
    WeaponPart bo,
    String ex, [
    Map<String, double> opts = const {},
    String note = '',
  ]) => FitCase(
    '${sh.id}/${fa.id}/${ri.id}/${bo.id}${ex.isEmpty ? '' : '+$ex'}'
    '${note.isEmpty ? '' : ' $note'}',
    WeaponDesign('roundShield', '', '', {
      'shape': sh.id,
      'face': fa.id,
      'rim': ri.id,
      'boss': bo.id,
      'extras': ex,
    }, opts).normalized,
  );
  for (var i = 0; i < shapes.length; i++) {
    for (var j = 0; j < faces.length; j++) {
      if (quick && (i + j) % 3 != 0) continue;
      out.add(
        shield(
          shapes[i],
          faces[j],
          rims[(i + j) % rims.length],
          bosses[(i * 2 + j) % bosses.length],
          extraSets[(i + j * 5) % extraSets.length],
        ),
      );
    }
  }
  for (final sh in shapes) {
    for (final slot in [
      WeaponSlot.shape,
      WeaponSlot.rim,
      WeaponSlot.boss,
      WeaponSlot.extras,
    ]) {
      final list = slot == WeaponSlot.shape
          ? [sh]
          : slot == WeaponSlot.extras
          ? extras
          : weaponPartsOf(slot);
      for (final part in list) {
        // (Each rim, boss and extra's options on every shape, at both
        // ends together.)
        final opts = <String, double>{};
        for (final hi in [false, true]) {
          if (quick && !hi && slot != WeaponSlot.shape) continue;
          opts.clear();
          for (final o in part.options) {
            if (o.isChoice) continue;
            opts['${slot.name}.${o.id}'] = hi ? o.max : o.min;
          }
          if (opts.isEmpty) continue;
          out.add(
            shield(
              sh,
              faces[2],
              slot == WeaponSlot.rim ? part : rims[1],
              slot == WeaponSlot.boss ? part : bosses[2],
              slot == WeaponSlot.extras ? part.id : '',
              {...opts},
              '${slot.name} ${hi ? 'max' : 'min'}',
            ),
          );
        }
      }
    }
  }
  return out;
}

// ---- measuring

/// What was found for one [FitCase].
class FitResult {
  FitResult(this.fit, this.labels);
  final FitCase fit;

  /// Each piece's name ("guard flaredGem jewel").
  final List<String> labels;

  int frames = 0;

  /// Pixels of the weapon, summed over the frames.
  int pixels = 0;

  /// Wrong pixels summed over the frames, by (true piece, drawn piece)
  /// name pair, and the worst frame's.
  final wrong = <String, int>{};
  int wrongTotal = 0, worstWrong = 0;
  String worstFrame = '';

  /// Small pieces drawn over though in view: (piece name, frames).
  final vanish = <String, int>{};

  /// How often a wrong overlap came or went between frames, by pair.
  final flicker = <String, int>{};
  int flickerTotal = 0;

  /// Background pixels inside the weapon: the most in a frame.
  int holes = 0;
  String holeFrame = '';

  /// What the mesh checks found, each a line ("grip end open (back)").
  final mesh = <String>[];

  /// How bad it is, all told (for ranking).
  double get score =>
      wrongTotal / math.max(1, frames) +
      vanish.values.fold(0, (a, b) => a + b) * 4 +
      flickerTotal * 2 +
      holes * 2 +
      mesh.length * 30;
}

/// The checker: draws through one engine [Renderer] at [size] pixels
/// (the PS1 look's height).
class WeaponChecker {
  WeaponChecker({this.size = 240, this.options = const RenderOptions()});
  final int size;
  final RenderOptions options;
  final _r = Renderer()..keepOrder = true;

  /// Measures [c] over its [fitSequences].
  FitResult check(FitCase c, {bool dense = false}) {
    final model = buildWeaponModel(c.design)!;
    final labels = [for (final p in model.pieces) _pieceLabel(c.design, p)];
    final res = FitResult(c, labels);
    _meshChecks(model, res);
    final clear = Uint8List(model.triangleCount);
    for (final (start, count, _) in model.clear) {
      for (var t = start; t < start + count; t++) {
        clear[t] = 1;
      }
    }
    for (final MapEntry(key: name, value: seq) in fitSequences(
      c.kind,
      dense: dense,
    ).entries) {
      Map<String, int>? before;
      for (final (i, v) in seq.indexed) {
        final f = frame(model, v, clear);
        res.frames++;
        res.pixels += f.pixels;
        final pairs = <String, int>{};
        var wrong = 0;
        for (final e in f.wrong.entries) {
          final (a, b) = e.key;
          if (a == b) continue;
          final k = '${labels[a]} under ${labels[b]}';
          pairs[k] = (pairs[k] ?? 0) + e.value;
          wrong += e.value;
        }
        for (final e in pairs.entries) {
          res.wrong[e.key] = (res.wrong[e.key] ?? 0) + e.value;
        }
        res.wrongTotal += wrong;
        if (wrong > res.worstWrong) {
          res.worstWrong = wrong;
          res.worstFrame = '$name $i';
        }
        for (final e in f.truePx.entries) {
          final p = model.pieces[e.key];
          if (!_small(model, e.key, p)) continue;
          final shown = f.shownPx[e.key] ?? 0;
          if (e.value >= 4 && shown * 4 <= e.value) {
            res.vanish[labels[e.key]] = (res.vanish[labels[e.key]] ?? 0) + 1;
          }
        }
        if (before != null) {
          for (final k in {...before.keys, ...pairs.keys}) {
            if (((before[k] ?? 0) >= 3) != ((pairs[k] ?? 0) >= 3)) {
              res.flicker[k] = (res.flicker[k] ?? 0) + 1;
              res.flickerTotal++;
            }
          }
        }
        before = pairs;
        if (f.holes > res.holes) {
          res.holes = f.holes;
          res.holeFrame = '$name $i';
        }
      }
    }
    return res;
  }

  /// The view [name] frame [i] of [c] (as [FitResult.worstFrame] gives).
  FitView viewOf(FitCase c, String frame) {
    final [name, i] = frame.split(' ');
    return fitSequences(c.kind)[name]![int.parse(i)];
  }

  /// The scene and camera for [v] of [model] (the node given its mesh
  /// and [material]).
  (Scene, Camera, Node) sceneFor(
    WeaponModel model,
    FitView v, {
    Node? node,
    int sky = 0xFF000000,
  }) {
    final sword = model.type.kind == WeaponKind.sword;
    final n =
        node ??
        Node(name: 'weapon', mesh: model.mesh, material: Surface(lit: false));
    // A sword stands on its pommel, the blade up (as on the turntable);
    // a shield faces the camera at yaw 0.
    final base = sword
        ? Quaternion.axisAngle(Vector3(1, 0, 0), -math.pi / 2)
        : Quaternion.axisAngle(Vector3(0, 1, 0), math.pi / 2);
    n.rotation = v.turn * base;
    final b = model.mesh.bounds;
    final mid = Vector3(
      (b[0] + b[3]) / 2,
      (b[1] + b[4]) / 2,
      (b[2] + b[5]) / 2,
    );
    final span = math.max(b[3] - b[0], math.max(b[4] - b[1], b[5] - b[2]));
    n.position = -n.rotation.rotated(mid);
    final scene = Scene(sky: sky, fogNear: 50, fogFar: 90)..root.add(n);
    const fov = 30.0;
    final dist = span * 1.08 / 2 / math.tan(fov / 2 * math.pi / 180);
    final cam = Camera(yaw: v.yaw, pitch: v.pitch, fov: fov, near: 0.02);
    cam.position = -cam.forward * dist;
    return (scene, cam, n);
  }

  /// One frame of [model] seen as [v]: the engine's picture and the true
  /// one, by piece.
  FitFrame frame(WeaponModel model, FitView v, [Uint8List? clear]) {
    final (scene, cam, node) = sceneFor(model, v);
    final rec = ui.PictureRecorder();
    _r.draw(
      ui.Canvas(rec),
      size.toDouble(),
      size.toDouble(),
      scene,
      cam,
      options.copyWith(fog: false),
    );
    rec.endRecording().dispose();
    return FitFrame._(size, model, _r.lastOrder, node, clear);
  }

  // ---- the mesh

  void _meshChecks(WeaponModel m, FitResult res) {
    final g = _Geo(m);
    final sword = m.type.kind == WeaponKind.sword;
    // Parts that should touch.
    final pairs = sword
        ? const [
            (WeaponSlot.blade, WeaponSlot.guard),
            (WeaponSlot.guard, WeaponSlot.grip),
            (WeaponSlot.grip, WeaponSlot.pommel),
          ]
        : m.type.kind == WeaponKind.brush
        ? const [
            (WeaponSlot.bristles, WeaponSlot.ferrule),
            (WeaponSlot.ferrule, WeaponSlot.handle),
            (WeaponSlot.handle, WeaponSlot.handleEnd),
          ]
        : const [
            (WeaponSlot.rim, WeaponSlot.face),
            (WeaponSlot.boss, WeaponSlot.face),
            (WeaponSlot.extras, WeaponSlot.face),
          ];
    for (final (a, b) in pairs) {
      final pa = g.slotPieces(a), pb = g.slotPieces(b);
      if (pa.isEmpty || pb.isEmpty) continue;
      if (a == WeaponSlot.extras) {
        // (Each extra on its own: a stick stands off the face on purpose.)
        final roles = {for (final i in pa) m.pieces[i].role};
        for (final r in roles) {
          if (r == 'stick') continue;
          final mine = [
            for (final i in pa)
              if (m.pieces[i].role == r) i,
          ];
          final d = g.gap(mine, [...pb, ...g.slotPieces(WeaponSlot.boss)]);
          if (d > 0.003) {
            res.mesh.add('extra $r floats ${_mm(d)} off the face');
          }
        }
        continue;
      }
      final d = g.gap(pa, pb);
      if (d > 0.002) {
        res.mesh.add('${a.name} floats ${_mm(d)} from the ${b.name}');
      }
    }
    if (sword) {
      // A grip's end without a face of its own must be inside the guard
      // or the pommel (else it shows hollow).
      final grip = [
        for (final i in g.slotPieces(WeaponSlot.grip))
          if (m.pieces[i].role.isEmpty) i,
      ];
      final vs = [for (final i in grip) ...g.verts[i]];
      var lo = double.infinity, hi = -double.infinity;
      for (final v in vs) {
        lo = math.min(lo, v.z);
        hi = math.max(hi, v.z);
      }
      for (final (end, z, by) in [
        ('back', lo, WeaponSlot.pommel),
        ('front', hi, WeaponSlot.guard),
      ]) {
        final capped = grip.any(
          (i) => g.tris[i].any((t) => t.every((v) => (v.z - z).abs() < 1e-5)),
        );
        if (capped) continue;
        final ring = [
          for (final v in vs)
            if ((v.z - z).abs() < 1e-5) v,
        ];
        final cover = g.slotPieces(by);
        // (Inside a part, or on its surface: a grip's end set on the
        // guard's underside, its own end face left out, is closed by it.)
        final open = ring
            .where(
              (v) =>
                  !g.insideAny(v, cover, 0.0005) && g.distTo(v, cover) > 0.0005,
            )
            .length;
        if (open > 0) {
          res.mesh.add('grip end open at the $end ($open of ${ring.length})');
        }
      }
    }
    if (!sword) {
      // A shield's face and rim look out to the front (+x): a face turned
      // back is a fold (an outline drawn in toward a middle it cannot
      // see, a crease).
      var folds = 0;
      final nm = m.mesh.normals, idx = m.mesh.indices;
      for (var t = 0; t < m.triangleCount; t++) {
        final s = m.pieces[m.trianglePieces[t]].slot;
        if (s != WeaponSlot.face) continue;
        if (nm[idx[t * 3] * 3] < -0.2) folds++;
      }
      if (folds > 0) res.mesh.add('face folds back ($folds faces)');
    }
    // Small pieces buried in another piece, or barely out of it.
    for (var i = 0; i < m.pieces.length; i++) {
      final p = m.pieces[i];
      if (!_small(m, i, p) || p.kind == 'faces') continue;
      final others = [
        for (var j = 0; j < m.pieces.length; j++)
          if (j != i && g.convex[j] && !_small(m, j, m.pieces[j])) j,
      ];
      final vs = g.verts[i];
      final inside = vs.where((v) => g.insideAny(v, others, 0.0005)).length;
      if (inside == vs.length) {
        res.mesh.add('${res.labels[i]} buried');
      } else if (p.kind == 'jewel' && inside > 0) {
        final out = g.standOut(i, others);
        if (out < 0.006) {
          res.mesh.add('${res.labels[i]} stands out only ${_mm(out)}');
        }
      }
    }
    // Studs on the rim, not off it.
    for (var i = 0; i < m.pieces.length; i++) {
      final p = m.pieces[i];
      if (p.kind != 'stud' || p.slot != WeaponSlot.rim) continue;
      final rim = [
        for (var j = 0; j < m.pieces.length; j++)
          if (m.pieces[j].slot == WeaponSlot.rim && m.pieces[j].kind == 'faces')
            j,
      ];
      final base = g.studBase(i);
      final off = base.where((v) => g.distTo(v, rim) > 0.002).length;
      if (off > 0) {
        res.mesh.add('${res.labels[i]} off the rim ($off of 4 corners)');
        break;
      }
    }
  }
}

String _mm(double m) => '${(m * 1000).toStringAsFixed(1)} mm';

/// A small piece: a stud, a band, or anything under 3.5 cm across that
/// is not the grip itself.
bool _small(WeaponModel m, int i, WeaponPiece p) =>
    p.kind == 'stud' ||
    p.role == 'band' ||
    (!(p.slot == WeaponSlot.grip && p.role.isEmpty) &&
        p.kind != 'faces' &&
        _extent(m, i) < 0.035);

double _extent(WeaponModel m, int piece) {
  final pos = m.mesh.positions, idx = m.mesh.indices;
  var x0 = double.infinity, y0 = x0, z0 = x0;
  var x1 = -double.infinity, y1 = x1, z1 = x1;
  for (var t = 0; t < m.triangleCount; t++) {
    if (m.trianglePieces[t] != piece) continue;
    for (var k = 0; k < 3; k++) {
      final v = idx[t * 3 + k] * 3;
      x0 = math.min(x0, pos[v]);
      x1 = math.max(x1, pos[v]);
      y0 = math.min(y0, pos[v + 1]);
      y1 = math.max(y1, pos[v + 1]);
      z0 = math.min(z0, pos[v + 2]);
      z1 = math.max(z1, pos[v + 2]);
    }
  }
  return math.sqrt(
    (x1 - x0) * (x1 - x0) + (y1 - y0) * (y1 - y0) + (z1 - z0) * (z1 - z0),
  );
}

String _pieceLabel(WeaponDesign d, WeaponPiece p) {
  final slot = p.slot;
  if (slot == null) return 'strap';
  final part = slot == WeaponSlot.extras ? p.role : d.partAt(slot)?.id;
  final role = slot == WeaponSlot.extras ? '' : p.role;
  return [slot.name, part, if (role.isNotEmpty) role, p.kind].join(' ');
}

/// One frame measured: the engine's picture and the true one, as piece
/// numbers (-1: background).
class FitFrame {
  FitFrame._(
    this.size,
    WeaponModel model,
    List<DrawnTriangle> order,
    Node node,
    Uint8List? clear,
  ) : shown = Int32List(size * size)..fillRange(0, size * size, -1),
      truth = Int32List(size * size)..fillRange(0, size * size, -1) {
    final n = size * size;
    final shownZ = Float64List(n),
        trueZ = Float64List(n)..fillRange(0, n, -double.infinity);
    final tp = model.trianglePieces;
    for (final t in order) {
      if (!identical(t.node, node)) continue;
      if (clear != null && clear[t.triangle] == 1) continue;
      _raster(t, tp[t.triangle], shownZ, trueZ);
    }
    for (var i = 0; i < n; i++) {
      final a = truth[i];
      if (a < 0) continue;
      pixels++;
      truePx[a] = (truePx[a] ?? 0) + 1;
      final b = shown[i];
      shownPx[b] = (shownPx[b] ?? 0) + 1;
      // (Wrong only where what is drawn is clearly farther: coplanar
      // faces tie.)
      if (b != a && shownZ[i] < trueZ[i] - 0.0015) {
        wrong[(a, b)] = (wrong[(a, b)] ?? 0) + 1;
        wrongAt.add(i);
      }
    }
    holes = _holes();
  }

  final int size;

  /// The piece drawn at each pixel by the engine, and the nearest.
  final Int32List shown, truth;

  /// Pixels of the weapon; of each piece, true and as drawn.
  int pixels = 0;
  final truePx = <int, int>{}, shownPx = <int, int>{};

  /// Wrong pixels by (true piece, drawn piece), and where.
  final wrong = <(int, int), int>{};
  final wrongAt = <int>[];

  /// Thin gaps of background the weapon closes round, and where.
  int holes = 0;
  final holeAt = <int>[];

  void _raster(DrawnTriangle t, int piece, Float64List sz, Float64List tz) {
    final xy = t.xy, z = t.z;
    final ax = xy[0], ay = xy[1], bx = xy[2], by = xy[3], cx = xy[4];
    final cy = xy[5];
    final area = (bx - ax) * (cy - ay) - (cx - ax) * (by - ay);
    if (area.abs() < 1e-9) return;
    final x0 = math.max(0, math.min(ax, math.min(bx, cx)).floor());
    final x1 = math.min(size - 1, math.max(ax, math.max(bx, cx)).ceil());
    final y0 = math.max(0, math.min(ay, math.min(by, cy)).floor());
    final y1 = math.min(size - 1, math.max(ay, math.max(by, cy)).ceil());
    final iza = 1 / z[0], izb = 1 / z[1], izc = 1 / z[2];
    for (var y = y0; y <= y1; y++) {
      final py = y + 0.5;
      for (var x = x0; x <= x1; x++) {
        final px = x + 0.5;
        final w0 = ((bx - px) * (cy - py) - (cx - px) * (by - py)) / area;
        final w1 = ((cx - px) * (ay - py) - (ax - px) * (cy - py)) / area;
        final w2 = 1 - w0 - w1;
        if (w0 < -1e-9 || w1 < -1e-9 || w2 < -1e-9) continue;
        final zz = 1 / (w0 * iza + w1 * izb + w2 * izc);
        final i = y * size + x;
        shown[i] = piece;
        sz[i] = zz;
        if (zz > tz[i]) {
          tz[i] = zz;
          truth[i] = piece;
        }
      }
    }
  }

  int _holes() {
    final n = size * size;
    final seen = Uint8List(n);
    final stack = <int>[];
    for (var i = 0; i < size; i++) {
      for (final p in [
        i,
        (size - 1) * size + i,
        i * size,
        i * size + size - 1,
      ]) {
        if (truth[p] < 0 && seen[p] == 0) {
          seen[p] = 1;
          stack.add(p);
        }
      }
    }
    while (stack.isNotEmpty) {
      final p = stack.removeLast();
      final x = p % size, y = p ~/ size;
      for (final (dx, dy) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
        final nx = x + dx, ny = y + dy;
        if (nx < 0 || ny < 0 || nx >= size || ny >= size) continue;
        final q = ny * size + nx;
        if (seen[q] == 0 && truth[q] < 0) {
          seen[q] = 1;
          stack.add(q);
        }
      }
    }
    // Each enclosed patch: a gap between parts is thin; an opening the
    // design has (a knuckle bow, a ring) has room inside it.
    var h = 0;
    for (var i = 0; i < n; i++) {
      if (truth[i] >= 0 || seen[i] != 0) continue;
      final patch = <int>[i];
      seen[i] = 2;
      for (var k = 0; k < patch.length; k++) {
        final p = patch[k];
        final x = p % size, y = p ~/ size;
        for (final (dx, dy) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
          final q = (y + dy) * size + x + dx;
          if (truth[q] < 0 && seen[q] == 0) {
            seen[q] = 2;
            patch.add(q);
          }
        }
      }
      bool roomy(int p) {
        final x = p % size, y = p ~/ size;
        for (var dy = -2; dy <= 2; dy++) {
          for (var dx = -2; dx <= 2; dx++) {
            final xx = x + dx, yy = y + dy;
            if (xx < 0 || yy < 0 || xx >= size || yy >= size) return false;
            if (truth[yy * size + xx] >= 0) return false;
          }
        }
        return true;
      }

      if (!patch.any(roomy)) {
        h += patch.length;
        holeAt.addAll(patch);
      }
    }
    return h;
  }
}

/// A built weapon's pieces as geometry: their corners and, for the
/// convex ones, their face planes.
class _Geo {
  _Geo(this.m) {
    final pos = m.mesh.positions, idx = m.mesh.indices;
    final np = m.pieces.length;
    final sets = [for (var i = 0; i < np; i++) <String, Vector3>{}];
    final planes = [for (var i = 0; i < np; i++) <(Vector3, double)>[]];
    tris = [for (var i = 0; i < np; i++) <List<Vector3>>[]];
    for (var t = 0; t < m.triangleCount; t++) {
      final p = m.trianglePieces[t];
      final c = [
        for (var k = 0; k < 3; k++)
          () {
            final v = idx[t * 3 + k] * 3;
            return Vector3(pos[v], pos[v + 1], pos[v + 2]);
          }(),
      ];
      tris[p].add(c);
      for (final v in c) {
        sets[p]['${v.x.toStringAsFixed(6)},${v.y.toStringAsFixed(6)},'
                '${v.z.toStringAsFixed(6)}'] =
            v;
      }
      final n = (c[1] - c[0]).cross(c[2] - c[0]);
      if (n.length > 1e-12) {
        n.normalize();
        planes[p].add((n, n.dot(c[0])));
      }
    }
    verts = [for (final s in sets) s.values.toList()];
    this.planes = planes;
    // (Closed: every edge shared by two faces; an open prism is no hull.
    // A face cut in slabs meets its neighbour along several shorter
    // edges: an edge with no twin is still closed if another face runs
    // along it, its middle on that face's edge.)
    String key(Vector3 v) =>
        '${v.x.toStringAsFixed(5)},${v.y.toStringAsFixed(5)},'
        '${v.z.toStringAsFixed(5)}';
    bool onEdgeOf(Vector3 p, List<Vector3> t) {
      for (var k = 0; k < 3; k++) {
        final a = t[k], d = t[(k + 1) % 3] - a;
        final l2 = d.length2;
        if (l2 < 1e-14) continue;
        final f = ((p - a).dot(d) / l2).clamp(0.0, 1.0);
        if ((a + d * f - p).length2 < 1e-12) return true;
      }
      return false;
    }

    final closed = [
      for (var i = 0; i < np; i++)
        () {
          final edges = <String, int>{};
          final mids = <String, (Vector3, List<Vector3>)>{};
          for (final t in tris[i]) {
            for (var k = 0; k < 3; k++) {
              final a = key(t[k]), b = key(t[(k + 1) % 3]);
              final e = a.compareTo(b) < 0 ? '$a|$b' : '$b|$a';
              edges[e] = (edges[e] ?? 0) + 1;
              mids[e] = ((t[k] + t[(k + 1) % 3])..scale(0.5), t);
            }
          }
          return edges.entries.every((e) {
            if (e.value >= 2) return true;
            final (mid, own) = mids[e.key]!;
            return tris[i].any((t) => !identical(t, own) && onEdgeOf(mid, t));
          });
        }(),
    ];
    convex = [
      for (var i = 0; i < np; i++)
        closed[i] &&
            planes[i].length >= 4 &&
            verts[i].every(
              (v) => planes[i].every((pl) => pl.$1.dot(v) - pl.$2 < 1e-5),
            ),
    ];
  }

  final WeaponModel m;
  late final List<List<Vector3>> verts;
  late final List<List<List<Vector3>>> tris;
  late final List<List<(Vector3, double)>> planes;
  late final List<bool> convex;

  List<int> slotPieces(WeaponSlot s) => [
    for (var i = 0; i < m.pieces.length; i++)
      if (m.pieces[i].slot == s) i,
  ];

  /// How deep [v] is inside convex piece [i] (negative: outside).
  double depthIn(Vector3 v, int i) {
    var d = double.infinity;
    for (final (n, w) in planes[i]) {
      d = math.min(d, w - n.dot(v));
    }
    return d;
  }

  bool insideAny(Vector3 v, List<int> pieces, double tol) =>
      pieces.any((i) => convex[i] && depthIn(v, i) > -tol);

  /// How far the farthest corner of [i] stands out of [others].
  double standOut(int i, List<int> others) {
    var best = 0.0;
    for (final v in verts[i]) {
      var d = double.infinity;
      for (final j in others) {
        if (!convex[j]) continue;
        d = math.min(d, math.max(0.0, -depthIn(v, j)));
      }
      best = math.max(best, d);
    }
    return best;
  }

  /// The nearest a corner of [v] comes to the surface of [pieces].
  double distTo(Vector3 v, List<int> pieces) {
    var best = double.infinity;
    for (final j in pieces) {
      for (final t in tris[j]) {
        best = math.min(best, _pointTri(v, t[0], t[1], t[2]));
      }
    }
    return best;
  }

  /// The gap between pieces [a] and [b]: 0 where they touch or one
  /// pokes into the other.
  double gap(List<int> a, List<int> b) {
    if (crosses(a, b) || crosses(b, a)) return 0;
    var best = double.infinity;
    for (final i in a) {
      for (final v in verts[i]) {
        if (insideAny(v, b, 0.0002)) return 0;
        best = math.min(best, distTo(v, b));
      }
    }
    for (final j in b) {
      for (final v in verts[j]) {
        if (insideAny(v, a, 0.0002)) return 0;
        best = math.min(best, distTo(v, a));
      }
    }
    return best;
  }

  /// Whether an edge of a face of [a] passes through a face of [b].
  bool crosses(List<int> a, List<int> b) {
    for (final i in a) {
      for (final t in tris[i]) {
        for (var k = 0; k < 3; k++) {
          final p = t[k], q = t[(k + 1) % 3];
          for (final j in b) {
            for (final u in tris[j]) {
              if (_segTri(p, q, u[0], u[1], u[2])) return true;
            }
          }
        }
      }
    }
    return false;
  }

  /// A stud's four base corners (all but its tip, the corner every face
  /// shares).
  List<Vector3> studBase(int i) {
    final count = <String, int>{};
    final at = <String, Vector3>{};
    for (final t in tris[i]) {
      for (final v in t) {
        final k =
            '${v.x.toStringAsFixed(6)},${v.y.toStringAsFixed(6)},'
            '${v.z.toStringAsFixed(6)}';
        count[k] = (count[k] ?? 0) + 1;
        at[k] = v;
      }
    }
    final most = count.values.fold(0, math.max);
    return [
      for (final e in count.entries)
        if (e.value < most) at[e.key]!,
    ];
  }
}

/// Whether the segment p-q passes through the triangle a, b, c.
bool _segTri(Vector3 p, Vector3 q, Vector3 a, Vector3 b, Vector3 c) {
  final n = (b - a).cross(c - a);
  final dp = n.dot(p - a), dq = n.dot(q - a);
  if (dp * dq > 0 || dp == dq) return false;
  final x = p + (q - p) * (dp / (dp - dq));
  bool side(Vector3 u, Vector3 v) => (v - u).cross(x - u).dot(n) >= 0;
  return side(a, b) && side(b, c) && side(c, a);
}

double _pointTri(Vector3 p, Vector3 a, Vector3 b, Vector3 c) {
  // (Ericson, closest point on a triangle.)
  final ab = b - a, ac = c - a, ap = p - a;
  final d1 = ab.dot(ap), d2 = ac.dot(ap);
  if (d1 <= 0 && d2 <= 0) return ap.length;
  final bp = p - b;
  final d3 = ab.dot(bp), d4 = ac.dot(bp);
  if (d3 >= 0 && d4 <= d3) return bp.length;
  final vc = d1 * d4 - d3 * d2;
  if (vc <= 0 && d1 >= 0 && d3 <= 0) {
    final v = d1 / (d1 - d3);
    return (p - (a + ab * v)).length;
  }
  final cp = p - c;
  final d5 = ab.dot(cp), d6 = ac.dot(cp);
  if (d6 >= 0 && d5 <= d6) return cp.length;
  final vb = d5 * d2 - d1 * d6;
  if (vb <= 0 && d2 >= 0 && d6 <= 0) {
    final w = d2 / (d2 - d6);
    return (p - (a + ac * w)).length;
  }
  final va = d3 * d6 - d5 * d4;
  if (va <= 0 && (d4 - d3) >= 0 && (d5 - d6) >= 0) {
    final w = (d4 - d3) / ((d4 - d3) + (d5 - d6));
    return (p - (b + (c - b) * w)).length;
  }
  final denom = 1 / (va + vb + vc);
  final v = vb * denom, w = vc * denom;
  return (p - (a + ab * v + ac * w)).length;
}

// ---- the report

/// The parts a piece name blames ("guard flaredGem").
String _partOf(String label) => label.split(' ').take(2).join(' ');

/// A summary in Markdown: totals, the worst cases, and the parts and
/// part pairs most often at fault.
String fitSummary(List<FitResult> results, {int top = 40}) {
  final sorted = [...results]..sort((a, b) => b.score.compareTo(a.score));
  final s = StringBuffer()
    ..writeln('# Weapon fit check')
    ..writeln()
    ..writeln(
      '${results.length} weapons, '
      '${results.fold(0, (a, r) => a + r.frames)} frames.',
    )
    ..writeln();
  int sum(int Function(FitResult r) f) => results.fold(0, (a, r) => a + f(r));
  final px = sum((r) => r.pixels);
  final wrong = sum((r) => r.wrongTotal);
  s
    ..writeln('| measure | total | weapons with any |')
    ..writeln('|---|---|---|')
    ..writeln(
      '| wrong pixels (drawn over something nearer) | $wrong '
      '(${(wrong * 100 / math.max(1, px)).toStringAsFixed(2)}% of weapon '
      'pixels) | ${results.where((r) => r.wrongTotal > 0).length} |',
    )
    ..writeln(
      '| vanishing small pieces (piece-frames) | '
      '${sum((r) => r.vanish.values.fold(0, (a, b) => a + b))} | '
      '${results.where((r) => r.vanish.isNotEmpty).length} |',
    )
    ..writeln(
      '| flicker (wrong overlaps coming and going) | '
      '${sum((r) => r.flickerTotal)} | '
      '${results.where((r) => r.flickerTotal > 0).length} |',
    )
    ..writeln(
      '| holes (most background pixels inside, per weapon) | '
      '${sum((r) => r.holes)} | ${results.where((r) => r.holes > 0).length} |',
    )
    ..writeln(
      '| mesh problems | ${sum((r) => r.mesh.length)} | '
      '${results.where((r) => r.mesh.isNotEmpty).length} |',
    )
    ..writeln();

  void table(String title, Map<String, num> m, {int n = 25}) {
    final e = m.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    s
      ..writeln('## $title')
      ..writeln()
      ..writeln('| | count |')
      ..writeln('|---|---|');
    for (final x in e.take(n)) {
      s.writeln('| ${x.key} | ${x.value.round()} |');
    }
    s.writeln();
  }

  final pairWrong = <String, int>{}, partWrong = <String, int>{};
  final vanish = <String, int>{}, flicker = <String, int>{};
  final mesh = <String, int>{};
  for (final r in results) {
    for (final e in r.wrong.entries) {
      pairWrong[e.key] = (pairWrong[e.key] ?? 0) + e.value;
      final [a, b] = e.key.split(' under ');
      final pk = '${_partOf(a)} / ${_partOf(b)}';
      partWrong[pk] = (partWrong[pk] ?? 0) + e.value;
    }
    for (final e in r.vanish.entries) {
      vanish[e.key] = (vanish[e.key] ?? 0) + e.value;
    }
    for (final e in r.flicker.entries) {
      flicker[e.key] = (flicker[e.key] ?? 0) + e.value;
    }
    for (final m in r.mesh) {
      // (Numbers dropped: the kind of problem and the part.)
      final k = m.replaceAll(RegExp(r'[0-9.]+ mm|\(.*\)'), '').trim();
      mesh[k] = (mesh[k] ?? 0) + 1;
    }
  }
  table('Wrong pixels by part pair (true / drawn over it)', partWrong);
  table('Wrong pixels by piece pair', pairWrong);
  table('Vanishing small pieces (frames)', vanish);
  table('Flicker by piece pair (toggles)', flicker);
  table('Mesh problems (weapons)', mesh, n: 40);
  s
    ..writeln('## Worst weapons')
    ..writeln()
    ..writeln(
      '| weapon | score | wrong px/frame | worst frame | vanish | flicker '
      '| holes | mesh |',
    )
    ..writeln('|---|---|---|---|---|---|---|---|');
  for (final r in sorted.take(top)) {
    s.writeln(
      '| ${r.fit.label} | ${r.score.round()} | '
      '${(r.wrongTotal / math.max(1, r.frames)).toStringAsFixed(1)} | '
      '${r.worstWrong} (${r.worstFrame}) | '
      '${r.vanish.values.fold(0, (a, b) => a + b)} | ${r.flickerTotal} | '
      '${r.holes} | ${r.mesh.join('; ')} |',
    );
  }
  return s.toString();
}

// ---- rules over the options

/// The faces' area of the pieces [mine] picks.
double _area(WeaponModel m, bool Function(WeaponPiece p) mine) {
  final pos = m.mesh.positions, idx = m.mesh.indices;
  var a = 0.0;
  Vector3 at(int i) => Vector3(pos[i * 3], pos[i * 3 + 1], pos[i * 3 + 2]);
  for (var t = 0; t < m.triangleCount; t++) {
    if (!mine(m.pieces[m.trianglePieces[t]])) continue;
    final p0 = at(idx[t * 3]), p1 = at(idx[t * 3 + 1]), p2 = at(idx[t * 3 + 2]);
    a += (p1 - p0).cross(p2 - p0).length / 2;
  }
  return a;
}

/// A plain design with [part] in its slot.
WeaponDesign _withPart(WeaponPart part, [Map<String, double> opts = const {}]) {
  final kind = part.slot.kind;
  if (kind == WeaponKind.gun) {
    return const WeaponDesign('pistol')
        .withPart(part)
        .copyWith(options: opts)
        .normalized;
  }
  final sword = kind == WeaponKind.sword, stick = kind == WeaponKind.stick;
  final parts = sword
      ? {'blade': 'long', 'guard': 'cross', 'grip': 'banded', 'pommel': 'ball'}
      : stick
      ? {
          'stickHandle': 'crook',
          'shaft': 'plain',
          'stickTip': 'rubber',
          'stickCharm': 'none',
        }
      : {
          'shape': 'disc',
          'face': 'quarters',
          'rim': 'metal',
          'boss': 'dome',
          'extras': '',
        };
  parts[part.slot.name] = part.id;
  return WeaponDesign(
    sword
        ? 'shortSword'
        : stick
        ? 'crookStick'
        : 'roundShield',
    '',
    '',
    parts,
    opts,
  ).normalized;
}

/// Rules every part's options keep, each broken one a line:
///
/// * a size option (a width, length, size, thickness, height) makes its
///   part bigger at its top end than at its bottom end;
/// * a material recolours its own part only: every other part's faces
///   stay as they were, and a painted picture stays painted;
/// * a see-through part shows what is behind it from the back too (no
///   solid face of another part lying right behind it).
List<String> weaponOptionProblems() {
  final out = <String>[];
  final checker = WeaponChecker(size: 160);
  for (final slot in WeaponSlot.values) {
    // (The vape wands' parts have no rules here yet.)
    if (slot.kind == WeaponKind.vape) continue;
    // (Nor the paintbrushes': test/brush_test.dart checks that their size
    // options make their parts bigger.)
    if (slot.kind == WeaponKind.brush) continue;
    for (final part in weaponPartsOf(slot)) {
      bool mine(WeaponPiece p) =>
          p.slot == slot && (slot != WeaponSlot.extras || p.role == part.id);
      // (A shape's size reaches its rim and face too.)
      bool body(WeaponPiece p) =>
          mine(p) ||
          (slot == WeaponSlot.shape &&
              (p.slot == WeaponSlot.rim || p.slot == WeaponSlot.face));
      for (final o in part.options) {
        if (o.material) {
          out.addAll(_materialProblems(checker, part, o, mine));
          continue;
        }
        if (o.isChoice || o.unit == WeaponUnit.count) continue;
        if (o.id == 'curve' || o.id == 'depth') continue;
        final key = '${slot.name}.${o.id}';
        final lo = buildWeaponModel(_withPart(part, {key: o.min}))!;
        final hi = buildWeaponModel(_withPart(part, {key: o.max}))!;
        final a0 = _area(lo, body), a1 = _area(hi, body);
        if (a1 <= a0 * 1.001) {
          out.add(
            '${slot.name} ${part.id}: "${o.label}" at ${o.format(o.max)} is '
            'not bigger than at ${o.format(o.min)} '
            '(area ${(a1 * 1e4).toStringAsFixed(1)} vs '
            '${(a0 * 1e4).toStringAsFixed(1)} cm2)',
          );
        }
      }
    }
  }
  return out;
}

List<String> _materialProblems(
  WeaponChecker checker,
  WeaponPart part,
  WeaponOption o,
  bool Function(WeaponPiece p) mine,
) {
  final out = <String>[];
  final slot = part.slot;
  final key = '${slot.name}.${o.id}';
  final made = buildWeaponModel(_withPart(part))!;
  // Each other slot's faces as the (u, v) of their corners: what they
  // show.
  Map<String, List<String>> looks(WeaponModel m) {
    final res = <String, List<String>>{};
    final uv = m.mesh.uvs, idx = m.mesh.indices;
    for (var t = 0; t < m.triangleCount; t++) {
      final p = m.pieces[m.trianglePieces[t]];
      if (mine(p)) continue;
      final k =
          '${p.slot?.name ?? 'strap'}${p.role.isEmpty ? '' : '.'}'
          '${p.role}';
      (res[k] ??= []).add(
        [
          for (var c = 0; c < 3; c++)
            '${uv[idx[t * 3 + c] * 2].toStringAsFixed(3)}:'
                '${uv[idx[t * 3 + c] * 2 + 1].toStringAsFixed(3)}',
        ].join(' '),
      );
    }
    for (final l in res.values) {
      l.sort();
    }
    return res;
  }

  int painted(WeaponModel m) {
    var n = 0;
    final uv = m.mesh.uvs, idx = m.mesh.indices;
    for (var t = 0; t < m.triangleCount; t++) {
      if (!mine(m.pieces[m.trianglePieces[t]])) continue;
      if (uv[idx[t * 3] * 2] >= 0.5) n++;
    }
    return n;
  }

  int pictureColours(WeaponModel m) {
    final s = <int>{};
    for (var y = 0; y < WeaponModel.pageH; y++) {
      for (var x = WeaponModel.pageW ~/ 2; x < WeaponModel.pageW; x++) {
        s.add(m.page[y * WeaponModel.pageW + x]);
      }
    }
    return s.length;
  }

  final base = looks(made);
  final paintedMade = painted(made), colsMade = pictureColours(made);
  final labels = o.labels;
  for (var c = 1; c < labels.length; c++) {
    final m = buildWeaponModel(_withPart(part, {key: c.toDouble()}))!;
    final what = '${slot.name} ${part.id} "${o.label}" = ${labels[c]}';
    final now = looks(m);
    // (A see-through shield body is all see-through, its face and the
    // back under its rim too, and shows no picture: that is its look.)
    if (slot == WeaponSlot.shape &&
        c >= weaponMaterials.length + o.extra.length) {
      continue;
    }
    for (final e in base.entries) {
      final l = now[e.key];
      if (l == null || l.length != e.value.length) {
        out.add('$what changes ${e.key} (faces)');
        continue;
      }
      for (var i = 0; i < l.length; i++) {
        if (l[i] != e.value[i]) {
          out.add('$what changes ${e.key}');
          break;
        }
      }
    }
    if (paintedMade > 0 && painted(m) < paintedMade) {
      out.add('$what wipes the painted picture ($paintedMade faces)');
    } else if (colsMade > 2 && pictureColours(m) <= 2) {
      out.add('$what paints the picture flat');
    }
    if (c >= weaponMaterials.length + o.extra.length) {
      final backed = _clearBacked(checker, m, mine);
      if (backed > 0.25) {
        out.add(
          '$what: covered by a solid face from one side '
          '(${(backed * 100).round()}% of it)',
        );
      }
    }
  }
  return out;
}

/// How much of the see-through part ([mine]) a solid face of another
/// part covers from right in front of it (within 8 mm: a backing that
/// hides it from behind), seen from the front, the back and the side:
/// 0 to 1.
double _clearBacked(
  WeaponChecker checker,
  WeaponModel m,
  bool Function(WeaponPiece p) mine,
) {
  final clear = Uint8List(m.triangleCount);
  for (final (start, count, _) in m.clear) {
    for (var t = start; t < start + count; t++) {
      clear[t] = 1;
    }
  }
  var seen = 0, backed = 0;
  final s = checker.size;
  for (final yaw in [0.0, math.pi, math.pi / 2]) {
    final (scene, cam, node) = checker.sceneFor(
      m,
      FitView(yaw, -0.1, Quaternion.identity()),
    );
    final rec = ui.PictureRecorder();
    checker._r.draw(
      ui.Canvas(rec),
      s.toDouble(),
      s.toDouble(),
      scene,
      cam,
      checker.options.copyWith(fog: false),
    );
    rec.endRecording().dispose();
    final cz = Float64List(s * s)..fillRange(0, s * s, double.nan);
    final oz = <List<double>>[for (var i = 0; i < s * s; i++) []];
    for (final t in checker._r.lastOrder) {
      if (!identical(t.node, node)) continue;
      final isClear = clear[t.triangle] == 1;
      final p = m.pieces[m.trianglePieces[t.triangle]];
      if (isClear && !mine(p)) continue;
      _eachPixel(t, s, (i, z) {
        if (isClear) {
          if (cz[i].isNaN || z > cz[i]) cz[i] = z;
        } else if (!mine(p)) {
          oz[i].add(z);
        }
      });
    }
    for (var i = 0; i < s * s; i++) {
      if (cz[i].isNaN) continue;
      seen++;
      if (oz[i].any((z) => z > cz[i] && z - cz[i] < 0.008)) backed++;
    }
  }
  return seen == 0 ? 0 : backed / seen;
}

void _eachPixel(DrawnTriangle t, int size, void Function(int i, double z) f) {
  final xy = t.xy, z = t.z;
  final ax = xy[0], ay = xy[1], bx = xy[2], by = xy[3], cx = xy[4];
  final cy = xy[5];
  final area = (bx - ax) * (cy - ay) - (cx - ax) * (by - ay);
  if (area.abs() < 1e-9) return;
  final x0 = math.max(0, math.min(ax, math.min(bx, cx)).floor());
  final x1 = math.min(size - 1, math.max(ax, math.max(bx, cx)).ceil());
  final y0 = math.max(0, math.min(ay, math.min(by, cy)).floor());
  final y1 = math.min(size - 1, math.max(ay, math.max(by, cy)).ceil());
  final iza = 1 / z[0], izb = 1 / z[1], izc = 1 / z[2];
  for (var y = y0; y <= y1; y++) {
    final py = y + 0.5;
    for (var x = x0; x <= x1; x++) {
      final px = x + 0.5;
      final w0 = ((bx - px) * (cy - py) - (cx - px) * (by - py)) / area;
      final w1 = ((cx - px) * (ay - py) - (ax - px) * (cy - py)) / area;
      final w2 = 1 - w0 - w1;
      if (w0 < -1e-9 || w1 < -1e-9 || w2 < -1e-9) continue;
      f(y * size + x, 1 / (w0 * iza + w1 * izb + w2 * izc));
    }
  }
}

// ---- the junctions, close up

/// The cases the junction check looks at: every sword design as made,
/// every blade on several guards (the grips and pommels turning about),
/// every guard on several blades, every grip on a jewelled guard, every
/// pommel; every shield design, and every shape with the jewel boss and
/// with the eyes.
List<FitCase> weaponJunctionCases() {
  final blades = weaponPartsOf(WeaponSlot.blade);
  final guards = weaponPartsOf(WeaponSlot.guard);
  final grips = weaponPartsOf(WeaponSlot.grip);
  final pommels = weaponPartsOf(WeaponSlot.pommel);
  FitCase mix(int bl, int gu, int gr, int po) {
    final parts = {
      'blade': blades[bl % blades.length].id,
      'guard': guards[gu % guards.length].id,
      'grip': grips[gr % grips.length].id,
      'pommel': pommels[po % pommels.length].id,
    };
    return FitCase(
      [for (final v in parts.values) v].join('/'),
      WeaponDesign('shortSword', '', '', parts).normalized,
    );
  }

  return [
    for (final t in weaponTypesOf(WeaponKind.sword))
      FitCase(t.id, WeaponDesign(t.id)),
    for (var i = 0; i < blades.length; i++)
      for (final k in const [0, 7, 15]) mix(i, i + k, i * 3 + k, i + k * 2),
    for (var j = 0; j < guards.length; j++)
      for (final k in const [3, 11]) mix(j + k, j, j * 5 + k, j * 2 + k),
    for (var g = 0; g < grips.length; g++)
      mix(g * 2, guards.indexWhere((p) => p.id == 'wings'), g, g),
    for (var p = 0; p < pommels.length; p++) mix(p * 5, p * 3, p * 2, p),
    for (final t in weaponTypesOf(WeaponKind.shield))
      FitCase(t.id, WeaponDesign(t.id)),
    for (final sh in weaponPartsOf(WeaponSlot.shape))
      for (final (boss, extras) in const [('jewel', ''), ('none', 'eyes')])
        FitCase(
          '${sh.id}/$boss${extras.isEmpty ? '' : '+$extras'}',
          WeaponDesign('roundShield', '', '', {
            'shape': sh.id,
            'boss': boss,
            'extras': extras,
          }).normalized,
        ),
  ];
}

/// The views of a junction: a slow tumble, uneven, as a held sword
/// moves (turned all the way round, tipped from well above to well
/// below, rolled to either side), each step small, so a piece coming and
/// going between steps shows; then views scattered at random over all of
/// that. Each [FitView]'s turn rolls the sword.
Map<String, List<FitView>> junctionSequences({bool dense = false}) {
  final k = dense ? 2 : 1;
  FitView at(double yaw, double pitch, double roll) =>
      FitView(yaw, pitch, Quaternion.axisAngle(Vector3(0, 0, 1), roll));
  final rnd = math.Random(73);
  return {
    'tumble': [
      for (var i = 0; i < 120 * k; i++)
        () {
          final t = i / k;
          return at(
            0.4 + t * 0.075 + 0.25 * math.sin(t * 0.21),
            1.2 * math.sin(t * 0.047 + 0.3),
            0.9 * math.sin(t * 0.063 + 1.1),
          );
        }(),
    ],
    'scatter': [
      for (var i = 0; i < 48 * k; i++)
        at(
          rnd.nextDouble() * 2 * math.pi,
          (rnd.nextDouble() * 2 - 1) * 1.35,
          (rnd.nextDouble() * 2 - 1) * 1.2,
        ),
    ],
  };
}

/// What the junction check found for one [FitCase], over every spot it
/// looks at (a sword's guard junction; any jewel or collar on a blade,
/// like a fork's throat, or on a pommel; a shield's jewels).
class JunctionResult {
  JunctionResult(this.fit, this.spots);
  final FitCase fit;

  /// Where it looked (on the weapon as built), and what is there.
  final List<(Vector3, String)> spots;

  int frames = 0, pixels = 0;

  /// Wrong pixels (a piece drawn over a nearer one), by pair, all told
  /// and in the worst frame.
  final wrong = <String, int>{};
  int wrongTotal = 0, worstWrong = 0;
  String worstFrame = '';

  /// Frames a jewel in view was drawn less than [_gemKept] of (half lost,
  /// as the eye sees it), by jewel.
  final gemLost = <String, int>{};

  /// Small pieces drawn over all but a quarter of (lost), by piece.
  final vanish = <String, int>{};

  /// A wrong overlap coming or going between two steps of the tumble.
  final flicker = <String, int>{};
  int flickerTotal = 0;

  int get gemLostTotal => gemLost.values.fold(0, (a, b) => a + b);
  int get vanishTotal => vanish.values.fold(0, (a, b) => a + b);

  double get score =>
      wrongTotal / math.max(1, frames) +
      gemLostTotal * 4 +
      vanishTotal * 4 +
      flickerTotal * 2;
}

/// How much of a jewel must be drawn where it is in view.
const _gemKept = 0.7;

extension JunctionCheck on WeaponChecker {
  /// Where [model]'s junctions are: a sword's guard (where it meets the
  /// grip and the blade), then each jewel or collar of its blade's own (a
  /// fork's throat jewel, its ferrule) and each jewel of its pommel; a
  /// shield's jewels. Each a little apart from the others.
  List<(Vector3, String)> junctionSpots(WeaponModel model) {
    final sword = model.type.kind == WeaponKind.sword;
    final out = <(Vector3, String)>[
      if (sword) (Vector3(0, 0, swordGuardZ), 'guard'),
    ];
    final pos = model.mesh.positions, idx = model.mesh.indices;
    final lo = <int, Vector3>{}, hi = <int, Vector3>{};
    for (var t = 0; t < model.triangleCount; t++) {
      final pi = model.trianglePieces[t];
      final p = model.pieces[pi];
      final want = sword
          ? (p.slot == WeaponSlot.blade &&
                    (p.kind == 'jewel' || p.kind == 'rod')) ||
                (p.slot == WeaponSlot.pommel && p.kind == 'jewel')
          : p.kind == 'jewel' || (p.slot == WeaponSlot.boss);
      if (!want) continue;
      for (var k = 0; k < 3; k++) {
        final v = idx[t * 3 + k] * 3;
        final q = Vector3(pos[v], pos[v + 1], pos[v + 2]);
        final a = lo.putIfAbsent(pi, q.clone), b = hi.putIfAbsent(pi, q.clone);
        Vector3.min(a, q, a);
        Vector3.max(b, q, b);
      }
    }
    for (final pi in lo.keys) {
      final c = (lo[pi]! + hi[pi]!)..scale(0.5);
      if (out.any((s) => (s.$1 - c).length < 0.06)) continue;
      out.add((c, '${model.pieces[pi]}'));
    }
    return out;
  }

  /// The scene for [v] of [model] close up on the spot [at] (on the
  /// weapon as built; in the middle of the picture, [span] across).
  (Scene, Camera, Node) junctionScene(
    WeaponModel model,
    FitView v,
    Vector3 at, {
    Node? node,
    int sky = 0xFF000000,
    double span = 0.11,
  }) {
    final n =
        node ??
        Node(name: 'weapon', mesh: model.mesh, material: Surface(lit: false));
    // A sword stands on its pommel, a shield faces the camera at yaw 0
    // (as [sceneFor] has them).
    final base = model.type.kind == WeaponKind.sword
        ? Quaternion.axisAngle(Vector3(1, 0, 0), -math.pi / 2)
        : Quaternion.axisAngle(Vector3(0, 1, 0), math.pi / 2);
    n.rotation = v.turn * base;
    // (The node turns a point the other way from Quaternion.rotated.)
    n.position = -n.rotation.conjugated().rotated(at);
    final scene = Scene(sky: sky, fogNear: 50, fogFar: 90)..root.add(n);
    const fov = 30.0;
    final dist = span / 2 / math.tan(fov / 2 * math.pi / 180);
    final cam = Camera(yaw: v.yaw, pitch: v.pitch, fov: fov, near: 0.01);
    cam.position = -cam.forward * dist;
    return (scene, cam, n);
  }

  /// How wide the view of a spot is: a sword's guard close; anything
  /// else (a broad fork's throat, a shield's boss) wider.
  static double spanOf(WeaponModel model, int spot) =>
      spot == 0 && model.type.kind == WeaponKind.sword ? 0.11 : 0.2;

  /// One close-up frame.
  FitFrame junctionFrame(
    WeaponModel model,
    FitView v,
    Vector3 at,
    double span, [
    Uint8List? clear,
  ]) {
    final (scene, cam, node) = junctionScene(model, v, at, span: span);
    final rec = ui.PictureRecorder();
    _r.draw(
      ui.Canvas(rec),
      size.toDouble(),
      size.toDouble(),
      scene,
      cam,
      options.copyWith(fog: false),
    );
    rec.endRecording().dispose();
    return FitFrame._(size, model, _r.lastOrder, node, clear);
  }

  /// Measures [c]'s junctions over [junctionSequences].
  JunctionResult checkJunction(FitCase c, {bool dense = false}) {
    final model = buildWeaponModel(c.design)!;
    final labels = [for (final p in model.pieces) _pieceLabel(c.design, p)];
    final spots = junctionSpots(model);
    final res = JunctionResult(c, spots);
    final clear = Uint8List(model.triangleCount);
    for (final (start, count, _) in model.clear) {
      for (var t = start; t < start + count; t++) {
        clear[t] = 1;
      }
    }
    for (final (si, (at, _)) in spots.indexed) {
      for (final MapEntry(key: name, value: seq) in junctionSequences(
        dense: dense,
      ).entries) {
        Map<String, int>? before;
        for (final (i, v) in seq.indexed) {
          final f = junctionFrame(model, v, at, spanOf(model, si), clear);
          res.frames++;
          res.pixels += f.pixels;
          final pairs = <String, int>{};
          var wrong = 0;
          for (final e in f.wrong.entries) {
            final (a, b) = e.key;
            if (a == b) continue;
            final k = '${labels[a]} under ${labels[b]}';
            pairs[k] = (pairs[k] ?? 0) + e.value;
            wrong += e.value;
          }
          for (final e in pairs.entries) {
            res.wrong[e.key] = (res.wrong[e.key] ?? 0) + e.value;
          }
          res.wrongTotal += wrong;
          if (wrong > res.worstWrong) {
            res.worstWrong = wrong;
            res.worstFrame = '$si $name $i';
          }
          for (final e in f.truePx.entries) {
            final p = model.pieces[e.key];
            final shown = f.shownPx[e.key] ?? 0;
            if (p.kind == 'jewel' &&
                e.value >= 8 &&
                shown < e.value * _gemKept) {
              res.gemLost[labels[e.key]] =
                  (res.gemLost[labels[e.key]] ?? 0) + 1;
            }
            if (_small(model, e.key, p) &&
                e.value >= 4 &&
                shown * 4 <= e.value) {
              res.vanish[labels[e.key]] = (res.vanish[labels[e.key]] ?? 0) + 1;
            }
          }
          if (before != null) {
            for (final k in {...before.keys, ...pairs.keys}) {
              if (((before[k] ?? 0) >= 3) != ((pairs[k] ?? 0) >= 3)) {
                res.flicker[k] = (res.flicker[k] ?? 0) + 1;
                res.flickerTotal++;
              }
            }
          }
          // (Only the tumble's steps are small.)
          before = name == 'tumble' ? pairs : null;
        }
      }
    }
    return res;
  }

  /// The frame [JunctionResult.worstFrame] names ("spot sequence i"):
  /// the spot, its span and the view.
  (Vector3, double, FitView) junctionViewOf(
    WeaponModel model,
    JunctionResult r,
    String frame,
  ) {
    final [s, name, i] = frame.split(' ');
    final si = int.parse(s);
    return (
      r.spots[si].$1,
      spanOf(model, si),
      junctionSequences()[name]![int.parse(i)],
    );
  }
}
