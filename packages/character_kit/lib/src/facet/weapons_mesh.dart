part of 'weapons.dart';

// The page and the pieces every weapon is built from.

/// Paints a weapon's face: the colour at (x, y), each -1 to 1 across the
/// face it is laid on (x to the right as it is seen, y up).
typedef _Paint = int Function(double x, double y, WeaponColors c);

/// Where a point lies on the painted face (each -1 to 1).
typedef _Project = (double, double) Function(Vector3 p);

// Page slots (columns of two texels, lighter at the top): the
// colourway's, then the materials any part can be made of
// ([weaponMaterials]), then the see-through ones ([clearTints]) from
// [_clearBase].
const _main = 0, _second = 1, _metal = 2, _wrap = 3, _gem = 4, _dark = 5;
const _black = 7;

/// A shield back's straps and battens: leather and wood in a tone picked
/// from the back's own colour, so they read against it however dark or
/// light it is (see [_backTone]).
const _backStrap = 29, _backBatten = 30;

/// The fixed materials' colours, in slots 8 on.
const _materialColors = <int>[
  0xFFC9D2DC, // steel
  0xFFE8B730, // gold
  0xFFB8743A, // bronze
  0xFFEFE6CC, // bone
  0xFF2B2235, // obsidian
  0xFF8C5A30, // wood
  0xFFBDF0FF, // glass
  0xFF3DAA7A, // jade
];

/// The colour columns' width on the page (the finishes' swatches are to
/// their right, [_swX] on); the painted face is the square at [_faceX],
/// on the page's right half.
const _colsW = 64, _face = 64, _faceX = WeaponModel.pageW ~/ 2;

/// Texels across a slot's column.
const _slotW = 2;

/// The first see-through slot: [clearTints] in order.
const _clearBase = 16;

/// The see-through material drawn in page slot [slot], if it is one.
ClearTint? _clearOf(int slot) =>
    slot >= _clearBase && slot < _clearBase + clearTints.length
    ? clearTints[slot - _clearBase]
    : null;

/// Where a design's first [_customNear] own colours' columns are (texels
/// across; their rows are the page's lower half), and their swatches'
/// (texels across, on the lower half too: [_customSwPerRow] a row).
const _customNear = 8;
const _customX = _colsW, _customSwX = _customX + _customNear * _slotW;
const _customSwPerRow = (_faceX - _customSwX) ~/ _swW;

/// Where any more of them are: under the painted face, one a strip as
/// high as a swatch, its column first and its swatches beside it.
int _customFarY(int k) => _face + (k - _customNear) * _swH;
const _customFarSwX = _faceX + _swW;

/// Where on the page slot [slot]'s column is: its first texel across,
/// its first row and how many rows.
(int, int, int) _column(int slot) => slot < _customBase
    ? (slot * _slotW, 0, WeaponModel.pageH)
    : slot >= _customBase + _customNear
    ? (_faceX, _customFarY(slot - _customBase), _swH)
    : (
        _customX + (slot - _customBase) * _slotW,
        WeaponModel.pageH ~/ 2,
        WeaponModel.pageH ~/ 2,
      );

/// The fancy finishes' texel columns, in page slot 31 (no colour of its
/// own): rainbow anodised metal's bands, then resin swirl's pours. A face
/// in one has each corner at its own place down it (see [_Builder.face]'s
/// strip), so the bands run smoothly across faces.
const _fancyX = (anodised: 31 * _slotW, resin: 31 * _slotW + 1);

/// Rainbow anodised metal at [t] (0 to 1) down its column: blue, violet,
/// gold, green and round again, twice, each band a little lighter at its
/// middle (the sheen).
int _anodised(double t) {
  const stops = [0xFF2C62E0, 0xFF8A42D8, 0xFFE8B23A, 0xFF34B87C];
  final u = t * 2 * stops.length;
  final k = u.floor(), f = u - k;
  final a = stops[k % stops.length], b = stops[(k + 1) % stops.length];
  // (eased, so each band holds its colour and turns quickly to the next)
  final e = f * f * (3 - 2 * f);
  final col = mixColor(a, b, e);
  final sheen = math.sin(f * math.pi);
  return mixColor(col, 0xFFFFFFFF, 0.18 * sheen * sheen);
}

/// Resin swirl at [t] (0 to 1) down its column, for a swirl value from
/// -1 (t 0) to 1 (t 1): dark smoky pours, then the jewel colour's, then
/// the second colour's, each edged with a thin dark line and deeper
/// (darker) toward its edges, lighter at its heart.
int _resin(WeaponColors c, double t) {
  final w = t * 2 - 1;
  const edges = [-0.32, 0.3];
  for (final e in edges) {
    if ((w - e).abs() < 0.035) return mixColor(0xFF120E18, c.gem, 0.15);
  }
  double heart(double lo, double hi) {
    final m = (w - lo) / (hi - lo) * 2 - 1;
    return 1 - m * m;
  }

  if (w < edges[0]) {
    final h = heart(-1.2, edges[0]);
    return mixColor(mixColor(0xFF1A1424, c.gem, 0.3), c.gem, 0.25 * h);
  }
  if (w < edges[1]) {
    final h = heart(edges[0], edges[1]);
    return mixColor(mixColor(c.gem, 0xFF101014, 0.35), c.gem, h);
  }
  final h = heart(edges[1], 1.3);
  return mixColor(
    mixColor(c.second, 0xFF101014, 0.3),
    mixColor(c.second, 0xFFFFFFFF, 0.25),
    h,
  );
}

/// Paints the fancy finishes' columns ([_fancyX]) on [out] (rows [w]
/// texels wide) in colourway [c].
void _paintFancy(Uint32List out, int w, WeaponColors c) {
  const h = WeaponModel.pageH;
  for (var y = 0; y < h; y++) {
    final t = y / (h - 1);
    out[y * w + _fancyX.anodised] = _anodised(t);
    out[y * w + _fancyX.resin] = _resin(c, t);
  }
}

/// The colour of page slot [slot] in colourway [c].
int _slotColor(WeaponColors c, int slot) => switch (slot) {
  _ when slot >= _customBase =>
    slot - _customBase < c.custom.length
        ? c.custom[slot - _customBase]
        : c.main,
  _main => c.main,
  _second => c.second,
  _metal => c.metal,
  _wrap => c.wrap,
  _gem => c.gem,
  _dark => mixColor(c.wrap, 0xFF101014, 0.55),
  6 => 0xFFFFFFFF,
  _black => 0xFF101014,
  _backStrap => _backTone(c.wrap, _slotColor(c, _dark), 0xFFD09A5E, 0xFF3A2416),
  _backBatten => _backTone(
    _materialColors[13 - 8],
    _slotColor(c, _dark),
    0xFFE0BC88,
    0xFF4A2C16,
  ),
  _ when _clearOf(slot) != null => _clearOf(slot)!.color,
  _ => _materialColors[(slot - 8).clamp(0, _materialColors.length - 1)],
};

/// The page in colourway [c]: the colour columns, the finishes'
/// swatches and the painted face ([paint], in [paintC]'s colours, else
/// [c]'s; [body]: the grain under it; [glass]: a see-through body's
/// tint, the face then stained glass, see [_stainedGlass]).
Uint32List _page(
  WeaponColors c,
  _Paint? paint, [
  _Finish? body,
  WeaponColors? paintC,
  ClearTint? glass,
]) {
  const w = WeaponModel.pageW, h = WeaponModel.pageH;
  final out = Uint32List(w * h);
  final own = math.min(c.custom.length, _customCount);
  for (var k = 0; k < _customBase + own; k++) {
    if (k >= _colsW ~/ _slotW && k < _customBase) continue;
    final base = _slotColor(c, k);
    final (x0, y0, rows) = _column(k);
    // (A see-through tint shades less: its dark rows would be a much
    // darker filter.)
    final f = _clearOf(k) == null ? 0.7 : 0.25;
    for (var y = 0; y < rows; y++) {
      final t = y / (rows - 1);
      final col = t < 0.5
          ? mixColor(base, 0xFFFFFFFF, (0.5 - t) * f)
          : mixColor(base, 0xFF14101E, (t - 0.5) * f);
      for (var x = x0; x < x0 + _slotW; x++) {
        out[(y0 + y) * w + x] = col;
      }
    }
  }
  _paintFancy(out, w, c);
  _paintSwatches(out, w, c);
  final pc = paintC ?? c;
  for (var y = 0; y < _face; y++) {
    for (var x = 0; x < _face; x++) {
      final fx = (x + 0.5) / (_face / 2) - 1, fy = 1 - (y + 0.5) / (_face / 2);
      final col = paint == null ? pc.main : 0xFF000000 | paint(fx, fy, pc);
      out[y * w + _faceX + x] = body == null || glass != null
          ? col
          : _faceGrain(body, col, x, y, _face);
    }
  }
  if (glass != null) _stainedGlass(out, w, glass);
  return out;
}

