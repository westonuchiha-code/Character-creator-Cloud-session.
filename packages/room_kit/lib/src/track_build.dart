part of 'build.dart';

// The race tracks (tracks.dart) as meshes: the surface laid between each
// sample of the middle line and the next, across in strips (its kerbs on
// the curves and its edge lines cut in as bands of paint), lying in the
// surface's plane (banked, up its ramps); its sides down to the land;
// the chequered start line, the start grid's bars and the boost pads laid
// just over it; the barriers along each side, chevron boards on the
// curves' outsides and the start/finish gantry. The surface near the
// land lies on the floor's layer (sorted a little behind itself, as the
// streets are); what stands up off it (ramps, jumps, banks) sorts with
// the objects.

/// One material's triangles for a track, each vertex coloured.
class _TrackMesh {
  _TrackMesh({this.coloured = true});
  final bool coloured;
  final _p = <double>[], _n = <double>[], _uv = <double>[];
  final _c = <int>[], _i = <int>[];

  /// Which piece what is drawn next is ([MeshTags]; -1: none), and where
  /// each group of pieces stands (empty: the mesh has no pieces).
  int tag = -1;
  final _t = <int>[];
  final groups = <int, (double, double)>{};

  bool get isEmpty => _i.isEmpty;

  int _v(Vector3 at, Vector3 n, double u, double v, int c) {
    _p.addAll([at.x, at.y, at.z]);
    _n.addAll([n.x, n.y, n.z]);
    _uv.addAll([u, v]);
    _c.add(c);
    return _p.length ~/ 3 - 1;
  }

  /// A flat four-sided face [a] [b] [c] [d] (in order round it) facing
  /// [facing] (null: its own normal, as wound), its picture [metres] a
  /// repeat along its sides ([uvOf]: a picture laid by position).
  void quad(
    Vector3 a,
    Vector3 b,
    Vector3 c,
    Vector3 d,
    int colour, {
    Vector3? facing,
    double metres = 0.5,
    (double, double) Function(Vector3 p)? uvOf,
    List<(double, double)>? uvs,
  }) {
    var n = (b - a).cross(d - a);
    if (n.length2 < 1e-14) n = (c - b).cross(a - b);
    if (n.length2 < 1e-14) return;
    n.normalize();
    if (facing != null && n.dot(facing) < 0) {
      quad(
        d,
        c,
        b,
        a,
        colour,
        metres: metres,
        uvOf: uvOf,
        uvs: uvs?.reversed.toList(),
      );
      return;
    }
    final ab = (b - a).length, ad = (d - a).length;
    (double, double) uv(Vector3 p, double u, double v) =>
        uvOf?.call(p) ?? (u / metres, v / metres);
    final (ua, va) = uvs?[0] ?? uv(a, 0, 0);
    final (ub, vb) = uvs?[1] ?? uv(b, ab, 0);
    final (uc, vc) = uvs?[2] ?? uv(c, ab, ad);
    final (ud, vd) = uvs?[3] ?? uv(d, 0, ad);
    // (A triangle with no area covers nothing: a quad folded to a
    // triangle (two corners on one point) is one triangle.)
    bool some(Vector3 p, Vector3 q, Vector3 r) =>
        _hasArea(p.x, p.y, p.z, q.x, q.y, q.z, r.x, r.y, r.z);
    final abc = some(a, b, c), acd = some(a, c, d);
    if (!abc && !acd) return;
    final ia = _v(a, n, ua, va, colour), ic = _v(c, n, uc, vc, colour);
    if (abc) {
      _i.addAll([ia, _v(b, n, ub, vb, colour), ic]);
      _t.add(tag);
    }
    if (acd) {
      _i.addAll([ia, ic, _v(d, n, ud, vd, colour)]);
      _t.add(tag);
    }
  }

  /// A flat face as [quad], [a] and [d] of colour [near], [b] and [c] of
  /// colour [far].
  void quadShaded(
    Vector3 a,
    Vector3 b,
    Vector3 c,
    Vector3 d,
    int near,
    int far,
    Vector3 facing,
  ) {
    var n = (b - a).cross(d - a);
    if (n.length2 < 1e-14) return;
    n.normalize();
    final back = n.dot(facing) < 0;
    if (back) n = -n;
    final at = [
      for (final (p, c) in [(a, near), (b, far), (c, far), (d, near)])
        _v(p, n, 0, 0, c),
    ];
    _i.addAll(
      back
          ? [at[0], at[2], at[1], at[0], at[3], at[2]]
          : [at[0], at[1], at[2], at[0], at[2], at[3]],
    );
    _tagRest();
  }

  /// A soft lump round [mid], [half] its half sizes, shaded round, each
  /// corner's colour by how far up it faces ([colour], -1 to 1).
  void lump(Vector3 mid, Vector3 half, int Function(double up) colour) {
    const sides = 7;
    const rows = [-0.95, -0.45, 0.2, 0.75];
    final first = _p.length ~/ 3;
    int point(Vector3 n) => _v(
      mid + Vector3(n.x * half.x, n.y * half.y, n.z * half.z),
      n,
      0,
      0,
      colour(n.y),
    );
    for (final (k, y) in rows.indexed) {
      final r = math.sqrt(1 - y * y);
      for (var j = 0; j < sides; j++) {
        final a = (j + (k.isOdd ? 0.5 : 0)) * 2 * math.pi / sides;
        point(Vector3(math.cos(a) * r, y, math.sin(a) * r));
      }
    }
    final top = point(Vector3(0, 1, 0)), low = point(Vector3(0, -1, 0));
    for (var k = 0; k + 1 < rows.length; k++) {
      for (var j = 0; j < sides; j++) {
        final a = first + k * sides + j;
        final b = first + k * sides + (j + 1) % sides;
        final c = a + sides, d = b + sides;
        _i.addAll(k.isEven ? [a, c, b, b, c, d] : [a, d, b, a, c, d]);
      }
    }
    for (var j = 0; j < sides; j++) {
      final a = first + (rows.length - 1) * sides;
      _i.addAll([a + j, top, a + (j + 1) % sides]);
      _i.addAll([first + j, first + (j + 1) % sides, low]);
    }
    _tagRest();
  }

  /// Marks the triangles just drawn as [tag]'s.
  void _tagRest() {
    while (_t.length < _i.length ~/ 3) {
      _t.add(tag);
    }
  }

