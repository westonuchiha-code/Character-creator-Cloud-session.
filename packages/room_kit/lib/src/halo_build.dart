part of 'build.dart';

// The glow round a light that is on (master list 10j9, night lighting):
// a soft halo round its lamp's head, so a lamp at night is a light and
// not a pale shape. Six flat fans through the light's middle, turned
// evenly every way, the light's colour in their middles fading to
// nothing at their rims; each drawn added over what is behind it
// (material `halo`: engine3d's glowing clear surface; black adds
// nothing), in full where it faces the view and not at all edge on, so
// together they are one round soft glow from every side, with no edge
// and no fan showing as a line. In the model and the file either way,
// shown while the light is on (`<id>_halo`); fainter by day than at
// night, as its light is.

/// The halo's material: unlit, its colours added to what is behind.
const haloMaterial = 'halo';

/// How engine3d draws a halo: its own colour added, nothing filtered,
/// all of it where it faces the view and none edge on.
const haloClear = Clear(tint: 0, cover: 1, edge: -1, shine: 0, glow: true);

/// How far a light's halo reaches from its middle (metres): wider the
/// farther and the stronger it shines.
double haloRadius(LightTag l) =>
    (l.range * 0.11 * math.sqrt(l.power)).clamp(0.3, 1.6);

/// How much of its light's colour a halo adds in its middle at full
/// night (all its fans together), and on its ring, [haloRingAt] of the
/// way out.
const haloHeart = 0.8, haloRing = 0.26, haloRingAt = 0.4;

/// How strong a halo is by day, of its strength at night.
const haloByDay = 0.15;

/// The ways a halo's six fans face: a twenty-sided ball's six axes.
final _haloAxes = () {
  final g = (1 + math.sqrt(5)) / 2;
  return [
    for (final (x, y, z) in [
      (0.0, 1.0, g),
      (0.0, 1.0, -g),
      (1.0, g, 0.0),
      (1.0, -g, 0.0),
      (g, 0.0, 1.0),
      (-g, 0.0, 1.0),
    ])
      Vector3(x, y, z)..normalize(),
  ];
}();

/// The halo of object [id]'s light [l] (object space: the light's
/// place), shown while it is [on]; [glowIn]: the states it shows in;
/// [night]: how much night it is (0 day, 1 night); [withGlow]: it is
/// under its object's glow part.
RoomPart _haloPart(
  String id,
  LightTag l,
  bool on,
  List<String> glowIn,
  double night, {
  bool withGlow = false,
}) {
  final r = haloRadius(l);
  final strength = haloByDay + (1 - haloByDay) * night;
  const sides = 8;
  final pos = <double>[], cols = <int>[], idx = <int>[], nor = <double>[];
  // (Each fan adds as much as it faces the view: together, seen from
  // anywhere, about four fans' worth.)
  int shade(double k) {
    int ch(int s) =>
        ((l.colour >> s & 255) * k * strength / 4).round().clamp(0, 255);
    return 0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
  }

  for (final n in _haloAxes) {
    final u = (n.y.abs() < 0.9 ? Vector3(0, 1, 0) : Vector3(1, 0, 0)).cross(n)
      ..normalize();
    final v = n.cross(u);
    final base = pos.length ~/ 3;
    void vert(double a, double b, double k) {
      pos.addAll([
        l.x + (u.x * a + v.x * b) * r,
        l.y + (u.y * a + v.y * b) * r,
        l.z + (u.z * a + v.z * b) * r,
      ]);
      nor.addAll([n.x, n.y, n.z]);
      cols.add(shade(k));
    }

    vert(0, 0, haloHeart);
    for (final (f, k) in const [(haloRingAt, haloRing), (1.0, 0.0)]) {
      for (var i = 0; i < sides; i++) {
        final t = i * 2 * math.pi / sides;
        vert(math.cos(t) * f, math.sin(t) * f, k);
      }
    }
    for (var i = 0; i < sides; i++) {
      final a = base + 1 + i, b = base + 1 + (i + 1) % sides;
      idx.addAll([base, a, b, a, a + sides, b + sides, a, b + sides, b]);
    }
  }
  final n = pos.length ~/ 3;
  return RoomPart(
    '${id}_halo',
    mesh: Mesh(
      positions: Float32List.fromList(pos),
      normals: Float32List.fromList(nor),
      uvs: Float32List(n * 2),
      indices: Uint32List.fromList(idx),
      colors: Uint32List.fromList(cols),
    ),
    material: haloMaterial,
    extras: {
      'halo': true,
      'of': 'obj_$id',
      'centre': [round4(l.x), round4(l.y), round4(l.z)],
      'radius': round4(r),
      'colour': colourHex(l.colour),
      'strength': round4(strength),
      'glowIn': glowIn,
      // (Under its object's glow part: in the file it shows and hides
      // with that node, and has no switch of its own.)
      if (withGlow) 'withGlow': true,
      if (!on) 'visible': false,
    },
  );
}
