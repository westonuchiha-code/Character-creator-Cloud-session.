/// The shell cuts (shell_cuts.dart), built: the body as built is cut by
/// its own lines (bodies/shell_lines.dart: the belt, the windscreen's
/// plane, the back glass) and closed again where the cut opens it, so
/// one cut serves all nine bodies, the Hot Hatch's own build too.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

import '../bodies/shell_lines.dart';
import '../geometry.dart';
import '../model.dart';
import '../mounts.dart';
import '../paint/page.dart';
import 'kit_build.dart' show KitSkin;
import 'shell_cuts.dart';

final _up = Vector3(0, 1, 0), _aft = Vector3(-1, 0, 0);
final _trim = Fitted(Atlas.trim), _jamb = Fitted(Atlas.jamb);
final _dark = Fitted(Atlas.dark, density: 40);

/// [p] with what of it [cut] finds outside (above 0, at its points in
/// car space) cut away; the edges it crosses are cut where [cut] is 0
/// along them (null: nothing of it is left).
CarPiece? clipPieceBy(
  CarPiece p,
  double Function(double x, double y, double z) cut,
) {
  final m = p.mesh;
  if (m.vertexCount == 0) return p;
  final o = p.position;
  final pos = <double>[...m.positions], nor = <double>[...m.normals];
  final uv = <double>[...m.uvs];
  final col = m.colors == null ? null : <int>[...m.colors!];
  final so = m.sortOffsets;
  final f = <double>[
    for (var i = 0; i < m.vertexCount; i++)
      cut(pos[i * 3] + o.x, pos[i * 3 + 1] + o.y, pos[i * 3 + 2] + o.z),
  ];
  if (f.every((v) => v <= 0)) return p;
  if (f.every((v) => v > 0)) return null;
  final ix = <int>[], sorts = <double>[];
  int between(int a, int c) {
    final t = f[a] / (f[a] - f[c]);
    double mixOf(List<double> v, int n, int k) =>
        v[a * n + k] + (v[c * n + k] - v[a * n + k]) * t;
    final at = pos.length ~/ 3;
    for (var k = 0; k < 3; k++) {
      pos.add(mixOf(pos, 3, k));
    }
    for (var k = 0; k < 3; k++) {
      nor.add(mixOf(nor, 3, k));
    }
    for (var k = 0; k < 2; k++) {
      uv.add(mixOf(uv, 2, k));
    }
    if (col != null) {
      int ch(int s) =>
          ((col[a] >> s & 255) +
                  ((col[c] >> s & 255) - (col[a] >> s & 255)) * t)
              .round();
      col.add(ch(24) << 24 | ch(16) << 16 | ch(8) << 8 | ch(0));
    }
    f.add(0);
    return at;
  }

  final src = m.indices;
  for (var t = 0; t + 2 < src.length; t += 3) {
    final tri = [src[t], src[t + 1], src[t + 2]];
    final inside = [for (final v in tri) f[v] <= 0];
    if (!inside.contains(true)) continue;
    final poly = <int>[];
    if (!inside.contains(false)) {
      poly.addAll(tri);
    } else {
      for (var e = 0; e < 3; e++) {
        final a = tri[e], c = tri[(e + 1) % 3];
        if (inside[e]) poly.add(a);
        if (inside[e] != inside[(e + 1) % 3]) poly.add(between(a, c));
      }
    }
    for (var k = 1; k + 1 < poly.length; k++) {
      ix.addAll([poly[0], poly[k], poly[k + 1]]);
      if (so != null) {
        sorts.addAll([so[t], so[t + 1], so[t + 2]]);
      }
    }
  }
  if (ix.isEmpty) return null;
  // (Only the points still used are kept.)
  final to = <int, int>{};
  final pos2 = <double>[], nor2 = <double>[], uv2 = <double>[];
  final col2 = <int>[];
  for (var i = 0; i < ix.length; i++) {
    final v = ix[i];
    ix[i] = to.putIfAbsent(v, () {
      pos2.addAll(pos.getRange(v * 3, v * 3 + 3));
      nor2.addAll(nor.getRange(v * 3, v * 3 + 3));
      uv2.addAll(uv.getRange(v * 2, v * 2 + 2));
      if (col != null) col2.add(col[v]);
      return to.length;
    });
  }
  return p.withMesh(
    Mesh(
      positions: Float32List.fromList(pos2),
      normals: Float32List.fromList(nor2),
      uvs: Float32List.fromList(uv2),
      indices: Uint32List.fromList(ix),
      colors: col == null ? null : Uint32List.fromList(col2),
      sortOffsets: so == null ? null : Float32List.fromList(sorts),
    ),
  );
}

