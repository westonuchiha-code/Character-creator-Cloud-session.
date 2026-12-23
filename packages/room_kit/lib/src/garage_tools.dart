part of 'street_objects.dart';

// The garage set (master list 10j3; owner, 2026-12-21: "We need to do some
// car related objects. For room creators are obviously garages are going
// to be some of the rooms will be creating so these will definitely need
// to be there somewhere"). Plain Room Creator models with a few
// colourways each, group `Garage tools`: rolling tool chests and top
// boxes, a pegboard wall with tools, a steel workbench with a vise, a
// socket-set case and small hand tools (here); a floor jack, jack stands,
// a creeper, wheel chocks, a two-post lift, an air compressor, an oil
// drain, an engine hoist and a tyre changer (garage_kit.dart).
//
// Every shape comes from the owner's garage photos (review/refs/
// garage_tools, 25 pictures: a red roller cabinet with a long chrome
// handle on every drawer, a pink top chest open on its sockets, a
// vintage red hand chest with a lid and drawers, a black blow-moulded
// socket case open on its rows, blue and navy pegboards hung with
// graduated wrenches, screwdrivers in a rack and pliers, workshops with
// red and blue two-post lifts, the tool charts' floor jack, jack stand,
// creeper, chock, engine hoist, oil drain, tyre changer and air
// compressor), read for shape only: no brand names, logos or words
// anywhere. The look is the suite's own: chunky low-poly blocks, the
// owner's photo tiles (enamel, chrome, rubber, plastic, leather) tinted
// by each part's colour so a colourway keeps the grain.
//
// The garage hangout's set (garage_objects.dart: lockers, the skate
// bench with its pegboard, the spray kit) stays as it was; these are the
// mechanic's things beside it.
//
// Each stands on y = 0 (a wall one: its back on the wall at z = 0), its
// front +z. Blocks pushed into each other are cut by the builder;
// crossing pieces differ in thickness; layers stand 2 mm or more off
// what they lie on (docs/MODEL_RULES.md). The round small things (the
// hand tools' handles, sockets) are built with fewer sides in low
// detail (low_detail.dart), for a car's boot.

// ------------------------------------------------------------- colours

/// A chest's paint (shop red), its panels and mats (black), chrome.
const _gtRed = 0xFFC62A30;
const _gtBlack = 0xFF2C2C32;
const _gtChrome = 0xFFC9CFD6;

/// The tools' own chrome (one step off the handles': a colourway that
/// golds a chest's handles leaves its sockets and wrenches chrome).
const _gtTool = 0xFFCACFD7;

/// Tyres and casters' wheels (rubber, keep their own colour).
const _gtRubber = 0xFF26262A;

/// Dark steel (a vise's screw, bolts), and the dark of a hole.
const _gtSteel = 0xFF4A4C52;
const _gtHole = 0xFF141418;

/// Handles of screwdrivers and grips (each its own colour).
const _gtGrips = [0xFFE0402E, 0xFFF0C030, 0xFF2E7AD0, 0xFF38A050];

/// The round small things' sides: fewer in low detail.
int _gtSeg(int n) => buildingLowDetail ? math.max(5, n * 2 ~/ 3) : n;

// ------------------------------------------------------------- helpers

/// A wheel [r] round, [t] thick, its axle along x, its middle at ([x],
/// [y], [z]), in rubber; a hub on each face ([hub], 2 mm off it).
void _gtWheel(
  ShapeKit k,
  double r,
  double t,
  double x,
  double y,
  double z, {
  int c = _gtRubber,
  int? hub,
  int seg = 8,
  bool alongZ = false,
  String group = 'body',
  String tile = 'rubber',
}) {
  final turn = alongZ
      ? Matrix4.rotationX(math.pi / 2)
      : Matrix4.rotationZ(-math.pi / 2);
  final at = Matrix4.translation(Vector3(x, y, z)) * turn;
  _lathe(
    k,
    [(-t / 2, 0), (-t / 2, r), (t / 2, r), (t / 2, 0)],
    c,
    tile,
    seg: seg,
    at: at,
    group: group,
  );
  if (hub != null) {
    for (final s in [-1.0, 1.0]) {
      final a = s * (t / 2 + 0.002), b = s * (t / 2 + 0.008);
      _lathe(
        k,
        s < 0
            ? [(b, 0), (b, r * 0.55), (a, r * 0.55), (a, 0)]
            : [(a, 0), (a, r * 0.55), (b, r * 0.55), (b, 0)],
        hub,
        'silver_chrome',
        seg: seg,
        at: at,
        group: group,
      );
    }
  }
}

