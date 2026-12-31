// A phone's handset in the hand and at the ear (moves_everyday_phone.dart).
//
// The handset lies along the cup hand as a vape wand does, its back in the
// palm, its earpiece to the thumb's side, at its own size on every figure.
// At the ear it is held off the figure's own head: the earpiece over the
// ear, the mouthpiece as near the lips as the cheek lets it, both moved
// straight out until neither the handset nor the hand round it is in the
// head, the hair or a hat.
part of 'hand_place.dart';

/// The handset's measures in its own axes (the Room Creator's slim corded
/// phone, `slimHandsetPieces`): +y to the earpiece, +z out of its face, 0
/// at the middle of its back.
abstract final class PhoneSet {
  static const long = 0.21, thick = 0.026;

  /// Half its width where the hand is, and at its ends.
  static const waist = 0.022, ends = 0.0275;

  /// How far from its middle the earpiece and the mouthpiece are.
  static const piece = 0.08;
}

/// How far (radians) a handset lies slanted over the palm, its earpiece
/// towards the fingers, and how far (metres) towards its mouthpiece it is
/// held: at the ear the fingers point up, the wrist hangs low under it and
/// the elbow comes down before the chest.
const _slant = 50 * math.pi / 180, _slide = 0.03;

/// Where a handset sits on a hand's joint (bind pose), held at attach
/// point [grip]: down in the cup hand's C ([cupRest]).
({Vector3 position, Quaternion rotation, double scale}) handsetInHand(
  AttachPoint grip,
) {
  final g = grip.gearScale ?? 1, out = grip.joint == 'handL' ? -1.0 : 1.0;
  final lean = math.tan(_slant) * 0.04;
  final (x, y) = cupRest([
    for (final x in const [0.0, PhoneSet.thick])
      for (final y in const [-PhoneSet.waist, PhoneSet.waist])
        for (final side in const [-1, 1]) (x / g, y / g + side * lean),
  ]);
  final long = Vector3(0, -math.sin(_slant), math.cos(_slant));
  final face = Vector3(out, 0, 0);
  return (
    position: grip.offset + Vector3(out * x * g, y * g, 0) + long * _slide,
    rotation: _frame(long.cross(face), long, face),
    scale: 1,
  );
}

/// How one hand of a figure holds a handset ([_phoneHolds]).
class PhoneHold {
  PhoneHold._(this._inHand, this._atEar, this._out);

  /// The handset on the hand's joint, and on the head's at the ear.
  final Matrix4 _inHand, _atEar;

  /// Out from the head on this hand's side (+1 the left).
  final double _out;

  /// The hand's joint for the handset as [set] stands (the world).
  HandGoal holding(Matrix4 set, {Vector3? pole, double by = 1, String? face}) {
    final hand = set.multiplied(Matrix4.inverted(_inHand));
    return HandGoal.joint(
      hand.getTranslation(),
      _turn(hand),
      pole: pole,
      by: by,
      face: face,
      reach: 0.985,
    );
  }

  /// The handset at the ear of the head as it stands in [s], held off it
  /// by ([out], [up], [ahead]) metres of the head's own ways.
  Matrix4 atEar(
    HandScene s, {
    double out = 0,
    double up = 0,
    double ahead = 0,
  }) => s
      .world('head')
      .multiplied(Matrix4.translation(Vector3(_out * out, up, ahead)))
      .multiplied(_atEar);
}

