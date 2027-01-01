part of 'build.dart';

// Viaducts built (road_viaduct.dart): what a street's bridge has instead
// of plain parapets, underside and square piers. Its road is any bridge's
// (street_build.dart).

/// How many flats a viaduct's round pier is turned in.
const _vdRound = 10;

/// The barriers, girder, piers and lamps of street [k]'s viaduct from [a]
/// to [b] into [concrete] and [parts]; [open]: whether a side is open to a
/// slip road's deck there; [sections]: its barriers' own, each breaking by
/// itself (rails.dart).
void _viaduct(
  RoomDesign d,
  StreetNet net,
  int k,
  int bi,
  double a,
  double b,
  _TrackMesh concrete,
  List<RoomPart> parts,
  List<ParapetSection> sections,
  bool Function(double s, bool right) open,
  bool Function(double s) far,
) {
  final st = net.streets[k];
  final look = st.viaduct!;
  final up = Vector3(0, 1, 0);
  // (Longer lengths than the road's own metre, but round a tight curve.)
  final tight = st.pieces.any(
    (p) => p.kind == RoadPieceKind.curve && p.radius < 40,
  );
  final step = tight ? 1.0 : 2.0;
  Vector3 p(double s, double o, double h) {
    final (x, z, fx, fz) = net.frameAt(k, s);
    return Vector3(
      x - fz * o,
      streetSurfaceAt(d, net, k, s, o) + h,
      z + fx * o,
    );
  }

  (double, double) uvSide(Vector3 q) => ((q.x + q.z) / 1.5, -q.y / 1.5);
  (double, double) uvTop(Vector3 q) => (q.x / 1.5, q.z / 1.5);
  // A length of it from [s0] to [s1] between two lines along it.
  void strip(
    double s0,
    double s1,
    (double, double) Function(double s) from,
    (double, double) Function(double s) to,
    int colour,
    Vector3 facing, {
    bool flat = false,
  }) {
    final (f0, g0) = from(s0);
    final (f1, g1) = from(s1);
    final (t0, u0) = to(s0);
    final (t1, u1) = to(s1);
    concrete.quad(
      p(s0, f0, g0),
      p(s1, f1, g1),
      p(s1, t1, u1),
      p(s0, t0, u0),
      colour,
      facing: facing,
      uvOf: flat ? uvTop : uvSide,
    );
  }

  final base = st.walk > 0 ? math.max(st.kerb, 0.0) : 0.0;
  const h = viaductBarrier, w = viaductBarrierWidth;
  // (Where the barrier's outside starts over the deck's edge.)
  final foot = math.max(base, 0.1);
  final n = math.max(2, ((b - a) / 1.0).ceil());
  for (final right in const [false, true]) {
    final side = right ? 1.0 : -1.0;
    // (Along its barrier: [i] metres out from its foot, [y] up it.)
    (double, double) Function(double) at(double i, double y) => (s) {
      final e = viaductAcross(net, k, s);
      return (right ? e.right - w + i : e.left + w - i, y);
    };
    // (The stretches not open to a slip road, in the road's own metres.)
    final runs = <(double, double)>[];
    for (var j = 0; j < n; j++) {
      final s0 = a + (b - a) * j / n, s1 = a + (b - a) * (j + 1) / n;
      if (open((s0 + s1) / 2, right)) continue;
      runs.add((s0, s1));
    }
    for (final (r0, r1) in joinRuns(runs)) {
      final m = math.max(1, ((r1 - r0) / step).ceil());
      for (var j = 0; j < m; j++) {
        final s0 = r0 + (r1 - r0) * j / m, s1 = r0 + (r1 - r0) * (j + 1) / m;
        if (far(s0)) continue;
        final (_, _, fx, fz) = net.frameAt(k, (s0 + s1) / 2);
        final out = Vector3(-fz * side, 0, fx * side);
        // (The deck's edge: it stays when the barrier breaks, its top
        // under the barrier too.)
        strip(
          s0,
          s1,
          at(-0.04, base + 0.002),
          at(w, foot),
          _bcUnder,
          up,
          flat: true,
        );
        if (foot > 0.1) strip(s0, s1, at(w, foot), at(w, 0.1), _bcFace, out);
        strip(s0, s1, at(w, 0.1), at(w, -bridgeDeck), _bcBeam, out);
      }
      // (Its two ends.)
      for (final (s, way) in [(r0, -1.0), (r1, 1.0)]) {
        if (far(s)) continue;
        final (_, _, fx, fz) = net.frameAt(k, s);
        Vector3 q(double i, double y) {
          final (o, e) = at(i, y)(s);
          return p(s, o, e);
        }

        concrete.quad(
          q(0, -bridgeDeck),
          q(w, -bridgeDeck),
          q(w, base),
          q(0, base),
          _bcFace,
          facing: Vector3(fx * way, 0, fz * way),
          uvOf: uvSide,
        );
      }
    }
    // The barrier itself, section by section, each one's ends seen once
    // the one beside it has gone.
    for (final (g, section) in sections.indexed) {
      if (section.right != right) continue;
      concrete.tag = g * MeshTags.parts;
      final r0 = section.from, r1 = section.to;
      final m = math.max(1, ((r1 - r0) / step).ceil());
      for (var j = 0; j < m; j++) {
        final s0 = r0 + (r1 - r0) * j / m, s1 = r0 + (r1 - r0) * (j + 1) / m;
        if (far(s0)) continue;
        final (_, _, fx, fz) = net.frameAt(k, (s0 + s1) / 2);
        final out = Vector3(-fz * side, 0, fx * side);
        strip(
          s0,
          s1,
          // (A little over the road's edge: no hair of daylight there.)
          at(-0.04, base + 0.004),
          at(viaductFace(0.35), base + 0.35),
          _bcBeam,
          -out,
        );
        strip(
          s0,
          s1,
          at(viaductFace(0.35), base + 0.35),
          at(viaductFace(h), base + h),
          _bcFace,
          -out,
        );
        strip(
          s0,
          s1,
          at(viaductFace(h), base + h),
          at(w, base + h),
          _bcTop,
          up,
          flat: true,
        );
        strip(s0, s1, at(w, base + h), at(w, foot), _bcFace, out);
      }
      for (final (s, way) in [(r0, -1.0), (r1, 1.0)]) {
        if (far(s)) continue;
        final (_, _, fx, fz) = net.frameAt(k, s);
        final f = Vector3(fx * way, 0, fz * way);
        Vector3 q(double i, double y) {
          final (o, e) = at(i, y)(s);
          return p(s, o, e);
        }

        concrete
          ..quad(
            q(0, base),
            q(w, base),
            q(w, base + 0.35),
            q(viaductFace(0.35), base + 0.35),
            _bcFace,
            facing: f,
            uvOf: uvSide,
          )
          ..quad(
            q(viaductFace(0.35), base + 0.35),
            q(w, base + 0.35),
            q(w, base + h),
            q(viaductFace(h), base + h),
            _bcFace,
            facing: f,
            uvOf: uvSide,
          );
      }
    }
    concrete.tag = -1;
  }

  // Under it: the deck's wings, then the box girder's sides and bottom.
  (double, double) Function(double) under(double t, double y) => (s) {
    final e = viaductAcross(net, k, s);
    final mid = (e.left + e.right) / 2, half = (e.right - e.left) / 2;
    return (mid + half * t, y);
  };
  const deep = -bridgeDeck - viaductGirder;
  final m = math.max(1, ((b - a) / step).ceil());
  for (var j = 0; j < m; j++) {
    final s0 = a + (b - a) * j / m, s1 = a + (b - a) * (j + 1) / m;
    if (far(s0)) continue;
    final (_, _, fx, fz) = net.frameAt(k, (s0 + s1) / 2);
    final right = Vector3(-fz, 0, fx);
    for (final t in const [-1.0, 1.0]) {
      strip(
        s0,
        s1,
        under(t, -bridgeDeck),
        under(t * 0.6, -bridgeDeck),
        _bcUnder,
        -up,
        flat: true,
      );
      strip(
        s0,
        s1,
        under(t * 0.6, -bridgeDeck),
        under(t * 0.48, deep),
        _bcBeam,
        right * t - up * 0.3,
      );
    }
    strip(
      s0,
      s1,
      under(-0.48, deep),
      under(0.48, deep),
      _bcUnder,
      -up,
      flat: true,
    );
  }
  for (final (s, way) in [(a, -1.0), (b, 1.0)]) {
    if (far(s)) continue;
    final (_, _, fx, fz) = net.frameAt(k, s);
    Vector3 q(double t, double y) {
      final (o, e) = under(t, y)(s);
      return p(s, o, e);
    }

    concrete.quad(
      q(-0.6, -bridgeDeck),
      q(0.6, -bridgeDeck),
      q(0.48, deep),
      q(-0.48, deep),
      _bcBeam,
      facing: Vector3(fx * way, 0, fz * way),
      uvOf: uvSide,
    );
  }

  // Its round piers, each opening out under the girder.
  for (final (px, pz, foot, top, _, _) in viaductPiers(d, net, k, a, b)) {
    const r = viaductPier / 2;
    final sp = net.spot(k, px, pz);
    if (far(sp.s)) continue;
    // (Its head under a leaning or climbing deck: each side as high as
    // the girder's bottom there, and a hand's width into it.)
    double head(double x, double z) {
      final q = net.spot(k, x, z);
      return streetSurfaceAt(d, net, k, q.s, q.o) + deep + 0.03;
    }

    final neck = math.max(foot + 0.1, top - 0.7);
    final rings = <(double, double Function(double x, double z), int)>[
      (r, (_, _) => foot, _bcPier),
      (r, (_, _) => neck, _bcPier),
      (math.min(r + 0.3, (_vdHalf(net, k, sp.s)) * 0.98), head, _bcFace),
    ];
    concrete.round(px, pz, rings, _vdRound);
  }

  // Its lamps: boxes, and their faces lit and dark (a game shows one).
  final lamps = viaductLamps(d, net, k, a, b);
  if (lamps.isEmpty) return;
  final boxes = _TrackMesh(), lit = _TrackMesh(), dark = _TrackMesh();
  for (final l in lamps) {
    if (far(l.s)) continue;
    final (_, _, fx, fz) = net.frameAt(k, l.s);
    final climb =
        (streetSurfaceAt(d, net, k, l.s + 0.2, l.o) -
            streetSurfaceAt(d, net, k, l.s - 0.2, l.o)) /
        0.4;
    final along = Vector3(fx, climb, fz)..normalize();
    final long = l.under ? 0.6 : 0.35, wide = l.under ? 0.16 : 0.09;
    final across = l.out.cross(along)..normalize();
    // (One in a barrier goes with its section.)
    final right = l.out.x * -fz + l.out.z * fx < 0;
    final g = l.under
        ? -1
        : sections.indexWhere(
            (q) => q.right == right && l.s >= q.from && l.s <= q.to,
          );
    for (final mesh in [boxes, lit, dark]) {
      mesh.tag = g < 0 ? -1 : g * MeshTags.parts;
      if (g >= 0) mesh.groups[g] = concrete.groups[g]!;
    }
    // (Set in: only its front stands proud.)
    boxes.box(
      l.at - l.out * 0.02,
      across,
      l.out,
      along,
      Vector3(wide + 0.05, l.under ? 0.12 : 0.05, long + 0.05),
      _tnBox,
    );
    final f = l.at + l.out * (l.under ? 0.11 : 0.04);
    for (final (mesh, colour) in [
      (lit, _tnGlow(look.light.colour)),
      (dark, 0xFF8E9096),
    ]) {
      mesh.quad(
        f - across * wide - along * long,
        f + across * wide - along * long,
        f + across * wide + along * long,
        f - across * wide + along * long,
        colour,
        facing: l.out,
      );
    }
  }
  if (boxes.isEmpty) return;
  final id = '${st.id}_$bi';
  final extras = {'street': 'viaductLamps', 'bridge': id};
  parts
    ..add(
      RoomPart(
        'street_bridge_${id}_lampboxes',
        mesh: boxes.build(),
        material: 'tex:np_concrete',
        extras: {'street': 'bridge', 'bridge': id},
      ),
    )
    ..add(
      RoomPart(
        viaductLampNode(st.id, bi),
        mesh: lit.build(),
        material: 'glow',
        extras: {
          ...extras,
          'state': 'lit',
          'litWhen': true,
          if (!look.lit) 'visible': false,
        },
      ),
    )
    ..add(
      RoomPart(
        '${viaductLampNode(st.id, bi)}_off',
        mesh: dark.build(),
        material: 'tex:np_concrete',
        extras: {
          ...extras,
          'state': 'lit',
          'litWhen': false,
          if (look.lit) 'visible': false,
        },
      ),
    );
}