/// A swivel caster under a body whose underside is at [top]: a plate
/// (into the body 2 mm), a fork and a rubber wheel [r] round.
void _gtCaster(
  ShapeKit k,
  double x,
  double z,
  double top, {
  double r = 0.045,
  int metal = _gtChrome,
  String group = 'body',
}) {
  final t = r * 0.75;
  _box(
    k,
    t + 0.04,
    0.012,
    t + 0.04,
    metal,
    x,
    top - 0.004,
    z,
    tile: 'silver_chrome',
    group: group,
  );
  final f0 = r - 0.012, f1 = top - 0.010;
  for (final s in [-1.0, 1.0]) {
    _box(
      k,
      0.006,
      f1 - f0,
      r * 0.9,
      metal,
      x + s * (t / 2 + 0.007),
      (f0 + f1) / 2,
      z,
      tile: 'silver_chrome',
      group: group,
    );
  }
  _gtWheel(k, r, t, x, r, z, seg: 8, group: group);
}

/// A drawer's front [w] by [h] round ([x], [y]), its face at [zf] (into
/// what is behind it 1 cm), with a long chrome handle along its top.
void _gtDrawer(
  ShapeKit k,
  double x,
  double y,
  double w,
  double h,
  double zf,
  int paint, {
  String group = 'body',
  int metal = _gtChrome,
}) {
  _box(k, w, h, 0.025, paint, x, y, zf - 0.0125, tile: 'enamel', group: group);
  _box(
    k,
    w - 0.05,
    math.min(0.018, h * 0.3),
    0.02,
    metal,
    x,
    y + h / 2 - math.min(0.03, h * 0.3),
    zf + 0.007,
    tile: 'silver_chrome',
    group: group,
  );
}

/// Sockets standing in a row on a mat at [y]: [n] of them from [x0] to
/// [x1] at [z], growing from [r0] to [r1] round.
void _gtSockets(
  ShapeKit k,
  double x0,
  double x1,
  double z,
  double y,
  int n,
  double r0,
  double r1, {
  String group = 'body',
  double hMax = 0.045,
}) {
  for (var i = 0; i < n; i++) {
    final t = n == 1 ? 0.0 : i / (n - 1);
    final r = r0 + (r1 - r0) * t;
    final h = math.min(hMax, 0.022 + r * 0.9);
    _lathe(
      k,
      [(0, 0), (0, r), (h, r), (h, r * 0.62), (h - 0.004, r * 0.62)],
      _gtTool,
      'silver_chrome',
      seg: _gtSeg(6),
      at: Matrix4.translation(Vector3(x0 + (x1 - x0) * t, y, z)),
      group: group,
    );
  }
}

/// A flat tool's block: [w] across, [h] along it, [t] thick, its middle
/// at ([u], [v]) on the tool's own face (v along its length) and [lift]
/// above what it lies on (or out from what it hangs on).
typedef _GtPut = void Function(
  double w,
  double h,
  double t,
  int c,
  double u,
  double v,
  double lift, {
  String? tile,
});

/// Blocks of a tool hung flat on a board at depth [z] (its length up).
_GtPut _gtHung(ShapeKit k, double x, double y, double z) =>
    (w, h, t, c, u, v, lift, {tile}) =>
        _box(k, w, h, t, c, x + u, y + v, z + lift + t / 2, tile: tile);

/// Blocks of a tool lying on a surface (its length toward -z, turned
/// [yaw]).
_GtPut _gtLying(
  ShapeKit k,
  double x,
  double z, {
  double yaw = 0,
  double y = 0,
}) => (w, h, t, c, u, v, lift, {tile}) {
  final cs = math.cos(yaw), sn = math.sin(yaw);
  // (Its own (u, -v) turned by yaw about +y.)
  final px = u * cs + (-v) * sn, pz = -u * sn + (-v) * cs;
  _box(k, w, t, h, c, x + px, y + lift + t / 2, z + pz, tile: tile, turnY: yaw);
};

/// A combination wrench [len] long on [put]: a box-end ring at +v (its
/// hole marked dark), a thinner shaft, an open jaw at -v.
void _gtWrench(_GtPut put, double len, {double lift = 0}) {
  final head = 0.022 + len * 0.07;
  const t = 0.007, ts = 0.004;
  final v1 = len / 2 - head / 2, v0 = -len / 2 + head * 0.35;
  put(head, head, t, _gtTool, 0, v1, lift, tile: 'silver_chrome');
  put(head * 0.45, head * 0.45, 0.002, _gtHole, 0, v1, lift + t + 0.002);
  put(
    head * 0.42,
    v1 - v0,
    ts,
    _gtTool,
    0,
    (v0 + v1) / 2,
    lift + (t - ts) / 2,
    tile: 'silver_chrome',
  );
  // The jaw: a bridge and two prongs.
  put(head * 1.1, head * 0.3, t, _gtTool, 0, v0, lift, tile: 'silver_chrome');
  for (final s in [-1.0, 1.0]) {
    put(
      head * 0.28,
      head * 0.6,
      t,
      _gtTool,
      s * head * 0.41,
      v0 - head * 0.45,
      lift,
      tile: 'silver_chrome',
    );
  }
}

