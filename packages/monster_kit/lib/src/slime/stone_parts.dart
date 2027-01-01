part of 'stone.dart';

/// What a slime of stones has besides its body, all of it stone: what stands
/// on its top and on its skin, eyes on stalks, its tendrils and what lies
/// round its foot; and crystals, cubes and geodes that are its own stones.
extension StoneParts on StoneHeap {
  void _grow(List<RockSeat> wanted) {
    final geodes = [
      for (final r in wanted)
        if (r.kind == 'geode') r,
    ];
    _breakOpen(geodes);
    for (final r in wanted) {
      if (r.kind != 'geode') _setIn(r);
    }
    if (wanted.isNotEmpty && seats.isEmpty && geodes.isEmpty) {
      missing['elementParts'] = _noRoom;
    }
    _onTop();
    if (spec.surface == 'spiny') _splinters();
    _limbs();
    _round();
  }

  /// Ways all round: its six sides and eight corners.
  static final _round14 = [
    for (var k = 0; k < 27; k++)
      if (Vector3(k % 3 - 1, k ~/ 3 % 3 - 1, k ~/ 9 - 1) case final v
          when v.length2 == 1 || v.length2 == 3)
        v.normalized(),
  ];

  static const _noRoom = 'no stone of it has room for it';

  // ------------------------------------------------------------ fitting in
  /// Whether [s], to grow on [own], stands in nothing else: no other stone,
  /// no eye, nor the ground.
  bool _fits(Stone s, SlimeStone own) =>
      s.corners.every((p) => p.y > 0.004 * spec.height) &&
      eyes.every(
        (e) => [
          ...eyeRoom(e.$2, e.$3, e.$4),
          ...eyeLane(e.$2, e.$3, e.$4),
        ].every((p) => s.out(p) > 0),
      ) &&
      _clear(s, own);

  /// [make]'s stones grown on [own], as big as goes in.
  bool _put(
    SlimeStone own,
    List<Stone> Function(double k) make, {
    bool snow = false,
  }) {
    for (final k in const [1.0, 0.85, 0.7, 0.55, 0.42]) {
      final made = make(k);
      if (!made.every((q) => _fits(q, own))) continue;
      own.grown.addAll(made);
      if (snow) own.snowy.addAll(made);
      return true;
    }
    return false;
  }

  /// [make]'s stones grown where the first of [places] (on its skin, and out
  /// of it there) has room for them, their root [r] thick.
  bool _first(
    List<(Vector3, Vector3)> places,
    double r,
    List<Stone> Function(Vector3 on, double k) make,
  ) {
    for (final (p, n) in places) {
      final at = _rootAt(p, n, r);
      if (at != null && _put(at.$1, (k) => make(at.$2, k))) return true;
    }
    return false;
  }

  /// A place on its skin ([t] up it, [a] round it), and those about it.
  static List<(double, double)> _about(double t, double a) => [
    for (final dt in const [0.0, 0.05, -0.08, -0.15])
      for (final da in const [0.0, 0.18, -0.18, 0.36, -0.3])
        (math.min(t + dt, 0.97), a + da),
  ];

  /// The stone a root [r] thick goes whole into, near [p] on the body's skin
  /// ([n]: out of it there), and where on it.
  (SlimeStone, Vector3)? _rootAt(Vector3 p, Vector3 n, double r) {
    var x = n.cross(Vector3(0, 0, 1));
    if (x.length < 0.2) x = n.cross(Vector3(1, 0, 0));
    x.normalize();
    final y = n.cross(x);
    final from = p - n * (0.6 * math.min(spec.height, spec.radius));
    for (final far in const [0.0, 0.5, 1.0, 1.6, 2.3, 3.0]) {
      for (var k = 0; k < (far == 0 ? 1 : 8); k++) {
        final a = k * math.pi / 4 + far;
        final at = from + (x * math.cos(a) + y * math.sin(a)) * (r * far);
        SlimeStone? on;
        var high = double.negativeInfinity;
        for (final c in outer) {
          if (c.limb != null || c.loose) continue;
          final t = c.stone.leaves(at, n);
          if (t != null && t > high) (on, high) = (c, t);
        }
        if (on == null || high < 0) continue;
        final top = at + n * high;
        if ([
          for (final (a, b) in const [(1, 0), (-1, 0), (0, 1), (0, -1)])
            top - n * (r * 0.9) + x * (a * r * 0.8) + y * (b * r * 0.8),
        ].every(on.stone.holds)) {
          return (on, top);
        }
      }
    }
    return null;
  }

