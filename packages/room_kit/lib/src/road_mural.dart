/// Murals on a mountain road's retaining walls (road_hill.dart): a picture
/// painted along a street from one point to another, following the wall's
/// curve and climb. This file: a street's murals ([RoadMural]), and where
/// each lies ([muralsOf]); mural_build.dart builds them, mural_art.dart
/// draws them.
library;

import 'dart:math' as math;

import 'design.dart';
import 'mural_art.dart';
import 'read.dart';

/// A picture on the wall along one side of a street, [from] to [to] metres
/// along it, [high] metres high, its foot [up] metres over the road (on a
/// wall that holds the road up: its top that far under the road's edge).
/// Where there is no wall there is no mural; where the wall is lower the
/// wall's top cuts it off.
class RoadMural {
  const RoadMural(
    this.from,
    this.to, {
    this.right = true,
    this.high = 4,
    this.up = 0.6,
    this.art = MuralArt.zap,
    this.colours = MuralColours.original,
    this.back,
  });
  final double from, to;
  final bool right;
  final double high, up;
  final MuralArt art;
  final MuralColours colours;

  /// The coat rolled on under it (null: the wall as it is).
  final int? back;

  static const minLong = 3.0, maxLong = 40.0;
  static const minHigh = 1.5, maxHigh = 12.0, maxUp = 20.0;

  double get long => to - from;

  RoadMural copyWith({
    double? from,
    double? to,
    bool? right,
    double? high,
    double? up,
    MuralArt? art,
    MuralColours? colours,
    int? Function()? back,
  }) => RoadMural(
    from ?? this.from,
    to ?? this.to,
    right: right ?? this.right,
    high: high ?? this.high,
    up: up ?? this.up,
    art: art ?? this.art,
    colours: colours ?? this.colours,
    back: back == null ? this.back : back(),
  );

  RoadMural get fitted {
    final a = math.max(0.0, from);
    return copyWith(
      from: a,
      to: a + (to - from).clamp(minLong, maxLong),
      high: high.clamp(minHigh, maxHigh),
      up: up.clamp(0.0, maxUp),
      back: () => back == null ? null : 0xFF000000 | back!,
    );
  }

  Map<String, Object?> toJson() => {
    'from': from,
    'to': to,
    'side': right ? 'right' : 'left',
    'high': high,
    'up': up,
    'art': art.name,
    'colours': colours.name,
    if (back != null) 'back': colourHex(back!),
  };

  static RoadMural? fromJson(Object? j) {
    if (j is! Map) return null;
    final a = numOf(j['from'])?.toDouble(), b = numOf(j['to'])?.toDouble();
    final art = MuralArt.byName(j['art']);
    if (a == null || b == null || !(b > a) || art == null) return null;
    const m = RoadMural(0, 1);
    return RoadMural(
      a,
      b,
      right: j['side'] != 'left',
      high: numOf(j['high'])?.toDouble() ?? m.high,
      up: numOf(j['up'])?.toDouble() ?? m.up,
      art: art,
      colours: MuralColours.byName(j['colours']) ?? m.colours,
      back: colourFromHex(j['back']),
    ).fitted;
  }

  @override
  bool operator ==(Object other) =>
      other is RoadMural &&
      other.from == from &&
      other.to == to &&
      other.right == right &&
      other.high == high &&
      other.up == up &&
      other.art == art &&
      other.colours == colours &&
      other.back == back;

  @override
  int get hashCode =>
      Object.hash(from, to, right, high, up, art, colours, back);
}

/// How far a mural stands off its wall (metres), and how far under the
/// wall's top it stops (its coping).
const muralOff = 0.035, muralUnderTop = 0.34;

/// A mural's column: [s] metres along its street, how far along the
/// picture ([u], 0 to 1 in the way it is read), its foot and its top, and
/// how far down the picture each is ([v0], [v1]).
typedef MuralColumn = ({
  double s,
  double u,
  double x0,
  double y0,
  double z0,
  double x1,
  double y1,
  double z1,
  double v0,
  double v1,
});

/// Mural [index] of street [street] on its wall: the stretches of it there
/// are ([strips]) and its real length along the wall ([long]).
class MuralSpot {
  MuralSpot(
    this.street,
    this.index,
    this.look,
    this.up,
    this.long,
    this.strips,
    this.wall,
  );
  final int street, index;
  final RoadMural look;

  /// Whether it is on a wall uphill of the road (else on one that holds the
  /// road up, to be seen from below).
  final bool up;
  final double long;
  final List<List<MuralColumn>> strips;

  /// The paint on its wall (null: bare concrete).
  final int? wall;

  (int, int) get texels => muralTexels(long, look.high);

  /// The id of its picture ([muralTexture]).
  String get texture {
    final (w, h) = texels;
    final b = look.back;
    return 'mural_${look.art.name}_${look.colours.name}_'
        '${b == null ? 'wall' : colourHex(b).substring(1).toLowerCase()}_'
        '${w}x$h';
  }
}

/// The node of mural [index] of street [id].
String muralNode(String id, int index) => 'street_mural_${id}_$index';

final _spots = Expando<List<MuralSpot>>();

/// Every mural that lies on a wall in [d].
List<MuralSpot> muralsOf(RoomDesign d) {
  if (!d.streets.any((s) => s.murals.isNotEmpty)) return const [];
  final land = hillLandOf(d);
  if (land == null) return const [];
  return _spots[d] ??= _muralsOf(streetNetOf(d), land.runs);
}