/// A claw hammer [len] long: a wooden handle with a grip, the steel head
/// across its top (+v), its claw one way.
void _gtHammer(
  _GtPut put,
  double len, {
  double lift = 0,
  int grip = 0xFF2E2E34,
}) {
  const t = 0.022;
  put(
    0.026,
    len - 0.02,
    0.02,
    0xFFB88A58,
    0,
    -0.01,
    lift + 0.003,
    tile: 'board',
  );
  put(
    0.032,
    len * 0.32,
    0.026,
    grip,
    0,
    -len / 2 + len * 0.16,
    lift,
    tile: 'rubber',
  );
  // The head: a face end and a claw end (thinner), across the top.
  put(
    0.06,
    0.03,
    t,
    _gtSteel,
    -0.025,
    len / 2 - 0.016,
    lift + 0.002,
    tile: 'gunmetal',
  );
  put(
    0.05,
    0.022,
    0.016,
    _gtSteel,
    0.03,
    len / 2 - 0.014,
    lift + 0.005,
    tile: 'gunmetal',
  );
}

/// Pliers [len] long: two halves one over the other (each a grip, a
/// steel arm and a jaw), crossing at the pivot.
void _gtPliers(_GtPut put, double len, int grip, {double lift = 0}) {
  const t = 0.008;
  for (final (i, s) in const [(0, -1.0), (1, 1.0)]) {
    final l = lift + i * (t + 0.004);
    // (Each half along its own line: the grip out to its side, the jaw
    // over the middle.)
    put(0.014, len * 0.55, t, grip, s * 0.016, -len * 0.2, l, tile: 'rubber');
    put(
      0.01,
      len * 0.3,
      t - 0.004,
      _gtTool,
      s * 0.006,
      len * 0.18,
      l + 0.002,
      tile: 'silver_chrome',
    );
    put(
      0.012,
      len * 0.2,
      t,
      _gtTool,
      s * 0.004,
      len * 0.38,
      l,
      tile: 'silver_chrome',
    );
  }
  put(0.02, 0.02, 0.002, _gtSteel, 0, len * 0.1, lift + 2 * t + 0.006);
}

/// A screwdriver hung handle up, its shaft's foot at ([x], [y0]): the
/// shaft up into a hollow handle [hl] long (its foot open round the
/// shaft, so nothing crosses), at depth [z].
void _gtDriverHung(
  ShapeKit k,
  double x,
  double y0,
  double z,
  double shaft,
  double hl,
  int grip,
) {
  final yh = y0 + shaft;
  _box(
    k,
    0.007,
    shaft + 0.03,
    0.007,
    _gtTool,
    x,
    y0 + (shaft + 0.03) / 2,
    z,
    tile: 'silver_chrome',
  );
  _lathe(
    k,
    [
      (0, 0.009),
      (0, 0.014),
      (hl * 0.15, 0.017),
      (hl * 0.85, 0.017),
      (hl, 0.012),
      (hl, 0),
    ],
    grip,
    'plastic',
    seg: _gtSeg(8),
    at: Matrix4.translation(Vector3(x, yh, z)),
  );
}

/// A screwdriver lying on a surface along z (turned [yaw]), its handle
/// at +z.
void _gtDriverLying(
  ShapeKit k,
  double x,
  double z,
  double shaft,
  double hl,
  int grip, {
  double yaw = 0,
}) {
  const r = 0.017;
  final m =
      Matrix4.translation(Vector3(x, r, z)) *
      Matrix4.rotationY(yaw) *
      Matrix4.rotationX(math.pi / 2);
  // (Along its own +y, then turned to lie along +z: the handle from 0
  // to [hl], the shaft from 0 back.)
  _lathe(
    k,
    [
      (0, 0.0),
      (0, 0.014),
      (hl * 0.15, r),
      (hl * 0.85, r),
      (hl, 0.012),
      (hl, 0),
    ],
    grip,
    'plastic',
    seg: _gtSeg(8),
    at: m,
  );
  _lathe(
    k,
    [(-shaft, 0), (-shaft, 0.0035), (0, 0.0035), (0, 0)],
    _gtTool,
    'silver_chrome',
    seg: _gtSeg(6),
    at: m,
  );
}

