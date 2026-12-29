/// A world's tracks in its light versions (WORLD_FORMAT.md, "The light
/// versions"): a floating stretch as a plain slab with its two edge
/// lines and what holds it up; one on the ground as a ribbon with its
/// edges; the barriers as plain strips, the start gantry as boxes.
part of 'world_far.dart';

/// What a corner of the light track is of (its colour is
/// `track * 16 + one of these`).
const _skyTop = 0, _skyUnder = 1, _skyEdge = 2, _skyHold = 3, _skyCloud = 4;
const _onRoad = 5, _onKerb = 6, _onLine = 7, _onBarrier = 8, _onGantry = 9;
// (A kerb's second colour, until it is mixed with its first.)
const _kerb2 = 10;

/// The material of the light track: no picture, its light in its
/// colours.
const farTrackMaterial = 'trackfar';

/// A world's tracks, in the world's metres: [fine] for the far tiles (a
/// point about every 8 m, with the edges of the road, and a floating
/// one's pylons, masts, balloons and clouds), [coarse] for the far blocks
/// (every 16 m, without its road's edges, balloons and clouds). Null: no
/// tracks.
class FarDecks {
  FarDecks(RoomDesign d) {
    final lines = [
      for (final l in trackLinesOf(d))
        if (l.track.pieces.isNotEmpty) l,
    ];
    usual = {
      for (final (i, l) in lines.indexed) ...{
        i * 16 + _skyTop: l.track.sky.deckColour & 0xFFFFFF,
        i * 16 + _skyUnder: _times(l.track.sky.secondColour, 0.6),
        i * 16 + _skyEdge: l.track.sky.edgeColour & 0xFFFFFF,
        i * 16 + _skyHold: l.track.sky.secondColour & 0xFFFFFF,
        i * 16 + _skyCloud: 0xF2F4F8,
        i * 16 + _onRoad: 0x6A6A6C,
        i * 16 + _onKerb: _mix(l.track.kerbs.colour, l.track.kerbs.second, 1),
        i * 16 + _onLine: 0x808080,
        i * 16 + _onBarrier: 0xA8A8A8,
        i * 16 + _onGantry: 0x8E949C,
      },
    };
    paints = {
      for (final (i, l) in lines.indexed)
        i: (
          streetPaintMaterial(l.track.kerbs.colour),
          streetPaintMaterial(l.track.kerbs.second),
        ),
    };
    looks = {for (final (i, l) in lines.indexed) i: l.track.sky.look};
    ids = {for (final (i, l) in lines.indexed) l.track.id: i};
    fine = usual.isEmpty ? null : _decks(lines, 8, true);
    coarse = usual.isEmpty ? null : _decks(lines, 16, false);
  }
  late final Mesh? fine, coarse;

  /// Each track's number, by its id.
  late final Map<String, int> ids;
  late final Map<int, TrackSkyLook> looks;

  /// The materials of each track's two kerb colours.
  late final Map<int, (String, String)> paints;

  /// Each strip's colour where a tile has none of its own to take.
  late final Map<int, int> usual;