/// [side]'s [PhoneHold] on the figure under [root]; its head as it is
/// bound ([front]), its [lips] and [eyes] in the head's own space, the
/// [head]'s joint at rest.
PhoneHold _phoneHolds(
  Node root,
  String side,
  _HeadFront Function() front, {
  required Vector3 lips,
  required Vector3 eyes,
  required Vector3 head,
}) {
  final points = attachPointsOf[root];
  if (points == null) {
    throw StateError('a figure to hold a phone has attach points: noteFigure');
  }
  AttachPoint point(String name) => points.firstWhere((p) => p.name == name);
  final h = handsetInHand(point('grip_$side'));
  final inHand = Matrix4.compose(h.position, h.rotation, Vector3.all(1));
  final o = side == 'L' ? 1.0 : -1.0;
  final face = (eyes - lips).length;
  // (the lobe, and up to the middle of the ear)
  final ear = point('ear_$side').offset + Vector3(0, 0.3 * face, 0);
  final sides = _HeadSide(front(), o);

  // What must stay out of the head: the handset's outline, front and
  // back, and the hand round it, in the handset's own axes.
  final hand = [
    for (final p in cupHandOf[root]!(side))
      Matrix4.inverted(inHand).transformed3(p.clone()),
  ];
  final middle = Vector3(0, 0, PhoneSet.thick / 2);
  final solid = <Vector3>[
    for (var i = 0; i <= 30; i++)
      for (var j = -4; j <= 4; j++)
        for (final z in const [0.0, PhoneSet.thick])
          () {
            final y = (i / 15 - 1) * PhoneSet.long / 2;
            final w = y.abs() > 0.07 ? PhoneSet.ends : PhoneSet.waist;
            return Vector3(j / 4 * w, y, z);
          }(),
    ..._filled(hand),
    // (and between the two, round the handset)
    for (final p in hand)
      for (var i = 1; i < 8; i++) middle + (p - middle) * (i / 8),
  ];
  final tilt = math
      .atan2(lips.z - ear.z, math.max(0.01, ear.y - lips.y))
      .clamp(0.3, 0.9);
  final along = Vector3(0, math.cos(tilt), -math.sin(tilt));
  final toHead = Vector3(-o, 0, 0);
  Matrix4? best;
  var least = double.infinity;
  for (var deg = 0; deg <= 32; deg += 4) {
    // (the mouth end let in towards the lips)
    final a = deg * math.pi / 180;
    final y = along * math.cos(a) - toHead * math.sin(a);
    final z = toHead * math.cos(a) + along * math.sin(a);
    final x = y.cross(z);
    final way = _frame(x, y, z);
    Vector3 turned(Vector3 p) => _rot(way, p);
    final ep = turned(Vector3(0, PhoneSet.piece, PhoneSet.thick));
    final at = Vector3(0, ear.y - ep.y, ear.z - ep.z);
    var need = double.negativeInfinity;
    for (final p in solid) {
      final q = at + turned(p);
      if (sides.at(q.y, q.z) case final far?) {
        need = math.max(need, far + 0.003 - o * q.x);
      }
    }
    if (need == double.negativeInfinity) need = o * ear.x;
    final off = o * ep.x + need - (sides.at(ear.y, ear.z) ?? o * ear.x);
    final mp = turned(Vector3(0, -PhoneSet.piece, PhoneSet.thick));
    final mouth = o * mp.x + need - o * lips.x;
    final cost = off + 0.5 * mouth;
    if (cost < least) {
      least = cost;
      best = Matrix4.compose(
        Vector3(o * need, at.y, at.z),
        way,
        Vector3.all(1),
      );
    }
  }
  return PhoneHold._(inHand, best!, o);
}

/// [p] and points along the lines between those of it near each other.
List<Vector3> _filled(List<Vector3> p) => [
  ...p,
  for (var i = 0; i < p.length; i++)
    for (var k = i + 1; k < p.length; k++)
      if ((p[i] - p[k]).length2 < 0.05 * 0.05)
        for (final t in const [0.25, 0.5, 0.75]) p[i] + (p[k] - p[i]) * t,
];

/// One side of a head, hair and hat and all: how far out it comes, seen
/// from that side.
class _HeadSide {
  _HeadSide(_HeadFront head, double o) {
    for (final (a, b, c) in head._faces) {
      // (its edges too: a thin lock of hair slips between the cells)
      for (final (p, q) in [(a, b), (b, c), (c, a)]) {
        final n = ((q - p).length / _cell).ceil();
        for (var i = 0; i <= n; i++) {
          final e = p + (q - p) * (n == 0 ? 0.0 : i / n);
          _mark((e.y / _cell).round(), (e.z / _cell).round(), o * e.x);
        }
      }
      final y0 = math.min(a.y, math.min(b.y, c.y));
      final y1 = math.max(a.y, math.max(b.y, c.y));
      final z0 = math.min(a.z, math.min(b.z, c.z));
      final z1 = math.max(a.z, math.max(b.z, c.z));
      final d = (b.y - a.y) * (c.z - a.z) - (c.y - a.y) * (b.z - a.z);
      for (var i = (y0 / _cell).floor(); i <= (y1 / _cell).ceil(); i++) {
        for (var k = (z0 / _cell).floor(); k <= (z1 / _cell).ceil(); k++) {
          var x = math.max(o * a.x, math.max(o * b.x, o * c.x));
          if (d.abs() > 1e-9) {
            final y = i * _cell - a.y, z = k * _cell - a.z;
            final u = (y * (c.z - a.z) - (c.y - a.y) * z) / d;
            final v = ((b.y - a.y) * z - y * (b.z - a.z)) / d;
            // (a cell's width over the face's edge)
            const e = 0.02;
            if (u < -e || v < -e || u + v > 1 + e) continue;
            x = math.min(x, o * (a.x + (b.x - a.x) * u + (c.x - a.x) * v));
          } else if (y1 - y0 > _cell && z1 - z0 > _cell) {
            continue;
          }
          _mark(i, k, x);
        }
      }
    }
  }
  static const _cell = 0.005;
  final _far = <(int, int), double>{};
  void _mark(int i, int k, double x) {
    final was = _far[(i, k)];
    if (was == null || x > was) _far[(i, k)] = x;
  }

  /// How far out the head is at ([y], [z]) of its own space, within a cell
  /// of there; null beside it.
  double? at(double y, double z) {
    final i = (y / _cell).round(), k = (z / _cell).round();
    double? most;
    for (var di = -1; di <= 1; di++) {
      for (var dk = -1; dk <= 1; dk++) {
        final x = _far[(i + di, k + dk)];
        if (x != null && (most == null || x > most)) most = x;
      }
    }
    return most;
  }
}