/// A ratchet [len] long lying on a surface (along -z, turned [yaw]): a
/// handle, a round head with its lever, and a drive square under it.
void _gtRatchet(
  ShapeKit k,
  double x,
  double z,
  double len, {
  double yaw = 0,
  double y = 0,
}) {
  final put = _gtLying(k, x, z, yaw: yaw, y: y);
  const t = 0.012;
  put(0.022, len - 0.05, t, _gtTool, 0, -0.025, 0.004, tile: 'silver_chrome');
  put(
    0.026,
    len * 0.36,
    t + 0.004,
    _gtBlack,
    0,
    -len * 0.3,
    0.002,
    tile: 'rubber',
  );
  // The head: a round of chrome round its middle (a lathe).
  final cs = math.cos(yaw), sn = math.sin(yaw);
  final hv = len / 2 - 0.022;
  final hx = x + (-hv) * sn, hz = z + (-hv) * cs;
  _lathe(
    k,
    [(0, 0), (0, 0.024), (0.02, 0.024), (0.02, 0)],
    _gtTool,
    'silver_chrome',
    seg: _gtSeg(8),
    at: Matrix4.translation(Vector3(hx, y, hz)),
  );
  _box(k, 0.012, 0.004, 0.008, _gtSteel, hx, y + 0.022, hz, turnY: yaw);
}

// ---------------------------------------------------------- tool chests

/// The rolling tool chest (the owner's red roller cabinet): a wide body
/// on four casters, a black rubber mat on top, two columns of drawers
/// in a black face (each a long chrome handle along its top, the
/// bottom ones deeper), a chrome side handle. Its top left drawer slides
/// out on a tray of tools.
void _gtChest(ShapeKit k) {
  const x0 = -0.68, x1 = 0.68, y0 = 0.14, y1 = 1.0, zb = -0.28, zf = 0.28;
  _box(
    k,
    x1 - x0,
    y1 - y0,
    zf - zb,
    _gtRed,
    0,
    (y0 + y1) / 2,
    0,
    tile: 'enamel',
  );
  _box(k, 1.38, 0.023, 0.58, _gtBlack, 0, 1.0085, 0, tile: 'rubber');
  // The black face behind the drawers (shows in the gaps).
  _box(k, 1.30, 0.80, 0.014, _gtBlack, 0, 0.57, zf - 0.003, tile: 'plastic');
  const zd = zf + 0.029;
  for (final (cx, heights) in const [
    (-0.325, [0.09, 0.09, 0.11, 0.12, 0.15, 0.17]),
    (0.325, [0.09, 0.09, 0.11, 0.17, 0.27]),
  ]) {
    var y = 0.955;
    for (final (i, h) in heights.indexed) {
      final yc = y - h / 2;
      final moves = cx < 0 && i == 0;
      _gtDrawer(
        k,
        cx,
        yc,
        0.62,
        h,
        zd,
        _gtRed,
        group: moves ? 'drawer' : 'body',
      );
      if (moves) {
        // The drawer's tray (inside the body while shut) and what is in
        // it: two wrenches and a row of sockets on its black mat.
        _box(
          k,
          0.58,
          h - 0.03,
          0.5,
          _gtBlack,
          cx,
          yc - 0.005,
          zf - 0.26,
          tile: 'plastic',
          group: 'drawer',
        );
        final top = yc - 0.005 + (h - 0.03) / 2;
        _gtSockets(
          k,
          cx - 0.24,
          cx + 0.2,
          zf - 0.12,
          top,
          8,
          0.011,
          0.018,
          group: 'drawer',
          hMax: h - 0.045,
        );
      }
      y -= h + 0.008;
    }
  }
  k.movable('drawer', Movable(Vector3.zero(), slide: Vector3(0, 0, 0.36)));
  // The side handle.
  for (final z in [-0.18, 0.18]) {
    _box(
      k,
      0.05,
      0.03,
      0.03,
      _gtChrome,
      x1 + 0.02,
      0.86,
      z,
      tile: 'silver_chrome',
    );
  }
  _box(
    k,
    0.022,
    0.03,
    0.42,
    _gtChrome,
    x1 + 0.052,
    0.86,
    0,
    tile: 'silver_chrome',
  );
  for (final x in [x0 + 0.08, x1 - 0.08]) {
    for (final z in [zb + 0.08, zf - 0.08]) {
      _gtCaster(k, x, z, y0, r: 0.05);
    }
  }
}