  /// A rod of stone from [a] to [b], [r] thick.
  Stone _rod(Vector3 a, Vector3 b, double r, {int cuts = 9}) {
    final d = b - a;
    final (x, y) = _across(d.normalized());
    return _rub.chunk(
      (a + b) / 2,
      d * 0.5,
      x * r,
      y * r,
      cuts: cuts,
      rough: 0.18,
    );
  }

  static (Vector3, Vector3) _across(Vector3 d) {
    var x = Vector3(0, 1, 0).cross(d);
    if (x.length < 0.2) x = Vector3(1, 0, 0) - d * d.x;
    x.normalize();
    return (x, d.cross(x));
  }

  // ------------------------------------------------------ on top, on it
  void _onTop() {
    final s = spec, fu = s.faceU;
    final up = Vector3(0, 1, 0), fwd = Vector3(0, 0, 1);
    var got = true;
    // (Its very top, or close by it.)
    final tops = [
      (s.topAt, up),
      for (final far in const [0.15, 0.3])
        for (var k = 0; k < 6; k++)
          (
            s.topAt +
                Vector3(
                      math.sin(k * math.pi / 3),
                      0,
                      -math.cos(k * math.pi / 3),
                    ) *
                    (far * s.radius),
            up,
          ),
    ];
    switch (s.top) {
      case 'horns':
        final len = 0.44 * fu;
        for (final side in const [1.0, -1.0]) {
          final o = Vector3(side, 0, 0);
          got &= _first(
            [
              for (final (t, a) in _about(0.84, 0.65))
                (
                  s.point(t, side * a),
                  (s.normal(t, side * a) + up * 0.6).normalized(),
                ),
            ],
            0.075 * fu,
            (on, k) {
              final l = len * k, r = 0.08 * fu * math.sqrt(k);
              final p1 = on + (o * 0.55 + up).normalized() * (l * 0.42);
              final p2 =
                  p1 + (o * 0.25 + up - fwd * 0.7).normalized() * (l * 0.6);
              final d = (p1 - on).normalized();
              return [
                _rod(on - d * (r * 0.9), p1 + d * (r * 0.35), r),
                _rub.shard(p1 - d * (r * 0.1), p2, r * 0.8, back: 0.4),
              ];
            },
          );
        }
      case 'spikes':
        var n = 0;
        for (final (i, (t, a)) in const [
          (0.99, 0.0),
          (0.9, math.pi),
          (0.78, math.pi),
          (0.64, math.pi),
          (0.5, math.pi),
        ].indexed) {
          final way = (s.normal(t, a) + up * 0.3).normalized();
          final long = fu * (0.32 - 0.035 * i);
          final at = _rootAt(s.point(t, a), s.normal(t, a), long * 0.24);
          if (at == null) continue;
          final (own, on) = at;
          if (_put(
            own,
            (k) => [_rub.shard(on, on + way * (long * k), long * 0.26 * k)],
          )) {
            n++;
          }
        }
        got = n >= 3;
      case 'feelers':
        for (final side in const [1.0, -1.0]) {
          got &= _first(
            [
              for (final (t, a) in _about(0.94, 0.5))
                (s.point(t, side * a), up),
            ],
            0.035 * fu,
            (on, k) {
              final l = 0.44 * fu * k, r = 0.034 * fu;
              final d = Vector3(0.35 * side, 1, 0.3).normalized();
              final e = Vector3(0.25 * side, 1, 0.9).normalized();
              final mid = on + d * (l * 0.55), tip = mid + e * (l * 0.45);
              return [
                _rod(on - d * r, mid + d * (r * 0.4), r, cuts: 7),
                _rod(mid - e * (r * 0.4), tip, r * 0.8, cuts: 7),
                _rub.knob(tip + e * (r * 0.9), r * 1.5, cuts: 9),
              ];
            },
          );
        }
      case 'sprout' || 'leafcrown':
        // (A stalk of stone, and slabs split as thin as leaves.)
        final crown = s.top == 'leafcrown';
        got = _first(tops, 0.04 * fu, (on, k) {
          final r = 0.036 * fu * (0.5 + 0.5 * k);
          final tall = (crown ? 0.17 : 0.2) * fu;
          final n = crown ? 6 : 2;
          return [
            _rod(on - up * r, on + up * tall + fwd * (0.02 * fu), r, cuts: 7),
            for (var i = 0; i < n; i++)
              () {
                final a = (crown ? 0.3 : math.pi / 2) + 2 * math.pi * i / n;
                final out = Vector3(math.sin(a), 0, math.cos(a));
                final l = (crown ? 0.46 : 0.3) * fu * k;
                final d = (out + up * (crown ? 0.42 : 0.5)).normalized();
                final x = up.cross(d).normalized(), y = d.cross(x);
                final from = on + up * (tall * (crown ? 0.7 : 0.88));
                return _rub.chunk(
                  from + d * (l * 0.5),
                  d * (l * 0.55),
                  x * (l * (crown ? 0.24 : 0.3)),
                  y * (l * 0.06),
                  cuts: 9,
                  rough: 0.14,
                );
              }(),
          ];
        });
      case 'cherry':
        // (A boulder, round for a stone, and a bent splinter for its stalk.)
        got = _first(tops, 0.1 * fu, (on, k) {
          final r = 0.15 * fu * k, c = on + up * (r * 0.72);
          final mid = c + Vector3(0.02 * fu, r * 1.7, -0.03 * fu);
          return [
            _rub.knob(c, r, cuts: 15),
            _rod(c + up * (r * 0.8), mid, 0.02 * fu, cuts: 6),
            _rub.shard(
              mid - up * (0.01 * fu),
              mid + Vector3(0.07 * fu, r * 0.9, -0.06 * fu),
              0.018 * fu,
              sides: 4,
            ),
          ];
        });
      case 'snowcap':
        // (A cap of white stone on every stone that is its top.)
        var n = 0;
        for (final c in outer) {
          for (final (f, cut) in [...c.stone.faces]) {
            if (cut.inner || cut.n.y < 0.72) continue;
            final mid = f.reduce((a, b) => a + b) / f.length.toDouble();
            if (mid.y < 0.55 * s.height) continue;
            final thick = 0.05 * fu * (0.8 + 0.5 * slimeHash(n, 4, 12));
            if (_put(c, (k) {
              // (As the face lies, drawn in a little, its edge broken off.)
              final q = cutStone(mid, 4 * s.radius + 4 * s.height, [
                Cut(-cut.n, -cut.n.dot(mid) + 0.3 * thick),
                Cut(cut.n, cut.n.dot(mid) + thick * k),
                for (final o in c.stone.cuts)
                  if (!identical(o, cut) && o.n.dot(cut.n) < 0.9) ...[
                    Cut(o.n, o.d - 0.25 * thick / k),
                    () {
                      final e = (o.n + cut.n * 1.1).normalized();
                      // (Where its rim and its top would meet.)
                      final v = o.n.dot(cut.n);
                      final top = cut.d + thick * k, rim = o.d;
                      final a = (rim - top * v) / (1 - v * v);
                      final b = (top - rim * v) / (1 - v * v);
                      final on = o.n * a + cut.n * b;
                      return Cut(e, e.dot(on) - 0.6 * thick);
                    }(),
                  ],
              ]);
              return [?q];
            }, snow: true)) {
              n++;
            }
            break;
          }
        }
        got = n > 0;
    }
    if (!got) missing['top'] = _noRoom;
  }