/// Whether a mural is painted anywhere from [a] to [b] metres along street
/// [street], on the wall on its [right] (or left).
bool muralOver(
  RoomDesign d,
  int street,
  double a,
  double b, {
  required bool right,
}) => muralsOf(d).any(
  (m) =>
      m.street == street &&
      m.look.right == right &&
      b > m.look.from &&
      a < m.look.to,
);

/// [run]'s wall [s] metres along its street.
HillPoint _pointAt(HillRun run, double s) {
  final p = run.points;
  var k = 0;
  while (k + 2 < p.length && p[k + 1].s < s) {
    k++;
  }
  final a = p[k], b = p[k + 1];
  final t = ((s - a.s) / (b.s - a.s)).clamp(0.0, 1.0);
  double mix(double q, double r) => q + (r - q) * t;
  return (
    s: s,
    x: mix(a.x, b.x),
    y: mix(a.y, b.y),
    z: mix(a.z, b.z),
    bx: mix(a.bx, b.bx),
    bz: mix(a.bz, b.bz),
    height: mix(a.height, b.height),
    back: mix(a.back, b.back),
    backY: mix(a.backY, b.backY),
  );
}

List<MuralSpot> _muralsOf(StreetNet net, List<HillRun> runs) {
  final out = <MuralSpot>[];
  for (final (i, st) in net.streets.indexed) {
    for (final (k, m) in st.murals.indexed) {
      for (final up in const [true, false]) {
        final parts = <List<HillPoint>>[];
        double tan = 1;
        int? paint;
        for (final r in runs) {
          if (r.street != i || r.right != m.right || r.up != up) continue;
          if (r.face != HillFace.wall) continue;
          final a = math.max(m.from, r.points.first.s);
          final b = math.min(m.to, r.points.last.s);
          if (b - a < 0.5) continue;
          tan = r.face.tan;
          paint = r.look.wallColour;
          parts.add([
            _pointAt(r, a),
            for (final p in r.points)
              if (p.s > a + 0.05 && p.s < b - 0.05) p,
            _pointAt(r, b),
          ]);
        }
        if (parts.isEmpty) continue;
        parts.sort((a, b) => a.first.s.compareTo(b.first.s));
        // (How far along the wall each point is: a wall outside a bend is
        // longer than its road.)
        final along = <List<double>>[];
        var at = parts.first.first.s - m.from;
        for (final (n, p) in parts.indexed) {
          if (n > 0) at += p.first.s - parts[n - 1].last.s;
          final own = [at];
          for (var j = 1; j < p.length; j++) {
            final dx = p[j].x - p[j - 1].x, dz = p[j].z - p[j - 1].z;
            at += math.sqrt(dx * dx + dz * dz);
            own.add(at);
          }
          along.add(own);
        }
        final long = at + m.to - parts.last.last.s;
        // (Read left to right by who looks at it: from the road, or from
        // below on a wall that holds the road up.)
        final turned = m.right == up;
        final strips = <List<MuralColumn>>[];
        for (final (n, p) in parts.indexed) {
          var strip = <MuralColumn>[];
          void flush() {
            if (strip.length > 1) strips.add(strip);
            strip = [];
          }

          for (final (j, q) in p.indexed) {
            // (From its near end up, or down, the wall: the picture's own
            // foot and top, cut off at the wall's far end.)
            final far = q.height - (up ? muralUnderTop : 0.2);
            final near = up ? m.up : math.max(m.up, muralUnderTop);
            final end = math.min(near + m.high, far);
            if (end - near < 0.4) {
              flush();
              continue;
            }
            ({double x, double y, double z}) on(double h) {
              final deep = q.height / tan;
              final t = up
                  ? (h + 0.6) / (q.height + 0.6)
                  : (h + 0.03) / (q.height + 0.53);
              final out = deep * t + (up ? -muralOff : muralOff);
              return (
                x: q.x + q.bx * out,
                y: q.y + (up ? h : -h),
                z: q.z + q.bz * out,
              );
            }

            final low = on(up ? near : end), high = on(up ? end : near);
            final cut = (end - near) / m.high;
            final t = along[n][j] / long;
            strip.add((
              s: q.s,
              u: turned ? 1 - t : t,
              x0: low.x,
              y0: low.y,
              z0: low.z,
              x1: high.x,
              y1: high.y,
              z1: high.z,
              v0: up ? 1 : cut,
              v1: up ? 1 - cut : 0,
            ));
          }
          flush();
        }
        if (strips.isNotEmpty)
          out.add(MuralSpot(i, k, m, up, long, strips, paint));
        break;
      }
    }
  }
  return out;
}

/// Paints offered for a road's wall, and for the coat behind a mural.
const roadWallPaints = [
  ('Teal', 0xFF3E8C94),
  ('Orange red', 0xFFE8503A),
  ('Marigold', 0xFFF2B632),
  ('Purple', 0xFF5E3C8C),
  ('Pink', 0xFFE86A9C),
  ('Blue', 0xFF2C4A8E),
  ('Leaf green', 0xFF7FB04A),
  ('Cream', 0xFFF0E6D0),
  ('Steel grey', 0xFF6E7480),
  ('Ink', 0xFF26242E),
];