  static Mesh? _decks(List<TrackLine> lines, double step, bool near) {
    final o = _Out();
    final up = Vector3(0, 1, 0);
    for (final (i, l) in lines.indexed) {
      final sky = l.track.sky;
      // ([to]: from each corner to the road's middle, kept in its uv; a
      // barrier's: see there.)
      void quad(List<Vector3> p, Vector3 towards, int id, [List<Vector3>? to]) {
        final c = i * 16 + id;
        final k = [
          for (final v in p) o.vert(v.x, v.y, v.z, towards, 0xFF000000 | c),
        ];
        if (to != null) {
          for (final (j, v) in to.indexed) {
            o.uv
              ..[k[j] * 2] = v.x
              ..[k[j] * 2 + 1] = v.z;
          }
        }
        o
          ..tri(k[0], k[1], k[2], towards)
          ..tri(k[0], k[2], k[3], towards);
      }

      // A plain body, pointed at both ends.
      void lump(Vector3 at, double r, double high, int id) {
        final ring = [
          Vector3(r, 0, 0),
          Vector3(0, 0, r),
          Vector3(-r, 0, 0),
          Vector3(0, 0, -r),
        ];
        for (var k = 0; k < 4; k++) {
          for (final e in [Vector3(0, high, 0), Vector3(0, -high, 0)]) {
            final a = ring[k], b = ring[(k + 1) % 4];
            final n = (a + b + e).normalized();
            final v = [
              for (final p in [a, b, e])
                o.vert(
                  at.x + p.x,
                  at.y + p.y,
                  at.z + p.z,
                  n,
                  0xFF000000 | i * 16 + id,
                ),
            ];
            o.tri(v[0], v[1], v[2], n);
          }
        }
      }

      final q = l.samples;
      final depth = math.max(0.4, sky.look.depth);
      for (var a = 0; a + 1 < q.length;) {
        if (!q[a + 1].float || q[a].gap || q[a + 1].gap) {
          a++;
          continue;
        }
        var b = a + 1;
        while (b + 1 < q.length &&
            q[b + 1].float &&
            !q[b + 1].gap &&
            q[b + 1].s - q[a].s <= step + 1e-6) {
          b++;
        }
        final p = q[a], r = q[b];
        Vector3 at(TrackSample s, double k, double out, double down) {
          final (x, y, z) = s.at(k * s.width / 2);
          final (rx, rz) = s.right;
          return Vector3(x + rx * out * k, y - down, z + rz * out * k);
        }

        final low = near ? 0.35 : depth;
        quad(
          [at(p, -1, 0, 0), at(p, 1, 0, 0), at(r, 1, 0, 0), at(r, -1, 0, 0)],
          up,
          _skyTop,
        );
        quad(
          [
            at(p, -0.8, 0, depth),
            at(p, 0.8, 0, depth),
            at(r, 0.8, 0, depth),
            at(r, -0.8, 0, depth),
          ],
          -up,
          _skyUnder,
        );
        for (final k in const [-1.0, 1.0]) {
          final (rx, rz) = p.right;
          final out = Vector3(rx * k, 0, rz * k);
          quad(
            [
              at(p, k, 0, 0),
              at(r, k, 0, 0),
              at(r, k, 0.4, low),
              at(p, k, 0.4, low),
            ],
            (out + up).normalized(),
            _skyEdge,
          );
          if (!near) continue;
          quad(
            [
              at(p, k, 0.4, low),
              at(r, k, 0.4, low),
              at(r, 0.8 * k, 0, depth),
              at(p, 0.8 * k, 0, depth),
            ],
            (out - up).normalized(),
            _skyUnder,
          );
        }
        a = b;
      }
      _onLand(l, step, near, quad);
      for (final s in skySupports(l)) {
        final (x, y, z) = s.at;
        switch (s.kind) {
          case 'pylon' || 'mast':
            final h = math.max(0.4, s.size / 2);
            final c = [
              (x - h, z - h),
              (x + h, z - h),
              (x + h, z + h),
              (x - h, z + h),
            ];
            for (var k = 0; k < 4; k++) {
              final (x0, z0) = c[k];
              final (x1, z1) = c[(k + 1) % 4];
              quad(
                [
                  Vector3(x0, y, z0),
                  Vector3(x1, y, z1),
                  Vector3(x1, s.top, z1),
                  Vector3(x0, s.top, z0),
                ],
                Vector3((x0 + x1) / 2 - x, 0, (z0 + z1) / 2 - z)..normalize(),
                _skyHold,
              );
            }
          case 'balloon' when near:
            lump(Vector3(x, y, z), s.size, s.size * 1.15, _skyHold);
          case 'cloud' when near:
            lump(Vector3(x, y, z), s.size * 1.2, s.size * 0.6, _skyCloud);
        }
      }
    }
    return o.idx.isEmpty ? null : o.mesh();
  }

