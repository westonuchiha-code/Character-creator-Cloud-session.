/// The shell cuts (shell_cuts.dart), built: the body as built is cut by
/// its own lines (bodies/shell_lines.dart: the belt, the windscreen's
/// plane, the back glass) and closed again where the cut opens it, so
/// one cut serves all nine bodies, the Hot Hatch's own build too.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';
import 'package:room_kit/room_kit.dart' show RoomTexture, roomTextures;

import '../bodies/shell_lines.dart';
import '../damage/damage.dart' show damagePartOf;
import '../geometry.dart';
import '../model.dart';
import '../mounts.dart';
import '../paint/page.dart';

import 'extras_build.dart' show ShellProbe;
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

/// [p] with what of it is both where [a] and where [b] are above 0 cut
/// away (a corner: behind a line and over another), each cut true along
/// its own line (null: nothing of it is left; [p] itself: nothing was
/// cut).
CarPiece? clipPieceCorner(
  CarPiece p,
  double Function(double x, double y, double z) a,
  double Function(double x, double y, double z) b,
) {
  final out = clipPieceBy(p, a);
  if (identical(out, p)) return p;
  final inA = clipPieceBy(p, (x, y, z) => -a(x, y, z));
  final kept = inA == null ? null : clipPieceBy(inA, b);
  if (kept != null && identical(kept, inA) && out == null) return p;
  if (out == null) return kept;
  if (kept == null) return out;
  return p.withMesh(_join(out.mesh, kept.mesh));
}

/// [p] cut in two along where [cut] is 0 (car space), each of its
/// triangles on one side: no face of it runs across the line (a part
/// standing on it sorts truly against it).
CarPiece splitPieceBy(
  CarPiece p,
  double Function(double x, double y, double z) cut,
) {
  final a = clipPieceBy(p, cut);
  final b = clipPieceBy(p, (x, y, z) => -cut(x, y, z));
  if (a == null || identical(a, p)) return b ?? p;
  if (b == null || identical(b, p)) return a;
  return p.withMesh(_join(a.mesh, b.mesh));
}

