part of 'build.dart';

// The levels and ramps (landforms.dart) as meshes. Each one's ground is
// made of flat pieces, each exactly one plane: its top; for a banked one
// a band along each side and, at each corner, two triangles meeting on
// the diagonal (the hip). Each piece is cut into half-metre squares (the
// cells' own lines, so a top's edges are exact) and then cut where the
// land or another landform is higher, so a bank stops in a crease where
// it meets the land. A walled one stands a wall along each side, from
// its top down to whatever is next to it. Corners take their height
// from the plane they are on, so edges and creases stay sharp.

/// How far the triangles of what lies on the land (streets, levels and
/// ramps) sort behind themselves (metres): a little, much less than the
/// land's own (terrainSortBack), so with no depth buffer they draw over
/// the land under them.
const onLandSortBack = 0.25;

/// [d]'s levels and ramps as parts in [parts] (their finishes added to
/// [finishes], by material).
void _landformParts(
  RoomDesign d,
  Map<String, RoomFinish> finishes,
  List<RoomPart> parts, [
  RoomRegion? only,
]) {
  final set = landformsOf(d);
  if (set.isEmpty) return;
  const c = RoomDesign.cell;
  final hw = d.widthM / 2, hd = d.depthM / 2;
  double soil(double x, double z) => soilAtGrid(d, (x + hw) / c, (z + hd) / c);
  // (What is next to landform [i] at (x, z): the land or another one;
  // an earlier one wins a tie, so two at one height are not both drawn.)
  double besides(int i, double x, double z) {
    var h = soil(x, z);
    for (final j in set.near(x, z)) {
      if (j == i) continue;
      final v = set.shapes[j].heightAt(x, z) + (j < i ? 0.002 : 0);
      if (v > h) h = v;
    }
    return h;
  }

  // (The squares to build: the area's, or [only]'s.)
  final all = only ?? RoomRegion.of(d);
  final lowest = d.terrain == null
      ? 0.0
      : d.terrain!.heights.fold<double>(0, math.min);

  final meshes = <String, _StreetMesh>{};
  final repeat = <String, double>{};
  // (Each role's mesh of one material, and how its picture repeats.)
  _StreetMesh meshOf(String role, String m, RoomFinish Function() finish) {
    final f = finishes[m] ??= finish();
    final key = '$role|$m';
    repeat[key] = f.metres;
    return meshes[key] ??= _StreetMesh();
  }

  _StreetMesh meshFor(String role, String id) => role == 'side'
      ? meshOf(
          role,
          groundSideMaterial(d, id),
          () => _groundOr(d, id, side: true),
        )
      : meshOf(role, groundMaterial(d, id), () => _groundOr(d, id));

  for (var i = 0; i < set.shapes.length; i++) {
    final s = set.shapes[i];
    final f = s.form;
    final topMesh = meshFor('top', f.top);
    final sideMesh = meshFor('side', f.side);
    final pieces = <(List<_Pt>, bool)>[
      ([(s.x0, s.z0), (s.x1, s.z0), (s.x1, s.z1), (s.x0, s.z1)], true),
    ];
    if (!s.slope.isInfinite) {
      // (Far enough out to reach the lowest land.)
      final r = math.min(
        (s.peak - lowest) / s.slope + c,
        math.max(d.widthM, d.depthM),
      );
      pieces.addAll([
        (
          [(s.x0, s.z0 - r), (s.x1, s.z0 - r), (s.x1, s.z0), (s.x0, s.z0)],
          false,
        ),
        (
          [(s.x0, s.z1), (s.x1, s.z1), (s.x1, s.z1 + r), (s.x0, s.z1 + r)],
          false,
        ),
        (
          [(s.x0 - r, s.z0), (s.x0, s.z0), (s.x0, s.z1), (s.x0 - r, s.z1)],
          false,
        ),
        (
          [(s.x1, s.z0), (s.x1 + r, s.z0), (s.x1 + r, s.z1), (s.x1, s.z1)],
          false,
        ),
      ]);
      for (final (cx, cz, sx, sz) in [
        (s.x0, s.z0, -1.0, -1.0),
        (s.x1, s.z0, 1.0, -1.0),
        (s.x1, s.z1, 1.0, 1.0),
        (s.x0, s.z1, -1.0, 1.0),
      ]) {
        final far = (cx + sx * r, cz + sz * r);
        pieces.add(([(cx, cz), (cx, cz + sz * r), far], false));
        pieces.add(([(cx, cz), far, (cx + sx * r, cz)], false));
      }
    }
    for (final (poly, isTop) in pieces) {
      final mesh = isTop ? topMesh : sideMesh;
      final m =
          repeat[isTop
              ? 'top|${groundMaterial(d, f.top)}'
              : 'side|${groundSideMaterial(d, f.side)}']!;
      // (The piece's squares, inside the area.)
      var bx0 = double.infinity, bz0 = double.infinity;
      var bx1 = -double.infinity, bz1 = -double.infinity;
      for (final (x, z) in poly) {
        bx0 = math.min(bx0, x);
        bx1 = math.max(bx1, x);
        bz0 = math.min(bz0, z);
        bz1 = math.max(bz1, z);
      }
      final i0 = ((math.max(bx0, all.x0) + hw) / c + 1e-6).floor();
      final i1 = ((math.min(bx1, all.x1) + hw) / c - 1e-6).ceil();
      final j0 = ((math.max(bz0, all.z0) + hd) / c + 1e-6).floor();
      final j1 = ((math.min(bz1, all.z1) + hd) / c - 1e-6).ceil();
      for (var j = j0; j < j1; j++) {
        for (var k = i0; k < i1; k++) {
          final ax = k * c - hw, az = j * c - hd;
          var p = _clipTo(poly, (x, z) => ax - x);
          p = _clipTo(p, (x, z) => x - (ax + c));
          p = _clipTo(p, (x, z) => az - z);
          p = _clipTo(p, (x, z) => z - (az + c));
          if (p.isEmpty) continue;
          // (Only where it is the highest ground.)
          p = _clipTo(p, (x, z) => besides(i, x, z) - s.heightAt(x, z));
          if (p.isEmpty) continue;
          mesh.plane(p, s.heightAt, m);
        }
      }
    }
    if (s.slope.isInfinite) {
      // The walls: along each side, from the top down to what is next to
      // it (into the land a little), where that is lower; trimmed, in
      // panels with a coping along the top.
      final panel = landformPanelMaterial(f.side);
      final wallMesh = f.trim
          ? meshOf(
              'side',
              panel,
              () => panelledFinish(_groundOr(d, f.side, side: true)),
            )
          : sideMesh;
      final wallRepeat = f.trim
          ? repeat['side|$panel']!
          : repeat['side|${groundSideMaterial(d, f.side)}']!;
      final capMat = landformCopingMaterial(f.cap);
      final capMesh = f.trim
          ? meshOf('coping', capMat, () => copingFinish(f.cap))
          : null;
      final capRepeat = f.trim ? repeat['coping|$capMat']! : 1.0;
      for (final (ax, az, bx, bz, nx, nz) in [
        (s.x0, s.z0, s.x1, s.z0, 0.0, -1.0),
        (s.x1, s.z1, s.x0, s.z1, 0.0, 1.0),
        (s.x0, s.z1, s.x0, s.z0, -1.0, 0.0),
        (s.x1, s.z0, s.x1, s.z1, 1.0, 0.0),
      ]) {
        final len = _dist((ax, az), (bx, bz));
        final n = (len / c).round();
        final normal = Vector3(nx, 0, nz);
        (double, double) ends(double x, double z) {
          final hi = s.topAt(x, z);
          final ox = x + nx * 0.01, oz = z + nz * 0.01;
          final next = besides(i, ox, oz);
          // (Into the land a little; onto another landform exactly.)
          final lo = next <= soil(ox, oz) + 1e-6 ? next - 0.05 : next;
          return (math.min(lo, hi), hi);
        }

        for (var t = 0; t < n; t++) {
          final a = (ax + (bx - ax) * t / n, az + (bz - az) * t / n);
          final b = (
            ax + (bx - ax) * (t + 1) / n,
            az + (bz - az) * (t + 1) / n,
          );
          if (only != null && !only.grown(1).touches(a.$1, a.$2, b.$1, b.$2)) {
            continue;
          }
          final (loA, hiA) = ends(a.$1, a.$2);
          final (loB, hiB) = ends(b.$1, b.$2);
          if (hiA - loA < 0.06 && hiB - loB < 0.06) continue;
          // (Not where the land inside stands over the top.)
          if (soil(a.$1, a.$2) > hiA && soil(b.$1, b.$2) > hiB) continue;
          wallMesh.wall(a, b, (loA, loB), (hiA, hiB), normal, wallRepeat);
          if (capMesh != null) {
            // (The coping: on the top along the edge, a little proud of
            // it and over the face; the edge's ends run on by the
            // overhang so the corners close.)
            const w = RoomLandform.copingWidth;
            const rise = RoomLandform.copingRise;
            const over = RoomLandform.copingOverhang;
            final ux = (bx - ax) / len, uz = (bz - az) / len;
            final ea = t == 0 ? over : 0.0, eb = t == n - 1 ? over : 0.0;
            final pa = (a.$1 - ux * ea, a.$2 - uz * ea);
            final pb = (b.$1 + ux * eb, b.$2 + uz * eb);
            _Pt out(_Pt p) => (p.$1 + nx * over, p.$2 + nz * over);
            _Pt inn(_Pt p) => (p.$1 - nx * w, p.$2 - nz * w);
            double y(double x, double z) => s.topAt(x, z) + rise;
            capMesh.plane([out(pa), out(pb), inn(pb), inn(pa)], y, capRepeat);
            final ta = s.topAt(pa.$1, pa.$2), tb = s.topAt(pb.$1, pb.$2);
            capMesh.wall(
              out(pa),
              out(pb),
              (ta - 0.08, tb - 0.08),
              (ta + rise, tb + rise),
              normal,
              capRepeat,
            );
            capMesh.wall(
              inn(pa),
              inn(pb),
              (ta, tb),
              (ta + rise, tb + rise),
              Vector3(-nx, 0, -nz),
              capRepeat,
            );
          }
        }
      }
    }
  }

  final info = [
    for (final s in set.shapes)
      {
        ...s.form.toJson(),
        'rect': [round4(s.x0), round4(s.z0), round4(s.x1), round4(s.z1)],
        // (The top's corners: back left, back right, front right, front
        // left.)
        'corners': [
          for (final (x, z) in [
            (s.x0, s.z0),
            (s.x1, s.z0),
            (s.x1, s.z1),
            (s.x0, s.z1),
          ])
            round4(s.topAt(x, z)),
        ],
        'slope': round4(s.form.slopeDegrees),
      },
  ];
  var first = true;
  for (final e in meshes.entries) {
    if (e.value.isEmpty) continue;
    final role = e.key.split('|').first;
    final material = e.key.substring(role.length + 1);
    parts.add(
      RoomPart(
        'landform_${role}_${material.replaceAll(':', '_')}',
        mesh: e.value.build(onLandSortBack),
        material: material,
        layer: -1,
        extras: {'landform': role, if (first) 'landforms': info},
      ),
    );
    first = false;
  }
}

/// A trimmed wall's material: [side]'s ground in panels.
String landformPanelMaterial(String side) => 'landform:panel_$side';

/// A coping's material in [colour].
String landformCopingMaterial(int colour) =>
    'landform:cap_${(colour & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