/// How far behind the windscreen's plane an open top keeps its pillars
/// (metres along the car).
const openPillar = 0.07;

/// How far over the belt a door's window stands with an open top: the
/// frameless glass of a convertible (metres).
const openGlass = 0.34;

/// The body [body]'s pieces [built] and parts that open [movers], cut
/// as [s] asks, on a body with the mounts [m] ([skin]: how the body's
/// paint is laid on new panels).
(List<CarPiece>, List<CarMover>) cutShell(
  ShellSpec s,
  String body,
  List<CarPiece> built,
  List<CarMover> movers,
  CarMounts m,
  KitSkin skin,
) {
  final lines = ShellLines.of(body);
  if (s.isStock || lines == null) return (built, movers);
  var pieces = built, parts = movers;
  if (s.top.roofless) {
    (pieces, parts) = _OpenTop(lines, body, m, skin).cut(pieces, parts);
  }
  return (pieces, parts);
}

/// The open top: everything above the belt behind the windscreen's
/// pillars cut away, the cut closed (the windscreen's header, the
/// pillars' backs, a ledge along each side where no door is, the tail's
/// top), the door windows left frameless.
class _OpenTop {
  _OpenTop(this.L, this.body, this.m, this.skin);
  // ignore: non_constant_identifier_names
  final ShellLines L;
  final String body;
  final CarMounts m;
  final KitSkin skin;

  Facets _f() => Facets(page: pageTexels.toDouble())..byNormal = skin.byNormal;

  /// Where the cut ends at the back: everything behind it is kept (a
  /// deck behind the back glass, a truck's bed).
  double get rearLimit => switch (L.back) {
    ShellBack.hatch => -1e9,
    ShellBack.deck => L.rearFootX - 0.012,
    ShellBack.cab => () {
      final bed = m.find(MountKind.cargo);
      return bed is BoxMount ? bed.max.x + 0.004 : L.rearFootX - 0.06;
    }(),
  };

  /// Above 0 where an open top has nothing: above the belt, behind the
  /// windscreen's pillars ([pillar]: the pillars kept), ahead of
  /// [rearLimit].
  double cutAt(double x, double y, {bool pillar = true, bool rear = true}) {
    final above = y - (L.beltY(x) + 0.002);
    final behind = pillar ? L.screenX(y) - openPillar - x : 1e9;
    return math.min(above, math.min(behind, rear ? x - rearLimit : 1e9));
  }

  static bool _gone(String n) =>
      n == 'roof' ||
      n == 'headliner' ||
      n == 'glass.back' ||
      n == 'glass.hatch' ||
      n.startsWith('glass.quarter.') ||
      (n.startsWith('glass.door.') && n.endsWith('.roof'));

  static bool _kept(String n) => n == 'glass.windscreen' || n == 'bed.guard';

  (List<CarPiece>, List<CarMover>) cut(
    List<CarPiece> built,
    List<CarMover> movers,
  ) {
    final out = <CarPiece>[];
    for (final p in built) {
      if (_gone(p.name)) continue;
      if (p.name.startsWith('glass.door.')) {
        // (A door's window, frameless now: as tall as a convertible's.)
        // (Kept behind the pillars' backs, never through them.)
        final c = clipPieceBy(
          p,
          (x, y, z) => math.max(
            y - (L.beltY(x) + openGlass),
            x - (L.screenX(y) - openPillar - 0.008),
          ),
        );
        if (c != null) out.add(c);
        continue;
      }
      if (_kept(p.name)) {
        out.add(p);
        continue;
      }
      final door = p.mover != null && p.mover!.startsWith('door.');
      // (The glasshouse's own panels are cut right back: a coupe's sails
      // beside its back glass go with it.)
      final all = p.name == 'body';
      final c = clipPieceBy(
        p,
        (x, y, z) => cutAt(x, y, pillar: !door, rear: !all),
      );
      if (c != null) out.add(c);
    }
    out.addAll(_closing());
    // A gullwing door has lost its roof hinge: it swings from its front
    // edge like any other door.
    final doors = {for (final d in L.doors) d.id: d};
    // A liftgate has lost its roof hinge too: what is left of it opens
    // from its new top edge, like a boot lid.
    final gate = L.back == ShellBack.hatch ? _gateHinge(out) : null;
    final parts = <CarMover>[
      for (final mv in movers)
        if (gate != null && mv.id == 'hatch' && mv.axis.z.abs() > 0.9)
          CarMover(mv.id, gate, mv.axis, mv.angle, on: mv.on)
        else
          switch (_gullwing(mv.id, doors)) {
            (final x1, final k) => CarMover(
              mv.id,
              Vector3(x1, 0, k * L.w2),
              Vector3(0, 1, 0),
              k * 62 * math.pi / 180,
            ),
            null => mv,
          },
    ];
    return (out, parts);
  }

