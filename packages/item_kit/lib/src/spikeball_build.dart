/// Builds a spiky ball resting on Y = 0, its front toward +Z. The ball
/// is a closed, convex solid (a sphere, or two caps meeting at a band)
/// cut flat where each spike and the fitting stand: every spike's foot
/// lies on its own flat seat and the spike rises from it, so nothing cuts
/// into the ball and no face lies on another (docs/MODEL_RULES.md). The
/// chain's links pass through each other's holes without touching; the
/// grenade's lever and ring stand a little off the neck and the ball.
library;

import 'dart:math' as math;

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';

import 'design.dart';
import 'geometry.dart';
import 'kit_build.dart';
import 'model.dart';
import 'paint.dart';
import 'spikeballs.dart';

/// The ball's body cut for its spikes and fitting: its faces (the ball's
/// frame, convex round the middle), where each foot's flat seat is
/// ([footC]: its distance from the middle) and how much room each seat
/// has round its foot ([footRoom], metres: never below 0).
class SpikeBody {
  SpikeBody(this.plan) {
    final o = plan.outline, n = plan.sides;
    List<Vector3> ring(int j) => [
      for (var k = 0; k < n; k++)
        Vector3(
          o[j].$1 * math.cos(2 * math.pi * k / n),
          o[j].$2,
          o[j].$1 * math.sin(2 * math.pi * k / n),
        ),
    ];
    for (var j = 0; j + 1 < o.length; j++) {
      final a = ring(j), b = ring(j + 1);
      for (var k = 0; k < n; k++) {
        final q = _dedupe([a[k], a[(k + 1) % n], b[(k + 1) % n], b[k]]);
        if (q.length >= 3) faces.add(q);
      }
    }
    if (plan.fitting != 'none') {
      fitC = _seat(plan.fitDir, plan.fitFoot);
    }
    for (final s in plan.spikes) {
      footC.add(_seat(s.dir, plan.foot));
    }
    caps.addAll(_caps.keys);
  }

  final SpikePlan plan;
  final List<List<Vector3>> faces = [];

  /// The seats (flat faces) among [faces], by index.
  final Set<int> caps = {};
  final _caps = <int, int>{};

  final List<double> footC = [], footRoom = [];
  double fitC = 0, fitRoom = 0;

  static List<Vector3> _dedupe(List<Vector3> q) {
    final pts = <Vector3>[];
    for (final p in q) {
      if (pts.isEmpty || (pts.last - p).length > 1e-9) pts.add(p);
    }
    while (pts.length > 1 && (pts.first - pts.last).length < 1e-9) {
      pts.removeLast();
    }
    return pts;
  }

  static Vector3 _normal(List<Vector3> p) {
    final n = Vector3.zero();
    for (var i = 0; i < p.length; i++) {
      final a = p[i], b = p[(i + 1) % p.length];
      n.x += (a.y - b.y) * (a.z + b.z);
      n.y += (a.z - b.z) * (a.x + b.x);
      n.z += (a.x - b.x) * (a.y + b.y);
    }
    if (n.length < 1e-15) return n;
    n.normalize();
    // (Away from the middle: the body is convex round it.)
    final mid = p.fold(Vector3.zero(), (a, b) => a + b);
    if (n.dot(mid) < 0) n.negate();
    return n;
  }

  /// How far the body reaches along [d] (a unit vector).
  double reach(Vector3 d) {
    var t = double.infinity;
    for (final f in faces) {
      final nf = _normal(f), k = nf.dot(d);
      if (k > 1e-9) t = math.min(t, nf.dot(f.first) / k);
    }
    return t;
  }

  /// Cuts the body flat across [d] where a foot of radius [need] fits on
  /// the cut with room to spare; the cut's distance from the middle.
  double _seat(Vector3 d, double need) {
    final keep = [for (final f in faces) f];
    final keepCaps = {..._caps};
    final r = plan.r;
    final t = reach(d);
    var c = math.sqrt(math.max(0, t * t - need * need * 1.12));
    for (var k = 0; k < 80; k++) {
      faces
        ..clear()
        ..addAll(keep);
      _caps
        ..clear()
        ..addAll(keepCaps);
      final room = _cut(d, c, _caps.length);
      if (room >= need * 1.03 || c < r * 0.3) {
        if (identical(d, plan.fitDir)) {
          fitRoom = room - need;
        } else {
          footRoom.add(room - need);
        }
        return c;
      }
      c -= r * 0.006;
    }
    footRoom.add(-1);
    return c;
  }