  /// The stretches of [l] on the ground, every stretch's barriers, and
  /// the start gantry.
  static void _onLand(
    TrackLine l,
    double step,
    bool near,
    void Function(List<Vector3> p, Vector3 towards, int id, [List<Vector3>? to])
    quad,
  ) {
    final up = Vector3(0, 1, 0);
    final t = l.track, q = l.samples, n = q.length;
    // (A joined track's last length is back to its first point.)
    final count = l.joined ? n + 1 : n;
    TrackSample at(int k) => q[k % n];
    double along(int k) => k < n ? q[k].s : l.length;
    Vector3 on(TrackSample s, double o, [double over = 0]) {
      final (x, y, z) = s.at(o);
      return Vector3(x, y + over, z);
    }

    // (Its piece: a length's is its first point's.)
    bool floats(int k) => at(k + 1).float || (at(k).float && k + 1 == n);
    for (var a = 0; a + 1 < count;) {
      if (at(a).gap || at(a + 1).gap) {
        a++;
        continue;
      }
      var b = a + 1;
      while (b + 1 < count &&
          !at(b + 1).gap &&
          at(b).piece == at(a).piece &&
          floats(b) == floats(a) &&
          along(b + 1) - along(a) <= step + 1e-6) {
        b++;
      }
      final p = at(a), r = at(b), sky = floats(a);
      a = b;
      if ((p.x - r.x).abs() + (p.z - r.z).abs() < 0.01) continue;
      final curve =
          p.piece >= 0 && t.pieces[p.piece].kind == TrackPieceKind.curve;
      final kerbs = curve && t.kerbs != TrackKerbs.none;
      double out(double sgn) =>
          l.sideAt(p.piece, right: sgn > 0).solid ? trackShoulder : 0;
      if (!sky) {
        // (Across: to its left edge, its middle, to its right edge.)
        final edges = near && (kerbs || t.lines);
        final cols = <(double, double, double, double, int)>[
          if (edges) (-1, out(-1), -1, -trackKerbWidth, 0),
          (
            -1,
            edges ? -trackKerbWidth : out(-1),
            1,
            edges ? -trackKerbWidth : out(1),
            1,
          ),
          if (edges) (1, -trackKerbWidth, 1, out(1), 0),
        ];
        for (final (s0, o0, s1, o1, middle) in cols) {
          Vector3 c(TrackSample s, double sgn, double o) =>
              on(s, sgn * (s.width / 2 + o));
          final corners = [
            c(p, s0, o0),
            c(p, s1, o1),
            c(r, s1, o1),
            c(r, s0, o0),
          ];
          quad(
            corners,
            up,
            middle == 1
                ? _onRoad
                : kerbs
                ? _onKerb
                : _onLine,
            [for (final (k, v) in corners.indexed) on(k < 2 ? p : r, 0) - v],
          );
        }
      }
      for (final sgn in const [-1.0, 1.0]) {
        final side = l.sideAt(p.piece, right: sgn > 0);
        if (!side.solid) continue;
        final (rx, rz) = p.right;
        final away = Vector3(rx * sgn, 0, rz * sgn);
        Vector3 c(TrackSample s, double o, double h) {
          // (From the surface's own edge, level out over the shoulder.)
          final (x, _, z) = s.at(sgn * (s.width / 2 + o));
          return Vector3(x, s.y(sgn * s.width / 2) + h, z);
        }

        for (final (face, o) in [
          (-away, trackBarrierOut - side.thickness / 2),
          (away, trackBarrierOut + side.thickness / 2),
        ]) {
          quad(
            [
              c(p, o, 0),
              c(r, o, 0),
              c(r, o, side.height),
              c(p, o, side.height),
            ],
            face,
            _onBarrier,
            // (A barrier's uv: how far the road's middle is the way it
            // faces, and how high over the road's edge the corner is.)
            [
              for (final (k, v) in [p, r, r, p].indexed)
                Vector3(
                  (face.dot(away) < 0 ? 1 : -1) * (v.width / 2 + o),
                  0,
                  k < 2 ? 0 : side.height,
                ),
            ],
          );
        }
      }
    }
    if (!t.gantry) return;
    // (Its two legs and the beam over them, each four sides.)
    final legs = trackGantryLegs(l);
    final s = l.sampleAt(trackStartFinish(l).$1);
    final top = s.y(0) + RoomTrack.gantryClearance + 1.4;
    final f = Vector3(s.fx, 0, s.fz), x = Vector3(-s.fz, 0, s.fx);
    void box(Vector3 mid, Vector3 a, Vector3 b, Vector3 c) {
      // (Round the way [a] runs.)
      for (final (u, v) in [(b, c), (-b, c), (c, b), (-c, b)]) {
        quad(
          [mid + u - v - a, mid + u + v - a, mid + u + v + a, mid + u - v + a],
          u.normalized(),
          _onGantry,
        );
      }
    }

    const h = gantryLeg / 2;
    for (final (lx, ly, lz) in legs) {
      box(Vector3(lx, (ly + top) / 2, lz), up * ((top - ly) / 2), x * h, f * h);
    }
    final a = legs.first, b = legs.last;
    final wide = math.sqrt(math.pow(a.$1 - b.$1, 2) + math.pow(a.$3 - b.$3, 2));
    box(
      Vector3((a.$1 + b.$1) / 2, top - 0.7, (a.$3 + b.$3) / 2),
      x * (wide / 2),
      up * 0.7,
      f * h,
    );
  }

  /// The surface of the tracks on the ground in a tile's [parts]: where
  /// the light land is let down under them.
  // ignore: library_private_types_in_public_api
  static _Sampler groundIn(List<RoomPart> parts, _Means means) {
    final soup = _Soup();
    for (final p in parts) {
      if (p.name.startsWith('track_')) {
        _gather(
          p,
          Matrix4.identity(),
          soup,
          means,
          (q) =>
              q.extras['trackPart'] == 'surface' && q.extras['floats'] != true,
        );
      }
    }
    return _Sampler(soup);
  }