/// The painted face on [out] (rows [w] texels wide) turned to stained
/// glass in [glass]'s tint: each colour a clear pane of itself, lighter
/// (what shows through is filtered by it) and coloured by the tint, with
/// dark leading where one colour meets another.
void _stainedGlass(Uint32List out, int w, ClearTint glass) {
  final src = Uint32List(_face * _face);
  for (var y = 0; y < _face; y++) {
    for (var x = 0; x < _face; x++) {
      src[y * _face + x] = out[y * w + _faceX + x];
    }
  }
  bool differs(int a, int b) {
    for (final s in const [16, 8, 0]) {
      if ((((a >> s) & 255) - ((b >> s) & 255)).abs() > 44) return true;
    }
    return false;
  }

  int times(int a, int b) {
    int ch(int s) => ((a >> s) & 255) * ((b >> s) & 255) ~/ 255;
    return 0xFF000000 | (ch(16) << 16) | (ch(8) << 8) | ch(0);
  }

  final lead = mixColor(0xFF34323A, glass.color, 0.15);
  for (var y = 0; y < _face; y++) {
    for (var x = 0; x < _face; x++) {
      final c = src[y * _face + x];
      // (One texel of leading, on the right and lower side of a change.)
      final edge =
          (x > 0 && differs(c, src[y * _face + x - 1])) ||
          (y > 0 && differs(c, src[(y - 1) * _face + x]));
      // (Part way to the tint: in full, a strong one would drown the
      // picture's own colours.)
      final pane = mixColor(c, 0xFFFFFFFF, 0.3);
      out[y * w + _faceX + x] = edge
          ? lead
          : mixColor(pane, times(pane, glass.color), 0.55);
    }
  }
}

/// [want] drawn on a back of colour [back]: moved toward [light] (on a
/// dark back) or [dark] (on a light one) just as far as it takes to
/// stand clear of the back.
int _backTone(int want, int back, int light, int dark) {
  double lum(int c) =>
      (0.299 * ((c >> 16) & 255) +
          0.587 * ((c >> 8) & 255) +
          0.114 * (c & 255)) /
      255;
  final lb = lum(back);
  final to = lb < 0.4 ? light : dark;
  var t = 0.0;
  while (t < 1 && (lum(mixColor(want, to, t)) - lb).abs() < 0.3) {
    t += 0.1;
  }
  return mixColor(want, to, math.min(t, 1.0));
}

final _light = Vector3(-0.28, 0.7, 0.66).normalized();

class _Builder {
  final _p = <double>[], _n = <double>[], _uv = <double>[];
  final _c = <int>[], _i = <int>[];

  /// The see-through faces' indices, by kind (drawn after the solid ones
  /// with their own surface).
  final _ci = {for (final k in ClearKind.values) k: <int>[]};

  /// How far along itself a vape wand was slid ([WeaponModel.slid]).
  double slid = 0;

  /// Slots swapped while a part is built (its material).
  Map<int, int> remap = const {};

  /// A gun's picture, piece by piece, and its points (weapons_gun.dart).
  final gun = _GunSheet();
  GunInfo? gunPoints;

  /// The slots each part's zones are drawn in instead (by [_partKey]):
  /// over [remap].
  Map<String, Map<int, int>> zones = const {};

  /// Where set: the colourway's slots each part is drawn in, gathered as
  /// it is built (by [_partKey]).
  Map<String, Set<int>>? used;

  /// The design being built (null: a dry run, where only the corners
  /// count): its faces are given their finishes' textures.
  WeaponDesign? design;

  /// The way a part's grain runs (a sword's length, a shield's height),
  /// and the way it runs on a face square to that.
  Vector3 get _along => design?.weaponTypeOf?.kind == WeaponKind.shield
      ? Vector3(0, 1, 0)
      : Vector3(0, 0, 1);
  Vector3 get _aside => design?.weaponTypeOf?.kind == WeaponKind.shield
      ? Vector3(0, 0, 1)
      : Vector3(0, 1, 0);

  /// A shield's body's finish (planks, hide, plate...).
  late final _Finish body = design == null
      ? _Finish.planks
      : _shieldBody(design!);

  /// While a part is built: its painted faces drawn plain in this slot
  /// instead (a shield's body made of one material). A see-through one
  /// keeps the picture, as stained glass in its tint (see [_page]).
  int? plain;

  /// A shield's see-through body's tint (its face's picture is stained
  /// glass).
  ClearTint? glass;

  /// Moves every point while a part is built (its size, a blade's length
  /// and curve). The painted face follows the points as they were.
  Vector3 Function(Vector3 p)? warp;

  /// While a part is built: the faces it hides inside another part (by
  /// their points as built, before [warp]), left out (a grip's end
  /// against the guard's underside: drawn, it would sort through it).
  bool Function(List<Vector3> pts)? hidden;

  /// While a part is built: how its prisms are cut into slabs when they
  /// say nothing of their own (see [faceSlabs]; a sword's guard, whose
  /// broad plates the grip, blade and langets meet near their middle).
  Vector3? split;

  /// While a sword's guard is built: where the blade's edge is at a
  /// height z, on side +1 (+y) or -1 (how far out, in the guard's own
  /// units before the guard is widened to the blade; null: no blade
  /// there). A guard's pieces near the blade end on it, not in it.
  double? Function(double z, double side)? bladeEdge;

  // ---- which piece each triangle is of (for the fit checks), and where
  // it sorts

  /// The slot being built (null: the strap) and what of it ('band',
  /// 'studs', an extra's id).
  WeaponSlot? slot;
  String role = '';

  /// The pieces made so far: each prism, rod, jewel or stud, and the
  /// loose faces of each part.
  final pieces = <WeaponPiece>[];
  final _ip = <int>[];
  final _cp = {for (final k in ClearKind.values) k: <int>[]};
  final _io = <double>[];
  final _co = {for (final k in ClearKind.values) k: <double>[]};
  int? _cur;
  final _loose = <String, int>{};

  /// While a small piece set on a bigger surface is built: that
  /// surface's outward normal (before [warp]; null: each face's own) and
  /// how far out the piece sorts along it (see `Mesh.sortOffsets`). Seen
  /// from that side it sorts in front of the surface it stands on; from
  /// the far side, behind it.
  (Vector3?, double)? lift;

  /// While a stack of layers is built (a face's eye: its rim, white, pupil
  /// and lid): the one point all its faces sort at, before [lift] (null:
  /// each at its own middle). A layer set off its stack's middle then
  /// still sorts over the one it stands on, from every side.
  Vector3? sortAt;

  int _newPiece(String kind) {
    pieces.add(WeaponPiece._(slot, role, kind));
    return pieces.length - 1;
  }

  /// What the piece being built is ('jewel', 'stud', ...; loose faces:
  /// 'faces').
  String get _kind => _cur == null ? 'faces' : pieces[_cur!].kind;

  int get _piece =>
      _cur ??
      _loose.putIfAbsent('${slot?.name}/$role', () => _newPiece('faces'));

  /// Builds [f] as one piece of [kind] (inside another piece: part of
  /// it, unless [own]).
  void piece(String kind, void Function() f, {bool own = false}) {
    if (_cur != null && !own) {
      f();
      return;
    }
    final was = _cur, own0 = _ownLift;
    _cur = _newPiece(kind);
    // (Jewels and studs sit on something bigger, even on a piece that is
    // itself set on another: they sort a little further out along their
    // own faces, so they never sink into it.)
    if (_ownLifts && (kind == 'jewel' || kind == 'stud')) {
      _ownLift = _smallLift;
    }
    try {
      f();
    } finally {
      _cur = was;
      _ownLift = own0;
    }
  }

  /// How far out along its own faces the piece being built sorts, besides
  /// [lift].
  double _ownLift = 0;

  /// How far out jewels and studs sort (see [lift]).
  static const _smallLift = 0.02;

  /// Builds [f] as [slot]'s ([role]: which of it) and, with [lift], set
  /// out along that.
  void tagged(
    WeaponSlot? slot,
    void Function() f, {
    String? role,
    (Vector3?, double)? lift,
    bool? ownLift,
    Vector3? seatedOn,
  }) {
    final s = this.slot, r = this.role, c = _cur, lf = this.lift;
    final ol = _ownLifts, so = _seatedOn;
    if (ownLift != null) _ownLifts = ownLift;
    if (seatedOn != null) _seatedOn = seatedOn.normalized();
    this.slot = slot;
    this.role = role ?? (slot == s ? r : '');
    if (lift != null) this.lift = lift;
    _cur = null;
    try {
      f();
    } finally {
      this.slot = s;
      this.role = r;
      _cur = c;
      this.lift = lf;
      _ownLifts = ol;
      _seatedOn = so;
    }
  }

  /// While a piece seated on a surface is built: that surface's outward
  /// normal ([tagged]'s seatedOn).
  Vector3? _seatedOn;

  /// Whether jewels and studs sort out along their own faces (see
  /// [piece]).
  bool _ownLifts = true;