/// A top chest or a hand tool box: a body with rows of drawers, an open
/// till over it (a black mat, sockets standing on it, a ratchet lying
/// by them) and a lid hinged at its back; [carry]: a handle on the lid.
void _gtTopChest(
  ShapeKit k, {
  required double w,
  required double d,
  required double body,
  required double till,
  required double lid,
  required List<List<double>> rows,
  bool carry = false,
  bool sideHandles = true,
}) {
  final hw = w / 2, hd = d / 2;
  _box(k, w, body, d, _gtRed, 0, body / 2, 0, tile: 'enamel');
  // The till's walls.
  const wt = 0.016;
  final ty = body + till / 2;
  for (final s in [-1.0, 1.0]) {
    _box(k, w, till, wt, _gtRed, 0, ty, s * (hd - wt / 2), tile: 'enamel');
    _box(
      k,
      wt,
      till,
      d - 2 * wt,
      _gtRed,
      s * (hw - wt / 2),
      ty,
      0,
      tile: 'enamel',
    );
  }
  _box(
    k,
    w - 2 * wt,
    0.012,
    d - 2 * wt,
    _gtBlack,
    0,
    body + 0.004,
    0,
    tile: 'rubber',
  );
  final mat = body + 0.010;
  final n = math.max(4, (w / 0.06).floor());
  _gtSockets(
    k,
    -hw + 0.06,
    hw * 0.15,
    -hd * 0.35,
    mat,
    n ~/ 2 + 2,
    0.010,
    0.019,
    hMax: till - 0.02,
  );
  _gtSockets(
    k,
    -hw + 0.06,
    hw * 0.05,
    hd * 0.35,
    mat,
    n ~/ 2,
    0.008,
    0.014,
    hMax: till - 0.02,
  );
  // A ratchet lying in the till.
  _gtRatchet(
    k,
    hw * 0.6,
    0,
    math.min(0.24, w * 0.28),
    yaw: math.pi / 2,
    y: mat,
  );
  // The drawers: rows (each a list of widths' shares), black face.
  const zf = 0.0;
  _box(
    k,
    w - 0.04,
    body - 0.04,
    0.014,
    _gtBlack,
    0,
    body / 2,
    hd - 0.003,
    tile: 'plastic',
  );
  final rowH = (body - 0.05) / rows.length;
  for (final (r, shares) in rows.indexed) {
    final yc = body - 0.03 - rowH * r - rowH / 2;
    final total = shares.fold(0.0, (a, b) => a + b);
    var x = -hw + 0.03;
    final span = w - 0.06;
    for (final s in shares) {
      final dw = span * s / total;
      _gtDrawer(
        k,
        x + dw / 2,
        yc,
        dw - 0.008,
        rowH - 0.008,
        hd + 0.029 + zf,
        _gtRed,
      );
      x += dw;
    }
  }
  // The lid on its hinge at the back; a chrome catch on its front.
  final ly = body + till;
  _box(
    k,
    w + 0.01,
    lid,
    d + 0.01,
    _gtRed,
    0,
    ly + lid / 2,
    0,
    tile: 'enamel',
    group: 'lid',
  );
  _box(
    k,
    0.06,
    lid * 0.6,
    0.012,
    _gtChrome,
    0,
    ly + lid * 0.45,
    hd + 0.005 + 0.004,
    tile: 'silver_chrome',
    group: 'lid',
  );
  if (carry) {
    for (final s in [-1.0, 1.0]) {
      _box(
        k,
        0.022,
        0.03,
        0.022,
        _gtChrome,
        s * w * 0.22,
        ly + lid + 0.012,
        0,
        tile: 'silver_chrome',
        group: 'lid',
      );
    }
    _box(
      k,
      w * 0.5,
      0.018,
      0.028,
      _gtBlack,
      0,
      ly + lid + 0.033,
      0,
      tile: 'rubber',
      group: 'lid',
    );
  }
  k.movable(
    'lid',
    Movable(Vector3(0, ly, -hd - 0.005), axis: Vector3(1, 0, 0), angle: -1.85),
  );
  if (sideHandles) {
    for (final s in [-1.0, 1.0]) {
      _box(
        k,
        0.02,
        0.022,
        0.12,
        _gtChrome,
        s * (hw + 0.008),
        body * 0.6,
        0,
        tile: 'silver_chrome',
      );
    }
  }
}

void _gtTopBox(ShapeKit k) => _gtTopChest(
  k,
  w: 1.36,
  d: 0.40,
  body: 0.30,
  till: 0.12,
  lid: 0.07,
  rows: const [
    [1, 1, 1],
    [1, 1],
    [1, 1],
  ],
);

void _gtToolBox(ShapeKit k) => _gtTopChest(
  k,
  w: 0.56,
  d: 0.26,
  body: 0.20,
  till: 0.08,
  lid: 0.05,
  rows: const [
    [1, 1],
    [1],
  ],
  carry: true,
  sideHandles: false,
);

// ------------------------------------------------------------ pegboard