  /// The colours of a tile's tracks as its own [parts] have
  /// them at its time, with their light in them: [d]'s own light on what
  /// is lit, and the glow of the lit edges on the deck.
  // ignore: library_private_types_in_public_api
  Map<int, int> coloursIn(RoomDesign d, List<RoomPart> parts, _Means means) {
    final soups = <int, _Soup>{}, glows = <int, _Soup>{};
    void walk(RoomPart p, Matrix4 at) {
      if (!_shown(p)) return;
      final here = at * Matrix4.compose(p.position, p.rotation, Vector3.all(1));
      final i = ids[p.extras['track']];
      if (p.mesh != null && i != null) {
        final sky = p.extras['floats'] == true;
        final id = switch (p.extras['trackPart']) {
          'barriers' => _onBarrier,
          'gantry' => _onGantry,
          'surface' when !sky => _onRoad,
          'paint' when !sky && p.material == paints[i]!.$1 => _onKerb,
          'paint' when !sky && p.material == paints[i]!.$2 => _kerb2,
          'paint' when !sky => _onLine,
          _ when !sky => null,
          'surface' => _skyTop,
          'deck' => _skyUnder,
          'edgeLights' => _skyEdge,
          'supports' => _skyHold,
          'clouds' => _skyCloud,
          _ => null,
        };
        if (id != null) {
          (soups[i * 16 + id] ??= _Soup()).add(p, here, means);
        } else if (p.extras['trackPart'] == 'edgeGlow') {
          (glows[i * 16 + _skyTop] ??= _Soup()).add(p, here, means);
        }
      }
      for (final c in p.children) {
        walk(c, here);
      }
    }

    for (final p in parts) {
      walk(p, Matrix4.identity());
    }
    // (Its light by its area: own colour, picture's colour, area.)
    (List<double>, double) sum(_Soup s, {bool flat = false}) {
      final to = List.filled(6, 0.0);
      var area = 0.0;
      for (var t = 0; t < s.count; t++) {
        final o = t * 27;
        final v = s.v;
        if (flat && v[o + 4] < 0.5) continue;
        final a = Vector3(v[o], v[o + 1], v[o + 2]);
        final b = Vector3(v[o + 9], v[o + 10], v[o + 11]);
        final c = Vector3(v[o + 18], v[o + 19], v[o + 20]);
        final w = (b - a).cross(c - a).length / 2;
        area += w;
        for (var k = 0; k < 3; k++) {
          to[k] += (v[o + 6 + k] + v[o + 15 + k] + v[o + 24 + k]) / 3 * w;
          to[k + 3] += (s.tint[t] >> (16 - k * 8) & 0xFF) * w;
        }
      }
      return (to, area);
    }

    final (amb, sun) = outdoorLight(d);
    final out = <int, int>{};
    soups.forEach((id, s) {
      // (The deck's top only: a slab has as much of it under it.)
      final (c, area) = sum(s, flat: id % 16 == _skyTop || id % 16 == _onRoad);
      if (area < 1e-6) return;
      // (How much of the sun it has: the deck from over it, what holds it
      // up from a side; an edge and a cloud are as they are.)
      final sunny = switch (id % 16) {
        _skyTop || _onRoad || _onKerb || _kerb2 || _onLine => 0.86,
        _skyHold || _onBarrier || _onGantry => 0.15,
        _ => 0.0,
      };
      final asIs = id % 16 == _skyEdge || id % 16 == _skyCloud;
      final glow = glows[id] == null ? null : sum(glows[id]!, flat: true).$1;
      var to = 0;
      for (var k = 0; k < 3; k++) {
        double ch(int v) => (v >> (16 - k * 8) & 0xFF) / 255;
        final light = asIs ? 1.0 : ch(amb) + ch(sun) * sunny;
        final own = math.min(1.0, c[k] / area / 255 * light);
        var v = _unlin(_lin(own) * _lin(c[k + 3] / area / 255));
        if (glow != null) v += glow[k] / area / 255;
        to = to << 8 | (v * 255).round().clamp(0, 255);
      }
      out[id] = to;
    });
    // (A see-through deck: the pale sheen it has seen at a slant, as it
    // always is from far off; from below its own colour, a little darker.)
    for (final MapEntry(key: i, value: look) in looks.entries) {
      // (A kerb from far off is its two colours together, an edge line a
      // little of its white in the road.)
      final second = out.remove(i * 16 + _kerb2);
      final kerb = out[i * 16 + _onKerb], road = out[i * 16 + _onRoad];
      final line = out[i * 16 + _onLine] ?? second;
      if (kerb != null && second != null) {
        out[i * 16 + _onKerb] = _mix(kerb, second, 1);
      }
      if (road != null && line != null) {
        out[i * 16 + _onLine] = _mix(road, line, trackLineWidth * 1.4);
      }
      final top = out[i * 16 + _skyTop];
      if (look != TrackSkyLook.plastic || top == null) continue;
      out[i * 16 + _skyTop] = _sheen(top, 0.45);
      out[i * 16 + _skyUnder] = _sheen(_times(top, 0.75), 0.15);
    }
    return out;
  }