  /// Where a cut liftgate hinges: its top's front edge, a little over it
  /// (null: none).
  Vector3? _gateHinge(List<CarPiece> pieces) {
    final at = <(double, double)>[];
    for (final p in pieces) {
      if (p.mover != 'hatch') continue;
      final v = p.mesh.positions;
      for (var i = 0; i < v.length; i += 3) {
        at.add((v[i] + p.position.x, v[i + 1] + p.position.y));
      }
    }
    if (at.isEmpty) return null;
    final top = at.map((e) => e.$2).reduce(math.max);
    final x = at
        .where((e) => e.$2 > top - 0.01)
        .map((e) => e.$1)
        .reduce(math.max);
    return Vector3(x, top + 0.01, 0);
  }

  /// A gullwing door's front edge and side (null: [id] is not one).
  (double, double)? _gullwing(String id, Map<String, ShellDoorSpan> doors) {
    final right = id.endsWith('.right');
    final d = doors[right ? id : id.replaceAll('.left', '.right')];
    if (d == null || !d.gullwing) return null;
    return (d.x1, right ? 1.0 : -1.0);
  }

  /// What closes the cut.
  List<CarPiece> _closing() {
    final out = <CarPiece>[];
    // The windscreen's header: a bar across its top, the roof's colour.
    // (It faces up and back: sorted a little that way, over the pillars
    // and the header's face it stands on.)
    final header = _f()..sortBy = Vector3(-0.02, 0.02, 0);
    final hx = L.headerX, ez = L.roofEdgeZ;
    final zs = [-ez, -L.roofFlatZ, 0.0, L.roofFlatZ, ez];
    const deep = 0.055, drop = 0.06;
    final bx = hx - deep;
    for (var j = 0; j + 1 < zs.length; j++) {
      final za = zs[j], zb = zs[j + 1];
      header.face(
        [
          Vector3(hx, L.roofY(hx, za), za),
          Vector3(hx, L.roofY(hx, zb), zb),
          Vector3(bx, L.roofY(hx, zb), zb),
          Vector3(bx, L.roofY(hx, za), za),
        ],
        null,
        toward: _up,
      );
      header.face(
        [
          Vector3(bx, L.roofY(hx, za), za),
          Vector3(bx, L.roofY(hx, zb), zb),
          Vector3(bx, L.roofY(hx, zb) - drop, zb),
          Vector3(bx, L.roofY(hx, za) - drop, za),
        ],
        _trim,
        toward: _aft,
      );
      header.face(
        [
          Vector3(bx, L.roofY(hx, za) - drop, za),
          Vector3(bx, L.roofY(hx, zb) - drop, zb),
          Vector3(
            L.screenX(L.roofY(hx, zb) - drop),
            L.roofY(hx, zb) - drop,
            zb,
          ),
          Vector3(
            L.screenX(L.roofY(hx, za) - drop),
            L.roofY(hx, za) - drop,
            za,
          ),
        ],
        _trim,
        toward: -_up,
      );
    }
    // (Its ends are inside the pillars' tops: no faces there.)
    out.add(CarPiece('top.header', header.build(), paint: true));

    for (final k in [1.0, -1.0]) {
      final side = k > 0 ? 'right' : 'left';
      // Each pillar's back, where it is cut. (It faces back: sorted a
      // little behind, over the pillar's face it closes.)
      final pillar = _f()..sortBy = Vector3(-0.06, 0.02, 0);
      const n = 4;
      final y0 = L.beltY(L.screenX(L.cowlY) - openPillar);
      final y1 = L.roofEdgeY;
      const lip = 0.03;
      for (var i = 0; i < n; i++) {
        final ya = y0 + (y1 - y0) * i / n, yb = y0 + (y1 - y0) * (i + 1) / n;
        final xa = L.screenX(ya) - openPillar, xb = L.screenX(yb) - openPillar;
        pillar.face(
          [
            Vector3(xa, ya, k * L.glassZ(ya)),
            Vector3(xb, yb, k * L.glassZ(yb)),
            Vector3(xb, yb, k * (L.glassZ(yb) - lip)),
            Vector3(xa, ya, k * (L.glassZ(ya) - lip)),
          ],
          _jamb,
          toward: _aft,
        );
      }
      out.add(CarPiece('top.pillar.$side', pillar.build(), paint: true));

      // A ledge along the side's top where no door is: from the glass's
      // plane in to the cabin's wall.
      final ledge = _f();
      final x0 = L.screenX(L.beltY(L.cowlX)) - openPillar;
      final x1 = switch (L.back) {
        ShellBack.hatch => L.rearFootX + 0.02,
        ShellBack.deck => L.rearFootX,
        ShellBack.cab => L.cabBackX ?? L.rearFootX,
      };
      final cuts = <double>{x0, x1};
      for (final d in L.doors) {
        cuts
          ..add(d.x0 - shutGap)
          ..add(d.x1 + shutGap);
      }
      for (final (a, b) in L.windows) {
        cuts
          ..add(a)
          ..add(b);
      }
      final xs = [
        for (final x in cuts)
          if (x <= x0 + 1e-9 && x >= x1 - 1e-9) x,
      ]..sort((a, b) => b.compareTo(a));
      for (var i = 0; i + 1 < xs.length; i++) {
        final xa = xs[i], xb = xs[i + 1], mid = (xa + xb) / 2;
        if (xa - xb < 0.005) continue;
        if (L.doors.any((d) => mid > d.x0 - shutGap && mid < d.x1 + shutGap)) {
          continue;
        }
        final ya = L.beltY(xa) + 0.0015, yb = L.beltY(xb) + 0.0015;
        ledge.face(
          [
            Vector3(xa, ya, k * L.cardZ),
            Vector3(xb, yb, k * L.cardZ),
            Vector3(xb, yb, k * L.glassZ(yb)),
            Vector3(xa, ya, k * L.glassZ(ya)),
          ],
          _trim,
          toward: _up,
        );
      }
      if (!ledge.isEmpty) {
        out.add(CarPiece('top.ledge.$side', ledge.build(), paint: true));
      }
    }
    if (L.softTop) out.add(_foldedTop());
    return out;
  }