  /// Splinters all over it, but for its face.
  void _splinters() {
    final s = spec;
    var n = 0;
    for (var q = 0; n < 12 && q < 160; q++) {
      final t = 0.3 + 0.65 * slimeHash(q, 1, 60);
      final a = (slimeHash(q, 2, 60) - 0.5) * 2 * math.pi;
      if (s.onFace(t, a)) continue;
      final way = s.normal(t, a);
      final long = s.faceU * (0.15 + 0.12 * slimeHash(q, 3, 60));
      final at = _rootAt(s.point(t, a), way, long * 0.24);
      if (at == null || at.$1.grown.length > 2) continue;
      if (_put(
        at.$1,
        (k) => [
          _rub.shard(
            at.$2,
            at.$2 + way * (long * k),
            long * 0.25 * k,
            sides: 4,
          ),
        ],
      )) {
        n++;
      }
    }
    if (n < 4) missing['surface'] = _noRoom;
  }

  /// An eye on the end of a stalk of stone at each side of its top.
  void _stalks() {
    final s = spec, fu = s.faceU;
    final er = 0.12 * fu * s.eyeScale, up = Vector3(0, 1, 0);
    for (final side in const [1.0, -1.0]) {
      final st = _rig.bind[side > 0 ? 'eyeL' : 'eyeR']!;
      var done = false;
      for (final (r, by) in [
        for (final k in const [1.0, 0.8, 0.62, 0.5])
          for (final x in const [0.0, -0.12, 0.12, -0.22])
            for (final z in const [0.0, -0.14, 0.12])
              (er * k, Vector3(x * side, 0, z) * s.radius),
      ]) {
        final at = _rootAt(st + by, up, r * 0.45);
        if (at == null) continue;
        final (own, on) = at;
        final d = Vector3(0.28 * side, 1, 0.2).normalized();
        final look = Vector3(0.12 * side, 0.1, 1).normalized();
        for (final k in const [1.0, 0.8, 0.6]) {
          final tip = on + d * (0.4 * fu * s.eyeScale * k);
          final head = tip + d * (r * 0.8);
          // (A lump with its front broken flat, and the eye set in that.)
          final lump = _rub.knob(head, r * 1.12, cuts: 12);
          final flat = Cut(look, look.dot(head) + r * 0.45);
          final made = cutStone(head, r * 5, [
            for (final (_, c) in lump.faces)
              // (Wide enough there for the whole of it.)
              if (c.n.dot(look) < 0.6)
                Cut(c.n, math.max(c.d, c.n.dot(head) + r * 1.16)),
            flat,
          ]);
          if (made == null) continue;
          final stones = [_rod(on - d * (r * 0.45), tip, r * 0.4), made];
          if (!stones.every((q) => _fits(q, own))) continue;
          own.grown.addAll(stones);
          eyes.add((
            chunks.indexOf(own),
            head + look * (r * 0.45),
            look,
            r,
            side < 0,
          ));
          done = true;
          break;
        }
        if (done) break;
      }
      if (!done) missing['eyes'] = _noRoom;
    }
  }