  /// Keeps the body on the near side of the plane d·p = [c] and closes
  /// it with a flat face there; the radius of the biggest circle round
  /// the foot's middle inside that face.
  double _cut(Vector3 d, double c, int id) {
    final cut = <Vector3>[];
    final out = <List<Vector3>>[];
    final capOf = <int, int>{};
    for (var i = 0; i < faces.length; i++) {
      final f = faces[i];
      final q = <Vector3>[];
      for (var j = 0; j < f.length; j++) {
        final a = f[j], b = f[(j + 1) % f.length];
        final da = d.dot(a) - c, db = d.dot(b) - c;
        if (da <= 0) q.add(a);
        if (da.abs() < 1e-12) cut.add(a);
        if ((da < 0 && db > 0) || (da > 0 && db < 0)) {
          final x = a + (b - a) * (da / (da - db));
          q.add(x);
          cut.add(x);
        }
      }
      final qq = _dedupe(q);
      if (qq.length >= 3) {
        if (_caps.containsKey(i)) capOf[out.length] = _caps[i]!;
        out.add(qq);
      }
    }
    // The cut's outline, round its middle.
    final o = d * c;
    final e1 = _side(d), e2 = d.cross(e1);
    final pts = <Vector3>[];
    for (final p in cut) {
      if (pts.every((x) => (x - p).length > 1e-9)) pts.add(p);
    }
    pts.sort((a, b) {
      final pa = a - o, pb = b - o;
      return math
          .atan2(pa.dot(e2), pa.dot(e1))
          .compareTo(math.atan2(pb.dot(e2), pb.dot(e1)));
    });
    faces
      ..clear()
      ..addAll(out);
    _caps
      ..clear()
      ..addAll(capOf);
    if (pts.length < 3) return 0;
    _caps[faces.length] = id;
    faces.add(pts);
    var room = double.infinity;
    for (var i = 0; i < pts.length; i++) {
      final a = pts[i], b = pts[(i + 1) % pts.length];
      final ab = b - a;
      if (ab.length < 1e-12) continue;
      room = math.min(room, ab.cross(o - a).length / ab.length);
    }
    return room;
  }
}

/// A unit vector across [d].
Vector3 _side(Vector3 d) =>
    d.cross(d.y.abs() < 0.9 ? Vector3(0, 1, 0) : Vector3(1, 0, 0)).normalized();

/// [d] (a spiky ball) as a model.
ItemModel buildSpikeBall(GameItemDesign d, FacetLook look) {
  final plan = SpikePlan(d);
  final b = _Spiky(plan)..build();
  final pieces = b.parts.pieces();
  final (lo, hi) = piecesBounds(pieces);
  final r = plan.r;
  final mid = b.world(Vector3.zero());
  final top = b.world(Vector3(0, r, 0));
  final bottom = b.world(Vector3(0, -r, 0));
  final big = math.max(hi.x - lo.x, math.max(hi.y - lo.y, hi.z - lo.z));
  final shots = shotsOf(
    lo,
    hi,
    lo,
    hi,
    detail: (b.world(Vector3(0, 0, r * 0.7)), r * 2.2),
    end: (
      plan.fitting == 'none' ? mid : b.world(plan.fitDir * r),
      plan.fitting == 'none' ? big * 1.1 : r * 2.6,
    ),
  );
  final kind = plan.kind;
  final explosive = const {'bomb', 'grenade', 'mine'}.contains(kind.use);
  final volume = 4 / 3 * math.pi * r * r * r;
  final weight = plan.metal
      ? volume * 1800
      : 4 * math.pi * r * r * (plan.finish == 'soft' ? 0.004 : 0.0025) * 1050;
  final points = <String, Vector3>{'top': top, 'bottom': bottom, 'middle': mid};
  points.addAll(b.points);
  final hold = b.points['grip'] ?? mid;
  final info = ItemInfo(
    family: 'spikeball',
    material: const {
      'gloss': 'plastic',
      'soft': 'rubber',
      'rusty': 'rusty iron',
      'military': 'painted metal',
      'cast': 'cast metal',
    }[plan.finish]!,
    hold: hold,
    holdRadius: b.points.containsKey('grip') ? plan.haftR : r,
    bounds: (lo, hi),
    points: points,
    game: {
      'itemKind': kind.id,
      'use': kind.use,
      'body': plan.body,
      'finish': plan.finish,
      'spikes': plan.spikes.length,
      'spikeType': plan.spikes.isEmpty ? null : plan.type,
      'sharp': plan.spikes.isNotEmpty && plan.type == 'horn',
      'soft':
          plan.finish == 'soft' ||
          (plan.plastic && const {'cup', 'ribbed'}.contains(plan.type)),
      'fitting': plan.fitting,
      'throwable': kind.use != 'mine' && kind.use != 'mace' && r < 0.2,
      'explosive': explosive,
      'contactFuse': kind.use == 'mine' && plan.type == 'prong',
      'lit': plan.fitting == 'fuse',
      'bounces': plan.plastic && kind.use == 'toy',
      'wear': (plan.wear * 100).round() / 100,
      'diameterMm': (r * 20000).round() / 10,
      'sizeMm': (big * 10000).round() / 10,
      'weightKg': (weight * 1000).round() / 1000,
    },
  );
  return assemble(
    d: d,
    look: look,
    pieces: pieces,
    page: premultiplied(paintSpikePage(d, look.textureScale)),
    info: info,
    shots: shots,
  );
}