  /// A box round [centre], its sides along [right], [up] and [forward]
  /// (unit), [half] its half sizes along them.
  void box(
    Vector3 centre,
    Vector3 right,
    Vector3 up,
    Vector3 forward,
    Vector3 half,
    int colour, {
    double metres = 0.5,
    bool bottom = false,
  }) {
    Vector3 c(double i, double j, double k) =>
        centre +
        right * (i * half.x) +
        up * (j * half.y) +
        forward * (k * half.z);
    // (Each face wound to face out.)
    quad(
      c(-1, -1, 1),
      c(1, -1, 1),
      c(1, 1, 1),
      c(-1, 1, 1),
      colour,
      facing: forward,
      metres: metres,
    );
    quad(
      c(1, -1, -1),
      c(-1, -1, -1),
      c(-1, 1, -1),
      c(1, 1, -1),
      colour,
      facing: -forward,
      metres: metres,
    );
    quad(
      c(1, -1, 1),
      c(1, -1, -1),
      c(1, 1, -1),
      c(1, 1, 1),
      colour,
      facing: right,
      metres: metres,
    );
    quad(
      c(-1, -1, -1),
      c(-1, -1, 1),
      c(-1, 1, 1),
      c(-1, 1, -1),
      colour,
      facing: -right,
      metres: metres,
    );
    quad(
      c(-1, 1, 1),
      c(1, 1, 1),
      c(1, 1, -1),
      c(-1, 1, -1),
      colour,
      facing: up,
      metres: metres,
    );
    if (bottom) {
      quad(
        c(-1, -1, -1),
        c(1, -1, -1),
        c(1, -1, 1),
        c(-1, -1, 1),
        colour,
        facing: -up,
        metres: metres,
      );
    }
  }

  /// Each piece's triangles one after another, in the pieces' order (as
  /// they are when they were drawn so).
  void _together() {
    var sorted = true;
    for (var t = 1; t < _t.length && sorted; t++) {
      sorted = _t[t] >= _t[t - 1];
    }
    if (sorted) return;
    final seen = <int>{};
    var apart = false;
    for (var t = 0; t < _t.length && !apart; t++) {
      if (_t[t] >= 0 && (t == 0 || _t[t] != _t[t - 1]))
        apart = !seen.add(_t[t]);
    }
    if (!apart) return;
    final order = [for (var t = 0; t < _t.length; t++) t]
      ..sort((a, b) => _t[a] != _t[b] ? _t[a] - _t[b] : a - b);
    final ix = [..._i], of = [..._t];
    for (final (k, t) in order.indexed) {
      _t[k] = of[t];
      for (var c = 0; c < 3; c++) {
        _i[k * 3 + c] = ix[t * 3 + c];
      }
    }
  }

  /// The mesh; each triangle sorts [sortBack] metres behind itself.
  Mesh build({double sortBack = 0}) {
    if (groups.isNotEmpty) _together();
    Float32List? offsets;
    if (sortBack != 0) {
      offsets = Float32List(_i.length);
      for (var t = 0; t < _i.length; t += 3) {
        for (var k = 0; k < 3; k++) {
          var s = 0.0;
          for (var c = 0; c < 3; c++) {
            s += _n[_i[t + c] * 3 + k];
          }
          offsets[t + k] = -s / 3 * sortBack;
        }
      }
    }
    final mesh = Mesh(
      positions: Float32List.fromList(_p),
      normals: Float32List.fromList(_n),
      uvs: Float32List.fromList(_uv),
      indices: Uint32List.fromList(_i),
      colors: coloured ? Uint32List.fromList(_c) : null,
      sortOffsets: offsets,
    );
    if (groups.isNotEmpty) {
      MeshTags.put(mesh, MeshTags(Int32List.fromList(_t), groups));
    }
    return mesh;
  }
}

// Colours (the world's: ROOM_STYLE.md), each tinting its photo tile.
const _tkSteel = 0xFFB4BAC2, _tkPost = 0xFF8E949C, _tkConcrete = 0xFFC4BEB2;
const _tkTyre = 0xFF2C2C30, _tkHole = 0xFF141416, _tkFence = 0xFFE6E0D2;
const _tkWhite = 0xFFF0ECE2, _tkBlack = 0xFF1E1E22, _tkRed = 0xFFD8322E;
const _tkYellow = 0xFFF2C434, _tkBoard = 0xFF3A3C42;
const _tkBanner = 0xFF2F6F86, _tkPink = 0xFFE0508C, _tkLamp = 0xFF5A1818;
const _tkPad = 0xFF2AB8E8, _tkArrow = 0xFFFFC23A, _tkRim = 0xFF1C2A44;

/// How high over the surface what is laid on it lies (the start line,
/// the grid, the boost pads).
const _tkOver = 0.012;

/// [d]'s tracks as parts in [parts] (their finishes added to
/// [finishes], by material).
void _trackParts(
  RoomDesign d,
  Map<String, RoomFinish> finishes,
  List<RoomPart> parts, [
  RoomRegion? only,
]) {
  if (!d.outdoor || d.tracks.isEmpty) return;
  for (final l in trackLinesOf(d)) {
    if (l.track.pieces.isEmpty) continue;
    // (A floating track's clouds and balloons stand farther out than its
    // own edge, by their size: a square with only those over it has them
    // too.)
    if (only != null &&
        !l.samples.any((q) => only.holds(q.x, q.z, 16)) &&
        !(l.track.anyFloats &&
            skySupports(l).any(
              (s) => only.holds(s.at.$1, s.at.$3, math.max(24, s.size * 2 + 1)),
            ))) {
      continue;
    }
    parts.add(_track(d, l, finishes));
  }
}