Mesh _join(Mesh a, Mesh b) {
  final n = a.vertexCount;
  final so = a.sortOffsets != null || b.sortOffsets != null;
  List<double> sorts(Mesh m) =>
      m.sortOffsets?.toList() ?? List<double>.filled(m.indices.length, 0);
  return Mesh(
    positions: Float32List.fromList([...a.positions, ...b.positions]),
    normals: Float32List.fromList([...a.normals, ...b.normals]),
    uvs: Float32List.fromList([...a.uvs, ...b.uvs]),
    indices: Uint32List.fromList([
      ...a.indices,
      for (final i in b.indices) i + n,
    ]),
    colors: a.colors == null || b.colors == null
        ? null
        : Uint32List.fromList([...a.colors!, ...b.colors!]),
    sortOffsets: so ? Float32List.fromList([...sorts(a), ...sorts(b)]) : null,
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
  // (On a sports car or coupe, a top on the roof comes with a hardtop.)
  final hard = s.top.onRoof && hardtopOn(body);
  if (hard) (pieces, parts) = _hardtop(lines, skin, pieces, parts);
  switch (s.top) {
    case CarTop.open:
      (pieces, parts) = _OpenTop(lines, body, m, skin).cut(pieces, parts);
    case CarTop.highRoof:
      final top = _HighRoof(lines, skin, parts, hard: hard);
      pieces = [...top.under(pieces), ...top.build()];
    case CarTop.popTop:
      final top = _PopTop(lines, skin, parts, hard: hard);
      final (more, opens) = top.build();
      pieces = [...top.under(pieces), ...more];
      parts = [...parts, ...opens];
    case CarTop.stock:
      break;
  }
  if (s.bubbles != Bubbles.none && !s.top.roofless) {
    pieces = _bubbles(pieces, body, lines, skin, s.bubbles);
  }
  if (s.roofWindows != RoofWindows.none && s.top == CarTop.stock) {
    pieces = _roofWindows(pieces, lines, parts);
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
    // A liftgate has lost its roof hinge too: what is left of it opens
    // from its new top edge, like a boot lid.
    final gate = L.back == ShellBack.hatch ? _gateHinge(out) : null;
    final parts = <CarMover>[
      for (final mv in _frontHinged(L, movers))
        if (gate != null && mv.id == 'hatch' && mv.axis.z.abs() > 0.9)
          CarMover(mv.id, gate, mv.axis, mv.angle, on: mv.on)
        else
          mv,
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

/// A gullwing door's front edge and side on the body with the lines [L]
/// (null: [id] is not one).
// ignore: non_constant_identifier_names
(double, double)? _gullwing(ShellLines L, String id) {
  final right = id.endsWith('.right');
  final want = right ? id : id.replaceAll('.left', '.right');
  for (final d in L.doors) {
    if (d.id == want && d.gullwing) return (d.x1, right ? 1.0 : -1.0);
  }
  return null;
}

/// [movers] with the gullwing doors swinging from their front edges like
/// any other door (they have lost their roof hinge: shell_cuts.dart's
/// [frontHingedDoor] is their mount).
// ignore: non_constant_identifier_names
List<CarMover> _frontHinged(ShellLines L, List<CarMover> movers) => [
  for (final mv in movers)
    switch (_gullwing(L, mv.id)) {
      (final x1, final k) => CarMover(
        mv.id,
        Vector3(x1, 0, k * L.w2),
        Vector3(0, 1, 0),
        k * frontHingedOpen,
      ),
      null => mv,
    },
];

/// [movers] with the gullwing doors hinged along the hard roof's edge
/// (shell_cuts.dart's [roofEdgeHinge], [roofEdgeDoor] is their mount):
/// still gull-wings, each lifting out and up [roofEdgeOpen].
// ignore: non_constant_identifier_names
List<CarMover> _roofEdgeHinged(ShellLines L, List<CarMover> movers) {
  final h = roofEdgeHinge(L);
  return [
    for (final mv in movers)
      if (_gullwing(L, mv.id) case (_, final k))
        CarMover(
          mv.id,
          Vector3(mv.pivot.x, h.y, k * h.z),
          Vector3(1, 0, 0),
          -k * roofEdgeOpen,
        )
      else
        mv,
  ];
}

/// The hardtop that comes with a top on the roof of a sports car or a
/// coupe (shell_cuts.dart's [hardtopOn]): the roof hard and body-colour
/// all over. The Roadster's fabric is painted as the body's own roof
/// (bodies/shell_paint.dart); a gullwing door's roof, its glass in a
/// frame, comes off it and a body-colour panel of the fixed roof takes
/// its place each side, and the door, still a gull-wing, hinges along
/// the hard roof's edge.
// ignore: non_constant_identifier_names
(List<CarPiece>, List<CarMover>) _hardtop(
  ShellLines L,
  KitSkin skin,
  List<CarPiece> built,
  List<CarMover> movers,
) {
  final hinged = {
    for (final mv in movers)
      if (_gullwing(L, mv.id) != null) mv.id: mv,
  };
  if (hinged.isEmpty) return (built, movers);
  final out = <CarPiece>[];
  // (Over the roof's edge: the door's roof, its frame and its glass.)
  final edge = L.roofEdgeY + 0.002;
  // Where the doors' roofs were, along the car and in from the edge.
  var xa = double.infinity, xb = -double.infinity;
  for (final p in built) {
    if (!hinged.containsKey(p.mover)) {
      out.add(p);
      continue;
    }
    final v = p.mesh.positions, o = p.position;
    for (var i = 0; i < v.length; i += 3) {
      if (v[i + 1] + o.y > edge) {
        xa = math.min(xa, v[i] + o.x);
        xb = math.max(xb, v[i] + o.x);
      }
    }
    if (p.name.startsWith('glass.door.') && p.name.endsWith('.roof')) continue;
    // (Its roof's frame lies along the roof, out to the edge and a little
    // under it: every face of it that lies flat near the edge goes, then
    // what is left over the edge is cut away.)
    final flat = _withoutFaces(p, (a, b, c) {
      final n = (b - a).cross(c - a);
      final mid = (a.y + b.y + c.y) / 3;
      return mid > L.roofEdgeY - 0.025 && n.y.abs() > 0.4 * n.length;
    });
    final c = flat == null ? null : clipPieceBy(flat, (x, y, z) => y - edge);
    if (c != null) out.add(c);
  }
  if (xa > xb) return (built, movers);
  final hz = hinged.values.first.pivot.z.abs() + shutGap;
  for (final k in [1.0, -1.0]) {
    final f = Facets(page: pageTexels.toDouble())..byNormal = skin.byNormal;
    // (Rows close enough to follow the roof's crown; across, its flat
    // and its fall to the gutter.)
    final n = math.max(3, ((xb - xa) / 0.12).ceil());
    final xs = [for (var i = 0; i <= n; i++) xa + (xb - xa) * i / n];
    final zs = [
      hz,
      if (L.roofFlatZ > hz + 0.01 && L.roofFlatZ < L.roofEdgeZ - 0.01)
        L.roofFlatZ,
      L.roofEdgeZ,
    ];
    Vector3 at(double x, double z, [double drop = 0]) =>
        Vector3(x, L.roofY(x, z) - drop, k * z);
    // (Its lining, seen from the seats, inside the doors' frames.)
    final zi = L.roofEdgeZ - 0.035;
    final lin = [
      for (final z in zs)
        if (z < zi) z,
      zi,
    ];
    for (var i = 0; i < n; i++) {
      final a = xs[i], b = xs[i + 1];
      for (var j = 0; j + 1 < zs.length; j++) {
        final za = zs[j], zb = zs[j + 1];
        f.quad(
          at(a, za),
          at(b, za),
          at(b, zb),
          at(a, zb),
          skin.plain,
          toward: _up,
        );
      }
      for (var j = 0; j + 1 < lin.length; j++) {
        final za = lin[j], zb = lin[j + 1];
        f.quad(
          at(a, za, 0.02),
          at(b, za, 0.02),
          at(b, zb, 0.02),
          at(a, zb, 0.02),
          _trim,
          toward: -_up,
        );
      }
      // (Its edge inside the door's frame, up to the skin.)
      f.quad(
        at(a, zi),
        at(b, zi),
        at(b, zi, 0.02),
        at(a, zi, 0.02),
        _jamb,
        toward: Vector3(0, 0, -k),
      );
    }
    // (Its edges down to the lining: at the hinge's gap, at each end.)
    for (var i = 0; i < n; i++) {
      final a = xs[i], b = xs[i + 1];
      f.quad(
        at(a, hz),
        at(b, hz),
        at(b, hz, 0.02),
        at(a, hz, 0.02),
        _jamb,
        toward: Vector3(0, 0, -k),
      );
    }
    for (final (x, dir) in [(xa, _aft), (xb, Vector3(1, 0, 0))]) {
      for (var j = 0; j + 1 < lin.length; j++) {
        f.quad(
          at(x, lin[j]),
          at(x, lin[j + 1]),
          at(x, lin[j + 1], 0.02),
          at(x, lin[j], 0.02),
          _jamb,
          toward: dir,
        );
      }
    }
    out.add(
      CarPiece('top.roof.${k > 0 ? 'right' : 'left'}', f.build(), paint: true),
    );
  }
  return (out, _roofEdgeHinged(L, movers));
}

/// [p] without the triangles [drop] finds (by their corners in car
/// space; null: nothing of it is left).
CarPiece? _withoutFaces(
  CarPiece p,
  bool Function(Vector3 a, Vector3 b, Vector3 c) drop,
) {
  final m = p.mesh, v = m.positions, o = p.position;
  Vector3 at(int i) =>
      Vector3(v[i * 3] + o.x, v[i * 3 + 1] + o.y, v[i * 3 + 2] + o.z);
  final keep = <int>[];
  for (var t = 0; t + 2 < m.indices.length; t += 3) {
    final ix = m.indices;
    if (!drop(at(ix[t]), at(ix[t + 1]), at(ix[t + 2]))) keep.add(t);
  }
  if (keep.length * 3 == m.indices.length) return p;
  if (keep.isEmpty) return null;
  // (Its points kept as they are: only the faces go.)
  final so = m.sortOffsets;
  return p.withMesh(
    Mesh(
      positions: m.positions,
      normals: m.normals,
      uvs: m.uvs,
      indices: Uint32List.fromList([
        for (final t in keep) ...[
          m.indices[t],
          m.indices[t + 1],
          m.indices[t + 2],
        ],
      ]),
      colors: m.colors,
      sortOffsets: so == null
          ? null
          : Float32List.fromList([
              for (final t in keep) ...[so[t], so[t + 1], so[t + 2]],
            ]),
    ),
  );
}

/// Whether [name] is one of the pieces the shell cuts add (an open
/// top's header, pillars' backs, ledges, a folded top; a pop-up top, a
/// high roof, a hardtop's roof panels; roof windows; a panel van's
/// bubbles).
bool isShellCutPiece(String name) =>
    name.startsWith('top.') ||
    name.startsWith('glass.roof') ||
    name.startsWith('bubble.');

// ---- A pop-up top and a high roof: parts on the roof ---------------------

/// The picture of what a pop-up top and a high roof are made of besides
/// the body's paint (the image `room:car_shell_top` in the .glb): tent
/// canvas, the dark lining, the lid's rubber seal.
const shellTopTexture = 'car_shell_top';
const _topPage = 64.0;
const _canvas = Tex(0, 0, 32, 32), _lining = Tex(32, 0, 16, 16);
const _seal = Tex(48, 0, 16, 8);

int _rgb(int r, int g, int b) =>
    0xFF000000 | r.clamp(0, 255) << 16 | g.clamp(0, 255) << 8 | b.clamp(0, 255);

int _hash(int x, int y) {
  var h = (x * 73856093) ^ (y * 19349663);
  h = (h ^ (h >> 13)) * 1274126177;
  return (h >> 16) & 255;
}

Uint32List _paintTop() {
  final px = Uint32List(64 * 32);
  void fill(Tex t, int Function(int x, int y) c) {
    for (var y = 0; y < t.h; y++) {
      for (var x = 0; x < t.w; x++) {
        px[(t.y.toInt() + y) * 64 + t.x.toInt() + x] = c(x, y);
      }
    }
  }

  // Tent canvas: a slate blue-grey weave, the threads crossing, a seam
  // stitched across every so often.
  fill(_canvas, (x, y) {
    final n = _hash(x, y) % 6 - 3;
    final weave = (x + y).isEven ? 2 : -2;
    if (y == 31) return _rgb(92 + n, 106 + n, 124 + n);
    if (y == 30 && x % 4 < 2) return _rgb(176, 182, 190);
    return _rgb(112 + n + weave, 128 + n + weave, 146 + n + weave);
  });
  // The lining: dark grey felt.
  fill(_lining, (x, y) {
    final n = _hash(x, y) % 8;
    return _rgb(40 + n, 42 + n, 46 + n);
  });
  // The seal: black rubber, a lighter lip.
  fill(_seal, (x, y) {
    if (y == 0) return _rgb(60, 60, 64);
    return _rgb(16 + _hash(x, y) % 6, 16, 18);
  });
  return px;
}

void _registerTop() => roomTextures.putIfAbsent(
  shellTopTexture,
  () => RoomTexture.made(shellTopTexture, 64, 32, _paintTop),
);

/// Whether [name] is a piece of a pop-up top or a high roof (its damage
/// part [shellTopPart]).
bool isShellTopGear(String name) =>
    name.startsWith('top.lid') ||
    name.startsWith('top.canvas') ||
    name.startsWith('top.high');

/// The canvas of a pop-up top: shown only while its lid is open (shut
/// it is folded inside the lid), by piece name.
Map<String, String> shellShownWith(List<CarPiece> pieces) => {
  for (final p in pieces)
    if (p.name.startsWith('top.canvas')) p.name: popTopLid,
};

/// What a part on the roof stands on: the roof between [x1] (its back)
/// and [x0] (its front), out to [ze] each side.
class _OnRoof {
  _OnRoof(this.L, this.skin, List<CarMover> movers, {this.hard = false}) {
    if (hard) {
      // (A hardtop's: across the whole roof, out to its edges.)
      x0 = L.headerX - 0.01;
      x1 = L.roofRearX + 0.01;
      ze = L.roofEdgeZ - 0.012;
      return;
    }
    x0 = L.headerX - 0.03;
    x1 = L.roofRearX + 0.04;
    // (On a rounded roof, the Micro Van's, on its flat middle and a
    // little past it, not down its shoulders.)
    var z = math.min(L.roofEdgeZ - 0.035, L.roofFlatZ + 0.12);
    // (Doors hinged at the roof, gullwings: inside their hinges.)
    for (final mv in movers) {
      if (mv.id.startsWith('door.') && mv.pivot.y > 0.5) {
        z = math.min(z, mv.pivot.z.abs() - 0.025);
      }
    }
    ze = z;
  }
  // ignore: non_constant_identifier_names
  final ShellLines L;
  final KitSkin skin;

  /// It is a hardtop's (shell_cuts.dart's [hardtopOn]).
  final bool hard;
  late final double x0, x1, ze;

  /// Where it stands from the front, along the car.
  double get frontX => x0;

  /// [pieces] with the roof cut along where this stands (its sides, its
  /// front and back): no long face of the roof runs under its walls.
  List<CarPiece> under(List<CarPiece> pieces) => [
    for (final p in pieces)
      if (p.name == 'roof')
        [
          (double x, double y, double z) => z - ze,
          (double x, double y, double z) => -z - ze,
          (double x, double y, double z) => x - frontX,
          (double x, double y, double z) => x1 - x,
        ].fold(p, splitPieceBy)
      else
        p,
  ];

  /// The roof's skin at [x], [z], a hair over it (clear of it between
  /// the rings on an arched roof too).
  double foot(double x, double z) => L.roofY(x, z) + 0.006;

  Facets paint() =>
      Facets(page: pageTexels.toDouble())..byNormal = skin.byNormal;
  Facets room() => Facets(page: _topPage);

  /// A section across the car at [x]: from the right foot up the side,
  /// round the top at [top] over the roof's skin (its crown kept), down
  /// the left; [inset] in from the outside. [r]: the top's edges'
  /// radius.
  List<Vector3> section(
    double x,
    double Function(double z) top, {
    double inset = 0,
    double r = 0.06,
    double z = -1,
  }) {
    final e = (z < 0 ? ze : z) - inset;
    final zt = e - r;
    final out = <Vector3>[];
    for (final k in [1.0, -1.0]) {
      final side = [
        Vector3(x, foot(x, e), k * e),
        Vector3(x, top(zt) - r - inset, k * e),
        Vector3(x, top(zt) - r * 0.29 - inset, k * (zt + r * 0.71)),
        Vector3(x, top(zt) - inset, k * zt),
      ];
      out.addAll(k > 0 ? side : side.reversed);
      if (k > 0) {
        out.add(Vector3(x, top(0) - inset, 0));
      }
    }
    return out;
  }

  /// Quads between the sections [rings] (each the same number of
  /// points), facing out from the car's middle line at [axisY]
  /// ([inward]: facing in, a lining).
  void wrap(
    Facets f,
    List<List<Vector3>> rings,
    Cover? cover, {
    bool inward = false,
  }) {
    for (var i = 0; i + 1 < rings.length; i++) {
      final a = rings[i], b = rings[i + 1];
      for (var k = 0; k + 1 < a.length; k++) {
        final mid = (a[k] + a[k + 1] + b[k] + b[k + 1]) / 4;
        final axis = Vector3(mid.x, foot(mid.x, 0) - 0.05, 0);
        var out = mid - axis;
        if (inward) out = -out;
        f.quad(a[k], b[k], b[k + 1], a[k + 1], cover, toward: out);
      }
    }
  }

  /// An end of a section [ring] at its foot: quads down to the roof from
  /// each part of it that runs across, facing [toward].
  void end(Facets f, List<Vector3> ring, Cover? cover, Vector3 toward) {
    for (var k = 0; k + 1 < ring.length; k++) {
      final a = ring[k], b = ring[k + 1];
      if ((a.z - b.z).abs() < 1e-6) continue;
      final fa = Vector3(a.x, foot(a.x, a.z), a.z);
      final fb = Vector3(b.x, foot(b.x, b.z), b.z);
      if (a.y - fa.y < 1e-4 && b.y - fb.y < 1e-4) continue;
      f.quad(fa, a, b, fb, cover, toward: toward);
    }
  }
}

/// A high roof: a raised box on the roof, a peak over the windscreen,
/// a small window down each side, dark inside.
class _HighRoof extends _OnRoof {
  _HighRoof(super.L, super.skin, super.movers, {super.hard});

  /// The box's top over the roof's skin at [x], [z].
  /// (Flat across: on a rounded roof its sides run down to the skin.)
  double top(double x, double z) => highRoofTop(L, x, z);

  @override
  double get frontX => hard ? hardtopHighSpan(L).footFront : x0;

  @override
  List<CarPiece> under(List<CarPiece> pieces) => hard
      ? [
          for (final p in pieces)
            if (p.name == 'roof')
              [
                (double x, double y, double z) => z - ze,
                (double x, double y, double z) => -z - ze,
                (double x, double y, double z) => x - frontX,
              ].fold(p, splitPieceBy)
            else
              p,
        ]
      : super.under(pieces);

  List<CarPiece> build() {
    if (hard) return _raised();
    final shell = paint(), inside = room();
    final glass = {'right': paint(), 'left': paint()};
    // Along the car: the back face upright, the front leaning out over
    // the windscreen (its foot behind its top).
    const peak = highRoofPeak;
    // (Rings close enough to follow an arched roof.)
    final n = math.max(6, ((x0 - x1) / 0.1).ceil());
    List<Vector3> ring(double x, {double inset = 0}) {
      final s = section(x, (z) => top(x, z), inset: inset);
      final foot0 = foot(x, 0);
      final front = x > x0 - 1e-6;
      return [
        for (final p in s)
          front
              ? Vector3(
                  p.x + peak * ((p.y - foot0) / highRoofRise).clamp(0.0, 1.0),
                  p.y,
                  p.z,
                )
              : p,
      ];
    }

    final xs = [for (var i = 0; i <= n; i++) x1 + (x0 - x1) * i / n];
    final rings = [for (final x in xs) ring(x)];
    wrap(shell, rings, skin.plain);
    end(shell, rings.first, skin.plain, _aft);
    end(shell, rings.last, skin.plain, Vector3(1, 0, 0));
    // Its lining, seen through the windows.
    final lin = [for (final x in xs) ring(x, inset: 0.012)];
    wrap(inside, lin, Fitted(_lining, density: 30), inward: true);
    // A window down each side, from a fifth of the way to four fifths,
    // set just out from the side.
    final xa = x1 + (x0 - x1) * 0.22, xb = x1 + (x0 - x1) * 0.72;
    // (Following the side's foot: an arched roof, the Micro Van's.)
    final h = highRoofRise - 0.06 - 0.08 - 0.05;
    for (final (side, k) in [('right', 1.0), ('left', -1.0)]) {
      final z = k * (ze + flushGap);
      const seg = 4;
      for (var i = 0; i < seg; i++) {
        final xa0 = xa + (xb - xa) * i / seg;
        final xb0 = xa + (xb - xa) * (i + 1) / seg;
        final ya = foot(xa0, ze) + 0.08, yb = foot(xb0, ze) + 0.08;
        glass[side]!.quad(
          Vector3(xa0, ya, z),
          Vector3(xb0, yb, z),
          Vector3(xb0, yb + h, z),
          Vector3(xa0, ya + h, z),
          Mapped((_) => (0.0, 0.0)),
          toward: Vector3(0, 0, k),
        );
      }
    }
    _registerTop();
    return [
      CarPiece('top.high', shell.build(), paint: true, extra: true),
      CarPiece(
        'top.high.inside',
        inside.build(),
        room: 'tex:$shellTopTexture',
        extra: true,
      ),
      for (final e in glass.entries)
        CarPiece(
          'top.high.glass.${e.key}',
          e.value.build(),
          glass: true,
          extra: true,
        ),
    ];
  }
}

extension on _HighRoof {
  /// A hardtop's high roof: the roof itself raised [highRoofRise] across
  /// the whole cabin, its top following the roof's crown, its sides
  /// leaning in on with the side glass, its front leaning out over the
  /// windscreen, its back in with the back glass (hardtopHighSpan); a
  /// small window down each side, dark inside.
  List<CarPiece> _raised() {
    final span = hardtopHighSpan(L);
    final shell = paint(), inside = room();
    final glass = {'right': paint(), 'left': paint()};
    const r = 0.06;
    // (How far in from the side glass's plane its sides stand.)
    final off = L.glassZ(L.roofEdgeY) - ze;
    double wall(double y, double inset) => L.glassZ(y) - off - inset;
    double lerp(double a, double b, double t) => a + (b - a) * t;
    // At [u] along it (0 its back, 1 its front): its foot's x, its top's
    // x, its foot's height, its top's height at [z].
    double xb(double u) => lerp(span.footBack, span.footFront, u);
    double xt(double u) => lerp(span.topBack, span.topFront, u);
    double yf(double u) => foot(xb(u), ze);
    double yt(double u, double z, double inset) =>
        highRoofTop(L, xt(u), z, hardtop: true) - inset;
    // A point at [u], [y] up, [z] across: along the car where its side
    // leans at that height.
    Vector3 p(double u, double y, double z) {
      final t = ((y - yf(u)) / (yt(u, 0, 0) - yf(u))).clamp(0.0, 1.0);
      return Vector3(lerp(xb(u), xt(u), t), y, z);
    }

    List<Vector3> ring(double u, {double inset = 0}) {
      final f0 = yf(u);
      final zw = wall(yt(u, ze - r, inset) - r, inset), zt = zw - r;
      final yw = yt(u, zt, inset) - r;
      final out = <Vector3>[];
      for (final k in [1.0, -1.0]) {
        final side = [
          p(u, f0, k * wall(f0, inset)),
          p(u, yw, k * zw),
          p(u, yt(u, zt, inset) - r * 0.29, k * (zt + r * 0.71)),
          p(u, yt(u, zt, inset), k * zt),
          p(u, yt(u, zt / 2, inset), k * zt / 2),
        ];
        out.addAll(k > 0 ? side : side.reversed);
        if (k > 0) out.add(p(u, yt(u, 0, inset), 0));
      }
      return out;
    }

    // (Rings close enough to follow an arched roof.)
    final n = math.max(6, ((span.footFront - span.footBack) / 0.1).ceil());
    final us = [for (var i = 0; i <= n; i++) i / n];
    final rings = [for (final u in us) ring(u)];
    wrap(shell, rings, skin.plain);
    // Its ends: each its ring down to the roof, in the plane it leans in.
    void end(List<Vector3> ring, double u, Vector3 toward) {
      for (var k = 0; k + 1 < ring.length; k++) {
        final a = ring[k], b = ring[k + 1];
        if ((a.z - b.z).abs() < 1e-6) continue;
        final fa = p(u, foot(xb(u), a.z), a.z);
        final fb = p(u, foot(xb(u), b.z), b.z);
        if (a.y - fa.y < 1e-4 && b.y - fb.y < 1e-4) continue;
        shell.quad(fa, a, b, fb, skin.plain, toward: toward);
      }
    }

    end(rings.first, 0, Vector3(-1, 0.6, 0));
    end(rings.last, 1, Vector3(1, 0, 0));
    // Its lining, seen through the windows.
    final lin = [for (final u in us) ring(u, inset: 0.012)];
    wrap(inside, lin, Fitted(_lining, density: 30), inward: true);
    // A window down each side, on the side's lean.
    final h = highRoofRise - 0.06 - 0.08 - 0.05;
    for (final (side, k) in [('right', 1.0), ('left', -1.0)]) {
      const seg = 4, ua = 0.24, ub = 0.7;
      for (var i = 0; i < seg; i++) {
        final u0 = ua + (ub - ua) * i / seg;
        final u1 = ua + (ub - ua) * (i + 1) / seg;
        Vector3 q(double u, double up) {
          final y = yf(u) + up;
          return p(u, y, k * (wall(y, 0) + flushGap));
        }

        glass[side]!.quad(
          q(u0, 0.08),
          q(u1, 0.08),
          q(u1, 0.08 + h),
          q(u0, 0.08 + h),
          Mapped((_) => (0.0, 0.0)),
          toward: Vector3(0, 0.3, k),
        );
      }
    }
    _registerTop();
    return [
      CarPiece('top.high', shell.build(), paint: true, extra: true),
      CarPiece(
        'top.high.inside',
        inside.build(),
        room: 'tex:$shellTopTexture',
        extra: true,
      ),
      for (final e in glass.entries)
        CarPiece(
          'top.high.glass.${e.key}',
          e.value.build(),
          glass: true,
          extra: true,
        ),
    ];
  }
}

/// A pop-up top: a lid on the roof hinged at its front; open, its back
/// rises [popTopRise] on a canvas tent. The tent is a fan of wedges, each
/// a part that turns with the lid by its share (`opensWith` the lid), so
/// at every amount open it is closed all round; shut, they are folded
/// inside the lid (and not shown).
class _PopTop extends _OnRoof {
  _PopTop(super.L, super.skin, super.movers, {super.hard});

  late final double length = front - x1;

  /// Its hinge, at the front on the roof: behind a roof's curved brow
  /// (the Kei Truck's, an arched roof's), where it is nearly as high as
  /// its front third.
  late final Vector3 hinge = Vector3(front, foot(front, 0) + 0.012, 0);

  @override
  double get frontX => front;

  late final double front = () {
    final span = x0 - x1;
    var high = -1e9;
    for (var i = 0; i <= 8; i++) {
      high = math.max(high, foot(x0 - span * 0.3 * i / 8, 0));
    }
    for (var i = 0; i <= 24; i++) {
      final x = x0 - span * 0.3 * i / 24;
      if (foot(x, 0) >= high - 0.015) return x;
    }
    return x0;
  }();

  /// The lid's line from the hinge back (radians up): over the roof all
  /// the way (an arched roof, the Micro Van's, rises under its middle).
  late final double base = () {
    var a = -math.pi / 4;
    for (var i = 1; i <= 24; i++) {
      final x = front - length * i / 24;
      a = math.max(a, math.atan2(foot(x, 0) + 0.01 - hinge.y, front - x));
    }
    return a;
  }();

  /// Each wedge's angle, how many turn, and the lid's open angle.
  late final double w = math.atan2(0.12, length);
  // (On a short roof, a coupe's, it rises as far as it can at a
  // tent's angle, not straight up.)
  late final int count = math.max(
    1,
    ((math.min(math.atan2(popTopRise, length), 0.62) - w) / w).ceil(),
  );
  late final double open = count * w;

  /// How far the roof's crown falls from its middle at [x] out to [z]
  /// (a hardtop's lid follows it).
  double crown(double x, double z) => foot(x, 0) - foot(x, z);

  /// How far a hardtop's tent sinks at [x], [z] to stay under its lid's
  /// crown (0: no hardtop).
  double sink(double x, double z) => hard ? crown(x, z) : 0;

  /// The point [u] back from the hinge along the line [a] up from the
  /// roof's line, at [z].
  Vector3 at(double u, double a, double z) => Vector3(
    hinge.x - u * math.cos(base + a),
    hinge.y + u * math.sin(base + a),
    z,
  );

  /// A pivot's piece: [f]'s points made relative to the hinge.
  Mesh _local(Facets f) {
    final mesh = f.build();
    final v = mesh.positions;
    for (var i = 0; i < v.length; i += 3) {
      v[i] -= hinge.x;
      v[i + 1] -= hinge.y;
      v[i + 2] -= hinge.z;
    }
    return mesh;
  }

  (List<CarPiece>, List<CarMover>) build() {
    _registerTop();
    final pieces = <CarPiece>[], movers = <CarMover>[];
    // The lid: a shallow wedge, thin at the hinge, its sides down to the
    // roof (shut), its top following the roof's crown.
    final lid = paint(), seal = room();
    // (Rings close enough to follow an arched roof.)
    final n = math.max(6, (length / 0.1).ceil());
    // (Flat across: on a rounded roof its sides run down to the skin. A
    // hardtop's lies close on the roof, thin all along, and follows the
    // roof's crown out to its edges: a panel of the roof.)
    double lidTop(double u) =>
        hard ? at(u, 0, 0).y + 0.05 : at(u, w, 0).y + 0.035;

    final us = [for (var i = 0; i <= n; i++) length * i / n];
    final rings = [
      for (final u in us)
        section(
          hinge.x - u,
          (z) => lidTop(u) - (hard ? crown(hinge.x - u, z) : 0),
          r: hard ? 0.03 : 0.045,
        ),
    ];
    wrap(lid, rings, skin.plain);
    end(lid, rings.first, skin.plain, Vector3(1, 0, 0));
    end(lid, rings.last, skin.plain, _aft);
    // Its seal along the foot each side and at the back.
    for (final k in [1.0, -1.0]) {
      for (var i = 0; i < n; i++) {
        final a = rings[i][k > 0 ? 0 : rings[i].length - 1];
        final b = rings[i + 1][k > 0 ? 0 : rings[i + 1].length - 1];
        final z = k * (ze + flushGap);
        seal.quad(
          Vector3(a.x, a.y, z),
          Vector3(b.x, b.y, z),
          Vector3(b.x, b.y + 0.014, z),
          Vector3(a.x, a.y + 0.014, z),
          Fitted(_seal, density: 40),
          toward: Vector3(0, 0, k),
        );
      }
    }
    pieces
      ..add(
        CarPiece(
          popTopLid,
          _local(lid),
          position: hinge.clone(),
          paint: true,
          extra: true,
          mover: popTopLid,
        ),
      )
      ..add(
        CarPiece(
          '$popTopLid.seal',
          _local(seal),
          position: hinge.clone(),
          room: 'tex:$shellTopTexture',
          extra: true,
          mover: popTopLid,
        ),
      );
    movers.add(CarMover(popTopLid, hinge.clone(), Vector3(0, 0, 1), -open));
    // The tent: wedge k (0 stays on the roof, 1 to count - 1 turn by k
    // wedges with the lid, the lid itself is the last), each a little in
    // from the one before (folded inside each other when part open).
    final cloth = Fitted(_canvas, density: 16);
    // (Under a hardtop's lid, its sides lower with the lid's crown: each
    // wedge's top edge by the drop, its bottom edge by the drop as the
    // wedge under it turns it, so they meet at every amount open.)
    Vector3 dropTop(double u, double z) => Vector3(0, -sink(hinge.x - u, z), 0);
    Vector3 dropLow(double u, double z) {
      final d = sink(hinge.x - u, z);
      return Vector3(d * math.sin(w), -d * math.cos(w), 0);
    }

    for (var k = 0; k < count; k++) {
      final f = room();
      final inset = 0.008 + 0.005 * k, r = length - inset;
      final zc = ze - inset;
      const seg = 6;
      for (final s in [1.0, -1.0]) {
        final z = s * zc;
        for (var i = 0; i < seg; i++) {
          final u0 = r * i / seg, u1 = r * (i + 1) / seg;
          // (The bottom edge: the roof under the wedge that stays, the
          // line its wedge turns from on the others.)
          Vector3 low(double u) => k == 0
              ? Vector3(hinge.x - u, foot(hinge.x - u, zc), z)
              : at(u, 0, z) + dropLow(u, z);
          final a = low(u0), b = low(u1);
          final c = at(u1, w, z) + dropTop(u1, z);
          final d = at(u0, w, z) + dropTop(u0, z);
          f.quad(a, b, c, d, cloth, toward: Vector3(0, 0, s));
          f.quad(d, c, b, a, cloth, toward: Vector3(0, 0, -s));
        }
      }
      // Its back, across the car.
      final xs = [for (var i = 0; i <= 4; i++) -zc + 2 * zc * i / 4];
      for (var i = 0; i < 4; i++) {
        Vector3 low(double z) => k == 0
            ? Vector3(hinge.x - r, foot(hinge.x - r, z), z)
            : at(r, 0, z) + dropLow(r, z);
        final a = low(xs[i]), b = low(xs[i + 1]);
        final c = at(r, w, xs[i + 1]) + dropTop(r, xs[i + 1]);
        final d = at(r, w, xs[i]) + dropTop(r, xs[i]);
        final back = Vector3(-math.cos(base), 0.2, 0);
        f.quad(a, b, c, d, cloth, toward: back);
        f.quad(d, c, b, a, cloth, toward: -back);
      }
      final name = 'top.canvas.$k';
      if (k == 0) {
        pieces.add(
          CarPiece(name, f.build(), room: 'tex:$shellTopTexture', extra: true),
        );
      } else {
        pieces.add(
          CarPiece(
            name,
            _local(f),
            position: hinge.clone(),
            room: 'tex:$shellTopTexture',
            extra: true,
            mover: name,
          ),
        );
        movers.add(
          CarMover(
            name,
            hinge.clone(),
            Vector3(0, 0, 1),
            -k * w,
            opensWith: popTopLid,
          ),
        );
      }
    }
    return (pieces, movers);
  }
}

// ---- Bubble windows and roof windows -------------------------------------

/// A convex outline [p] (in order) with its corners rounded off [times]
/// times (corner cutting): a smooth curve inside it.
List<Vector3> _rounded(List<Vector3> p, {int times = 3}) {
  var out = p;
  for (var k = 0; k < times; k++) {
    out = [
      for (var i = 0; i < out.length; i++) ...[
        out[i] * 0.75 + out[(i + 1) % out.length] * 0.25,
        out[i] * 0.25 + out[(i + 1) % out.length] * 0.75,
      ],
    ];
  }
  return out;
}

/// Where the ray from [c] through [q] leaves the convex outline [hull]
/// (all in one plane).
Vector3 _onHull(List<Vector3> hull, Vector3 c, Vector3 q, Vector3 n) {
  final d = q - c;
  var best = q;
  var bestT = double.infinity;
  for (var i = 0; i < hull.length; i++) {
    final a = hull[i], b = hull[(i + 1) % hull.length];
    // Solve c + d t = a + (b - a) s in the plane.
    final e = b - a;
    final den = d.cross(e).dot(n);
    if (den.abs() < 1e-12) continue;
    final t = (a - c).cross(e).dot(n) / den;
    final s = (a - c).cross(d).dot(n) / den;
    if (t > 0 && s >= -1e-6 && s <= 1 + 1e-6 && t < bestT) {
      bestT = t;
      best = c + d * t;
    }
  }
  return best;
}

/// A bubble: over the outline [hull] (convex, in order, in a plane
/// facing [n]), a flat border of glass round a dome rising [rise] out
/// along [n] ([border]: no flat border, the dome is the whole outline
/// rounded).
List<Vector3> _bubble(
  Facets f,
  List<Vector3> hull,
  Vector3 n,
  double rise,
  Cover? cover, {
  bool border = true,
  double inset = 0.03,
}) {
  final c = hull.fold(Vector3.zero(), (a, b) => a + b) / hull.length.toDouble();
  final inner = [for (final p in hull) p + (c - p).normalized() * inset];
  final ring = _rounded(inner, times: 2);
  if (border) {
    final outer = [for (final q in ring) _onHull(hull, c, q, n)];
    for (var i = 0; i < ring.length; i++) {
      final j = (i + 1) % ring.length;
      f.quad(outer[i], outer[j], ring[j], ring[i], cover, toward: n);
    }
  }
  const steps = [1.0, 0.86, 0.62, 0.32];
  List<Vector3> at(double s) => [
    for (final q in ring) c + (q - c) * s + n * (rise * (1 - s * s)),
  ];
  for (var k = 0; k + 1 < steps.length; k++) {
    final a = at(steps[k]), b = at(steps[k + 1]);
    for (var i = 0; i < ring.length; i++) {
      final j = (i + 1) % ring.length;
      f.quad(a[i], a[j], b[j], b[i], cover, toward: n);
    }
  }
  final top = at(steps.last), apex = c + n * rise;
  for (var i = 0; i < ring.length; i++) {
    final j = (i + 1) % ring.length;
    f.face([top[i], top[j], apex], cover, toward: n);
  }
  return ring;
}

/// A dome over the outline [ring] (in a plane facing [n]), rising
/// [rise] at its middle.
void _dome(Facets f, List<Vector3> ring, Vector3 n, double rise, Cover? cover) {
  final c = ring.fold(Vector3.zero(), (a, b) => a + b) / ring.length.toDouble();
  const steps = [1.0, 0.8, 0.5];
  List<Vector3> at(double s) => [
    for (final q in ring) c + (q - c) * s + n * (rise * (1 - s * s)),
  ];
  for (var k = 0; k + 1 < steps.length; k++) {
    final a = at(steps[k]), b = at(steps[k + 1]);
    for (var i = 0; i < ring.length; i++) {
      final j = (i + 1) % ring.length;
      f.quad(a[i], a[j], b[j], b[i], cover, toward: n);
    }
  }
  final top = at(steps.last), apex = c + n * rise;
  for (var i = 0; i < ring.length; i++) {
    final j = (i + 1) % ring.length;
    f.face([top[i], top[j], apex], cover, toward: n);
  }
}

/// The plane of the outline [hull] facing [n]: its middle, the way
/// along the car in it and the way up in it.
(Vector3, Vector3, Vector3) _planeOf(List<Vector3> hull, Vector3 n) {
  final c = hull.fold(Vector3.zero(), (a, b) => a + b) / hull.length.toDouble();
  var u = Vector3(1, 0, 0) - n * n.x;
  if (u.length < 0.2) u = Vector3(0, 0, 1) - n * n.z;
  u.normalize();
  final w = n.cross(u).normalized();
  return (c, u, w.y < 0 ? -w : w);
}

/// A porthole's round outline or a teardrop's (round at the back,
/// pointed to the front) inside the window [hull] facing [n].
List<Vector3> _shapedRing(List<Vector3> hull, Vector3 n, Bubbles kind) {
  final (c, u, w) = _planeOf(hull, n);
  final pts = [for (final q in hull) ((q - c).dot(u), (q - c).dot(w))];
  var a0 = double.infinity, a1 = -double.infinity;
  var b0 = double.infinity, b1 = -double.infinity;
  for (final (a, b) in pts) {
    a0 = math.min(a0, a);
    a1 = math.max(a1, a);
    b0 = math.min(b0, b);
    b1 = math.max(b1, b);
  }
  // How far (a, b) is inside the window's edge (less than 0: outside).
  double inside(double a, double b) {
    var best = double.infinity;
    var crossings = 0;
    for (var i = 0; i < pts.length; i++) {
      final (pa, pb) = pts[i];
      final (qa, qb) = pts[(i + 1) % pts.length];
      final ea = qa - pa, eb = qb - pb;
      final l2 = ea * ea + eb * eb;
      final t = l2 < 1e-12
          ? 0.0
          : (((a - pa) * ea + (b - pb) * eb) / l2).clamp(0.0, 1.0);
      final da = a - (pa + ea * t), db = b - (pb + eb * t);
      best = math.min(best, math.sqrt(da * da + db * db));
      if ((pb > b) != (qb > b) && a < pa + (b - pb) * ea / (qb - pb)) {
        crossings++;
      }
    }
    return crossings.isOdd ? best : -best;
  }

  // (The window's roomiest spot, the shape kept inside its edges: a
  // window cut slanting, as a coupe's quarter light, has its room low
  // and to the back.)
  // (Of the roomiest, the one nearest the window's middle.)
  final ca = (a0 + a1) / 2, cb = (b0 + b1) / 2;
  double score(double a, double b) =>
      inside(a, b) - 0.1 * math.sqrt((a - ca) * (a - ca) + (b - cb) * (b - cb));
  var ma = ca, mb = cb;
  var room = score(ma, mb);
  for (var i = 0; i <= 16; i++) {
    for (var k = 0; k <= 16; k++) {
      final a = a0 + (a1 - a0) * i / 16, b = b0 + (b1 - b0) * k / 16;
      final d = score(a, b);
      if (d > room) {
        ma = a;
        mb = b;
        room = d;
      }
    }
  }
  final width = a1 - a0, height = b1 - b0;
  const sides = 16;
  var shape = <(double, double)>[];
  if (kind == Bubbles.porthole) {
    final r = 0.36 * math.min(width, height);
    shape = [
      for (var i = 0; i < sides; i++)
        (
          r * math.cos(2 * math.pi * i / sides),
          r * math.sin(2 * math.pi * i / sides),
        ),
    ];
  } else {
    // A teardrop: a round back of radius r, its point ahead.
    final len = math.min(0.78 * width, 2.6 * 0.36 * height);
    final r = math.min(0.33 * height, len * 0.36);
    final back = -(len / 2 - r), tip = len / 2;
    final d = tip - back;
    final t0 = math.acos((r / d).clamp(-1.0, 1.0));
    shape = [(tip, 0.0)];
    for (var i = 0; i < sides - 1; i++) {
      final t = t0 + (2 * math.pi - 2 * t0) * i / (sides - 2);
      shape.add((back + r * math.cos(t), r * math.sin(t)));
    }
  }
  // Smaller until it is a finger's width inside the edge all round.
  const margin = 0.02;
  for (var tries = 0; tries < 30; tries++) {
    if (shape.every((p) => inside(ma + p.$1, mb + p.$2) >= margin)) break;
    shape = [for (final (a, b) in shape) (a * 0.92, b * 0.92)];
  }
  return [for (final (a, b) in shape) c + u * (ma + a) + w * (mb + b)];
}

/// A panel over the window [hull] (facing [n]) with the hole [ring] in
/// it: from each stretch of the ring out to the window's edge, the
/// window's corners between included.
void _panelRound(
  Facets f,
  List<Vector3> hull,
  List<Vector3> ring,
  Vector3 n,
  Cover cover,
) {
  final (_, u, w) = _planeOf(hull, n);
  final c = ring.fold(Vector3.zero(), (a, b) => a + b) / ring.length.toDouble();
  double ang(Vector3 q) => math.atan2((q - c).dot(w), (q - c).dot(u));
  // (The ring runs round one way; the corners are taken in that order.)
  final turn =
      (ang(ring[1]) - ang(ring[0]) + 3 * math.pi) % (2 * math.pi) - math.pi;
  final sign = turn >= 0 ? 1.0 : -1.0;
  for (var i = 0; i < ring.length; i++) {
    final j = (i + 1) % ring.length;
    final ai = ang(ring[i]);
    final span = (sign * (ang(ring[j]) - ai)) % (2 * math.pi);
    final corners = [
      for (final v in hull)
        if ((sign * (ang(v) - ai)) % (2 * math.pi) case final t
            when t > 1e-6 && t < span - 1e-6)
          (t, v),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    final oi = _onHull(hull, c, ring[i], n), oj = _onHull(hull, c, ring[j], n);
    final poly = [ring[i], oi, for (final (_, v) in corners) v, oj, ring[j]];
    f.face(poly, cover, toward: n);
  }
}

/// The black rubber round a bubble's foot [ring] (its middle [c]),
/// lying just out from the glass it is set in (facing [n]).
void _bubbleSeal(Facets f, List<Vector3> ring, Vector3 n) {
  final c = ring.fold(Vector3.zero(), (a, b) => a + b) / ring.length.toDouble();
  const w = 0.014, lift = 0.0025;
  for (var i = 0; i < ring.length; i++) {
    final j = (i + 1) % ring.length;
    Vector3 out(Vector3 q) => q + (q - c).normalized() * w + n * lift;
    f.quad(
      ring[i] + n * lift,
      ring[j] + n * lift,
      out(ring[j]),
      out(ring[i]),
      Fitted(_seal, density: 40),
      toward: n,
    );
  }
}

/// Which way the glass [p] faces (its faces' normals by their area),
/// out on [out]'s side.
Vector3 paneNormal(CarPiece p, Vector3 out) {
  final v = p.mesh.positions, ix = p.mesh.indices;
  var n = Vector3.zero();
  for (var t = 0; t + 2 < ix.length; t += 3) {
    Vector3 q(int k) =>
        Vector3(v[ix[t + k] * 3], v[ix[t + k] * 3 + 1], v[ix[t + k] * 3 + 2]);
    final c = (q(1) - q(0)).cross(q(2) - q(0));
    n += c.dot(out) < 0 ? -c : c;
  }
  return n.length < 1e-12 ? out.normalized() : n.normalized();
}

/// The convex outline of [p]'s points (car space) seen along [n], in
/// order, and [p]'s middle.
List<Vector3> _hullOf(CarPiece p, Vector3 n) {
  final v = p.mesh.positions;
  final pts = <Vector3>[];
  for (var i = 0; i < v.length; i += 3) {
    final q = Vector3(v[i], v[i + 1], v[i + 2]) + p.position;
    if (pts.every((o) => (o - q).length > 1e-4)) pts.add(q);
  }
  final c = pts.fold(Vector3.zero(), (a, b) => a + b) / pts.length.toDouble();
  // (An axis in the plane, and the other.)
  final u =
      (n.cross(Vector3(0, 1, 0)).length > 0.1
              ? n.cross(Vector3(0, 1, 0))
              : n.cross(Vector3(1, 0, 0)))
          .normalized();
  final w = n.cross(u).normalized();
  (double, double) flat(Vector3 q) => ((q - c).dot(u), (q - c).dot(w));
  // Gift wrapping.
  final sorted = [...pts]
    ..sort((a, b) {
      final (ax, ay) = flat(a);
      final (bx, by) = flat(b);
      return ax != bx ? ax.compareTo(bx) : ay.compareTo(by);
    });
  double cross(Vector3 o, Vector3 a, Vector3 b) {
    final (ox, oy) = flat(o);
    final (ax, ay) = flat(a);
    final (bx, by) = flat(b);
    return (ax - ox) * (by - oy) - (ay - oy) * (bx - ox);
  }

  final lower = <Vector3>[], upper = <Vector3>[];
  for (final q in sorted) {
    while (lower.length >= 2 &&
        cross(lower[lower.length - 2], lower.last, q) <= 1e-9) {
      lower.removeLast();
    }
    lower.add(q);
  }
  for (final q in sorted.reversed) {
    while (upper.length >= 2 &&
        cross(upper[upper.length - 2], upper.last, q) <= 1e-9) {
      upper.removeLast();
    }
    upper.add(q);
  }
  return [...lower..removeLast(), ...upper..removeLast()];
}

/// [p] as a mesh in its own space from [f] built in car space.
Mesh _at(Facets f, Vector3 position) {
  final mesh = f.build();
  final v = mesh.positions;
  for (var i = 0; i < v.length; i += 3) {
    v[i] -= position.x;
    v[i + 1] -= position.y;
    v[i + 2] -= position.z;
  }
  return mesh;
}

/// Bubble windows: each side window behind the doors (or the back
/// window, or on a panel van a smoked dome on its side) made a dome.
List<CarPiece> _bubbles(
  List<CarPiece> pieces,
  String body,
  ShellLines L,
  KitSkin skin,
  Bubbles kind,
) {
  final place = bubblePlaceOf(body);
  const glassCover = Mapped(_noUv);
  final out = <CarPiece>[];
  for (final p in pieces) {
    final quarter =
        place == BubblePlace.quarter && p.name.startsWith('glass.quarter.');
    final back = place == BubblePlace.back && p.name == 'glass.back';
    if (!quarter && !back) {
      out.add(p);
      continue;
    }
    final n = paneNormal(
      p,
      quarter ? Vector3(0, 0, p.name.contains('.right') ? 1 : -1) : _aft,
    );
    final hull = _hullOf(p, n);
    var lo = double.infinity, hi = -double.infinity;
    for (final q in hull) {
      final a = q.y;
      lo = math.min(lo, a);
      hi = math.max(hi, a);
    }
    final rise = ((hi - lo) * 0.16).clamp(0.025, 0.075);
    final f = Facets(page: pageTexels.toDouble());
    final where = quarter ? p.name.substring('glass.quarter.'.length) : 'back';
    late final List<Vector3> ring;
    if (kind.shaped) {
      // (A porthole or a teardrop: the dome in a body-colour panel that
      // fills the rest of the window.)
      ring = _shapedRing(hull, n, kind);
      _dome(f, ring, n, math.min(rise, 0.05), glassCover);
      final panel = Facets(page: pageTexels.toDouble())
        ..byNormal = skin.byNormal;
      _panelRound(panel, hull, ring, n, skin.plain);
      out.add(
        CarPiece(
          'bubble.panel.$where',
          _at(panel, p.position),
          position: p.position,
          paint: true,
          mover: p.mover,
        ),
      );
    } else {
      ring = _bubble(f, hull, n, rise, glassCover);
    }
    out.add(p.withMesh(_at(f, p.position)));
    final seal = Facets(page: _topPage);
    _bubbleSeal(seal, ring, n);
    _registerTop();
    out.add(
      CarPiece(
        'bubble.seal.$where',
        seal.build(),
        room: 'tex:$shellTopTexture',
        mover: p.mover,
      ),
    );
  }
  if (place == BubblePlace.panel) {
    // (A panel van: a smoked dome on each side behind the doors, dark
    // behind it.)
    final door = L.doors.map((d) => d.x0).reduce(math.min);
    final xb = door - 0.12,
        xa = math.max(xb - 0.7, L.backX(L.beltY(xb)) + 0.15);
    for (final (side, k) in [('right', 1.0), ('left', -1.0)]) {
      final ya = L.beltY(xa) + 0.08, yb = L.roofEdgeY - 0.1;
      // (On the panel's own skin where it stands out past the glass
      // line: lower down a van's side bulges out.)
      final probe = ShellProbe(pieces, 2, k, glass: false);
      double skin(double x, double y) =>
          math.max(L.glassZ(y), probe.at(x, y) ?? 0);
      Vector3 on(double x, double y, double out) =>
          Vector3(x, y, k * (skin(x, y) + out));
      final hull = [
        on(xa, ya, 0.004),
        on(xb, ya, 0.004),
        on(xb, yb, 0.004),
        on(xa, yb, 0.004),
      ];
      final n = Vector3(0, 0, k);
      final dome = Facets(page: pageTexels.toDouble());
      final foot = kind.shaped
          ? [
              for (final q in _shapedRing(hull, n, kind))
                Vector3(q.x, q.y, k * (skin(q.x, q.y) + 0.004)),
            ]
          : _bubble(dome, hull, n, 0.05, glassCover, border: false);
      if (kind.shaped) _dome(dome, foot, n, 0.04, glassCover);
      final seal = Facets(page: _topPage);
      _bubbleSeal(seal, foot, n);
      final dark = Facets(page: _topPage);
      final c = hull.fold(Vector3.zero(), (a, b) => a + b) / 4;
      final ring = kind.shaped
          ? foot
          : _rounded([
              for (final p in hull) p + (c - p).normalized() * 0.03,
            ], times: 2);
      dark.face(ring, Fitted(_lining, density: 30), toward: n);
      _registerTop();
      out
        ..add(CarPiece('bubble.$side', dome.build(), glass: true))
        ..add(
          CarPiece(
            'bubble.seal.$side',
            seal.build(),
            room: 'tex:$shellTopTexture',
          ),
        )
        ..add(
          CarPiece(
            'bubble.$side.backing',
            dark.build(),
            room: 'tex:$shellTopTexture',
          ),
        );
    }
  }
  return out;
}

(double, double) _noUv(Vector3 _) => (0.0, 0.0);

/// Roof windows: along each edge of the roof a row of small panes, the
/// roof cut away under each, the glass just under its skin, black
/// rubber round each on the skin.
List<CarPiece> _roofWindows(
  List<CarPiece> pieces,
  ShellLines L,
  List<CarMover> movers,
) {
  final roof = pieces.where((p) => p.name == 'roof').firstOrNull;
  if (roof == null) return pieces;
  // How far out the roof's own skin goes (a gullwing's doors carry the
  // rest).
  var zmax = 0.0;
  final v = roof.mesh.positions;
  for (var i = 2; i < v.length; i += 3) {
    zmax = math.max(zmax, (v[i] + roof.position.z).abs());
  }
  for (final mv in movers) {
    if (mv.id.startsWith('door.') && mv.pivot.y > 0.5) {
      zmax = math.min(zmax, mv.pivot.z.abs());
    }
  }
  final zb = math.min(zmax, L.roofEdgeZ) - 0.035;
  final za = math.max(0.03, zb - 0.1);
  final x0 = L.headerX - 0.1, x1 = L.roofRearX + 0.08;
  final count = math.max(2, ((x0 - x1) / 0.3).floor());
  final pitch = (x0 - x1) / count;
  final panes = <(double, double)>[
    for (var i = 0; i < count; i++)
      (x1 + pitch * i + 0.035, x1 + pitch * (i + 1) - 0.035),
  ];
  // The roof cut along every pane's edges, then its faces inside them
  // taken away: the bands the panes are in cut across, the faces between
  // and beside them left whole.
  var rest = roof;
  for (final z in [za, zb, -za, -zb]) {
    rest = splitPieceBy(rest, (x, y, q) => q - z);
  }
  final outside = clipPieceBy(
    rest,
    (x, y, q) => math.min(q.abs() - za, zb - q.abs()),
  );
  var cut = outside;
  for (final k in [1.0, -1.0]) {
    var band = clipPieceBy(rest, (x, y, q) => math.max(za - k * q, k * q - zb));
    if (band == null || identical(band, rest)) continue;
    // (Each piece of the band between panes clipped from the whole band
    // on its own: cutting it again and again would cut its long faces
    // into slivers each time.)
    final gaps = [
      (-double.infinity, panes.first.$1),
      for (var i = 0; i + 1 < panes.length; i++) (panes[i].$2, panes[i + 1].$1),
      (panes.last.$2, double.infinity),
    ];
    for (final (a, b) in gaps) {
      final gap = clipPieceBy(band, (x, y, q) => math.max(a - x, x - b));
      if (gap == null) continue;
      cut = cut == null ? gap : cut.withMesh(_join(cut.mesh, gap.mesh));
    }
  }
  if (cut == null) return pieces;
  final holed = cut;
  // The glass, following the roof just under its skin; the rubber on it.
  final glass = Facets(page: pageTexels.toDouble());
  final rubber = Facets(page: _topPage);
  const glassCover = Mapped(_noUv);
  final seal = Fitted(_seal, density: 40);
  // (Its height from the roof's own faces: between its points they lie
  // off the line it was drawn through.)
  final onRoof = _surface(roof, L);
  Vector3 skin(double x, double z, double by) =>
      Vector3(x, onRoof(x, z) + by, z);
  for (final k in [1.0, -1.0]) {
    for (final (a, b) in panes) {
      final up = Vector3(0, 1, 0);
      // (In steps both ways: following an arched roof, not across it.)
      const nz = 2, nx = 2;
      for (var j = 0; j < nz; j++) {
        final z0 = k * (za + (zb - za) * j / nz);
        final z1 = k * (za + (zb - za) * (j + 1) / nz);
        for (var i = 0; i < nx; i++) {
          final xa = a + (b - a) * i / nx, xb = a + (b - a) * (i + 1) / nx;
          glass.quad(
            skin(xa, z0, -0.004),
            skin(xb, z0, -0.004),
            skin(xb, z1, -0.004),
            skin(xa, z1, -0.004),
            glassCover,
            toward: up,
          );
        }
      }
      // The rubber: a band round the pane on the skin.
      const w = 0.014, lift = 0.003;
      void band(List<(double, double)> inner, List<(double, double)> outer) {
        for (var i = 0; i + 1 < inner.length; i++) {
          rubber.quad(
            skin(inner[i].$1, inner[i].$2, lift),
            skin(inner[i + 1].$1, inner[i + 1].$2, lift),
            skin(outer[i + 1].$1, outer[i + 1].$2, lift),
            skin(outer[i].$1, outer[i].$2, lift),
            seal,
            toward: up,
          );
        }
      }

      final zi0 = k * za, zi1 = k * zb;
      final zo0 = k * (za - w), zo1 = k * (zb + w);
      // Along each long edge (in steps across a curved roof only along
      // the car) and across each end (in steps across the roof).
      final along = [for (var i = 0; i <= nx; i++) i / nx];
      double inX(double t) => a + (b - a) * t;
      double outX(double t) => a - w + (b - a + 2 * w) * t;
      band(
        [for (final t in along) (inX(t), zi0)],
        [for (final t in along) (outX(t), zo0)],
      );
      band(
        [for (final t in along.reversed) (inX(t), zi1)],
        [for (final t in along.reversed) (outX(t), zo1)],
      );
      final across = [for (var j = 0; j <= nz; j++) j / nz];
      band(
        [for (final t in across) (b, zi0 + (zi1 - zi0) * t)],
        [for (final t in across) (b + w, zo0 + (zo1 - zo0) * t)],
      );
      band(
        [for (final t in across.reversed) (a, zi0 + (zi1 - zi0) * t)],
        [for (final t in across.reversed) (a - w, zo0 + (zo1 - zo0) * t)],
      );
    }
  }
  _registerTop();
  return [
    for (final p in pieces)
      if (identical(p, roof)) holed else p,
    CarPiece('glass.roof', glass.build(), glass: true),
    CarPiece('glass.roof.seal', rubber.build(), room: 'tex:$shellTopTexture'),
  ];
}

/// The height of [p]'s faces at [x], [z] seen from above (its highest
/// there); where it has none, [L]'s roof line.
double Function(double x, double z) _surface(CarPiece p, ShellLines L) {
  final v = p.mesh.positions, ix = p.mesh.indices, o = p.position;
  final tris = <List<Vector3>>[
    for (var t = 0; t + 2 < ix.length; t += 3)
      [
        for (var k = 0; k < 3; k++)
          Vector3(
                v[ix[t + k] * 3],
                v[ix[t + k] * 3 + 1],
                v[ix[t + k] * 3 + 2],
              ) +
              o,
      ],
  ];
  return (x, z) {
    double? best;
    for (final [a, b, c] in tris) {
      final d = (b.z - c.z) * (a.x - c.x) + (c.x - b.x) * (a.z - c.z);
      if (d.abs() < 1e-12) continue;
      final l1 = ((b.z - c.z) * (x - c.x) + (c.x - b.x) * (z - c.z)) / d;
      final l2 = ((c.z - a.z) * (x - c.x) + (a.x - c.x) * (z - c.z)) / d;
      final l3 = 1 - l1 - l2;
      if (l1 < -1e-7 || l2 < -1e-7 || l3 < -1e-7) continue;
      final y = l1 * a.y + l2 * b.y + l3 * c.y;
      if (best == null || y > best) best = y;
    }
    return best ?? L.roofY(x, z);
  };
}

// ---- Twin rear doors ------------------------------------------------------

/// Half the gap between twin rear doors (metres): the seam reads in a
/// low picture.
const twinGap = 0.008;

/// [pieces] and [movers] with the rear lid made twin doors ([s]'s
/// `rearDoors`; as they are otherwise). Every piece on the lid goes to
/// the door on its side, cut at the car's middle if it runs across; a
/// lamp, the plate and the rear sticker go whole to the right door. Each
/// door opens about its outer edge, as the lid's pose key says.
(List<CarPiece>, List<CarMover>) twinRearDoors(
  ShellSpec s,
  String body,
  List<CarPiece> pieces,
  List<CarMover> movers,
) {
  if (s.rearDoors == RearDoors.none) return (pieces, movers);
  final (lid, style) = twinLidOf(body);
  final was = movers.where((m) => m.id == lid && m.on == null).firstOrNull;
  if (was == null) return (pieces, movers);
  final [rightId, leftId] = twinDoorIds(body);
  const whole = {'plate.rear', 'sticker.rear'};
  final out = <CarPiece>[];
  final right = <CarPiece>[], left = <CarPiece>[];
  for (final p in pieces) {
    if (p.mover != lid) {
      out.add(p);
      continue;
    }
    var lo = double.infinity, hi = -double.infinity;
    final v = p.mesh.positions;
    for (var i = 2; i < v.length; i += 3) {
      lo = math.min(lo, v[i] + p.position.z);
      hi = math.max(hi, v[i] + p.position.z);
    }
    if (whole.contains(p.name) || p.lamp != null) {
      ((lo + hi) / 2 >= -1e-6 ? right : left).add(p);
    } else if (lo >= -1e-4) {
      right.add(p);
    } else if (hi <= 1e-4) {
      left.add(p);
    } else {
      // (Each half keeps the piece's damage part: its name would not.)
      final part = damagePartOf(p, body);
      CarPiece half(CarPiece h, String side) {
        final named = h.named('${p.name}.$side');
        return part == null ? named : named.inPart(part);
      }

      if (clipPieceBy(p, (x, y, z) => twinGap - z) case final r?) {
        right.add(half(r, 'right'));
      }
      if (clipPieceBy(p, (x, y, z) => z + twinGap) case final l?) {
        left.add(half(l, 'left'));
      }
    }
  }
  // (The seam: dark rubber along the right door's inner edge, a little
  // in, where the halves were cut. It is damaged with the doors.)
  if (_twinSeam(right, style, lid) case final seam?) {
    right.add(seam.inPart('boot'));
  }
  final doors = <CarMover>[];
  for (final (id, side, k) in [(rightId, right, 1.0), (leftId, left, -1.0)]) {
    if (side.isEmpty) continue;
    final (pivot, axis) = _twinHinge(side, style, k);
    final angle = switch (style) {
      TwinStyle.barn => k * 1.4,
      TwinStyle.butterfly => k * 1.15,
    };
    doors.add(CarMover(id, pivot, axis, angle, opensWith: lid));
    out.addAll([for (final p in side) p.on(id)]);
  }
  return (
    out,
    [
      for (final m in movers)
        if (!identical(m, was)) m,
      ...doors,
    ],
  );
}

/// The seam between twin rear doors: along the cut edge of each of
/// [right]'s cut pieces, a dark strip across the gap, set in.
CarPiece? _twinSeam(List<CarPiece> right, TwinStyle style, String lid) {
  final f = Facets(page: _topPage);
  final seal = Fitted(_seal, density: 40);
  final inward = style == TwinStyle.barn ? Vector3(1, 0, 0) : Vector3(0, -1, 0);
  double along(Vector3 q) => style == TwinStyle.barn ? q.y : q.x;
  // (One line along the cut edges of every cut piece, the outermost
  // where two lie over each other: a panel round its glass.)
  final best = <int, Vector3>{};
  for (final p in right) {
    if (!p.name.endsWith('.right')) continue;
    final v = p.mesh.positions;
    for (var i = 0; i < v.length; i += 3) {
      final q = Vector3(v[i], v[i + 1], v[i + 2]) + p.position;
      if ((q.z - twinGap).abs() > 1e-4) continue;
      final key = (along(q) / 0.005).round();
      final was = best[key];
      if (was == null || q.dot(inward) < was.dot(inward)) best[key] = q;
    }
  }
  final edge = best.values.toList()
    ..sort((a, b) => along(a).compareTo(along(b)));
  var any = false;
  for (var i = 0; i + 1 < edge.length; i++) {
    final a = edge[i] + inward * 0.004, b = edge[i + 1] + inward * 0.004;
    if ((b - a).length < 1e-4) continue;
    Vector3 at(Vector3 q, double z) => Vector3(q.x, q.y, z);
    f.quad(
      at(a, twinGap),
      at(b, twinGap),
      at(b, -twinGap),
      at(a, -twinGap),
      seal,
      toward: -inward,
    );
    any = true;
  }
  if (!any) return null;
  _registerTop();
  return CarPiece('$lid.seam', f.build(), room: 'tex:$shellTopTexture');
}

/// Where a twin rear door on side [k] (1 right) hinges: its outer edge,
/// up it (a barn door) or along it (a butterfly lid), from what of it is
/// at the edge's two ends.
(Vector3, Vector3) _twinHinge(List<CarPiece> side, TwinStyle style, double k) {
  final pts = <Vector3>[];
  for (final p in side) {
    final v = p.mesh.positions;
    for (var i = 0; i < v.length; i += 3) {
      pts.add(Vector3(v[i], v[i + 1], v[i + 2]) + p.position);
    }
  }
  // (Along the edge: up it for a door, along the car for a lid.)
  double along(Vector3 q) => style == TwinStyle.barn ? q.y : q.x;
  final a0 = pts.map(along).reduce(math.min);
  final a1 = pts.map(along).reduce(math.max);
  Vector3 outermost(bool high) => pts
      .where((q) => high ? along(q) > a1 - 0.1 : along(q) < a0 + 0.1)
      .reduce((a, b) => a.z * k >= b.z * k ? a : b);
  final lo = outermost(false), hi = outermost(true);
  // (In line with the car's side: a lid's edge drawn in as it rises,
  // a hatch's tumblehome, would tip the door as it opens.)
  final axis = Vector3(hi.x - lo.x, hi.y - lo.y, 0).normalized();
  return (lo, axis);
}