/// A face waiting to be built (the ball's frame).
class _Out {
  _Out(this.piece, this.pts, this.uvs, this.inside, {this.lamp = false});
  final String piece;
  final List<Vector3> pts;
  final List<(double, double)> uvs;
  final Vector3 inside;
  final bool lamp;
}

class _Spiky {
  _Spiky(this.plan);
  final SpikePlan plan;
  final parts = Parts();
  final _out = <_Out>[];
  final points = <String, Vector3>{};
  double lift = 0;

  Vector3 world(Vector3 p) => plan.rest(p) + Vector3(0, lift, 0);

  void build() {
    final body = SpikeBody(plan);
    for (final f in body.faces) {
      final n = SpikeBody._normal(f);
      final cube = spikeCubeFace(n);
      final tx = SpikeAtlas.body(cube);
      _out.add(
        _Out('ball', f, [
          for (final p in f)
            () {
              final (u, v) = spikeCubeUv(p, cube);
              return tx.at(u, v);
            }(),
        ], Vector3.zero()),
      );
    }
    for (final (i, s) in plan.spikes.indexed) {
      lathed(
        'spikes',
        s.dir,
        body.footC[i],
        plan.profile,
        (q) => q.collar ? SpikeAtlas.collar : SpikeAtlas.spike(s.colour),
        8,
      );
    }
    if (plan.fitting != 'none') fitting(body.fitC);
    // (It rests on its lowest point.)
    var low = double.infinity;
    for (final o in _out) {
      for (final p in o.pts) {
        low = math.min(low, plan.rest(p).y);
      }
    }
    lift = -low;
    for (final e in points.entries.toList()) {
      points[e.key] = world(e.value);
    }
    for (final o in _out) {
      final f = parts.of(o.piece, Surf.solid);
      f.transform = world;
      final pts = o.pts, uvs = o.uvs;
      f.face(pts, (p) => uvs[pts.indexOf(p)], inside: o.inside, lamp: o.lamp);
    }
  }

  void face(
    String piece,
    List<Vector3> pts,
    List<(double, double)> uvs,
    Vector3 inside, {
    bool lamp = false,
  }) {
    final p = <Vector3>[], u = <(double, double)>[];
    for (var i = 0; i < pts.length; i++) {
      if (p.isNotEmpty && (p.last - pts[i]).length < 1e-10) continue;
      p.add(pts[i]);
      u.add(uvs[i]);
    }
    while (p.length > 1 && (p.first - p.last).length < 1e-10) {
      p.removeLast();
      u.removeLast();
    }
    if (p.length >= 3) _out.add(_Out(piece, p, u, inside, lamp: lamp));
  }