RoomPart _track(RoomDesign d, TrackLine l, Map<String, RoomFinish> finishes) {
  final t = l.track;
  final id = t.id;
  final up = Vector3(0, 1, 0);
  // (Each material's meshes, near the land and up off it.)
  final flat = <String, _TrackMesh>{}, raised = <String, _TrackMesh>{};
  final repeat = <String, double>{};
  _TrackMesh meshFor(String m, RoomFinish f, {bool high = false}) {
    finishes[m] ??= f;
    repeat[m] = f.metres;
    return (high ? raised : flat)[m] ??= _TrackMesh(coloured: false);
  }

  final surface = groundMaterial(d, t.surface);
  final surfaceFinish = _groundOr(d, t.surface);
  final side = groundSideMaterial(d, t.surface);
  final sideFinish = _groundOr(d, t.surface, side: true);
  String paint(int c) {
    final m = streetPaintMaterial(c);
    finishes[m] ??= streetPaint(c);
    return m;
  }

  final objects = <String, _TrackMesh>{};
  _TrackMesh obj(String material) => objects[material] ??= _TrackMesh();

  final samples = l.samples;
  final n = samples.length;
  final loop = l.joined;
  Vector3 at(TrackSample q, double o, [double over = 0]) {
    final (x, y, z) = q.at(o);
    return Vector3(x, y + over, z);
  }

  // ------------------------------------------------------- the surface
  // (Every row across is cut at the same places all round the track: the
  // shoulder's edge, the edge, the edge line's two sides, the kerb's inner
  // edge, and the middle in the same number of strips (2 m at most where
  // it is widest). So two neighbouring cells always share their corners:
  // a corner part way along another cell's side (a curve's kerbs meeting
  // a straight's lines) opens a hairline crack when the PS1 look snaps
  // the corners, and the ground shows through.)
  final cuts = <double>[0, trackLineIn, trackLineIn + trackLineWidth];
  cuts.add(trackKerbWidth);
  final inner = cuts.last;
  final widest = samples.fold(0.0, (w, q) => math.max(w, q.width));
  final strips = math.max(1, ((widest - 2 * inner) / 2).ceil());
  for (var i = 0; i + 1 < n + (loop ? 1 : 0); i++) {
    final a = samples[i], b = samples[(i + 1) % n];
    if (a.gap || b.gap) continue;
    // (Up in the air: sky_track_build.dart's.)
    if (b.float || (a.float && i + 1 == n)) continue;
    final piece = a.piece >= 0 ? t.pieces[a.piece] : null;
    final curve = piece?.kind == TrackPieceKind.curve;
    final kerbs = curve && t.kerbs != TrackKerbs.none;
    final lines = t.lines && !kerbs;
    final kerbColour = ((a.s + b.s) / 2).floor().isEven
        ? t.kerbs.colour
        : t.kerbs.second;
    // (Across: each band as (side, inset, side, inset, what it is); a
    // shoulder's inset below 0.)
    final bands = <(double, double, double, double, String?)>[];
    for (final sgn in const [-1.0, 1.0]) {
      final shoulder = l.sideAt(a.piece, right: sgn > 0).solid
          ? trackShoulder
          : 0.0;
      if (shoulder > 0) bands.add((sgn, -shoulder, sgn, 0, null));
      for (var k = 0; k + 1 < cuts.length; k++) {
        final String? what = kerbs
            ? 'kerb'
            : lines && cuts[k] == trackLineIn
            ? 'line'
            : null;
        bands.add((sgn, cuts[k], sgn, cuts[k + 1], what));
      }
    }
    for (var k = 0; k < strips; k++) {
      // (The middle: strip k of [strips] between the kerbs' inner edges.)
      bands.add((-2.0 - k, inner, -2.0 - k, inner, null));
    }
    double oOf(TrackSample q, double sgn, double inset) =>
        sgn * (q.width / 2 - inset);
    for (final (s0, i0, s1, i1, what) in bands) {
      // (Where the band's two sides are across row [q]: [far] the second.)
      double side(TrackSample q, bool far) {
        if (s0 <= -2) {
          final k = -2 - s0 + (far ? 1 : 0);
          final a0 = oOf(q, -1, inner), a1 = oOf(q, 1, inner);
          return a0 + (a1 - a0) * k / strips;
        }
        return far ? oOf(q, s1, i1) : oOf(q, s0, i0);
      }

      final pa0 = at(a, side(a, false)), pa1 = at(a, side(a, true));
      final pb0 = at(b, side(b, false)), pb1 = at(b, side(b, true));
      final high = [
        pa0.y - a.base,
        pa1.y - a.base,
        pb0.y - b.base,
        pb1.y - b.base,
      ].any((h) => h > 0.15);
      final String m;
      final RoomFinish f;
      if (what == 'kerb') {
        m = paint(kerbColour);
        f = finishes[m]!;
      } else if (what == 'line') {
        m = paint(_tkWhite);
        f = finishes[m]!;
      } else {
        m = surface;
        f = surfaceFinish;
      }
      final rep = f.metres;
      meshFor(m, f, high: high).quad(
        pa0,
        pa1,
        pb1,
        pb0,
        0xFFFFFFFF,
        facing: up,
        uvOf: (p) => (p.x / rep, p.z / rep),
      );
    }
    // The sides: from each outer edge down to the land.
    for (final right in [false, true]) {
      final sgn = right ? 1.0 : -1.0;
      final shoulder = l.sideAt(a.piece, right: right).solid
          ? trackShoulder
          : 0.0;
      final oa = sgn * (a.width / 2 + shoulder);
      final ob = sgn * (b.width / 2 + shoulder);
      final ta = at(a, oa), tb = at(b, ob);
      if (ta.y - a.base < 0.02 && tb.y - b.base < 0.02) continue;
      final (rx, rz) = a.right;
      meshFor(side, sideFinish, high: true).quad(
        Vector3(ta.x, a.base - 0.05, ta.z),
        Vector3(tb.x, b.base - 0.05, tb.z),
        tb,
        ta,
        0xFFFFFFFF,
        facing: Vector3(rx * sgn, 0, rz * sgn),
        uvOf: (p) =>
            ((p.x + p.z) / sideFinish.metres, -p.y / sideFinish.metres),
      );
    }
  }
  // (Faces across the track where it stands up off the land and stops:
  // a jump's lip and its landing's top, an open track's ends.)
  void across(TrackSample q, Vector3 facing) {
    final lo =
        -q.width / 2 -
        (l.sideAt(q.piece, right: false).solid ? trackShoulder : 0);
    final hi =
        q.width / 2 +
        (l.sideAt(q.piece, right: true).solid ? trackShoulder : 0);
    final pa = at(q, lo), pb = at(q, hi);
    if (pa.y - q.base < 0.02 && pb.y - q.base < 0.02) return;
    meshFor(side, sideFinish, high: true).quad(
      Vector3(pa.x, q.base - 0.05, pa.z),
      Vector3(pb.x, q.base - 0.05, pb.z),
      pb,
      pa,
      0xFFFFFFFF,
      facing: facing,
      uvOf: (p) => ((p.x + p.z) / sideFinish.metres, -p.y / sideFinish.metres),
    );
  }

  for (var i = 0; i < n; i++) {
    final q = samples[i];
    final fwd = Vector3(q.fx, 0, q.fz);
    final next = i + 1 < n ? samples[i + 1] : null;
    final prev = i > 0 ? samples[i - 1] : null;
    if (q.float) continue;
    if (!q.gap && next != null && next.gap) across(q, fwd);
    if (!q.gap && prev != null && prev.gap) across(q, -fwd);
  }
  if (!loop) {
    if (!samples.first.float) {
      across(samples.first, -Vector3(samples.first.fx, 0, samples.first.fz));
    }
    if (!samples.last.float) {
      across(samples.last, Vector3(samples.last.fx, 0, samples.last.fz));
    }
  }

  // ------------------------------------- laid over it: lines and pads
  final over = _TrackMesh(), overSky = _TrackMesh();
  final (start, finish) = trackStartFinish(l);
  // A cell over the surface from [s0] to [s1] along, [o0] to [o1] across.
  void cell(_TrackMesh m, double s0, double s1, double o0, double o1, int c) {
    final a = l.sampleAt(s0), b = l.sampleAt(s1);
    if (a.gap || b.gap) return;
    final floats = a.float && b.float;
    if (floats && identical(m, over)) m = overSky;
    final h = floats ? _skyOver : _tkOver;
    m.quad(
      at(a, o0, h),
      at(a, o1, h),
      at(b, o1, h),
      at(b, o0, h),
      c,
      facing: up,
    );
  }

  // The chequered start line (and a stage's finish).
  for (final s in {start, if (!t.closed) finish}) {
    final w = l.sampleAt(s).width;
    final cols = math.max(4, (w / 0.5).round());
    final sq = w / cols;
    for (var r = 0; r < 2; r++) {
      for (var k = 0; k < cols; k++) {
        cell(
          over,
          s + r * 0.5,
          s + (r + 1) * 0.5,
          -w / 2 + k * sq,
          -w / 2 + (k + 1) * sq,
          (r + k).isEven ? _tkWhite : _tkBlack,
        );
      }
    }
  }
  // The start grid: a bar across each slot's front, a tick back from
  // each end.
  for (var k = 0; k < t.grid; k++) {
    final (s, o) = trackGridSlot(l, k);
    if (!t.closed && s < 0) break;
    final front = s + 2.2;
    cell(over, front, front + 0.15, o - 0.95, o + 0.95, _tkWhite);
    cell(over, front - 1.0, front, o - 0.95, o - 0.8, _tkWhite);
    cell(over, front - 1.0, front, o + 0.8, o + 0.95, _tkWhite);
  }
  // The boost pads: arrows pointing on, in cells of a quarter metre.
  final pads = <int, _TrackMesh>{};
  for (final (i, (a, e)) in l.pieceSpans.indexed) {
    if (!l.padLaid(i)) continue;
    final pad = pads[i] = _TrackMesh();
    final mid = (a + e) / 2, len = TrackLine.boostLength(e - a);
    final pw = boostWidth(l.sampleAt(mid).width);
    final along = math.max(4, (len / 0.25).round());
    const across = 12;
    for (var j = 0; j < along; j++) {
      for (var k = 0; k < across; k++) {
        final u = ((k + 0.5) / across) * 2 - 1;
        final v = (j + 0.5) * len / along;
        final band = ((v - (1 - u.abs()) * 0.7) / 1.3) % 1.0;
        final c = u.abs() > 0.84 || j == 0 || j == along - 1
            ? _tkRim
            : band < 0.42
            ? _tkArrow
            : _tkPad;
        cell(
          pad,
          mid - len / 2 + j * len / along,
          mid - len / 2 + (j + 1) * len / along,
          -pw / 2 + k * pw / across,
          -pw / 2 + (k + 1) * pw / across,
          c,
        );
      }
    }
  }

  // --------------------------------------------------- the barriers
  _trackBarriers(l, obj, at);

  // -------------------------------------------------- chevron boards
  if (t.chevrons) {
    for (final (i, (a, e)) in l.pieceSpans.indexed) {
      final p = t.pieces[i];
      if (p.kind != TrackPieceKind.curve) continue;
      // (On the outside: a right turn's left.)
      final outRight = p.turn < 0;
      final sgn = outRight ? 1.0 : -1.0;
      final count = math.max(2, ((e - a) / 7).floor());
      for (var k = 0; k < count; k++) {
        final s = a + (e - a) * (k + 0.5) / count;
        final q = l.sampleAt(s);
        final solid = l.sideAt(q.piece, right: outRight).solid;
        final o =
            sgn *
            (q.width / 2 +
                (solid
                    ? trackShoulder - 0.15
                    : q.float
                    ? skyRim - 0.15
                    : 1.0));
        final foot = at(q, o);
        if (!solid && !q.float) foot.y = q.base;
        _chevron(obj('tex:worn'), foot, q, p.turn);
      }
    }
  }

  // ------------------------------------------------------ the gantry
  final gantry = _TrackMesh();
  if (t.gantry) _gantry(l, gantry);

  // -------------------------------------------------------- the parts
  final kids = <RoomPart>[];
  for (final (map, layer) in [(flat, -1), (raised, 0)]) {
    for (final e in map.entries) {
      if (e.value.isEmpty) continue;
      final paintPart = e.key.startsWith('street:');
      kids.add(
        RoomPart(
          'track_${id}_${paintPart ? 'paint' : 'surface'}'
          '${layer == 0 ? '_raised' : ''}_${e.key.replaceAll(':', '_')}',
          mesh: e.value.build(sortBack: layer < 0 ? onLandSortBack : 0),
          material: e.key,
          layer: layer,
          extras: {
            'track': id,
            'trackPart': paintPart ? 'paint' : 'surface',
            // (Kerbs and edge lines are laid in the surface, not over it.)
            if (paintPart) 'inRoad': true,
          },
        ),
      );
    }
  }
  if (!over.isEmpty) {
    kids.add(
      RoomPart(
        'track_${id}_lines',
        mesh: over.build(),
        material: paint(_tkWhite),
        layer: -1,
        extras: {'track': id, 'trackPart': 'lines'},
      ),
    );
  }
  if (!overSky.isEmpty) {
    kids.add(
      RoomPart(
        'track_${id}_sky_lines',
        mesh: overSky.build(),
        material: paint(_tkWhite),
        extras: {
          'track': id,
          'trackPart': 'lines',
          'floats': true,
          'depthBias': 0.01,
        },
      ),
    );
  }
  if (t.anyFloats) kids.addAll(_skyTrackParts(d, l, finishes));
  for (final e in pads.entries) {
    kids.add(
      RoomPart(
        'track_${id}_boost_${e.key}',
        mesh: e.value.build(),
        material: 'glow',
        layer: t.pieceFloats(e.key) ? 0 : -1,
        extras: {'track': id, 'trackPart': 'boost', 'piece': e.key},
      ),
    );
  }
  for (final e in objects.entries) {
    if (e.value.isEmpty) continue;
    kids.add(
      RoomPart(
        'track_${id}_barriers_${e.key.replaceAll(':', '_')}',
        mesh: e.value.build(),
        material: e.key,
        extras: {'track': id, 'trackPart': 'barriers'},
      ),
    );
  }
  if (!gantry.isEmpty) {
    kids.add(
      RoomPart(
        'track_${id}_gantry',
        mesh: gantry.build(),
        material: 'tex:worn',
        extras: {
          'track': id,
          'trackPart': 'gantry',
          'clearance': RoomTrack.gantryClearance,
        },
      ),
    );
  }
  return RoomPart(
    'track_$id',
    children: kids,
    extras: {'track': id, 'trackPart': 'track'},
  );
}