  // ------------------------------------------------ crystals, geodes, cubes
  /// The faces of its stones that show, the nearest [p] first with room for
  /// [r]: (the stone, the face's middle, out of it, how much room).
  List<(SlimeStone, Vector3, Vector3, double)> _flats(Vector3 p, double r) {
    final out = <(double, (SlimeStone, Vector3, Vector3, double))>[];
    for (final c in outer) {
      if (c.limb != null || c.loose) continue;
      for (final (f, cut) in c.stone.faces) {
        if (cut.inner || cut.open || cut.n.y < -0.3) continue;
        final mid = f.reduce((a, b) => a + b) / f.length.toDouble();
        final room = roomIn(f, cut.n);
        if (room < 0.3 * r) continue;
        final cost = (mid - p).length + 1.6 * math.max(0, r - room);
        out.add((cost, (c, mid, cut.n, room)));
      }
    }
    out.sort((a, b) => a.$1.compareTo(b.$1));
    return [for (final (_, q) in out) q];
  }

  /// [r] grown out of the face nearest where it would be.
  void _setIn(RockSeat r) {
    final want = r.on(0, 0, 0);
    for (final (c, mid, n, room) in _flats(want, r.size).take(8)) {
      if (c.studs.isNotEmpty) continue;
      final (x, y) = _across(n);
      for (final k in const [1.0, 0.8, 0.62, 0.48]) {
        final size = math.min(r.size, room * 1.15) * k;
        if (size < 0.28 * r.size) break;
        final seat = RockSeat(
          r.kind,
          c.joint,
          size,
          (a, b, lift) => mid + x * a + y * b + n * (lift - 0.03 * size),
          seed: r.seed,
          long: r.long,
          flat: r.flat,
        );
        // (The stone it would be: what the others keep off.)
        final pts = <Vector3>[
          for (final p in rockPieces(
            [seat],
            (_) => Vector3.zero(),
            3000,
          ).pieces)
            for (var i = 0; i < p.mesh.positions.length; i += 3)
              Vector3(
                p.mesh.positions[i],
                p.mesh.positions[i + 1],
                p.mesh.positions[i + 2],
              ),
        ];
        final hull = cutStone(mid, size * 20, [
          ...hullOf(pts, _round14),
          Cut(-n, -n.dot(mid) + 0.02 * size),
        ]);
        if (hull == null || !_fits(hull, c)) continue;
        if (c.grown.any((g) => hull.corners.any((p) => g.out(p) < 0))) continue;
        c.studs.add(hull);
        seats.add(seat);
        return;
      }
    }
  }