  /// Builds [part] with [remap] and [warp] set, then puts them back.
  void with_(
    void Function() part, {
    Map<int, int>? remap,
    Vector3 Function(Vector3)? warp,
  }) {
    final r = this.remap, w = this.warp;
    if (remap != null) this.remap = {...r, ...remap};
    if (warp != null) {
      this.warp = w == null ? warp : (p) => w(warp(p));
    }
    try {
      part();
    } finally {
      this.remap = r;
      this.warp = w;
    }
  }

  /// A flat face of colour [slot] facing away from [inside]; [tone] 0
  /// (light) to 1 (dark) picks the row of the page. With [paint] it shows
  /// the page's painted face instead, each corner where [paint] puts it.
  /// With [strip] (a texel across, and each corner's place 0 to 1 down
  /// it) it shows that texel column of the page, each corner at its own
  /// place: a fancy finish's smooth bands ([_fancyX]). With [texels] each
  /// corner shows that place of the page (a gun's picture).
  void face(
    List<Vector3> pts,
    int slot, {
    required Vector3 inside,
    double tone = 0.5,
    _Project? paint,
    (int, List<double>)? strip,
    List<(double, double)>? texels,
    bool dented = false,
  }) {
    if (hidden?.call(pts) ?? false) return;
    // (A see-through body keeps its picture: in the body's see-through
    // slot, with the painted face's texels.)
    var glassy = false;
    if (paint != null && plain != null) {
      glassy = _clearOf(plain!) != null;
      if (!glassy) paint = null;
      slot = plain!;
    }
    final own = slot;
    final part = this.slot;
    final key = part == null ? null : _partKey(part, role);
    slot = (key == null ? null : zones[key]?[own]) ?? remap[slot] ?? slot;
    if (key != null && own < WeaponChannel.values.length && paint == null) {
      used?.putIfAbsent(key, () => {}).add(own);
    }
    final wp = warp;
    final o = <Vector3>[], p = <Vector3>[], along = <double>[];
    final on = <(double, double)>[];
    for (final (i, v) in pts.indexed) {
      final q = wp == null ? v : wp(v.clone());
      if (p.isEmpty ||
          ((q - p.last).length2 > 1e-12 && (q - p.first).length2 > 1e-12)) {
        o.add(v);
        p.add(q);
        if (strip != null) along.add(strip.$2[i]);
        if (texels != null) on.add(texels[i]);
      }
    }
    if (p.length < 3) return;
    if (wp != null) inside = wp(inside.clone());
    final n = Vector3.zero(), mid = Vector3.zero();
    for (var i = 0; i < p.length; i++) {
      final a = p[i], b = p[(i + 1) % p.length];
      n.x += (a.y - b.y) * (a.z + b.z);
      n.y += (a.z - b.z) * (a.x + b.x);
      n.z += (a.x - b.x) * (a.y + b.y);
      mid.add(a);
    }
    if (n.length < 1e-9) return;
    n.normalize();
    mid.scale(1 / p.length);
    var order = [for (var i = 0; i < p.length; i++) i];
    if (n.dot(mid - inside) < 0) {
      n.negate();
      order = order.reversed.toList();
    }
    // (A piece seated on a surface never shows the faces it turns into
    // that surface: left out, they cannot sort through it from behind.)
    final seat = _seatedOn;
    if (seat != null && n.dot(seat) < -0.35) return;
    final first = _p.length ~/ 3;
    final d = design;
    final sw = paint != null || d == null || strip != null || texels != null
        ? null
        : _swatch(_wanted(d, this.slot, role, _kind, own, body), slot);
    final light = n.dot(_light);
    var shade = ((0.78 + 0.22 * light).clamp(0.6, 1.0) * 255).round();
    final (cx, cy, rows) = _column(slot);
    final u = (cx + _slotW / 2) / WeaponModel.pageW;
    final v =
        (cy + 0.5 + tone.clamp(0.0, 1.0) * (rows - 1)) / WeaponModel.pageH;
    List<(double, double)>? tex;
    if (sw != null) {
      final (f, index) = sw;
      final look = _looks[f]!;
      tex = _swatchUvs(
        p,
        n,
        look,
        _along,
        _aside,
        rings: f == _Finish.leather || f == _Finish.cord,
      );
      final (x0, y0) = gun.on && slot >= _customBase + _customNear
          ? gun.swatch(f, slot)
          : _swatchAt(index);
      tex = [
        for (final (a, b) in tex)
          ((x0 + a) / WeaponModel.pageW, (y0 + b) / WeaponModel.pageH),
      ];
      // (Its light in the facets, stronger on a metal; [tone] darkens it
      // as the page's rows did.)
      final lit = look.metal
          ? (0.74 + 0.36 * light).clamp(0.45, 1.0)
          : (0.8 + 0.24 * light).clamp(0.6, 1.0);
      final dim = 1 - 0.55 * math.max(0.0, tone - 0.3);
      shade = (lit * dim * 255).round();
    }
    if (texels != null) {
      tex = [
        for (final (a, b) in on) (a / WeaponModel.pageW, b / WeaponModel.pageH),
      ];
      shade = ((0.78 + 0.3 * light).clamp(0.5, 1.0) * 255).round();
    }
    for (final i in order) {
      _p.addAll([p[i].x, p[i].y, p[i].z]);
      _n.addAll([n.x, n.y, n.z]);
      if (strip != null) {
        _uv.addAll([
          (strip.$1 + 0.5) / WeaponModel.pageW,
          (0.5 + along[i].clamp(0.0, 1.0) * (WeaponModel.pageH - 1)) /
              WeaponModel.pageH,
        ]);
      } else if (tex != null) {
        _uv.addAll([tex[i].$1, tex[i].$2]);
      } else if (paint == null) {
        _uv.addAll([u, v]);
      } else {
        final (fx, fy) = paint(o[i]);
        _uv.addAll([
          (_faceX + (fx.clamp(-0.97, 0.97) + 1) / 2 * _face) /
              WeaponModel.pageW,
          (1 - fy.clamp(-0.97, 0.97)) / 2 * _face / WeaponModel.pageH,
        ]);
      }
      _c.add(0xFF000000 | (shade << 16) | (shade << 8) | shade);
    }
    final kind = paint == null || glassy ? _clearOf(slot)?.kind : null;
    final into = kind == null ? _i : _ci[kind]!;
    final tags = kind == null ? _ip : _cp[kind]!;
    final offs = kind == null ? _io : _co[kind]!;
    final piece = _piece;
    var ox = 0.0, oy = 0.0, oz = 0.0;
    final lf = lift;
    if (lf != null && lf.$1 == null) {
      ox = n.x * lf.$2;
      oy = n.y * lf.$2;
      oz = n.z * lf.$2;
    } else if (lf != null) {
      // (The normal as the warp turns it.)
      final (dir!, d) = lf;
      final m0 = Vector3.zero();
      for (final v in o) {
        m0.add(v);
      }
      m0.scale(1 / o.length);
      final m1 = m0 + dir.normalized() * 0.001;
      final w = wp == null ? m1 - m0 : wp(m1) - wp(m0.clone());
      if (w.length2 > 1e-14) {
        w
          ..normalize()
          ..scale(d);
        ox = w.x;
        oy = w.y;
        oz = w.z;
      }
    }
    final at = sortAt ?? mid;
    if (_ownLift != 0) {
      ox += n.x * _ownLift;
      oy += n.y * _ownLift;
      oz += n.z * _ownLift;
    }
    // ([dented]: its outline may have dents, where a fan from one corner
    // would fold over itself.)
    if (dented) {
      final q = [for (final i in order) p[i]];
      for (final (i, j, k) in _cutDented(q, n)) {
        into.addAll([first + i, first + j, first + k]);
        tags.add(piece);
        final m = (q[i] + q[j] + q[k])..scale(1 / 3);
        offs.addAll([ox + at.x - m.x, oy + at.y - m.y, oz + at.z - m.z]);
      }
      return;
    }
    for (var k = 1; k + 1 < p.length; k++) {
      into.addAll([first, first + k, first + k + 1]);
      tags.add(piece);
      // (Every triangle of the face sorts at the face's middle, as a
      // whole: a long face's triangles would otherwise sort far apart,
      // one in front of what stands on it and one behind.)
      final a = p[0], b = p[k], c = p[k + 1];
      offs.addAll([
        ox + at.x - (a.x + b.x + c.x) / 3,
        oy + at.y - (a.y + b.y + c.y) / 3,
        oz + at.z - (a.z + b.z + c.z) / 3,
      ]);
    }
  }

  /// A convex outline [poly] pushed from [lo] to [hi]; [at] places a
  /// point of the outline at a depth. [paint]: the caps show the page's
  /// painted face. [open]: the outline's edges (k: from point k to the
  /// next) whose sides are left out (they lie against another piece).
  void prism(
    List<(double, double)> poly,
    double lo,
    double hi,
    Vector3 Function(double a, double b, double d) at,
    int slot, {
    double tone = 0.5,
    bool capLo = true,
    bool capHi = true,
    _Project? paint,
    Vector3? split,
    Set<int> open = const {},
  }) => piece(
    'prism',
    () => _prism(
      poly,
      lo,
      hi,
      at,
      slot,
      tone,
      capLo,
      capHi,
      paint,
      split ?? this.split,
      open,
    ),
  );