/// [l]'s barriers along each side, each style in its own material
/// ([obj]), standing on the surface's shoulder ([at]: a point on the
/// surface).
void _trackBarriers(
  TrackLine l,
  _TrackMesh Function(String material) obj,
  Vector3 Function(TrackSample q, double o, [double over]) at,
) {
  final samples = l.samples;
  final n = samples.length;
  final loop = l.joined;
  final up = Vector3(0, 1, 0);
  // (Which section each length and each post is in, rails.dart.)
  final sections = [for (final r in trackSections(l)) ...r.sections];
  for (final right in [false, true]) {
    final sgn = right ? 1.0 : -1.0;
    final sides = trackLengthSides(l, right: right);
    final posts = trackPosts(l, right: right);
    final inSection = <int, TrackSection>{
      for (final s in sections)
        if (s.right == right)
          for (final i in s.lengths) i: s,
    };
    // Marks what is drawn next in [m] as length [i]'s section's: that
    // length's post number [post], or the rest of it.
    _TrackMesh mark(_TrackMesh m, int i, {int? post}) {
      final s = inSection[i]!;
      m.groups[s.group] = s.middle;
      m.tag = s.group * MeshTags.parts;
      if (post != null) {
        final n = 1 + s.posts.indexWhere((p) => p.$1 == i) + post;
        assert(n < MeshTags.parts, 'too many posts in ${s.id}');
        m.tag += n;
      }
      return m;
    }

    // (Each barrier point, each length's way out from the track (level;
    // null: no barrier there), and how far along the barrier each point
    // is: its picture runs on along it.)
    final segs = n - 1 + (loop ? 1 : 0);
    final foot = [
      for (final q in samples) at(q, sgn * (q.width / 2 + trackBarrierOut)),
    ];
    final segOut = List<Vector3?>.filled(n, null);
    final run = List<double>.filled(n + 1, 0);
    for (var i = 0; i < segs; i++) {
      final seg = foot[(i + 1) % n] - foot[i];
      final len = math.sqrt(seg.x * seg.x + seg.z * seg.z);
      run[i + 1] = run[i] + len;
      if ((sides[i] ?? TrackSide.none) == TrackSide.none) continue;
      segOut[i] = Vector3(-seg.z / len, 0, seg.x / len) * sgn;
    }
    // (At each point the two lengths meeting there share the way out,
    // mitred: their faces meet corner to corner, no gap on a curve.)
    final joint = _barrierJoints(segOut, segs, loop);
    // Where along each piece's side the tyre stacks go.
    var tyreNext = 0.0;
    for (var i = 0; i < segs; i++) {
      final a = samples[i], b = samples[(i + 1) % n];
      final outV = segOut[i];
      if (outV == null) continue;
      final style = sides[i]!;
      final pa = foot[i], pb = foot[(i + 1) % n];
      final seg = pb - pa;
      final segLen = math.sqrt(seg.x * seg.x + seg.z * seg.z);
      final fwd = Vector3(seg.x / segLen, 0, seg.z / segLen);
      final ja = joint[i]!, jb = joint[(i + 1) % n]!;
      // The surface's height under each end (its edge's plane).
      final bs = b.s + (b.s < a.s ? l.length : 0);
      // (Whether its run of this style starts or stops with this length:
      // next to it another style, a gap, or the track's end.)
      bool other(int k) => sides[k] != style;
      final starts = i == 0 ? !loop || other(segs - 1) : other(i - 1);
      final stops = i == segs - 1 ? !loop || other(0) : other(i + 1);
      switch (style) {
        case TrackSide.guardrail:
          // The rail: a W-beam's face to the track, its back flat.
          final mesh = mark(obj('tex:worn'), i);
          _railBeam(
            mesh,
            pa,
            pb,
            ja,
            jb,
            run[i],
            run[i + 1],
            outV,
            0.78,
            _tkSteel,
          );
          // The posts behind it, every 2 m.
          for (final (j, s) in posts[i].indexed) {
            final foot = pa + seg * ((s - a.s) / math.max(1e-9, bs - a.s));
            mark(mesh, i, post: j).box(
              foot + outV * 0.15 + up * 0.38,
              outV,
              up,
              fwd,
              Vector3(0.05, 0.38, 0.06),
              _tkPost,
            );
          }
          mesh.tag = -1;
        case TrackSide.concrete:
          // A safety wall's profile, wide at its foot.
          final mesh = mark(obj('tex:np_concrete'), i);
          const prof = _wallProfile;
          // (Its faces and its ends mitred at the joints, as the rail is.)
          Vector3 pj(Vector3 base, Vector3 j, double out, double h) =>
              base + j * out + up * h;
          for (var k = 0; k + 1 < prof.length; k++) {
            final (o0, h0) = prof[k];
            final (o1, h1) = prof[k + 1];
            final mo = (o0 + o1) / 2;
            mesh.quad(
              pj(pa, ja, o0, h0),
              pj(pb, jb, o0, h0),
              pj(pb, jb, o1, h1),
              pj(pa, ja, o1, h1),
              k == 3 ? _tkWhite : _tkConcrete,
              facing: k == 3 ? up : outV * mo.sign + up * 0.3,
              metres: 0.6,
            );
          }
          // (Its ends where a run stops: the next one is another style,
          // a gap, or the track's end.)
          void cap(Vector3 base, Vector3 j, Vector3 facing) {
            for (var k = 1; k + 2 < prof.length; k++) {
              final (o0, h0) = prof[0];
              final (o1, h1) = prof[k];
              final (o2, h2) = prof[k + 1];
              final a0 = pj(base, j, o0, h0), a1 = pj(base, j, o1, h1);
              final a2 = pj(base, j, o2, h2);
              mesh.quad(a0, a1, a2, a2, _tkConcrete, facing: facing);
            }
            mesh.quad(
              pj(base, j, prof[0].$1, prof[0].$2),
              pj(base, j, prof[6].$1, prof[6].$2),
              pj(base, j, prof[7].$1, prof[7].$2),
              pj(base, j, prof[7].$1, prof[7].$2),
              _tkConcrete,
              facing: facing,
            );
          }

          if (starts) cap(pa, ja, -fwd);
          if (stops) cap(pb, jb, fwd);
          mesh.tag = -1;
        case TrackSide.tyres:
          // Stacks of three tyres, every 0.62 m, the top one painted.
          final mesh = obj('tex:ph_rubber');
          while (tyreNext <= bs) {
            if (tyreNext >= a.s) {
              final f = (tyreNext - a.s) / math.max(1e-9, bs - a.s);
              final foot = pa + (pb - pa) * f;
              final k = (tyreNext / 0.62).round();
              final top = l.track.kerbs == TrackKerbs.none
                  ? _tkTyre
                  : k.isEven
                  ? l.track.kerbs.colour
                  : l.track.kerbs.second;
              _tyreStack(mesh, foot, fwd, outV, top);
            }
            tyreNext += 0.62;
          }
        case TrackSide.fence:
          // Posts every 2.4 m, two rails along.
          final mesh = mark(obj('tex:worn'), i);
          for (final h in const [0.45, 0.85]) {
            // (Mitred at the joints and running up and down with the
            // surface, as the guardrail is.)
            Vector3 p(Vector3 base, Vector3 j, double out, double over) =>
                base + j * out + up * (h + over);
            const ring = [
              (-0.025, -0.06),
              (-0.025, 0.06),
              (0.025, 0.06),
              (0.025, -0.06),
            ];
            for (final (k, face) in [-outV, up, outV].indexed) {
              final (o0, h0) = ring[k];
              final (o1, h1) = ring[k + 1];
              mesh.quad(
                p(pa, ja, o0, h0),
                p(pb, jb, o0, h0),
                p(pb, jb, o1, h1),
                p(pa, ja, o1, h1),
                _tkFence,
                facing: face,
              );
            }
            for (final (base, j, face, end) in [
              (pa, ja, -fwd, starts),
              (pb, jb, fwd, stops),
            ]) {
              if (!end) continue;
              mesh.quad(
                p(base, j, ring[0].$1, ring[0].$2),
                p(base, j, ring[1].$1, ring[1].$2),
                p(base, j, ring[2].$1, ring[2].$2),
                p(base, j, ring[3].$1, ring[3].$2),
                _tkFence,
                facing: face,
              );
            }
          }
          for (final (j, s) in posts[i].indexed) {
            final foot = pa + seg * ((s - a.s) / math.max(1e-9, bs - a.s));
            mark(mesh, i, post: j).box(
              foot + outV * 0.06 + up * 0.5,
              outV,
              up,
              fwd,
              Vector3(0.05, 0.5, 0.05),
              _tkFence,
            );
          }
          mesh.tag = -1;
        case TrackSide.posts:
          // A white post every 10 m on the land beside the edge: a black
          // band near its top, a red reflector facing the track.
          final mesh = obj('tex:worn');
          for (final s in posts[i]) {
            final q = l.sampleAt(s);
            final foot = at(
              q,
              sgn * (q.width / 2 + (q.float ? skyRim - 0.12 : 0.9)),
            );
            if (!q.float) foot.y = q.base;
            final pf = Vector3(q.fx, 0, q.fz);
            final po = Vector3(-q.fz, 0, q.fx) * sgn;
            mesh.box(
              foot + up * 0.45,
              po,
              up,
              pf,
              Vector3(0.06, 0.45, 0.06),
              _tkWhite,
            );
            mesh.box(
              foot + up * 0.97,
              po,
              up,
              pf,
              Vector3(0.062, 0.07, 0.062),
              _tkBlack,
            );
            mesh.box(
              foot + up * 0.8 - po * 0.064,
              po,
              up,
              pf,
              Vector3(0.004, 0.05, 0.03),
              _tkRed,
            );
          }
        case TrackSide.none:
          break;
      }
    }
  }
}

