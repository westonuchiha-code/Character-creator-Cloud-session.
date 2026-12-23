/// How far each wheel can rise before its tyre meets the car (EXPORTS.md,
/// Cars: Tyres, `room`): how far a wheel travels is a game's choice; this
/// is how far the car lets it. Measured on the model as built, the car
/// standing, its own wheel arch's liner left out (a tyre rising goes up
/// into its arch).
library;

import 'dart:math' as math;

import 'model.dart';

/// The step the faces are searched in (metres): the room is right to
/// about this.
const wheelRoomStep = 0.004;

/// The room over the tyre of [wheel] (its pieces that roll, model space:
/// nose +X, up +Y, the car's side along Z) among [pieces]: how far it can
/// rise straight up before a point of a face comes inside it (a cylinder
/// round its hub, out to its tread, across its width). `outer`: the body
/// (everything but the wheels and what moves with them, the arches'
/// liners, the ground and the interior parts); `inside`: the interior
/// parts too. 0 where one is in it already; [none] where nothing is over
/// it within [none].
({double outer, double inside}) wheelRoom(
  List<CarPiece> wheel,
  Iterable<CarPiece> pieces, {
  double none = 0.5,
}) {
  final hub = wheel.first.position;
  var reach = 0.0, z0 = double.infinity, z1 = -double.infinity;
  for (final p in wheel) {
    final ps = p.mesh.positions;
    for (var i = 0; i + 2 < ps.length; i += 3) {
      final x = ps[i] + p.position.x - hub.x;
      final y = ps[i + 1] + p.position.y - hub.y;
      reach = math.max(reach, math.sqrt(x * x + y * y));
      z0 = math.min(z0, ps[i + 2] + p.position.z);
      z1 = math.max(z1, ps[i + 2] + p.position.z);
    }
  }
  var outer = none, inside = none;
  for (final p in pieces) {
    if (p.wheel || p.unsprung || p.ground || isLiner(p)) continue;
    final interior = isInterior(p);
    final ps = p.mesh.positions, ix = p.mesh.indices;
    final ox = p.position.x - hub.x, oy = p.position.y - hub.y;
    final oz = p.position.z;
    for (var t = 0; t + 2 < ix.length; t += 3) {
      final a = ix[t] * 3, b = ix[t + 1] * 3, c = ix[t + 2] * 3;
      final ax = ps[a] + ox, ay = ps[a + 1] + oy, az = ps[a + 2] + oz;
      final bx = ps[b] + ox, by = ps[b + 1] + oy, bz = ps[b + 2] + oz;
      final cx = ps[c] + ox, cy = ps[c + 1] + oy, cz = ps[c + 2] + oz;
      final best = interior ? inside : outer;
      // (Only a face over the tyre's footprint, above its hub, lower
      // than what is found already.)
      if (math.max(az, math.max(bz, cz)) < z0 ||
          math.min(az, math.min(bz, cz)) > z1 ||
          math.max(ay, math.max(by, cy)) < 0 ||
          math.min(ay, math.min(by, cy)) > reach + best ||
          math.max(ax, math.max(bx, cx)) < -reach ||
          math.min(ax, math.min(bx, cx)) > reach) {
        continue;
      }
      double d(double x, double y, double z) =>
          math.sqrt(x * x + y * y + z * z);
      final len = math.max(
        d(bx - ax, by - ay, bz - az),
        math.max(d(cx - ax, cy - ay, cz - az), d(cx - bx, cy - by, cz - bz)),
      );
      final n = (len / wheelRoomStep).ceil().clamp(1, 600);
      var low = best;
      for (var i = 0; i <= n; i++) {
        final fi = i / n;
        for (var k = 0; k <= n - i; k++) {
          final fk = k / n;
          final z = az + (bz - az) * fi + (cz - az) * fk;
          if (z < z0 || z > z1) continue;
          final y = ay + (by - ay) * fi + (cy - ay) * fk;
          if (y < 0) continue;
          final x = ax + (bx - ax) * fi + (cx - ax) * fk;
          if (x.abs() >= reach) continue;
          final lift = y - math.sqrt(reach * reach - x * x);
          if (lift < low) low = lift;
        }
      }
      if (interior) {
        inside = low;
      } else {
        outer = low;
      }
    }
  }
  final o = math.max(0.0, outer);
  return (outer: o, inside: math.max(0.0, math.min(o, inside)));
}

/// An interior part: the cabin's floor, walls and lining (the body's
/// `cabin` piece) or a part skinned from the interior parts' page (but
/// the engine bay's).
bool isInterior(CarPiece p) =>
    p.name == 'cabin' || p.base == 'cabin' || (p.cabin && !p.engine && !p.bay);

/// A wheel arch's liner (any of its damage stages).
bool isLiner(CarPiece p) => p.name == 'well' || p.base == 'well';