  /// Some of its stones broken open on what is in them, so that they show from
  /// wherever it is looked at; each as big as the biggest of [wanted] at most.
  void _breakOpen(List<RockSeat> wanted) {
    if (wanted.isEmpty) return;
    final r = wanted.fold(0.0, (m, w) => math.max(m, w.size)) * 0.85;
    final shut = {
      for (final c in chunks)
        // (Not the one an eye is in, nor one with teeth.)
        if (c.heart ||
            c.grown.isNotEmpty ||
            eyes.any((e) => identical(chunks[e.$1], c)))
          c.joint,
    };
    final made = openToView(
      [for (final c in chunks) (c.joint, c.stone)],
      {for (final c in chunks) c.joint: Matrix4.identity()},
      r,
      (joint, whole, n) =>
          shut.contains(joint) ? double.infinity : double.negativeInfinity,
    );
    for (final (i, q) in made) {
      chunks[i].stone = q;
    }
    if (made.isEmpty) missing['elementParts'] = _noRoom;
  }

  // ------------------------------------------------------ tendrils, foot
  /// Each tendril a row of stones, as its body is: each whole, none stuck to
  /// the next, moved as the tendril is and falling as the rest does.
  void _limbs() {
    final s = spec;
    if (s.tendrils == 'none') return;
    final blunt = s.tendrils == 'nubs' || s.tendrils == 'arms';
    final n = switch (s.tendrils) {
      'nubs' || 'arms' => 2,
      'tentacles' => 4,
      _ => 6,
    };
    final parts = s.tendrils == 'nubs' ? 1 : 3;
    var short = false;
    for (var i = 0; i < n; i++) {
      final t = s.tendrilList[i];
      // (As big as goes in clear of the body and of each other, its root flat
      // against the stone it grows from.)
      var done = false;
      for (final (k, root) in const [
        (1.0, 0.7), (0.85, 0.7), (0.7, 0.7), (0.55, 0.7), (0.42, 0.7), //
        (0.8, 0.4), (0.6, 0.35), (0.42, 0.3),
      ]) {
        for (final (yaw, dy) in const [
          (0.0, 0.0), (0.0, 0.07), (0.2, 0.0), (-0.2, 0.0), (0.0, -0.07), //
          (0.2, 0.07), (-0.2, 0.07), (0.4, 0.0), (-0.4, 0.0), (0.0, 0.14),
          (0.4, 0.1), (-0.4, 0.1), (0.6, 0.05), (-0.6, 0.05),
          (0.0, 0.2), (0.3, 0.2), (-0.3, 0.2), (0.0, -0.15), (0.0, 0.27),
        ]) {
          final to = _turned(t, yaw, dy * s.height);
          final at = _rootAt(to.points[0], to.out, to.radii[0] * k * root);
          if (at == null) continue;
          final (own, top) = at;
          var face = own.stone.faces.first.$2;
          for (final (_, c) in own.stone.faces) {
            if (c.n.dot(top) - c.d > face.n.dot(top) - face.d) face = c;
          }
          for (final far in const [0.0, 0.35, 0.7, 1.1]) {
            final row = _row(to, parts, blunt, k, top, far, face);
            if (row == null) continue;
            final on = chunks.indexOf(own);
            final shift = _shift(to, top, far);
            for (final (q, stone) in row.indexed) {
              chunks.add(
                SlimeStone(
                  'stone${chunks.length + 1}',
                  stone,
                  StoneHeap._middle(stone),
                  limb: (i, math.min(q, 2), on),
                  path: [for (final p in to.points) p + shift],
                ),
              );
            }
            done = true;
            break;
          }
          if (done) break;
        }
        if (done) break;
      }
      short |= !done;
    }
    if (short) missing['tendrils'] = _noRoom;
  }