/// A concrete safety wall's section, wide at its foot: (out, up).
const _wallProfile = [
  (-0.3, 0.0),
  (-0.3, 0.08),
  (-0.12, 0.3),
  (-0.09, 0.82),
  (0.09, 0.82),
  (0.12, 0.3),
  (0.3, 0.08),
  (0.3, 0.0),
];

/// The way out from a barrier at each of its points, for the lengths
/// [segOut] (length i from point i to the next, [count] of them, the
/// last back to the first on a [loop]; each its own way out, level,
/// null where there is none): where two lengths meet, the mitre between
/// theirs (as long as keeps a face that far out the same distance from
/// both), so their faces share their corners; at a run's end its
/// length's own. Null at a point no length touches.
List<Vector3?> _barrierJoints(List<Vector3?> segOut, int count, bool loop) {
  final n = segOut.length;
  return [
    for (var i = 0; i < n; i++)
      () {
        final before = i > 0
            ? segOut[i - 1]
            : (loop ? segOut[count - 1] : null);
        final after = i < count ? segOut[i] : null;
        if (before == null) return after;
        if (after == null) return before;
        final m = before + after;
        if (m.length2 < 1e-9) return after;
        m.normalize();
        // (Never longer than twice: a hairpin's joint stays near.)
        return m / math.max(0.5, m.dot(after));
      }(),
  ];
}