/// The node of the lit faces of the lamps of street [id]'s bridge [n].
String viaductLampNode(String id, int n) => 'street_bridge_${id}_${n}_lamps';

double _vdHalf(StreetNet net, int k, double s) {
  final e = viaductAcross(net, k, s);
  return (e.right - e.left) / 2 * 0.48;
}

/// Every viaduct's lamps in [d] as lights, for a world's files.
List<RoomLight> viaductRoomLights(RoomDesign d) => _viaductLights(d);

/// Every viaduct's lamps in [d] as lights ([only]: those that may throw
/// light there).
List<RoomLight> _viaductLights(RoomDesign d, [RoomRegion? only]) {
  final net = streetNetOf(d);
  return [
    for (final (k, st) in net.streets.indexed)
      if (st.viaduct case final look?)
        for (final (bi, (a, b)) in net.bridges(k).indexed)
          for (final (n, l) in viaductLamps(d, net, k, a, b).indexed)
            if (only == null ||
                only.holds(
                  l.at.x,
                  l.at.z,
                  4 * viaductLight(look, under: l.under).range + 8,
                ))
              RoomLight(
                'viaduct_${st.id}_${bi}_$n',
                l.at + l.out * 0.3,
                viaductLight(look, under: l.under),
                on: look.lit,
                node: viaductLampNode(st.id, bi),
              ),
  ];
}

extension on _TrackMesh {
  /// A round column at ([x], [z]) through [rings] from the ground up (how
  /// wide, how high all round it, its colour), smooth round it.
  void round(
    double x,
    double z,
    List<(double, double Function(double x, double z), int)> rings,
    int sides,
  ) {
    final ids = <List<int>>[];
    for (final (r, high, colour) in rings) {
      ids.add([
        for (var q = 0; q <= sides; q++)
          () {
            final t = q * 2 * math.pi / sides;
            final c = math.cos(t), s = math.sin(t);
            final px = x + r * c, pz = z + r * s;
            final y = high(px, pz);
            return _v(
              Vector3(px, y, pz),
              Vector3(c, 0, s),
              t * viaductPier / 2 / 1.5,
              -y / 1.5,
              colour,
            );
          }(),
      ]);
    }
    for (var k = 0; k + 1 < ids.length; k++) {
      for (var q = 0; q < sides; q++) {
        final a = ids[k][q], b = ids[k][q + 1];
        final c = ids[k + 1][q + 1], e = ids[k + 1][q];
        // (Wound to face out.)
        _i.addAll([a, c, b, a, e, c]);
        _t.addAll([tag, tag]);
      }
    }
  }
}