/// The pegboard wall (the owner's blue and navy boards): a board on two
/// battens, a trim round it; a row of graduated wrenches, a hammer and
/// three pliers along its top; screwdrivers handle up in a rack, a
/// socket rail and two ratchets below. Its foot 1.0 m up (over a bench).
void _gtPegboard(ShapeKit k) {
  const bx = 0.95, by0 = 1.0, by1 = 2.1;
  const zb = 0.031, front = 0.04;
  for (final y in [1.12, 1.98]) {
    _box(k, 1.86, 0.05, 0.0145, _gtBlack, 0, y, 0.01725, tile: 'plastic');
  }
  k.box(
    2 * bx,
    by1 - by0,
    0.018,
    _gtNavy,
    0,
    (by0 + by1) / 2,
    zb,
    tex: 'gt_pegboard',
    map: const TexMap(0.25, 0.25),
  );
  const tz = front + 0.004;
  for (final y in [by0 + 0.015, by1 - 0.015]) {
    _box(k, 2 * bx + 0.03, 0.03, 0.014, _gtFrame, 0, y, tz, tile: 'enamel');
  }
  for (final s in [-1.0, 1.0]) {
    _box(
      k,
      0.03,
      by1 - by0 - 0.06,
      0.014,
      _gtFrame,
      s * (bx + 0.0),
      1.55,
      tz,
      tile: 'enamel',
    );
  }
  // Pegs (into the board) and what hangs in front of them.
  const peg = 0.058;
  void pegAt(double x, double y) =>
      _box(k, 0.006, 0.006, 0.022, _gtSteel, x, y, 0.047);
  // Wrenches, small to large, ring up.
  for (var i = 0; i < 10; i++) {
    final x = -0.82 + i * 0.08, len = 0.15 + i * 0.015;
    pegAt(x, 2.0);
    _gtWrench(_gtHung(k, x, 1.985 - len / 2, peg), len);
  }
  // A hammer, head up, and three pliers.
  pegAt(0.06, 2.0);
  _gtHammer(_gtHung(k, 0.06, 1.82, peg), 0.32, grip: _gtGrips[0]);
  for (final (i, x) in const [0.26, 0.40, 0.54].indexed) {
    pegAt(x, 1.99);
    _gtPliers(_gtHung(k, x, 1.87, peg), 0.19 + i * 0.02, _gtGrip);
  }
  pegAt(0.74, 1.99);
  _gtWrench(_gtHung(k, 0.74, 1.83, peg), 0.30);
  // The screwdriver rack and its screwdrivers.
  const rackY = 1.52;
  _box(k, 0.78, 0.022, 0.075, _gtFrame, -0.45, rackY, 0.07, tile: 'enamel');
  for (final s in [-1.0, 1.0]) {
    _box(
      k,
      0.018,
      0.06,
      0.075,
      _gtFrame,
      -0.45 + s * 0.38,
      rackY - 0.04,
      0.07,
      tile: 'enamel',
    );
  }
  for (var i = 0; i < 8; i++) {
    final x = -0.79 + i * 0.097;
    final shaft = 0.10 + (i % 3) * 0.04;
    _gtDriverHung(
      k,
      x,
      rackY + 0.011 - shaft,
      0.072,
      shaft,
      0.10,
      _gtGrips[i % _gtGrips.length],
    );
  }
  // A socket rail: sockets standing out from it.
  _box(k, 0.42, 0.024, 0.016, _gtSteel, 0.45, 1.56, 0.046, tile: 'gunmetal');
  for (var i = 0; i < 9; i++) {
    final r = 0.010 + i * 0.0014;
    _lathe(
      k,
      [(0, 0), (0, r), (0.03, r), (0.03, 0)],
      _gtTool,
      'silver_chrome',
      seg: 6,
      at:
          Matrix4.translation(Vector3(0.27 + i * 0.045, 1.56, 0.054)) *
          Matrix4.rotationX(math.pi / 2),
    );
  }
  // Two ratchets hung, heads down.
  for (final (i, x) in const [0.30, 0.52].indexed) {
    pegAt(x, 1.42);
    final put = _gtHung(k, x, 1.30, peg);
    final len = 0.22 + i * 0.05;
    put(
      0.022,
      len - 0.05,
      0.012,
      _gtTool,
      0,
      0.025,
      0.002,
      tile: 'silver_chrome',
    );
    put(0.028, len * 0.34, 0.016, _gtBlack, 0, len * 0.26, 0, tile: 'rubber');
    put(
      0.05,
      0.05,
      0.02,
      _gtTool,
      0,
      -len / 2 + 0.03,
      0,
      tile: 'silver_chrome',
    );
  }
}

const _gtNavy = 0xFF2E4A7A, _gtFrame = 0xFF8E949C, _gtGrip = 0xFFE0402E;

// ----------------------------------------------------------- workbench