  void _prism(
    List<(double, double)> poly,
    double lo,
    double hi,
    Vector3 Function(double a, double b, double d) at,
    int slot,
    double tone,
    bool capLo,
    bool capHi,
    _Project? paint,
    Vector3? split, [
    Set<int> open = const {},
  ]) {
    var ca = 0.0, cb = 0.0;
    for (final (a, b) in poly) {
      ca += a / poly.length;
      cb += b / poly.length;
    }
    final inside = at(ca, cb, (lo + hi) / 2);
    for (var k = 0; k < poly.length; k++) {
      if (open.contains(k)) continue;
      final (a0, b0) = poly[k];
      final (a1, b1) = poly[(k + 1) % poly.length];
      final side = [
        at(a0, b0, hi),
        at(a1, b1, hi),
        at(a1, b1, lo),
        at(a0, b0, lo),
      ];
      if (split == null) {
        face(side, slot, inside: inside, tone: tone);
      } else {
        faceSlabs(side, slot, inside: inside, tone: tone, across: split);
      }
    }
    for (final (on, d) in [(capLo, lo), (capHi, hi)]) {
      if (!on) continue;
      final cap = [for (final (a, b) in poly) at(a, b, d)];
      if (split == null) {
        face(cap, slot, inside: inside, tone: tone, paint: paint);
      } else {
        faceSlabs(
          cap,
          slot,
          inside: inside,
          tone: tone,
          paint: paint,
          across: split,
        );
      }
    }
  }

  /// ([split] on a prism: its faces cut into slabs, see [faceSlabs].)
  ///
  /// A flat convex face cut into slabs across [across] ([across]'s
  /// length apart): a big face sorts as if all of it were at its middle,
  /// so what stands on it near its ends would sink into it; in slabs each
  /// part sorts where it is. It looks the same.
  void faceSlabs(
    List<Vector3> pts,
    int slot, {
    required Vector3 inside,
    double tone = 0.5,
    _Project? paint,
    required Vector3 across,
  }) {
    final step = across.length;
    final axis = across.normalized();
    var lo = double.infinity, hi = -double.infinity;
    for (final p in pts) {
      lo = math.min(lo, p.dot(axis));
      hi = math.max(hi, p.dot(axis));
    }
    final n = ((hi - lo) / step).ceil();
    if (n <= 1) {
      face(pts, slot, inside: inside, tone: tone, paint: paint);
      return;
    }
    List<Vector3> clip(List<Vector3> poly, double at, double sign) {
      final out = <Vector3>[];
      for (var i = 0; i < poly.length; i++) {
        final a = poly[i], b = poly[(i + 1) % poly.length];
        final da = (a.dot(axis) - at) * sign, db = (b.dot(axis) - at) * sign;
        if (da >= 0) out.add(a);
        if ((da >= 0) != (db >= 0)) out.add(a + (b - a) * (da / (da - db)));
      }
      return out;
    }

    for (var i = 0; i < n; i++) {
      final a = lo + (hi - lo) * i / n, b = lo + (hi - lo) * (i + 1) / n;
      final slab = clip(clip(pts, a, 1), b, -1);
      if (slab.length >= 3) {
        face(slab, slot, inside: inside, tone: tone, paint: paint);
      }
    }
  }

  /// Two pyramids base to base round [c]: tips at c +- [tip], the ring
  /// through c +- [u] and c +- [v].
  /// ([back]: the far tip, if not opposite [tip].)
  void jewel(
    Vector3 c,
    Vector3 tip,
    Vector3 u,
    Vector3 v,
    int slot, {
    Vector3? back,
  }) => piece('jewel', () {
    final ring = [c + u, c + v, c - u, c - v];
    final far = back ?? -tip;
    for (var k = 0; k < 4; k++) {
      final a = ring[k], b = ring[(k + 1) % 4];
      face([a, b, c + tip], slot, inside: c, tone: k.isEven ? 0.1 : 0.45);
      face([a, b, c + far], slot, inside: c, tone: k.isEven ? 0.55 : 0.9);
    }
  });

  /// A cut ball of radius [r] round [c].
  void ball(Vector3 c, double r, int slot) =>
      jewel(c, Vector3(r, 0, 0), Vector3(0, r, 0), Vector3(0, 0, r), slot);

  /// A rod of [sides] sides and radius [r] from [a] to [b]. With
  /// [seatA] or [seatB] (a plane: a point on it and its outward normal)
  /// that end ends exactly on the plane, each corner of its ring slid
  /// along the rod onto it, and its cap (hidden there) is left out: a bar
  /// ending on a plate, not sunk into it.
  void rod(
    Vector3 a,
    Vector3 b,
    double r,
    int slot, {
    int sides = 4,
    double tone = 0.4,
    double? r2,
    bool caps = true,
    (Vector3, Vector3)? seatA,
    (Vector3, Vector3)? seatB,
  }) => piece('rod', () {
    final d = b - a;
    final len = d.length;
    if (len < 1e-9) return;
    d.scale(1 / len);
    final ref = d.x.abs() < 0.9 ? Vector3(1, 0, 0) : Vector3(0, 1, 0);
    final u = d.cross(ref)..normalize();
    final v = d.cross(u)..normalize();
    final rb = r2 ?? r;
    final inside = (a + b)..scale(0.5);
    List<Vector3> ring(Vector3 o, double rr) => [
      for (var k = 0; k < sides; k++)
        o +
            u * (rr * math.cos((k + 0.5) * 2 * math.pi / sides)) +
            v * (rr * math.sin((k + 0.5) * 2 * math.pi / sides)),
    ];
    List<Vector3> seat(List<Vector3> ring, (Vector3, Vector3)? plane) {
      if (plane == null) return ring;
      final (q, n) = plane;
      final dn = d.dot(n);
      if (dn.abs() < 1e-6) return ring;
      return [for (final p in ring) p + d * ((q - p).dot(n) / dn)];
    }

    final ra = seat(ring(a, r), seatA), rbb = seat(ring(b, rb), seatB);
    for (var k = 0; k < sides; k++) {
      final n = (k + 1) % sides;
      face(
        [ra[k], ra[n], rbb[n], rbb[k]],
        slot,
        inside: inside,
        tone: tone + 0.25 * math.sin(k * 2 * math.pi / sides),
      );
    }
    if (caps) {
      if (seatA == null) face(ra, slot, inside: inside, tone: tone);
      if (rb > 0 && seatB == null) face(rbb, slot, inside: inside, tone: tone);
    }
  }, own: true);

  /// Rods joining [pts] one to the next (a bent bar: a knuckle bow, a
  /// hooked pommel).
  void bar(
    List<Vector3> pts,
    double r,
    int slot, {
    int sides = 4,
    double tone = 0.4,
    (Vector3, Vector3)? seatFirst,
    (Vector3, Vector3)? seatLast,
  }) {
    // Each bend is mitred: both rods end on the plane half way between
    // their directions, ring on ring, where they would otherwise run
    // into each other (two rods through each other fight in the sort).
    // (Only where their rings meet corner to corner, and not at a bend
    // so sharp the mitre would stick out.)
    final n = pts.length;
    final closed = n > 3 && (pts.first - pts.last).length < 1e-9;
    (Vector3, Vector3)? mitre(int k) {
      if (k <= 0 || k >= n - 1) {
        if (!closed || (k != 0 && k != n - 1)) return null;
      }
      final prev = k == 0 ? pts[n - 2] : pts[k - 1];
      final next = k == n - 1 ? pts[1] : pts[k + 1];
      final p = pts[k];
      final din = (p - prev), dout = (next - p);
      if (din.length < 1e-9 || dout.length < 1e-9) return null;
      din.normalize();
      dout.normalize();
      if (din.dot(dout) < -0.1) return null;
      final nn = (din + dout)..normalize();
      final ra = _rodRing(p, din, r, sides), rb = _rodRing(p, dout, r, sides);
      for (var i = 0; i < sides; i++) {
        final qa = ra[i] + din * ((p - ra[i]).dot(nn) / din.dot(nn));
        final qb = rb[i] + dout * ((p - rb[i]).dot(nn) / dout.dot(nn));
        if ((qa - qb).length > r * 0.05) return null;
      }
      return (p.clone(), nn);
    }

    for (var k = 0; k + 1 < n; k++) {
      rod(
        pts[k],
        pts[k + 1],
        r,
        slot,
        sides: sides,
        tone: tone,
        seatA: k == 0 ? seatFirst ?? mitre(0) : mitre(k),
        seatB: k + 2 == n ? seatLast ?? mitre(n - 1) : mitre(k + 1),
      );
    }
  }