  /// A solid turned round [dir] standing on the plane dir·p = [c]: its
  /// outline [prof] from the foot (no face at the foot: it stands on a
  /// seat), [sides] round; each segment painted from [tex] of its end
  /// point (u round, v along the outline).
  void lathed(
    String piece,
    Vector3 dir,
    double c,
    List<SpikePt> prof,
    Tex Function(SpikePt q) tex,
    int sides,
  ) {
    final e1 = _side(dir), e2 = dir.cross(e1);
    final o = dir * c;
    final along = <double>[0];
    for (var i = 1; i < prof.length; i++) {
      final a = prof[i - 1], b = prof[i];
      along.add(along.last + math.sqrt(_sq(b.r - a.r) + _sq(b.y - a.y)));
    }
    final total = math.max(1e-9, along.last);
    List<Vector3> ring(SpikePt q) => [
      for (var k = 0; k < sides; k++)
        o +
            dir * q.y +
            (e1 * math.cos(2 * math.pi * k / sides) +
                    e2 * math.sin(2 * math.pi * k / sides)) *
                q.r,
    ];
    for (var i = 0; i + 1 < prof.length; i++) {
      final a = prof[i], b = prof[i + 1];
      final ra = ring(a), rb = ring(b);
      var nr = b.y - a.y, ny = -(b.r - a.r);
      final l = math.sqrt(nr * nr + ny * ny);
      if (l < 1e-12) continue;
      nr /= l;
      ny /= l;
      final t = tex(b), va = along[i] / total, vb = along[i + 1] / total;
      for (var k = 0; k < sides; k++) {
        final k1 = (k + 1) % sides;
        final pts = [ra[k], ra[k1], rb[k1], rb[k]];
        final mid = pts.fold(Vector3.zero(), (s, p) => s + p) / 4;
        final rel = mid - o;
        final rad = rel - dir * rel.dot(dir);
        final radial = rad.length < 1e-12 ? Vector3.zero() : rad.normalized();
        final out = radial * nr + dir * ny;
        face(piece, pts, [
          t.at(k / sides, va),
          t.at((k + 1) / sides, va),
          t.at((k + 1) / sides, vb),
          t.at(k / sides, vb),
        ], mid - out * (plan.r * 1e-3));
      }
    }
  }

  /// A tube through [path] (each ring [shape] across: unit points scaled
  /// by [rx] along the frame's normal and [ry] across it). [startDir]:
  /// the first ring square to it (standing on a face); [openStart]: no
  /// face at the start (it stands on something); [loop]: a closed ring.
  void tube(
    String piece,
    List<Vector3> path,
    double rx,
    double ry,
    Tex tex, {
    int sides = 6,
    Vector3? normal,
    Vector3? startDir,
    bool openStart = false,
    bool loop = false,
    int lampFrom = 1 << 20,
    Tex? lampTex,
  }) {
    final n = path.length;
    Vector3 tangent(int i) {
      if (i == 0 && startDir != null) return startDir.normalized();
      if (loop) return (path[(i + 1) % n] - path[(i - 1 + n) % n]).normalized();
      final a = path[math.max(0, i - 1)], b = path[math.min(n - 1, i + 1)];
      return (b - a).normalized();
    }

    final rings = <List<Vector3>>[];
    var nrm = normal ?? _side(tangent(0));
    for (var i = 0; i < n; i++) {
      final t = tangent(i);
      nrm = (nrm - t * nrm.dot(t)).normalized();
      final bi = t.cross(nrm);
      rings.add([
        for (var k = 0; k < sides; k++)
          () {
            final a = 2 * math.pi * (k + 0.5) / sides;
            final kx = sides == 4 ? math.sqrt2 : 1.0;
            return path[i] +
                nrm * (math.cos(a) * rx * kx) +
                bi * (math.sin(a) * ry * kx);
          }(),
      ]);
    }
    final segs = loop ? n : n - 1;
    for (var i = 0; i < segs; i++) {
      final j = (i + 1) % n;
      final lit = i >= lampFrom;
      final t = lit ? lampTex! : tex;
      final va = i / segs, vb = (i + 1) / segs;
      for (var k = 0; k < sides; k++) {
        final k1 = (k + 1) % sides;
        face(
          piece,
          [rings[i][k], rings[i][k1], rings[j][k1], rings[j][k]],
          [
            t.at(k / sides, va),
            t.at((k + 1) / sides, va),
            t.at((k + 1) / sides, vb),
            t.at(k / sides, vb),
          ],
          (path[i] + path[j]) / 2,
          lamp: lit,
        );
      }
    }
    if (loop) return;
    (double, double) mid(Tex t) => t.mid;
    if (!openStart) {
      face(piece, rings.first, [
        for (final _ in rings.first) mid(tex),
      ], path[1]);
    }
    final endTex = segs - 1 >= lampFrom ? lampTex! : tex;
    face(
      piece,
      rings.last,
      [for (final _ in rings.last) mid(endTex)],
      path[n - 2],
      lamp: segs - 1 >= lampFrom,
    );
  }

