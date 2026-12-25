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
  switch (s.top) {
    case CarTop.open:
      (pieces, parts) = _OpenTop(lines, body, m, skin).cut(pieces, parts);
    case CarTop.highRoof:
      final top = _HighRoof(lines, skin, parts);
      pieces = [...top.under(pieces), ...top.build()];
    case CarTop.popTop:
      final top = _PopTop(lines, skin, parts);
      final (more, opens) = top.build();
      pieces = [...top.under(pieces), ...more];
      parts = [...parts, ...opens];
    case CarTop.stock:
      break;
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

/// A high roof's flat top at [x] along the car on the body with the
/// lines [L].
// ignore: non_constant_identifier_names
double highRoofTop(ShellLines L, double x) => L.roofY(x, 0) + highRoofRise;

/// What a part on the roof stands on: the roof between [x1] (its back)
/// and [x0] (its front), out to [ze] each side.
class _OnRoof {
  _OnRoof(this.L, this.skin, List<CarMover> movers) {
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
  _HighRoof(super.L, super.skin, super.movers);

  /// The box's top over the roof's skin at [x], [z].
  /// (Flat across: on a rounded roof its sides run down to the skin.)
  double top(double x, double z) => highRoofTop(L, x);

  List<CarPiece> build() {
    final shell = paint(), inside = room();
    final glass = {'right': paint(), 'left': paint()};
    // Along the car: the back face upright, the front leaning out over
    // the windscreen (its foot behind its top).
    const peak = 0.06;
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

/// A pop-up top: a lid on the roof hinged at its front; open, its back
/// rises [popTopRise] on a canvas tent. The tent is a fan of wedges, each
/// a part that turns with the lid by its share (`opensWith` the lid), so
/// at every amount open it is closed all round; shut, they are folded
/// inside the lid (and not shown).
class _PopTop extends _OnRoof {
  _PopTop(super.L, super.skin, super.movers);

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
    // (Flat across: on a rounded roof its sides run down to the skin.)
    double lidTop(double u) => at(u, w, 0).y + 0.035;

    final us = [for (var i = 0; i <= n; i++) length * i / n];
    final rings = [
      for (final u in us) section(hinge.x - u, (_) => lidTop(u), r: 0.045),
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
              : at(u, 0, z);
          final a = low(u0), b = low(u1);
          final c = at(u1, w, z), d = at(u0, w, z);
          f.quad(a, b, c, d, cloth, toward: Vector3(0, 0, s));
          f.quad(d, c, b, a, cloth, toward: Vector3(0, 0, -s));
        }
      }
      // Its back, across the car.
      final xs = [for (var i = 0; i <= 4; i++) -zc + 2 * zc * i / 4];
      for (var i = 0; i < 4; i++) {
        Vector3 low(double z) => k == 0
            ? Vector3(hinge.x - r, foot(hinge.x - r, z), z)
            : at(r, 0, z);
        final a = low(xs[i]), b = low(xs[i + 1]);
        final c = at(r, w, xs[i + 1]), d = at(r, w, xs[i]);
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