  /// A rod's ring of [sides] corners round [o], [d] (unit) along it.
  static List<Vector3> _rodRing(Vector3 o, Vector3 d, double rr, int sides) {
    final ref = d.x.abs() < 0.9 ? Vector3(1, 0, 0) : Vector3(0, 1, 0);
    final u = d.cross(ref)..normalize();
    final v = d.cross(u)..normalize();
    return [
      for (var k = 0; k < sides; k++)
        o +
            u * (rr * math.cos((k + 0.5) * 2 * math.pi / sides)) +
            v * (rr * math.sin((k + 0.5) * 2 * math.pi / sides)),
    ];
  }

  /// A small four-sided stud on a face at [p], looking out along [n]
  /// ([height]: its point's height as a share of [r]; low for a rivet).
  void stud(Vector3 p, Vector3 n, double r, int slot, {double height = 0.9}) =>
      piece('stud', () {
        final ref = n.x.abs() < 0.9 ? Vector3(1, 0, 0) : Vector3(0, 1, 0);
        final u = n.cross(ref)..normalize();
        final v = n.cross(u)..normalize();
        final tip = p + n * (r * height);
        final ring = [p + u * r, p + v * r, p - u * r, p - v * r];
        for (var k = 0; k < 4; k++) {
          face(
            [ring[k], ring[(k + 1) % 4], tip],
            slot,
            inside: p - n * r,
            tone: k < 2 ? 0.15 : 0.55,
          );
        }
      }, own: true);

  /// How far a jewel (or a boss) set on the faces built so far at [p],
  /// [r] across, looking out along [n], must sort out along [n] to stay
  /// in front of them: a face sorts as a whole at its middle, and the
  /// middles of the faces under it can lie well off to the side, nearer
  /// the eye than the jewel from a slant (the jewel then half lost
  /// under its own face). That far, times the slant it must hold to
  /// (about 60 degrees).
  double liftOver(Vector3 p, Vector3 n, double r) {
    final nn = n.normalized();
    final ref = nn.x.abs() < 0.9 ? Vector3(1, 0, 0) : Vector3(0, 1, 0);
    final u = nn.cross(ref)..normalize();
    final v = nn.cross(u)..normalize();
    (double, double) flat(Vector3 q) => ((q - p).dot(u), (q - p).dot(v));
    double toSeg(double ax, double ay, double bx, double by) {
      final dx = bx - ax, dy = by - ay;
      final l2 = dx * dx + dy * dy;
      final t = l2 == 0 ? 0.0 : ((-ax * dx - ay * dy) / l2).clamp(0.0, 1.0);
      final x = ax + dx * t, y = ay + dy * t;
      return math.sqrt(x * x + y * y);
    }

    var most = 0.0;
    for (var t = 0; t * 3 < _i.length; t++) {
      final idx = [for (var k = 0; k < 3; k++) _i[t * 3 + k] * 3];
      final c = [for (final i in idx) Vector3(_p[i], _p[i + 1], _p[i + 2])];
      final nrm = (c[1] - c[0]).cross(c[2] - c[0]);
      if (nrm.length2 < 1e-14 || nrm.normalized().dot(nn) < 0.2) continue;
      final f = [for (final q in c) flat(q)];
      // (Under it: its middle inside the triangle or an edge within r.)
      var near = double.infinity;
      for (var k = 0; k < 3; k++) {
        final (ax, ay) = f[k];
        final (bx, by) = f[(k + 1) % 3];
        near = math.min(near, toSeg(ax, ay, bx, by));
      }
      double side(int k) {
        final (ax, ay) = f[k];
        final (bx, by) = f[(k + 1) % 3];
        return ax * by - ay * bx;
      }

      final inside =
          (side(0) >= 0 && side(1) >= 0 && side(2) >= 0) ||
          (side(0) <= 0 && side(1) <= 0 && side(2) <= 0);
      if (!inside && near > r) continue;
      final s = (c[0] + c[1] + c[2])
        ..scale(1 / 3)
        ..add(Vector3(_io[t * 3], _io[t * 3 + 1], _io[t * 3 + 2]));
      final (sx, sy) = flat(s);
      most = math.max(most, math.sqrt(sx * sx + sy * sy));
    }
    return most * 1.7;
  }

  /// Cuts [slot]'s solid faces near [round] (within [reach] of one of
  /// them) into triangles with no edge longer than [most], each sorting
  /// where it is ([lift]: how far out a role's faces sort besides): what
  /// stands on a big face near its end sorts wrong against its one
  /// middle. They look as they did: same surface, light and colours. An
  /// edge is cut on both its sides or not at all, and never at a piece's
  /// open end (another part's corners meet it there), so no crack opens.
  void cutNear(
    WeaponSlot slot,
    List<Vector3> round,
    double reach,
    double most, {
    double? Function(String role)? lift,
  }) {
    // ([lift] null: that role is left as it is.)
    bool mine(int piece) =>
        pieces[piece].slot == slot &&
        (lift == null || lift(pieces[piece].role) != null);
    String key(int v) {
      int q(double d) => (d * 1e6).round();
      return '${q(_p[v * 3])},${q(_p[v * 3 + 1])},${q(_p[v * 3 + 2])}';
    }

    String edge(int a, int b) {
      final x = key(a), y = key(b);
      return x.compareTo(y) < 0 ? '$x|$y' : '$y|$x';
    }

    Vector3 at(int v) => Vector3(_p[v * 3], _p[v * 3 + 1], _p[v * 3 + 2]);
    bool long(int a, int b) {
      final p = at(a), q = at(b);
      if ((p - q).length <= most) return false;
      final m = (p + q)..scale(0.5);
      return round.any((c) => (c - m).length < reach);
    }

    int half(int a, int b) {
      for (final l in [_p, _n]) {
        for (var i = 0; i < 3; i++) {
          l.add((l[a * 3 + i] + l[b * 3 + i]) / 2);
        }
      }
      for (var i = 0; i < 2; i++) {
        _uv.add((_uv[a * 2 + i] + _uv[b * 2 + i]) / 2);
      }
      _c.add(_c[a]);
      return _c.length - 1;
    }

    for (final (tris, tags, offs) in [
      (_i, _ip, _io),
      for (final k in ClearKind.values) (_ci[k]!, _cp[k]!, _co[k]!),
    ]) {
      for (var round = 0; round < 6; round++) {
        final faces = <String, int>{};
        for (var t = 0; t < tags.length; t++) {
          if (!mine(tags[t])) continue;
          for (var k = 0; k < 3; k++) {
            final e =
                '${tags[t]} ${edge(tris[t * 3 + k], tris[t * 3 + (k + 1) % 3])}';
            faces[e] = (faces[e] ?? 0) + 1;
          }
        }
        final i0 = [...tris], p0 = [...tags], o0 = [...offs];
        tris.clear();
        tags.clear();
        offs.clear();
        var any = false;
        for (var t = 0; t < p0.length; t++) {
          final v = i0.sublist(t * 3, t * 3 + 3);
          final piece = pieces[p0[t]];
          final cut = [
            for (var k = 0; k < 3; k++)
              mine(p0[t]) &&
                  long(v[k], v[(k + 1) % 3]) &&
                  faces['${p0[t]} ${edge(v[k], v[(k + 1) % 3])}']! > 1,
          ];
          if (!cut.contains(true)) {
            tris.addAll(v);
            tags.add(p0[t]);
            offs.addAll(o0.sublist(t * 3, t * 3 + 3));
            continue;
          }
          any = true;
          final n = Vector3(_n[v[0] * 3], _n[v[0] * 3 + 1], _n[v[0] * 3 + 2])
            ..scale(lift?.call(piece.role) ?? 0);
          void tri(int a, int b, int c) {
            tris.addAll([a, b, c]);
            tags.add(p0[t]);
            offs.addAll([n.x, n.y, n.z]);
          }

          final m = [
            for (var k = 0; k < 3; k++)
              cut[k] ? half(v[k], v[(k + 1) % 3]) : -1,
          ];
          final count = cut.where((c) => c).length;
          if (count == 3) {
            tri(v[0], m[0], m[2]);
            tri(m[0], v[1], m[1]);
            tri(m[2], m[1], v[2]);
            tri(m[0], m[1], m[2]);
          } else if (count == 1) {
            final k = cut.indexOf(true);
            tri(v[k], m[k], v[(k + 2) % 3]);
            tri(m[k], v[(k + 1) % 3], v[(k + 2) % 3]);
          } else {
            // (k: the edge left whole.)
            final k = cut.indexOf(false);
            final a = v[k], b = v[(k + 1) % 3], c = v[(k + 2) % 3];
            final bc = m[(k + 1) % 3], ca = m[(k + 2) % 3];
            tri(bc, c, ca);
            tri(a, b, bc);
            tri(a, bc, ca);
          }
        }
        if (!any) break;
      }
    }
  }

  /// Has where [slots]' triangles sort worked out from the shape itself (see
  /// [_sortPoints]), [set] being what stands on the rest: when the mesh is
  /// first drawn sorted, as an exported file needs none of it.
  void settle(Set<WeaponSlot> slots, WeaponSlot set) => _settled = (slots, set);
  (Set<WeaponSlot>, WeaponSlot)? _settled;