  /// A fabric top folded down behind the seats: a padded roll across
  /// the car on the back's top.
  CarPiece _foldedTop() {
    final f = _f();
    final x0 = L.rearFootX + 0.05, x1 = L.rearFootX - 0.08;
    final y0 = L.beltY(L.rearFootX) + flushGap, h = 0.13;
    final half = L.roofEdgeZ - 0.03;
    // Its section, front to back over the top (a rounded lump).
    List<Vector3> ring(double z, double k) {
      final xm = (x0 + x1) / 2, r = (x0 - x1) / 2;
      return [
        for (var i = 0; i <= 6; i++)
          Vector3(
            xm + r * math.cos(math.pi * i / 6) * (0.75 + 0.25 * k),
            y0 + h * math.sin(math.pi * i / 6) * k,
            z,
          ),
      ];
    }

    f.loft([
      ring(-half, 0.55),
      ring(-half + 0.08, 0.95),
      ring(-half + 0.3, 1),
      ring(half - 0.3, 1),
      ring(half - 0.08, 0.95),
      ring(half, 0.55),
    ], _dark);
    return CarPiece('top.folded', f.build(), paint: true);
  }
}

/// Whether [name] is one of the pieces the shell cuts add (an open
/// top's header, pillars' backs, ledges, a folded top).
bool isShellCutPiece(String name) => name.startsWith('top.');