/// The steel workbench with a vise: a thick wooden top on a steel frame
/// (four legs, rails, a lower shelf), a drawer under the top at its
/// right, and a bench vise bolted at its front left corner (a base, the
/// body, the fixed and the sliding jaw with ridged plates, the screw and
/// its tommy bar), the vise's jaws over the front edge.
void _gtBench(ShapeKit k) {
  const top = 0.90, hw = 0.95, hd = 0.36;
  // The top (the painted wood: a colourway keeps it wood).
  k.box(
    1.9,
    0.06,
    0.72,
    0xFFFFFFFF,
    0,
    top - 0.03,
    0,
    tex: 'wood',
    map: const TexMap(0.5, 0.5),
  );
  for (final x in [-hw + 0.06, hw - 0.06]) {
    for (final z in [-hd + 0.05, hd - 0.06]) {
      _box(
        k,
        0.05,
        top - 0.06,
        0.05,
        _gtFrameBlue,
        x,
        (top - 0.06) / 2,
        z,
        tile: 'enamel',
      );
    }
  }
  // Rails under the top, and the lower shelf on its rails.
  for (final z in [-hd + 0.05, hd - 0.06]) {
    _box(
      k,
      2 * hw - 0.12,
      0.06,
      0.035,
      _gtFrameBlue,
      0,
      top - 0.09,
      z,
      tile: 'enamel',
    );
    _box(
      k,
      2 * hw - 0.12,
      0.04,
      0.03,
      _gtFrameBlue,
      0,
      0.16,
      z,
      tile: 'enamel',
    );
  }
  _box(
    k,
    2 * hw - 0.16,
    0.022,
    0.62,
    _gtShelf,
    0,
    0.191,
    -0.005,
    tile: 'gunmetal',
  );
  // The drawer, hung under the top at the right.
  _box(
    k,
    0.56,
    0.12,
    0.64,
    _gtFrameBlue,
    0.52,
    top - 0.12,
    0.01,
    tile: 'enamel',
  );
  _gtDrawer(k, 0.52, top - 0.125, 0.52, 0.1, 0.345, _gtFrameBlue);
  // The vise.
  _gtViseOn(k, -0.62, top, hd - 0.20);
}

const _gtFrameBlue = 0xFF3E6A8A, _gtShelf = 0xFF6A6E74, _gtVise = 0xFF2F5FB0;

/// A bench vise on a top at [y], its fixed jaw at [z] (its sliding jaw
/// toward +z, out over the edge).
void _gtViseOn(ShapeKit k, double x, double y, double z) {
  _box(k, 0.16, 0.03, 0.16, _gtVise, x, y + 0.015, z - 0.04, tile: 'enamel');
  for (final (dx, dz) in const [
    (-0.06, -0.1),
    (0.06, -0.1),
    (-0.06, 0.02),
    (0.06, 0.02),
  ]) {
    _box(k, 0.018, 0.01, 0.018, _gtSteel, x + dx, y + 0.032, z + dz);
  }
  // The body and its fixed jaw (with an anvil at its back).
  _box(k, 0.10, 0.07, 0.16, _gtVise, x, y + 0.065, z - 0.02, tile: 'enamel');
  _box(k, 0.14, 0.07, 0.05, _gtVise, x, y + 0.135, z + 0.035, tile: 'enamel');
  _box(k, 0.10, 0.03, 0.08, _gtVise, x, y + 0.115, z - 0.06, tile: 'enamel');
  // The sliding jaw on its slide, a gap of 4 cm between the jaws.
  const gap = 0.04;
  final zj = z + 0.06 + gap;
  _box(k, 0.07, 0.05, 0.20, _gtVise, x, y + 0.085, zj + 0.06, tile: 'enamel');
  _box(k, 0.14, 0.07, 0.05, _gtVise, x, y + 0.135, zj + 0.025, tile: 'enamel');
  // Ridged jaw plates facing each other.
  _box(
    k,
    0.13,
    0.04,
    0.008,
    _gtSteel,
    x,
    y + 0.148,
    z + 0.063,
    tile: 'gunmetal',
  );
  _box(
    k,
    0.13,
    0.04,
    0.008,
    _gtSteel,
    x,
    y + 0.148,
    zj - 0.003,
    tile: 'gunmetal',
  );
  // The screw out of the front, and its tommy bar through its end.
  _lathe(
    k,
    [(0, 0), (0, 0.012), (0.04, 0.012), (0.04, 0.02), (0.06, 0.02), (0.06, 0)],
    _gtSteel,
    'gunmetal',
    seg: 8,
    at:
        Matrix4.translation(Vector3(x, y + 0.085, zj + 0.16)) *
        Matrix4.rotationX(math.pi / 2),
  );
  _lathe(
    k,
    [(-0.11, 0), (-0.11, 0.006), (0.11, 0.006), (0.11, 0)],
    _gtChrome,
    'silver_chrome',
    seg: 6,
    at:
        Matrix4.translation(Vector3(x, y + 0.085, zj + 0.226)) *
        Matrix4.rotationZ(-math.pi / 2),
  );
}