  /// How far out (+x) the shape's own faces built so far stand at (y,
  /// z) (a shield's front; its bosses and extras left out): where a
  /// jewel set there must sit (null: none there).
  double? frontAt(double y, double z) {
    double? best;
    for (var t = 0; t * 3 < _i.length; t++) {
      final s = pieces[_ip[t]].slot;
      if (s == WeaponSlot.boss || s == WeaponSlot.extras) continue;
      final a = _i[t * 3] * 3, b = _i[t * 3 + 1] * 3, c = _i[t * 3 + 2] * 3;
      final ay = _p[a + 1], az = _p[a + 2];
      final by = _p[b + 1], bz = _p[b + 2];
      final cy = _p[c + 1], cz = _p[c + 2];
      final area = (by - ay) * (cz - az) - (bz - az) * (cy - ay);
      // (Facing out, +x.)
      if (area <= 1e-12) continue;
      final w0 = ((by - y) * (cz - z) - (bz - z) * (cy - y)) / area;
      final w1 = ((cy - y) * (az - z) - (cz - z) * (ay - y)) / area;
      final w2 = 1 - w0 - w1;
      if (w0 < -1e-6 || w1 < -1e-6 || w2 < -1e-6) continue;
      final x = _p[a] * w0 + _p[b] * w1 + _p[c] * w2;
      if (best == null || x > best) best = x;
    }
    return best;
  }

  /// [build]'s triangles' pieces (indices into [pieces]), in order.
  Uint16List get trianglePieces => Uint16List.fromList([
    ..._ip,
    for (final k in ClearKind.values) ..._cp[k]!,
  ]);

  /// The mesh: the solid triangles, then the see-through ones by kind.
  Mesh build() {
    final kinds = ClearKind.values;
    final positions = Float32List.fromList(_p);
    final normals = Float32List.fromList(_n), uvs = Float32List.fromList(_uv);
    final idx = [..._i, for (final k in kinds) ..._ci[k]!];
    final indices = Uint32List.fromList(idx);
    final colors = Uint32List.fromList(_c);
    final io = [..._io, for (final k in kinds) ..._co[k]!];
    if (_settled case (final slots, final set)) {
      final piece = Int32List.fromList([
        ..._ip,
        for (final k in kinds) ..._cp[k]!,
      ]);
      return _SettledMesh(
        positions: positions,
        normals: normals,
        uvs: uvs,
        indices: indices,
        colors: colors,
        corners: Float64List.fromList(_p),
        rest: Float64List.fromList(io),
        piece: piece,
        solid: _ip.length,
        moves: [for (final p in piece) slots.contains(pieces[p].slot)],
        theirs: [for (final p in piece) pieces[p].slot != set],
      );
    }
    return Mesh(
      positions: positions,
      normals: normals,
      uvs: uvs,
      indices: indices,
      colors: colors,
      sortOffsets: io.any((v) => v != 0) ? Float32List.fromList(io) : null,
    );
  }

  /// [build]'s triangles of each kind of see-through material (start,
  /// count), after the solid ones.
  List<(int, int, ClearKind)> get clearRanges {
    final out = <(int, int, ClearKind)>[];
    var at = _i.length ~/ 3;
    for (final k in ClearKind.values) {
      final n = _ci[k]!.length ~/ 3;
      if (n > 0) out.add((at, n, k));
      at += n;
    }
    return out;
  }
}

/// The flat outline [q] (counter-clockwise round [n]) cut into triangles that
/// do not overlap, an ear at a time, the roundest first; where that leaves it
/// stuck, another corner is cut off first.
List<(int, int, int)> _cutDented(List<Vector3> q, Vector3 n) {
  final roundest = _cutEars(q, n, -1);
  if (roundest.length == q.length - 2) return roundest;
  for (var i = 0; i < q.length; i++) {
    final other = _cutEars(q, n, i);
    if (other.length == q.length - 2) return other;
  }
  return roundest;
}

/// [_cutDented], corner [start] first (-1: the roundest).
List<(int, int, int)> _cutEars(List<Vector3> q, Vector3 n, int start) {
  double turn(int a, int b, int c) => (q[b] - q[a]).cross(q[c] - q[a]).dot(n);
  final left = [for (var i = 0; i < q.length; i++) i];
  final out = <(int, int, int)>[];
  while (left.length > 3) {
    var best = -1, round = double.negativeInfinity;
    for (var i = 0; i < left.length; i++) {
      if (start >= 0 && out.isEmpty && i != start) continue;
      final a = left[(i - 1 + left.length) % left.length], b = left[i];
      final c = left[(i + 1) % left.length];
      final area = turn(a, b, c);
      if (area <= 1e-12) continue;
      if (left.any(
        (e) =>
            e != a &&
            e != b &&
            e != c &&
            turn(a, b, e) >= 0 &&
            turn(b, c, e) >= 0 &&
            turn(c, a, e) >= 0,
      )) {
        continue;
      }
      final longest = math.max(
        (q[a] - q[b]).length2,
        math.max((q[b] - q[c]).length2, (q[c] - q[a]).length2),
      );
      if (area / longest > round) {
        round = area / longest;
        best = i;
      }
    }
    if (best < 0) break;
    out.add((
      left[(best - 1 + left.length) % left.length],
      left[best],
      left[(best + 1) % left.length],
    ));
    left.removeAt(best);
  }
  // (What is left is a triangle, or lies in one line: nothing to show.)
  if (left.length == 3 && turn(left[0], left[1], left[2]) > 1e-12) {
    out.add((left[0], left[1], left[2]));
  }
  return out;
}

/// A mesh whose sort points are worked out from its shape ([_sortPoints]) the
/// first time they are asked for.
class _SettledMesh extends Mesh {
  _SettledMesh({
    required super.positions,
    required super.normals,
    required super.uvs,
    required super.indices,
    required super.colors,
    required this.corners,
    required this.rest,
    required this.piece,
    required this.solid,
    required this.moves,
    required this.theirs,
  });

  final Float64List corners, rest;
  final Int32List piece;
  final int solid;
  final List<bool> moves, theirs;

  @override
  Float32List get sortOffsets => _sorted;
  late final Float32List _sorted = _sortPoints(
    corners: corners,
    idx: indices,
    io: rest,
    piece: piece,
    n: solid,
    moves: moves,
    theirs: theirs,
  );
}