  void fitting(double c) {
    final p = plan, r = p.r, dir = p.fitDir, h = p.neckH, nr = p.neckR;
    SpikePt q(double rr, double yy) => SpikePt(rr * nr, yy * h);
    final prof = switch (p.fitting) {
      'fuse' => [
        q(1, 0),
        q(1, 0.45),
        q(1.14, 0.52),
        q(1.14, 0.84),
        q(0.9, 1),
        q(0, 1),
      ],
      'pin' => [q(1, 0), q(1, 0.74), q(0.92, 0.8), q(0.92, 1), q(0, 1)],
      'chain' => [q(1, 0), q(1, 0.6), q(0.75, 1), q(0, 1)],
      _ => [q(1, 0), q(1, 0.45), q(0.78, 1), q(0, 1)],
    };
    lathed('fitting', dir, c, prof, (_) => SpikeAtlas.neck, 10);
    final end = dir * (c + h);
    switch (p.fitting) {
      case 'fuse':
        final path = p.wickPath(c);
        tube(
          'fitting',
          path,
          p.wickR,
          p.wickR,
          SpikeAtlas.wick,
          startDir: dir,
          openStart: true,
          lampFrom: path.length - 2,
          lampTex: SpikeAtlas.glow,
        );
        points['fuseTip'] = path.last;
      case 'pin':
        tube(
          'fitting',
          p.leverPath(c),
          p.barW / 2,
          p.barT / 2,
          SpikeAtlas.lever,
          sides: 4,
          normal: Vector3(0, 0, 1),
        );
        final ring = p.ringPath(c);
        tube(
          'fitting',
          ring,
          p.wickR,
          p.wickR,
          SpikeAtlas.lever,
          normal: Vector3(0, 0, 1),
        );
        points['pinRing'] = ring[ring.length ~/ 2];
      case 'chain':
        final lc = p.linkL - p.linkT, a = (p.linkW - p.linkT) / 2;
        final e1 = _side(dir), e2 = dir.cross(e1);
        var s = c + h + r * 0.012 + p.linkT / 2;
        for (var k = 0; k < 3; k++) {
          final lat = k.isEven ? e1 : e2;
          final path = <Vector3>[];
          Vector3 at(double x, double y) => dir * y + lat * x;
          for (var i = 0; i <= 5; i++) {
            final f = -math.pi / 2 + math.pi * i / 5;
            path.add(at(a * math.sin(f), s + a - a * math.cos(f)));
          }
          for (var i = 0; i <= 5; i++) {
            final f = math.pi * i / 5;
            path.add(at(a * math.cos(f), s + lc - a + a * math.sin(f)));
          }
          tube(
            'fitting',
            path,
            p.linkT / 2,
            p.linkT / 2,
            SpikeAtlas.chain,
            normal: dir.cross(lat),
            loop: true,
          );
          if (k == 2) points['chainEnd'] = dir * (s + lc);
          s += lc - p.linkT * 1.4;
        }
      case 'handle':
        final l = p.haftL;
        tube(
          'fitting',
          [for (var i = 0; i <= 4; i++) end + dir * (l * i / 4)],
          p.haftR,
          p.haftR,
          SpikeAtlas.grip,
          sides: 8,
          startDir: dir,
          openStart: true,
        );
        points['grip'] = end + dir * (l * 0.6);
        points['haftEnd'] = end + dir * l;
    }
  }
}

double _sq(double v) => v * v;