/// How large the worn steel tile is laid on a guardrail's beam: a
/// quarter metre a repeat (128 texels a metre), so its few chips read as
/// fine wear, not as marks.
const _railTile = 0.25;

/// A guardrail's W-beam from [pa] to [pb] (its feet on the ground's
/// edge), its face to the road (against [outV], this length's way out)
/// and its back flat, [top] high; each end set out along its joint's way
/// out ([ja], [jb]: [_barrierJoints]) so the next length meets it corner
/// to corner. The steel tile runs on along the rail ([ua], [ub]: metres
/// along it at each end) and up it, [_railTile] a repeat.
void _railBeam(
  _TrackMesh mesh,
  Vector3 pa,
  Vector3 pb,
  Vector3 ja,
  Vector3 jb,
  double ua,
  double ub,
  Vector3 outV,
  double top,
  int colour,
) {
  final up = Vector3(0, 1, 0);
  final prof = [(0.08, 0.42), (0.0, 0.5), (0.06, 0.6), (0.0, 0.7), (0.08, top)];
  Vector3 p(bool atA, double out, double h) =>
      (atA ? pa : pb) + (atA ? ja : jb) * (out - 0.04) + up * h;
  // (Each corner's place on the tile: by the end it is at.)
  (double, double) uv(Vector3 q) {
    final da = (q.x - pa.x) * (q.x - pa.x) + (q.z - pa.z) * (q.z - pa.z);
    final db = (q.x - pb.x) * (q.x - pb.x) + (q.z - pb.z) * (q.z - pb.z);
    final atA = da <= db;
    return (
      (atA ? ua : ub) / _railTile,
      -(q.y - (atA ? pa.y : pb.y)) / _railTile,
    );
  }

  void face((double, double) lo, (double, double) hi, Vector3 facing) =>
      mesh.quad(
        p(true, lo.$1, lo.$2),
        p(false, lo.$1, lo.$2),
        p(false, hi.$1, hi.$2),
        p(true, hi.$1, hi.$2),
        colour,
        facing: facing,
        uvOf: uv,
      );
  for (var k = 0; k + 1 < prof.length; k++) {
    face(prof[k], prof[k + 1], -outV);
  }
  face((0.1, 0.42), (0.1, top), outV);
  face((0.08, top), (0.1, top), up);
}