  /// [k] halves of [b] in [a].
  static int _mix(int a, int b, double k) =>
      _times(a, 1 - k / 2) + _times(b, k / 2);

  // ([k] of the way to a pale light.)
  static int _sheen(int c, double k) => _times(c, 1 - k) + _times(0xE1C3B4, k);

  static int _times(int c, double k) => [
    for (final s in const [16, 8, 0])
      ((c >> s & 0xFF) * k).round().clamp(0, 255) << s,
  ].reduce((a, b) => a | b);

  /// The highest the light land [far] is under the road round corner [i]
  /// of [decks] ([mx], [mz]: from it to the road's middle): from there across to its other side, and [reach] metres on
  /// and back along it (between two of its points the land may stand
  /// higher than at both).
  static double _landUnder(
    Mesh decks,
    int i,
    _Sampler far,
    double reach,
    double mx,
    double mz,
  ) {
    final x = decks.positions[i * 3], z = decks.positions[i * 3 + 2];
    final wide = math.sqrt(mx * mx + mz * mz);
    var best = -double.infinity;
    for (final across in const [0.0, 0.5, 1.0, 1.5, 2.0]) {
      for (final along
          in wide < 0.1 ? const [0.0] : const [0.0, 0.5, 1, -0.5, -1]) {
        final k = wide < 0.1 ? 0.0 : along * reach / wide;
        final h = far.hit(x + mx * across - mz * k, z + mz * across + mx * k);
        if (h != null) best = math.max(best, h.y);
      }
    }
    return best;
  }

  /// [decks] ([fine] or [coarse], cut) in [colours] as a part: its light
  /// is in its colours; what is on the ground [lift] up and never under
  /// the light land [far].
  RoomPart part(
    Mesh decks,
    Map<int, int> colours,
    // ignore: library_private_types_in_public_api
    _Sampler far,
    double lift,
    double reach,
  ) => RoomPart(
    'far_track',
    mesh: Mesh(
      positions: Float32List.fromList([
        for (final (i, v) in decks.colors!.indexed) ...[
          decks.positions[i * 3],
          switch ((v & 0xFFFFFF) % 16) {
            _onRoad || _onKerb || _onLine =>
              lift +
                  math.max(
                    decks.positions[i * 3 + 1],
                    _landUnder(
                      decks,
                      i,
                      far,
                      reach,
                      decks.uvs[i * 2],
                      decks.uvs[i * 2 + 1],
                    ),
                  ),
            // (A barrier on the ground goes up with its road.)
            _onBarrier =>
              lift +
                  math.max(
                    decks.positions[i * 3 + 1],
                    decks.uvs[i * 2 + 1] +
                        _landUnder(
                          decks,
                          i,
                          far,
                          reach,
                          decks.normals[i * 3] * decks.uvs[i * 2],
                          decks.normals[i * 3 + 2] * decks.uvs[i * 2],
                        ),
                  ),
            _ => decks.positions[i * 3 + 1],
          },
          decks.positions[i * 3 + 2],
        ],
      ]),
      normals: decks.normals,
      uvs: Float32List(decks.uvs.length),
      indices: decks.indices,
      colors: Uint32List.fromList([
        for (final (i, v) in decks.colors!.indexed)
          0xFF000000 |
              switch (v & 0xFFFFFF) {
                // (A round thing darker below.)
                final id when id % 16 == _skyHold || id % 16 == _skyCloud =>
                  _times(
                    colours[id] ?? usual[id]!,
                    1 + 0.18 * decks.normals[i * 3 + 1],
                  ),
                final id => colours[id] ?? usual[id]!,
              },
      ]),
    ),
    material: farTrackMaterial,
    extras: {'far': true, 'track': true},
  );

  /// The mean of several tiles' colours, for the block they are in.
  static Map<int, int> meanOf(Iterable<Map<int, int>> all) {
    final by = <int, List<int>>{};
    for (final m in all) {
      m.forEach((k, v) => (by[k] ??= []).add(v));
    }
    return by.map((k, v) => MapEntry(k, _Out.mean(v) & 0xFFFFFF));
  }
}