  /// [t] a little further round the body ([yaw]) and up ([dy]).
  SlimeTendril _turned(SlimeTendril t, double yaw, double dy) {
    if (yaw == 0 && dy == 0) return t;
    final q = Quaternion.axisAngle(Vector3(0, 1, 0), yaw);
    final up = Vector3(0, dy, 0);
    return SlimeTendril(
      [for (final p in t.points) _by(q, p) + up],
      t.radii,
      _by(q, t.out),
      t.parent,
    );
  }

  Vector3 _shift(SlimeTendril t, Vector3 top, double far) =>
      top - t.points[0] + t.out * (t.radii[0] * far);

  List<Stone>? _row(
    SlimeTendril t,
    int parts,
    bool blunt,
    double k,
    Vector3 top,
    double far,
    Cut face,
  ) {
    double wide(Stone q) {
      final m = StoneHeap._middle(q);
      return q.corners.fold(0.0, (w, p) => math.max(w, (p - m).length));
    }

    // (Nor one that hangs free of the one before it.)
    final most = 0.02 * math.min(spec.height, 2 * spec.radius);
    bool apart(Stone a, Stone b) =>
        a.corners.every((p) => b.out(p) > most) &&
        b.corners.every((p) => a.out(p) > most);

    final shift = _shift(t, top, far);
    final out = <Stone>[];
    for (var q = 0; q < parts; q++) {
      final a0 = t.points[q] + shift;
      final b0 = t.points[parts == 1 ? 3 : q + 1] + shift;
      final d = (b0 - a0).normalized(), long = (b0 - a0).length;
      final ra = t.radii[q] * k, rb = t.radii[q + 1] * k;
      final last = q == parts - 1;
      final Stone made;
      if (last && !blunt) {
        made = _rub.fang(
          a0 + d * (ra * 0.9),
          b0 + d * (long * 0.35),
          ra * 0.95,
        );
      } else {
        final x = _across(d).$1, y = _across(d).$2;
        // (An arm ends in a fist of rock.)
        final wide = last && blunt ? 1.35 : 1.05;
        final r = (ra + rb) / 2 * wide;
        // (Its root reaches back to the flat it stands on.)
        final back = q == 0 ? r * 0.9 + t.radii[0] * far : 0.0;
        final half = math.max(long / 2 - crack * 0.5, r * 0.7) + back / 2;
        made = _rub.chunk(
          (a0 + b0) / 2 - d * (back / 2),
          d * half,
          x * r,
          y * r,
          cuts: 11,
          rough: 0.2,
          more: [
            q == 0
                ? Cut(
                    -face.n,
                    -face.d - math.max(crack * 0.5, 0.0045 * spec.height),
                  )
                : Cut(-d, -d.dot(a0) - crack * 0.5),
            if (!last) Cut(d, d.dot(b0) - crack * 0.5),
          ],
        );
      }
      final own = SlimeStone('', made, Vector3.zero());
      if (!_fits(made, own)) return null;
      // (A root cut to a sliver by the flat it stands on bears nothing.)
      if (wide(made) < 0.8 * math.max(ra, long / 2)) return null;
      // (Nor beside an eye, where it would hide that from the side.)
      if (eyes.any(
        (e) => made.corners.any(
          (p) =>
              (p - e.$2).length < e.$4 * 2.4 && e.$3.dot(p - e.$2) > 0.3 * e.$4,
        ),
      )) {
        return null;
      }
      if (out.any(
        (o) =>
            o.corners.any((p) => made.out(p) < 0) ||
            made.corners.any((p) => o.out(p) < 0),
      )) {
        // (Bent in on the one before it: cut back where they meet.)
        final prev = out.last;
        final m =
            (d + (t.points[q] - t.points[math.max(0, q - 1)]).normalized())
                .normalized();
        final cut = m.dot(a0);
        final lo = cutStone(StoneHeap._middle(prev), long * 6, [
          for (final (_, c) in prev.faces) c,
          Cut(m, cut - crack * 0.5),
        ]);
        final hi = cutStone(StoneHeap._middle(made), long * 6, [
          for (final (_, c) in made.faces) c,
          Cut(-m, -cut - crack * 0.5),
        ]);
        if (lo == null || hi == null) return null;
        // (Not if that leaves next to nothing of it.)
        if (wide(lo) < 0.6 * wide(prev) || wide(hi) < 0.6 * wide(made)) {
          return null;
        }
        if (apart(lo, hi)) return null;
        if (out.length > 1 && apart(out[out.length - 2], lo)) return null;
        out
          ..last = lo
          ..add(hi);
        continue;
      }
      if (out.isNotEmpty && apart(out.last, made)) return null;
      out.add(made);
    }
    return out;
  }