// ----------------------------------------------------------- socket case

/// The socket-set case (the owner's black blow-moulded case): a lower
/// tray with rows of sockets standing in it and two ratchets lying in
/// its middle, a lid on a hinge at its back holding screwdrivers, a
/// carry handle let into the front.
void _gtSocketCase(ShapeKit k) {
  const w = 0.46, d = 0.34, h = 0.075, lh = 0.05, wt = 0.012;
  const hw = w / 2, hd = d / 2;
  const floor = 0.03;
  _box(k, w, floor, d, _gtBlack, 0, floor / 2, 0, tile: 'plastic');
  for (final s in [-1.0, 1.0]) {
    _box(
      k,
      w,
      h - floor,
      wt,
      _gtBlack,
      0,
      (h + floor) / 2,
      s * (hd - wt / 2),
      tile: 'plastic',
    );
    _box(
      k,
      wt,
      h - floor,
      d - 2 * wt,
      _gtBlack,
      s * (hw - wt / 2),
      (h + floor) / 2,
      0,
      tile: 'plastic',
    );
  }
  // A grip let into the front wall.
  _box(k, 0.12, 0.022, 0.03, _gtBlack, 0, h * 0.62, hd + 0.01, tile: 'plastic');
  // Sockets: a row along the back, a row along the front, short rows at
  // the sides; two ratchets in the middle.
  const hs = h - floor - 0.006;
  _gtSockets(
    k,
    -hw + 0.04,
    hw - 0.04,
    -hd + 0.04,
    floor,
    11,
    0.009,
    0.019,
    hMax: hs,
  );
  _gtSockets(
    k,
    -hw + 0.04,
    hw - 0.04,
    hd - 0.035,
    floor,
    13,
    0.007,
    0.013,
    hMax: hs,
  );
  _gtSockets(k, -hw + 0.03, -0.11, 0.02, floor, 5, 0.008, 0.011, hMax: hs);
  _gtRatchet(k, 0.04, -0.03, 0.20, yaw: math.pi / 2, y: floor);
  _gtRatchet(k, 0.10, 0.06, 0.16, yaw: -math.pi / 2, y: floor);
  // The lid: a shell (its top, its rim) with screwdrivers held under it.
  const ly = h;
  _box(
    k,
    w,
    0.012,
    d,
    _gtBlack,
    0,
    ly + lh - 0.006,
    0,
    tile: 'plastic',
    group: 'lid',
  );
  for (final s in [-1.0, 1.0]) {
    _box(
      k,
      w,
      lh - 0.012,
      wt,
      _gtBlack,
      0,
      ly + (lh - 0.012) / 2,
      s * (hd - wt / 2),
      tile: 'plastic',
      group: 'lid',
    );
    _box(
      k,
      wt,
      lh - 0.012,
      d - 2 * wt,
      _gtBlack,
      s * (hw - wt / 2),
      ly + (lh - 0.012) / 2,
      0,
      tile: 'plastic',
      group: 'lid',
    );
  }
  for (var i = 0; i < 5; i++) {
    final x = -hw + 0.06 + i * 0.05;
    _box(
      k,
      0.024,
      0.024,
      0.11,
      _gtGrips[i % 4],
      x,
      ly + lh - 0.024,
      -0.04,
      tile: 'plastic',
      group: 'lid',
    );
    _box(
      k,
      0.006,
      0.006,
      0.12,
      _gtTool,
      x,
      ly + lh - 0.024,
      0.075,
      tile: 'silver_chrome',
      group: 'lid',
    );
  }
  k.movable(
    'lid',
    Movable(Vector3(0, ly, -hd), axis: Vector3(1, 0, 0), angle: -1.9),
  );
}

// ----------------------------------------------------------- hand tools

void _gtWrenchObj(ShapeKit k) => _gtWrench(_gtLying(k, 0, 0), 0.22);

void _gtRatchetObj(ShapeKit k) => _gtRatchet(k, 0, 0, 0.26);

void _gtDriverObj(ShapeKit k) =>
    _gtDriverLying(k, 0, -0.02, 0.14, 0.11, _gtGrips[0]);

void _gtHammerObj(ShapeKit k) => _gtHammer(_gtLying(k, 0, 0), 0.32);

void _gtPliersObj(ShapeKit k) => _gtPliers(_gtLying(k, 0, 0), 0.2, _gtGrip);
