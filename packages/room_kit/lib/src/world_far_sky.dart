/// The floating stretches of a world's tracks in its light versions
/// (WORLD_FORMAT.md, "The light versions"): the deck as a plain slab
/// with its two edge lines, and what holds it up.
part of 'world_far.dart';

/// What a corner of the light sky track is of (its colour is
/// `track * 8 + one of these`).
const _skyTop = 0, _skyUnder = 1, _skyEdge = 2, _skyHold = 3, _skyCloud = 4;

/// The material of the light sky track: no picture, its light in its
/// colours.
const farTrackMaterial = 'trackfar';

/// The floating stretches of a world's tracks, in the world's metres:
/// [fine] for the far tiles (a point about every 8 m, with the pylons,
/// masts, balloons and clouds), [coarse] for the far blocks (every 16 m,
/// with the pylons and masts). Null: nothing floats.
class FarDecks {
  FarDecks(RoomDesign d) {
    final lines = [
      for (final l in trackLinesOf(d))
        if (l.track.pieces.isNotEmpty) l,
    ];
    usual = {
      for (final (i, l) in lines.indexed)
        if (skyRuns(l).isNotEmpty) ...{
          i * 8 + _skyTop: l.track.sky.deckColour & 0xFFFFFF,
          i * 8 + _skyUnder: _times(l.track.sky.secondColour, 0.6),
          i * 8 + _skyEdge: l.track.sky.edgeColour & 0xFFFFFF,
          i * 8 + _skyHold: l.track.sky.secondColour & 0xFFFFFF,
          i * 8 + _skyCloud: 0xF2F4F8,
        },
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

  /// Each strip's colour where a tile has none of its own to take.
  late final Map<int, int> usual;

  static Mesh? _decks(List<TrackLine> lines, double step, bool near) {
    final o = _Out();
    final up = Vector3(0, 1, 0);
    for (final (i, l) in lines.indexed) {
      final sky = l.track.sky;
      void quad(List<Vector3> p, Vector3 towards, int id) {
        final c = i * 8 + id;
        final k = [
          for (final v in p) o.vert(v.x, v.y, v.z, towards, 0xFF000000 | c),
        ];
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
                  0xFF000000 | i * 8 + id,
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

  /// The colours of a tile's floating stretches as its own [parts] have
  /// them at its time, with their light in them: [d]'s own light on what
  /// is lit, and the glow of the lit edges on the deck.
  // ignore: library_private_types_in_public_api
  Map<int, int> coloursIn(RoomDesign d, List<RoomPart> parts, _Means means) {
    final soups = <int, _Soup>{}, glows = <int, _Soup>{};
    void walk(RoomPart p, Matrix4 at) {
      if (!_shown(p)) return;
      final here = at * Matrix4.compose(p.position, p.rotation, Vector3.all(1));
      final i = ids[p.extras['track']];
      if (p.mesh != null && i != null && p.extras['floats'] == true) {
        final id = switch (p.extras['trackPart']) {
          'surface' => _skyTop,
          'deck' => _skyUnder,
          'edgeLights' => _skyEdge,
          'supports' => _skyHold,
          'clouds' => _skyCloud,
          _ => null,
        };
        if (id != null) {
          (soups[i * 8 + id] ??= _Soup()).add(p, here, means);
        } else if (p.extras['trackPart'] == 'edgeGlow') {
          (glows[i * 8 + _skyTop] ??= _Soup()).add(p, here, means);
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
      final (c, area) = sum(s, flat: id % 8 == _skyTop);
      if (area < 1e-6) return;
      // (How much of the sun it has: the deck from over it, what holds it
      // up from a side; an edge and a cloud are as they are.)
      final sunny = switch (id % 8) {
        _skyTop => 0.85,
        _skyHold => 0.15,
        _ => 0.0,
      };
      final asIs = id % 8 == _skyEdge || id % 8 == _skyCloud;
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
      final top = out[i * 8 + _skyTop];
      if (look != TrackSkyLook.plastic || top == null) continue;
      out[i * 8 + _skyTop] = _sheen(top, 0.45);
      out[i * 8 + _skyUnder] = _sheen(_times(top, 0.75), 0.15);
    }
    return out;
  }

  // ([k] of the way to a pale light.)
  static int _sheen(int c, double k) => _times(c, 1 - k) + _times(0xE1C3B4, k);

  static int _times(int c, double k) => [
    for (final s in const [16, 8, 0])
      ((c >> s & 0xFF) * k).round().clamp(0, 255) << s,
  ].reduce((a, b) => a | b);

  /// [decks] ([fine] or [coarse], cut) in [colours] as a part: its light
  /// is in its colours.
  RoomPart part(Mesh decks, Map<int, int> colours) => RoomPart(
    'far_track',
    mesh: Mesh(
      positions: decks.positions,
      normals: decks.normals,
      uvs: decks.uvs,
      indices: decks.indices,
      colors: Uint32List.fromList([
        for (final (i, v) in decks.colors!.indexed)
          0xFF000000 |
              switch (v & 0xFFFFFF) {
                // (A round thing darker below.)
                final id when id % 8 == _skyHold || id % 8 == _skyCloud =>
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