  /// What lies round its foot: slabs for a pool, thicker for a wet one, and
  /// pebbles for drops.
  void _round() {
    final s = spec;
    if (s.base == 'none') return;
    final drops = s.base == 'droplets';
    final n = drops ? 7 : 9;
    var made = 0;
    for (var i = 0; i < n; i++) {
      final a = -math.pi + (i + 0.3 * slimeHash(i, 2, 51)) * 2 * math.pi / n;
      final out = Vector3(math.sin(a), 0, math.cos(a));
      final x = Vector3(out.z, 0, -out.x);
      final rr = s.radiusAt(0.02, a);
      for (var far = 1.0, done = false; !done && far < 1.9; far += 0.12) {
        final Stone q;
        final more = [Cut(Vector3(0, -1, 0), -0.0045 * s.height)];
        if (drops) {
          final r = s.radius * (0.08 + 0.06 * slimeHash(i, 4, 51));
          q = _rub.chunk(
            s.centre(0) + out * (rr * far + r * 1.6) + Vector3(0, r * 0.55, 0),
            x * r,
            out * (r * 0.9),
            Vector3(0, r * 0.75, 0),
            cuts: 10,
            more: more,
          );
        } else {
          final l = s.radius * (0.17 + 0.07 * slimeHash(i, 4, 51));
          final high = s.radius * (s.base == 'wetPool' ? 0.1 : 0.05);
          q = _rub.chunk(
            s.centre(0) + out * (rr * far + l) + Vector3(0, high * 0.5, 0),
            x * (math.min(l * 1.7, rr * math.pi / n * 1.15)),
            out * l,
            Vector3(0, high, 0),
            cuts: 9,
            rough: 0.16,
            more: more,
          );
        }
        final own = SlimeStone('', q, Vector3.zero());
        if (!_clear(q, own)) continue;
        chunks.add(
          SlimeStone(
            'stone${chunks.length + 1}',
            q,
            StoneHeap._middle(q),
            loose: true,
          ),
        );
        made++;
        done = true;
      }
    }
    if (made == 0) missing['base'] = _noRoom;
  }