/// Works out where the triangles that [moves] sort from the shape itself:
/// looked at from all round, whichever is nearest at a spot must sort in
/// front of every other there. Each triangle sorts at one point, so each
/// spot asks that one point lies further toward the eye than another; the
/// points start where they are and are moved, a little at a time, until
/// as much as can be is right. (Set out by hand, one distance is too
/// little for a big eye and too much for a small one.)
///
/// [corners] three numbers a corner, [idx] three corners a triangle, [io]
/// where each sorts now (from its middle), [piece] what it is part of; the
/// first [n] are solid, the rest see-through. [theirs]: not of what was set
/// on last.
Float32List _sortPoints({
  required List<double> corners,
  required List<int> idx,
  required List<double> io,
  required Int32List piece,
  required int n,
  required List<bool> moves,
  required List<bool> theirs,
}) {
  final out = Float32List.fromList(io);
  final all = piece.length;
  // Each corner, where each triangle sorts and faces, and the ball round
  // those that move.
  final corner = Float64List(all * 9);
  final at = Float64List(all * 3), normal = Float64List(all * 3);
  final lo = [1e9, 1e9, 1e9], hi = [-1e9, -1e9, -1e9];
  // (The whole weapon's middle and length: it is looked at from about
  // twice its length off, so a part near its end is seen a little aslant
  // of the way the triangles are sorted.)
  final whole = [0.0, 0.0, 0.0];
  var length = 0.0;
  for (var k = 0; k < 3; k++) {
    var least = 1e9, most = -1e9;
    final i = (k + 1) % 3, j = (k + 2) % 3;
    for (var t = 0; t < all; t++) {
      final a = idx[t * 3] * 3, b = idx[t * 3 + 1] * 3, c = idx[t * 3 + 2] * 3;
      corner[t * 9 + k] = corners[a + k];
      corner[t * 9 + 3 + k] = corners[b + k];
      corner[t * 9 + 6 + k] = corners[c + k];
      at[t * 3 + k] =
          (corners[a + k] + corners[b + k] + corners[c + k]) / 3 +
          io[t * 3 + k];
      normal[t * 3 + k] =
          (corners[b + i] - corners[a + i]) *
              (corners[c + j] - corners[a + j]) -
          (corners[b + j] - corners[a + j]) * (corners[c + i] - corners[a + i]);
      final low = math.min(
        corners[a + k],
        math.min(corners[b + k], corners[c + k]),
      );
      final high = math.max(
        corners[a + k],
        math.max(corners[b + k], corners[c + k]),
      );
      least = math.min(least, low);
      most = math.max(most, high);
      if (moves[t]) {
        lo[k] = math.min(lo[k], low);
        hi[k] = math.max(hi[k], high);
      }
    }
    whole[k] = (least + most) / 2;
    length = math.max(length, most - least);
  }
  if (lo[0] > hi[0]) return out;
  final mid = [for (var k = 0; k < 3; k++) (lo[k] + hi[k]) / 2];
  var size = 0.0;
  for (var k = 0; k < 3; k++) {
    size += (hi[k] - lo[k]) * (hi[k] - lo[k]);
  }
  size = math.sqrt(size) / 2;
  const grid = 64;
  final cell = size * 2 / grid, half = grid / 2;

  // (Round each triangle: its middle from [mid], and how near the way the
  // eye looks that may pass for it to be in the picture, squared.)
  final ball = Float64List(all * 4);
  for (var t = 0; t < all; t++) {
    var wide = 0.0;
    for (var k = 0; k < 3; k++) {
      ball[t * 4 + k] =
          (corner[t * 9 + k] + corner[t * 9 + 3 + k] + corner[t * 9 + 6 + k]) /
              3 -
          mid[k];
    }
    for (var c = 0; c < 3; c++) {
      var l = 0.0;
      for (var k = 0; k < 3; k++) {
        final d = corner[t * 9 + c * 3 + k] - mid[k] - ball[t * 4 + k];
        l += d * d;
      }
      wide = math.max(wide, l);
    }
    final reach = size * math.sqrt2 + cell * 2 + math.sqrt(wide);
    ball[t * 4 + 3] = reach * reach;
  }

  double least(double a, double b, double c) =>
      a < b ? (a < c ? a : c) : (b < c ? b : c);
  double top3(double a, double b, double c) =>
      a > b ? (a > c ? a : c) : (b > c ? b : c);
  int within(double d) => d <= 0
      ? 0
      : d >= grid - 1
      ? grid - 1
      : d.toInt();

  // What is asked: from a view, that one triangle sorts before another,
  // and at how many spots.
  const count = 880;
  final views = Float64List(count * 3);
  const far = 0.06;
  var askV = Int32List(1 << 16), front = Int32List(1 << 16);
  var back = Int32List(1 << 16), much = Float64List(1 << 16);
  var asksUsed = 0;
  final heads = Int32List(grid * grid);
  final asks = Float64List(all * all), asked = <int>[];
  var who = Int32List(grid * grid * 4), next = Int32List(grid * grid * 4);
  var deep = Float64List(grid * grid * 4);
  for (var q = 0; q < count; q++) {
    final vz = 1 - 2 * (q + 0.5) / count, turn = q * 2.399963229728653;
    final vr = math.sqrt(1 - vz * vz);
    final v = [vr * math.cos(turn), vr * math.sin(turn), vz];
    views.setAll(q * 3, v);
    if (q.isEven) {
      // (Every other view from as near as a whole weapon is looked at,
      // the rest from far off.)
      var l = 0.0;
      for (var k = 0; k < 3; k++) {
        v[k] = v[k] * length * 2 + whole[k] - mid[k];
        l += v[k] * v[k];
      }
      for (var k = 0; k < 3; k++) {
        v[k] /= math.sqrt(l);
      }
    }
    final v0 = v[0], v1 = v[1], v2 = v[2];
    final flat = math.sqrt(math.max(1e-12, v0 * v0 + v1 * v1));
    final r0 = -v1 / flat / cell, r1 = v0 / flat / cell;
    final u0 = -v2 * r1, u1 = v2 * r0, u2 = v0 * r1 - v1 * r0;
    final ox = half - mid[0] * r0 - mid[1] * r1;
    final oy = half - mid[0] * u0 - mid[1] * u1 - mid[2] * u2;
    heads.fillRange(0, heads.length, -1);
    var used = 0;
    for (var t = 0; t < all; t++) {
      final facing =
          normal[t * 3] * v0 + normal[t * 3 + 1] * v1 + normal[t * 3 + 2] * v2;
      if (facing.abs() < 1e-12 || (t < n && facing <= 0)) continue;
      final o = t * 9;
      // (Nowhere near what moves: most of the handle, from most sides.)
      final m0 = ball[t * 4] * v0 + ball[t * 4 + 1] * v1 + ball[t * 4 + 2] * v2;
      if (ball[t * 4] * ball[t * 4] +
              ball[t * 4 + 1] * ball[t * 4 + 1] +
              ball[t * 4 + 2] * ball[t * 4 + 2] -
              m0 * m0 >
          ball[t * 4 + 3]) {
        continue;
      }
      final ax = corner[o] * r0 + corner[o + 1] * r1 + ox;
      final bx = corner[o + 3] * r0 + corner[o + 4] * r1 + ox;
      final cx = corner[o + 6] * r0 + corner[o + 7] * r1 + ox;
      final x0 = within(least(ax, bx, cx)), x1 = within(top3(ax, bx, cx) + 1);
      if (top3(ax, bx, cx) < 0 || least(ax, bx, cx) > grid) continue;
      final ay = corner[o] * u0 + corner[o + 1] * u1 + corner[o + 2] * u2 + oy;
      final by =
          corner[o + 3] * u0 + corner[o + 4] * u1 + corner[o + 5] * u2 + oy;
      final cy =
          corner[o + 6] * u0 + corner[o + 7] * u1 + corner[o + 8] * u2 + oy;
      final y0 = within(least(ay, by, cy)), y1 = within(top3(ay, by, cy) + 1);
      final area = (bx - ax) * (cy - ay) - (cx - ax) * (by - ay);
      if (area.abs() < 1e-9) continue;
      final az = corner[o] * v0 + corner[o + 1] * v1 + corner[o + 2] * v2;
      final bz = corner[o + 3] * v0 + corner[o + 4] * v1 + corner[o + 5] * v2;
      final cz = corner[o + 6] * v0 + corner[o + 7] * v1 + corner[o + 8] * v2;
      // (How far in from each side a spot is.)
      final p0 = (by - cy) / area, q0 = (cx - bx) / area;
      final p1 = (cy - ay) / area, q1 = (ax - cx) / area;
      final s0 = (bx * cy - cx * by) / area, s1 = (cx * ay - ax * cy) / area;
      for (var j = y0; j <= y1; j++) {
        // (The row's stretch inside it, by each side in turn.)
        final r0 = s0 + q0 * (j + 0.5), r1 = s1 + q1 * (j + 0.5);
        var from = x0 + 0.0, to = x1 + 0.0;
        if (p0 > 1e-9) {
          final x = -r0 / p0;
          if (x > from) from = x;
        } else if (p0 < -1e-9) {
          final x = -r0 / p0;
          if (x < to) to = x;
        }
        if (p1 > 1e-9) {
          final x = -r1 / p1;
          if (x > from) from = x;
        } else if (p1 < -1e-9) {
          final x = -r1 / p1;
          if (x < to) to = x;
        }
        final p2 = -p0 - p1;
        if (p2 > 1e-9) {
          final x = (r0 + r1 - 1) / p2;
          if (x > from) from = x;
        } else if (p2 < -1e-9) {
          final x = (r0 + r1 - 1) / p2;
          if (x < to) to = x;
        }
        if (from > to + 1) continue;
        final last = to.toInt();
        for (var i = from > 1 ? from.toInt() - 1 : 0; i <= last; i++) {
          final w0 = r0 + p0 * (i + 0.5), w1 = r1 + p1 * (i + 0.5);
          final w2 = 1 - w0 - w1;
          if (w0 < 0 || w1 < 0 || w2 < 0) continue;
          if (used == who.length) {
            who = Int32List(used * 2)..setAll(0, who);
            next = Int32List(used * 2)..setAll(0, next);
            deep = Float64List(used * 2)..setAll(0, deep);
          }
          next[used] = heads[j * grid + i];
          heads[j * grid + i] = used;
          who[used] = t;
          deep[used++] = w0 * az + w1 * bz + w2 * cz;
        }
      }
    }
    for (final head in heads) {
      var top = -1;
      for (var e = head; e >= 0; e = next[e]) {
        if (who[e] < n && (top < 0 || deep[e] > deep[top])) top = e;
      }
      if (top < 0) continue;
      final b = who[top];
      for (var e = head; e >= 0; e = next[e]) {
        final a = who[e];
        if (e == top || !(moves[a] || moves[b])) continue;
        final d = deep[top] - deep[e];
        if (d.abs() < 0.001) continue;
        // (Within a piece it shows least; a see-through one over what
        // stands in front of it dulls that.)
        final w = a >= n && d > 0
            ? 3.0
            : piece[a] == piece[b]
            ? 0.25
            // (What was there before [set] is not to come off worse.)
            : theirs[a] && theirs[b]
            ? 10.0
            : 1.0;
        final key = d > 0 ? b * all + a : a * all + b;
        if (asks[key] == 0) asked.add(key);
        asks[key] += w;
      }
    }
    for (final key in asked) {
      final f = key ~/ all, g = key % all;
      final w = asks[key];
      asks[key] = 0;
      // (Never in doubt: none moves that far.)
      if ((at[f * 3] - at[g * 3]) * views[q * 3] +
              (at[f * 3 + 1] - at[g * 3 + 1]) * views[q * 3 + 1] +
              (at[f * 3 + 2] - at[g * 3 + 2]) * views[q * 3 + 2] >
          far) {
        continue;
      }
      if (asksUsed == askV.length) {
        Int32List more(Int32List l) => Int32List(l.length * 2)..setAll(0, l);
        askV = more(askV);
        front = more(front);
        back = more(back);
        much = Float64List(much.length * 2)..setAll(0, much);
      }
      askV[asksUsed] = q * 3;
      front[asksUsed] = f;
      back[asksUsed] = g;
      much[asksUsed++] = w;
    }
    asked.clear();
  }

  // First all of it together, for where the see-through ones go; then the
  // solid ones by themselves, from where they were; then the see-through
  // ones round them; then all again, but only as far as costs the solid
  // ones nothing.
  // (By pairs: all that is asked of the same two stands together, so two
  // that are far from wrong are passed over at once.)
  final both = [
    for (final solid in const [true, false])
      () {
        final pair = Int32List(all * all), first = <int>[], many = <int>[];
        bool here(int e) => (front[e] < n && back[e] < n) == solid;
        for (var e = 0; e < asksUsed; e++) {
          if (!here(e)) continue;
          final key = front[e] * all + back[e];
          if (pair[key] == 0) {
            first.add(e);
            many.add(0);
            pair[key] = many.length;
          }
          many[pair[key] - 1]++;
        }
        final fs = Int32List(many.length), gs = Int32List(many.length);
        final to = Int32List(many.length + 1), ms = Float64List(many.length);
        for (var i = 0; i < many.length; i++) {
          final f = fs[i] = front[first[i]] * 3;
          final g = gs[i] = back[first[i]] * 3;
          to[i + 1] = to[i] + many[i];
          // (Two that sort far apart to the side change places with little
          // of a turn: the further, the more room they need between the
          // views.)
          final l0 = at[f] - at[g], l1 = at[f + 1] - at[g + 1];
          final l2 = at[f + 2] - at[g + 2];
          ms[i] = 0.004 + 0.05 * math.sqrt(l0 * l0 + l1 * l1 + l2 * l2);
        }
        final asked = Float64List(to.last * 4);
        final next = Int32List.fromList(to);
        for (var e = 0; e < asksUsed; e++) {
          if (!here(e)) continue;
          final k = next[pair[front[e] * all + back[e]] - 1]++ * 4;
          for (var i = 0; i < 3; i++) {
            asked[k + i] = views[askV[e] + i];
          }
          asked[k + 3] = much[e];
        }
        return (fs, gs, to, ms, asked);
      }(),
  ];
  final push = Float64List(all * 3), weight = Float64List(all);
  // One pass over what is asked of [of], counting [scale] each: how much
  // is drawn wrong, as likely as each spot is (a near tie goes either
  // way), and which way each triangle must go.
  // (Two far from wrong are passed over until both have [gone] far enough
  // for it to matter.)
  final wake = [for (final p in both) Float64List(p.$1.length)];
  final gone = Float64List(all);
  double pass(int of, double scale) {
    final wakes = wake[of];
    final (fs, gs, to, ms, asked) = both[of];
    var wrong = 0.0;
    for (var i = 0; i < fs.length; i++) {
      final f = fs[i], g = gs[i];
      final path = gone[f ~/ 3] + gone[g ~/ 3];
      if (wakes[i] > path) continue;
      final d0 = at[f] - at[g], d1 = at[f + 1] - at[g + 1];
      final d2 = at[f + 2] - at[g + 2];
      final margin = ms[i];
      var spare = double.infinity;
      var p0 = 0.0, p1 = 0.0, p2 = 0.0, sum = 0.0;
      for (var e = to[i] * 4; e < to[i + 1] * 4; e += 4) {
        final v0 = asked[e], v1 = asked[e + 1], v2 = asked[e + 2];
        final d = d0 * v0 + d1 * v1 + d2 * v2 - margin;
        if (d < spare) spare = d;
        if (d >= 0) continue;
        final w = asked[e + 3] * scale, off = -d / (2 * margin);
        wrong += off < 1 ? w * off : w;
        p0 += v0 * w;
        p1 += v1 * w;
        p2 += v2 * w;
        sum += w;
      }
      wakes[i] = path + spare;
      if (sum == 0) continue;
      push[f] += p0;
      push[f + 1] += p1;
      push[f + 2] += p2;
      push[g] -= p0;
      push[g + 1] -= p1;
      push[g + 2] -= p2;
      weight[f ~/ 3] += sum;
      weight[g ~/ 3] += sum;
    }
    return wrong;
  }

  final rest = Float64List.fromList(at);
  var kept = double.infinity;
  for (final (stage, rounds, solid, skin) in [
    if (all > n) (0, 40, 1.0, 0.1),
    (1, 80, 1.0, 0.0),
    if (all > n) (2, 40, 0.0, 1.0),
    if (all > n) (3, 60, 1.0, 0.02),
  ]) {
    final best = Float64List.fromList(at);
    var least = double.infinity;
    for (var round = 0; round <= rounds; round++) {
      push.fillRange(0, push.length, 0);
      weight.fillRange(0, weight.length, 0);
      final a = solid > 0 ? pass(0, solid) : 0.0;
      final b = skin > 0 ? pass(1, skin) : 0.0;
      final wrong = stage < 3
          ? a + b
          : a <= kept
          ? b
          : double.infinity;
      if (wrong < least) {
        least = wrong;
        best.setAll(0, at);
      }
      final step =
          (stage == 3 ? 0.002 : 0.006) * (1 - round / (rounds + 1)) + 0.0003;
      for (var t = stage == 2 ? n : 0; t < all; t++) {
        if (!moves[t]) continue;
        // (What was there before goes no further from its own place than
        // it is asked to.)
        final home = theirs[t] && t < n ? 0.01 : 0.0;
        final k = weight[t] == 0 ? 0.0 : step / weight[t];
        var far = 0.0;
        for (var i = t * 3; i < t * 3 + 3; i++) {
          final by = (rest[i] - at[i]) * home + push[i] * k;
          at[i] += by;
          far += by * by;
        }
        gone[t] += math.sqrt(far);
      }
    }
    at.setAll(0, best);
    if (stage == 0) at.setRange(0, n * 3, rest);
    if (stage == 1) kept = least;
    for (final w in wake) {
      w.fillRange(0, w.length, 0);
    }
  }
  for (var i = 0; i < out.length; i++) {
    final t = i ~/ 3, k = i % 3;
    if (!moves[t]) continue;
    out[i] =
        at[i] -
        (corner[t * 9 + k] + corner[t * 9 + 3 + k] + corner[t * 9 + 6 + k]) / 3;
  }
  return out;
}