/// A stack of three tyres standing at [foot] (each a six-sided ring,
/// its hole dark on top), the top one [top].
void _tyreStack(_TrackMesh m, Vector3 foot, Vector3 fwd, Vector3 out, int top) {
  const r = 0.3, hole = 0.15, h = 0.22;
  final up = Vector3(0, 1, 0);
  Vector3 ring(int k, double rad, double y) {
    final a = k * math.pi / 3 + math.pi / 6;
    return foot +
        fwd * (math.cos(a) * rad) +
        out * (math.sin(a) * rad) +
        up * y;
  }

  for (var level = 0; level < 3; level++) {
    final y0 = level * h, y1 = y0 + h;
    final c = level == 2 ? top : _tkTyre;
    for (var k = 0; k < 6; k++) {
      final mid = ring(k, r, 0) + ring(k + 1, r, 0) - foot * 2;
      m.quad(
        ring(k, r, y0),
        ring(k + 1, r, y0),
        ring(k + 1, r, y1),
        ring(k, r, y1),
        c,
        facing: mid,
        metres: 0.4,
      );
    }
  }
  for (var k = 0; k < 6; k++) {
    m.quad(
      ring(k, hole, 3 * h),
      ring(k + 1, hole, 3 * h),
      ring(k + 1, r, 3 * h),
      ring(k, r, 3 * h),
      top,
      facing: up,
      metres: 0.4,
    );
  }
  m.quad(
    ring(0, hole, 3 * h - 0.002),
    ring(1, hole, 3 * h - 0.002),
    ring(2, hole, 3 * h - 0.002),
    ring(3, hole, 3 * h - 0.002),
    _tkHole,
    facing: up,
  );
  m.quad(
    ring(3, hole, 3 * h - 0.002),
    ring(4, hole, 3 * h - 0.002),
    ring(5, hole, 3 * h - 0.002),
    ring(0, hole, 3 * h - 0.002),
    _tkHole,
    facing: up,
  );
}

/// A chevron board at [foot] beside sample [q] of a curve turning
/// [turn] (+1 right): two legs, a yellow board facing the cars coming,
/// a black chevron on it pointing the way the curve goes.
void _chevron(_TrackMesh m, Vector3 foot, TrackSample q, int turn) {
  final up = Vector3(0, 1, 0);
  // (Facing back down the track, turned a little to its middle.)
  final back = Vector3(-q.fx, 0, -q.fz);
  final toMiddle = Vector3(-q.fz, 0, q.fx) * (turn > 0 ? 1.0 : -1.0);
  final face = (back + toMiddle * 0.35)..normalize();
  final across = up.cross(face)..normalize();
  for (final x in const [-0.38, 0.38]) {
    m.box(
      foot + across * x + up * 0.6,
      across,
      up,
      face,
      Vector3(0.03, 0.6, 0.03),
      _tkBoard,
    );
  }
  final mid = foot + up * 1.42;
  m.box(mid, across, up, face, Vector3(0.5, 0.32, 0.02), _tkYellow);
  // The chevron: two bars meeting at a point, laid 3 mm off the board.
  // (The point is on the side the curve turns to. [across] is up ×
  // [face], and [face] looks back at the driver, so [across] is the
  // driver's right: a right turn's point is along +[across].)
  final dir = turn > 0 ? 1.0 : -1.0;
  final front = mid + face * 0.023;
  Vector3 p(double x, double y) => front + across * x + up * y;
  for (final s in const [-1.0, 1.0]) {
    m.quad(
      p(-0.22 * dir, 0.24 * s),
      p(-0.06 * dir, 0.24 * s),
      p(0.2 * dir, 0),
      p(0.04 * dir, 0),
      _tkBlack,
      facing: face,
    );
  }
}