  // -------------------------------------------------------------- moving
  /// Which stone a tendril's stone [i] goes on: the one before it, or the one
  /// of the body it grows from.
  int _before(int i) => chunks[i].limb!.$2 == 0 ? chunks[i].limb!.$3 : i - 1;

  /// Where a pose wants a tendril's stone [i]: carried by the one it goes on
  /// (that one at [x], turned [q]), turned as its tendril's joint is.
  (Vector3, Quaternion) _limbAt(int i, SlimePose p, Vector3 x, Quaternion q) {
    final c = chunks[i];
    final (n, k, _) = c.limb!;
    // (Stone on stone bends less than slime does.)
    final own = _rig.tendrilTurns(p, n)[k], pin = c.path[k];
    final turn = q * (k == 0 ? own : StoneHeap._part(own, 0.5));
    return (
      x + _by(q, pin - chunks[_before(i)].at) + _by(turn, c.at - pin),
      turn,
    );
  }

  /// An element's lights on its stones: each on the one it is over, where
  /// that shows (a tendril's on that one's last stone).
  List<ElementSeat> onStone(List<ElementSeat> lights) {
    final out = <ElementSeat>[];
    for (final e in lights) {
      final tip = RegExp(r'^tendril(\d)c$').firstMatch(e.joint);
      final n = tip == null ? null : int.parse(tip[1]!) - 1;
      SlimeStone? on;
      var high = double.negativeInfinity;
      final from = e.at - e.out * (n == null ? 0.5 * spec.radius : 0);
      for (final c in outer) {
        if (c.loose ||
            c.limb?.$1 != n ||
            (c.limb?.$2 ?? 0) < (on?.limb?.$2 ?? 0)) {
          continue;
        }
        final t = n == null
            ? c.stone.leaves(from, e.out)
            : c.stone.leaves(c.at, e.out);
        if (t == null || n == null && t < high) continue;
        (on, high) = (c, t);
      }
      if (on == null) continue;
      final at = (n == null ? from : on.at) + e.out * high;
      if (eyes.any((q) => (q.$2 - at).length < q.$4 * 1.1 + e.tall * 1.5)) {
        continue;
      }
      if (on.grown.any((g) => g.out(at) < e.tall)) continue;
      out.add(
        ElementSeat(
          e.group,
          on.joint,
          at,
          e.out,
          e.tall,
          wide: e.wide,
          kind: e.kind,
          phase: e.phase,
        ),
      );
    }
    return out;
  }

  /// What a slime of bare rock cannot have of what is picked for it, and why.
  Map<String, String> get leftOut {
    final s = spec, p = s.design.parts;
    const skin = 'bare rock has no skin to be that';
    return {
      if (s.surface != 'smooth' && s.surface != 'spiny') 'surface': skin,
      if ((p['veins'] ?? 'none') != 'none') 'veins': 'rock has no veins',
      if (s.finish != 'solid') 'finish': 'rock is not clear',
      if (s.inside != 'none') 'inside': 'rock is not clear',
      if (const {'smile', 'cat', 'frown'}.contains(s.mouth))
        'mouth': 'a break in rock has no lips to curve: it is a plain break',
      ...missing,
    };
  }
}