// ---- painting helpers (in the painted face's -1..1 square)

int _mix(int a, int b, double t) => mixColor(a, b, t) & 0xFFFFFF;
int _rgb(int c) => c & 0xFFFFFF;
int _darker(int c, [double k = 0.35]) => _mix(c, 0xFF14101E, k);
int _lighter(int c, [double k = 0.35]) => _mix(c, 0xFFFFFFFF, k);

/// Whether (x, y) is inside the polygon [p].
bool _inPoly(double x, double y, List<(double, double)> p) {
  var inside = false;
  for (var i = 0, j = p.length - 1; i < p.length; j = i++) {
    final (xi, yi) = p[i];
    final (xj, yj) = p[j];
    if ((yi > y) != (yj > y) && x < (xj - xi) * (y - yi) / (yj - yi) + xi) {
      inside = !inside;
    }
  }
  return inside;
}

/// How far (x, y) is from the segment a-b.
double _toSeg(double x, double y, double ax, double ay, double bx, double by) {
  final dx = bx - ax, dy = by - ay;
  final l2 = dx * dx + dy * dy;
  final t = l2 == 0
      ? 0.0
      : (((x - ax) * dx + (y - ay) * dy) / l2).clamp(0.0, 1.0);
  final px = ax + dx * t - x, py = ay + dy * t - y;
  return math.sqrt(px * px + py * py);
}

/// How far (x, y) is from the line through [pts].
double _toLine(double x, double y, List<(double, double)> pts) {
  var best = double.infinity;
  for (var k = 0; k + 1 < pts.length; k++) {
    final (ax, ay) = pts[k];
    final (bx, by) = pts[k + 1];
    best = math.min(best, _toSeg(x, y, ax, ay, bx, by));
  }
  return best;
}

/// A four-pointed star of radius [r] round (cx, cy).
bool _star(double x, double y, double cx, double cy, double r) {
  final dx = (x - cx).abs() / r, dy = (y - cy).abs() / r;
  return math.sqrt(dx) + math.sqrt(dy) < 1;
}

/// A little hash of a cell, 0 to 1 (a mosaic's tiles).
double _hash(int i, int j) {
  var h = (i * 73856093) ^ (j * 19349663);
  h = (h ^ (h >> 13)) * 1274126177;
  return ((h ^ (h >> 16)) & 0xFFFF) / 0xFFFF;
}