/// [l]'s start/finish gantry: two lattice towers past the barriers and
/// a banner beam across at [RoomTrack.gantryClearance], our own art on
/// it (a chequered band, two slanting stripes: no words), five start
/// lamps under it facing the grid.
void _gantry(TrackLine l, _TrackMesh m) {
  final up = Vector3(0, 1, 0);
  final (start, _) = trackStartFinish(l);
  final q = l.sampleAt(start);
  final legs = trackGantryLegs(l);
  final fwd = Vector3(q.fx, 0, q.fz);
  final right = Vector3(-q.fz, 0, q.fx);
  const clear = RoomTrack.gantryClearance, beam = 1.4;
  final top = q.y(0) + clear + beam;
  for (final (x, y, z) in legs) {
    final h = top - y;
    final foot = Vector3(x, y, z);
    // (Four corner posts and a brace every metre: a lattice tower.)
    const hs = gantryLeg / 2;
    for (final (i, k) in const [
      (-1.0, -1.0),
      (1.0, -1.0),
      (1.0, 1.0),
      (-1.0, 1.0),
    ]) {
      m.box(
        foot +
            right * (i * (hs - 0.04)) +
            fwd * (k * (hs - 0.04)) +
            up * (h / 2),
        right,
        up,
        fwd,
        Vector3(0.04, h / 2, 0.04),
        _tkSteel,
      );
    }
    for (var yy = 0.6; yy < h; yy += 1.0) {
      for (final f in const [-1.0, 1.0]) {
        m.box(
          foot + fwd * (f * (hs - 0.04)) + up * yy,
          right,
          up,
          fwd,
          Vector3(hs, 0.025, 0.025),
          _tkPost,
        );
        m.box(
          foot + right * (f * (hs - 0.04)) + up * (yy + 0.5),
          right,
          up,
          fwd,
          Vector3(0.025, 0.025, hs),
          _tkPost,
        );
      }
    }
    m.box(
      foot + up * 0.05,
      right,
      up,
      fwd,
      Vector3(hs + 0.1, 0.05, hs + 0.1),
      _tkConcrete,
    );
  }
  // The beam: a banner box between the towers' tops.
  final (lx, _, lz) = legs[0];
  final (rx, _, rz) = legs[1];
  final span = math.sqrt(math.pow(rx - lx, 2) + math.pow(rz - lz, 2));
  final mid = Vector3((lx + rx) / 2, top - beam / 2, (lz + rz) / 2);
  m.box(
    mid,
    right,
    up,
    fwd,
    Vector3(span / 2 + gantryLeg / 2, beam / 2, 0.18),
    _bannerBase(l.track.banner),
    bottom: true,
  );
  // Its art on both faces.
  final w = span / 2 + gantryLeg / 2;
  for (final f in const [-1.0, 1.0]) {
    final faceV = fwd * f;
    _bannerArt(l.track.banner, w, beam / 2, faceV, (x, y, lift) {
      return mid + faceV * (0.185 + lift * 0.004) + right * x + up * y;
    }, m);
  }
  // Five start lamps under the beam, facing the grid (back down the
  // track).
  for (var k = 0; k < 5; k++) {
    final x = (k - 2) * 0.55;
    final c = mid + right * x - up * (beam / 2 + 0.2);
    m.box(c, right, up, fwd, Vector3(0.2, 0.2, 0.12), _tkBoard, bottom: true);
    m.box(c - fwd * 0.125, right, up, fwd, Vector3(0.14, 0.14, 0.006), _tkLamp);
  }
}

/// The banner's own colour under its art.
int _bannerBase(TrackBanner b) => switch (b) {
  TrackBanner.stripes => _tkBanner,
  TrackBanner.chequer => _tkBlack,
  TrackBanner.sunburst => 0xFFF08A24,
  TrackBanner.zigzag => 0xFF22305C,
};

/// Banner art [b] on a face [hw] wide and [hh] high either side of its
/// middle (metres): [at] (x right, y up, a layer over the face: each a
/// few millimetres out, so nothing laid over another fights it).
void _bannerArt(
  TrackBanner b,
  double hw,
  double hh,
  Vector3 facing,
  Vector3 Function(double x, double y, int layer) at,
  _TrackMesh m,
) {
  void poly(List<(double, double)> pts, int c, [int layer = 0]) {
    // (Kept on the face: x clamped to its ends.)
    final q = [for (final (x, y) in pts) at(x.clamp(-hw, hw), y, layer)];
    m.quad(q[0], q[1], q[2], q.length > 3 ? q[3] : q[2], c, facing: facing);
  }

  void band(double y0, double y1, int c, [int layer = 0]) =>
      poly([(-hw, y0), (hw, y0), (hw, y1), (-hw, y1)], c, layer);

  // A chequered band [rows] squares high from [y0].
  void chequer(double y0, int rows, double sq) {
    final cols = (2 * hw / sq).floor();
    final w = 2 * hw / cols;
    for (var k = 0; k < cols; k++) {
      for (var r = 0; r < rows; r++) {
        if ((k + r).isOdd) continue;
        final x0 = -hw + k * w, yy = y0 + r * sq;
        poly(
          [(x0, yy), (x0 + w, yy), (x0 + w, yy + sq), (x0, yy + sq)],
          _tkWhite,
          1,
        );
      }
    }
  }

  switch (b) {
    case TrackBanner.stripes:
      // Slanting stripes in threes the whole way along, a chequered band
      // at its foot and a white one along its top.
      band(-hh, -hh + 0.35, _tkBlack);
      chequer(-hh, 2, 0.175);
      band(hh - 0.1, hh - 0.02, _tkWhite);
      final y0 = -hh + 0.35, y1 = hh - 0.1;
      const slant = 0.6, period = 2.0;
      for (var x = -hw - slant; x < hw; x += period) {
        var at0 = x;
        for (final (wid, c) in [
          (0.45, _tkYellow),
          (0.25, _tkPink),
          (0.12, _tkWhite),
        ]) {
          poly([
            (at0, y0),
            (at0 + wid, y0),
            (at0 + wid + slant, y1),
            (at0 + slant, y1),
          ], c);
          at0 += wid + 0.08;
        }
      }
    case TrackBanner.chequer:
      // Chequered from end to end, a pink band top and bottom.
      band(-hh, -hh + 0.1, _tkPink);
      band(hh - 0.1, hh, _tkPink);
      chequer(-hh + 0.1, 3, (2 * hh - 0.2) / 3);
    case TrackBanner.sunburst:
      // Rays from a half sun at the middle of its foot.
      final pts = <(double, double)>[];
      for (var y = -hh; y < hh; y += 0.35) {
        pts.add((-hw, y));
      }
      for (var x = -hw; x < hw; x += 0.7) {
        pts.add((x, hh));
      }
      for (var y = hh; y > -hh; y -= 0.35) {
        pts.add((hw, y));
      }
      pts.add((hw, -hh));
      for (var i = 0; i + 1 < pts.length; i += 2) {
        poly([(0, -hh), pts[i], pts[i + 1]], _tkYellow);
      }
      const r = 0.9;
      for (var k = 0; k < 8; k++) {
        final a0 = math.pi * k / 8, a1 = math.pi * (k + 1) / 8;
        poly(
          [
            (0, -hh),
            (math.cos(a0) * r, -hh + math.sin(a0) * r),
            (math.cos(a1) * r, -hh + math.sin(a1) * r),
          ],
          _tkWhite,
          1,
        );
      }
      band(-hh, -hh + 0.08, _tkPink, 2);
    case TrackBanner.zigzag:
      // Two zigzag bands, lime and blue, pink edges.
      band(-hh, -hh + 0.08, _tkPink);
      band(hh - 0.08, hh, _tkPink);
      for (final (yc, c) in [(0.22, 0xFF9AD83A), (-0.28, _tkPad)]) {
        const half = 0.45, amp = 0.16, thick = 0.13;
        var up = true;
        for (var x = -hw; x < hw; x += half) {
          final ya = yc + (up ? -amp : amp), yb = yc + (up ? amp : -amp);
          poly([
            (x, ya - thick),
            (x + half, yb - thick),
            (x + half, yb + thick),
            (x, ya + thick),
          ], c);
          up = !up;
        }
      }
  }
}
