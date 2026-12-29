/// A shooting range's pieces ([rangeObjects]): paper targets (rings and a
/// plain figure, clean or shot) on wooden stands and on an overhead rail,
/// a row of steel plates that fall, a lane divider, a bench to shoot
/// from, a bucket of brass, a sandbag rest, a cleaning kit, a gun case
/// that opens, a rack, picture signs, and the ear defenders and shooting
/// glasses for the bench; with their colour slots and colourways
/// ([rangeSlots], [rangeColourways]).
///
/// Built from flat faces in three flat tones with the owner's photo
/// grain. Nothing has a word, a number or a maker's mark on it. Each
/// stands on y = 0 (the rail hangs from it, the sign's back is the wall),
/// its front to +z.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'catalogue.dart';
import 'colourways.dart';

const _iron = 'ph_gunmetal', _wood = 'np_boards', _cloth = 'ph_nylon_crinkle';

typedef _Tones = ({int light, int mid, int dark});

const _Tones _steel = (light: 0xFFB8BACC, mid: 0xFF84869C, dark: 0xFF505268);
const _Tones _black = (light: 0xFF565468, mid: 0xFF3C3A4C, dark: 0xFF262432);
const _Tones _oak = (light: 0xFFE8B880, mid: 0xFFC8905C, dark: 0xFF8C5C40);
const _Tones _paper = (light: 0xFFFFFAEC, mid: 0xFFF6EEDA, dark: 0xFFCFC2A8);
const _Tones _coral = (light: 0xFFFF8C70, mid: 0xFFE85C4C, dark: 0xFFA03844);
const _Tones _teal = (light: 0xFF78DCCC, mid: 0xFF38B0A8, dark: 0xFF246C78);
const _Tones _yellow = (light: 0xFFFFDC68, mid: 0xFFF8BC30, dark: 0xFFC0802C);
const _Tones _violet = (light: 0xFFB494F0, mid: 0xFF845CCC, dark: 0xFF503890);
const _Tones _sand = (light: 0xFFE8D0A0, mid: 0xFFCCB080, dark: 0xFF987C58);
const _Tones _brass = (light: 0xFFFFE08C, mid: 0xFFE0AC44, dark: 0xFF9C6C2C);

/// What is seen through a hole in the paper, and its torn edge.
const _hole = 0xFF2C2630, _torn = 0xFFB8A88C;

int _tone(_Tones t, Vector3 n) {
  final s = n.y * 0.85 + n.z * 0.42 + n.x * 0.3;
  return s > 0.55 ? t.light : (s < -0.2 ? t.dark : t.mid);
}

/// Collects flat faces by moving part, look, colour and grain.
class _Kit {
  _Kit(this.k);
  final ShapeKit k;

  /// The moving part and the look (null: every one) faces go to.
  String group = 'body';
  int? look;

  /// Where what is built next stands.
  Matrix4 at = Matrix4.identity();

  /// Which piece (box, bar, plate) is being built: each sorts by its own
  /// size (build.dart's `_merge`).
  int _piece = 0;
  final _made = <(String, int?, int, int, String?), MeshBuilder>{};

  /// The longest edge a four-sided face may have (longer: it is cut in
  /// two, so big boards sort well beside small pieces).
  double longest = double.infinity;

  void face(List<Vector3> q, Vector3 from, {int? c, _Tones? t, String? tex}) {
    if (q.length == 4) {
      for (final o in const [0, 1]) {
        final [a, b, c1, d] = [for (var i = 0; i < 4; i++) q[(i + o) % 4]];
        if (math.max((b - a).length, (d - c1).length) <= longest) continue;
        final m0 = (a + b) / 2, m1 = (d + c1) / 2;
        face([a, m0, m1, d], from, c: c, t: t, tex: tex);
        face([m0, b, c1, m1], from, c: c, t: t, tex: tex);
        return;
      }
    }
    final p = [for (final v in q) at.transformed3(v)];
    final o = at.transformed3(from);
    var mid = Vector3.zero(), n = Vector3.zero();
    for (final v in p) {
      mid += v;
    }
    mid /= p.length.toDouble();
    for (var i = 1; i + 1 < p.length; i++) {
      n += (p[i] - p[0]).cross(p[i + 1] - p[0]);
    }
    if (n.length < 1e-10) return;
    n.normalize();
    final out = n.dot(mid - o) > 0;
    if (!out) n = -n;
    final m = _made[(group, look, _piece, c ?? _tone(t!, n), tex)] ??=
        MeshBuilder();
    (double, double) uv(Vector3 v) => n.y.abs() > 0.7
        ? (v.x * 2, v.z * 2)
        : (n.x.abs() > 0.7 ? (v.z * 2, -v.y * 2) : (v.x * 2, -v.y * 2));
    int add(Vector3 v) {
      final (a, b) = uv(v);
      return m.vertex(v.x, v.y, v.z, n.x, n.y, n.z, a, b);
    }

    for (var i = 1; i + 1 < p.length; i++) {
      final a = add(p[0]);
      add(out ? p[i] : p[i + 1]);
      add(out ? p[i + 1] : p[i]);
      m.triangle(a, a + 1, a + 2);
    }
  }

  /// A skin through [loops], its ends closed with [ends].
  void sweep(
    List<List<Vector3>> loops,
    _Tones t, {
    String? tex,
    bool first = true,
    bool last = true,
    int? end,
  }) {
    _piece++;
    Vector3 middle(List<Vector3> p) =>
        p.fold(Vector3.zero(), (a, b) => a + b) / p.length.toDouble();
    for (var i = 0; i + 1 < loops.length; i++) {
      final a = loops[i], b = loops[i + 1];
      final from = (middle(a) + middle(b)) / 2;
      for (var j = 0; j < a.length; j++) {
        final n = (j + 1) % a.length;
        face([a[j], a[n], b[n], b[j]], from, t: t, tex: tex);
      }
    }
    if (first) face(loops.first, middle(loops[1]), t: t, c: end, tex: tex);
    if (last) {
      face(loops.last, middle(loops[loops.length - 2]), t: t, c: end, tex: tex);
    }
  }

  /// A box [w] x [h] x [d] standing on ([x], [y], [z]), its top [taper]
  /// of its foot.
  void box(
    double w,
    double h,
    double d,
    double x,
    double y,
    double z,
    _Tones t, {
    String? tex,
    double taper = 1,
  }) {
    List<Vector3> loop(double up, double s) => [
      Vector3(x - w / 2 * s, up, z - d / 2 * s),
      Vector3(x + w / 2 * s, up, z - d / 2 * s),
      Vector3(x + w / 2 * s, up, z + d / 2 * s),
      Vector3(x - w / 2 * s, up, z + d / 2 * s),
    ];
    sweep([loop(y, 1), loop(y + h, taper)], t, tex: tex);
  }

  /// A round bar through [pts], each with its radius, [n] sided.
  void bar(
    List<(Vector3, double)> pts,
    _Tones t, {
    int n = 6,
    String? tex,
    int? end,
    bool ends = true,
  }) {
    sweep(
      [
        for (var i = 0; i < pts.length; i++)
          () {
            final a = pts[math.max(0, i - 1)].$1;
            final b = pts[math.min(pts.length - 1, i + 1)].$1;
            // (Two rings at one place: the way of the bar's whole length.)
            final w =
                ((b - a).length < 1e-6 ? pts.last.$1 - pts.first.$1 : b - a)
                  ..normalize();
            final s = w.cross(
              w.y.abs() > 0.9 ? Vector3(0, 0, 1) : Vector3(0, 1, 0),
            )..normalize();
            final u = s.cross(w);
            return [
              for (var j = 0; j < n; j++)
                pts[i].$1 +
                    s * (math.cos((j + 0.5) * 2 * math.pi / n) * pts[i].$2) +
                    u * (math.sin((j + 0.5) * 2 * math.pi / n) * pts[i].$2),
            ];
          }(),
      ],
      t,
      tex: tex,
      end: end,
      first: ends,
      last: ends,
    );
  }

  void done() {
    for (final e in _made.entries) {
      final (group, look, _, colour, tex) = e.key;
      k.mesh(
        e.value.build(),
        colour,
        group: group,
        tex: tex,
        map: const TexMap.mesh(),
        inLooks: look == null ? null : {look},
      );
    }
  }
}

void _build(ShapeKit k, void Function(_Kit n) make) {
  final n = _Kit(k);
  make(n);
  n.done();
}

// -------------------------------------------------------------- targets

const _pw = 0.225, _ph = 0.3;

/// A flat many-sided ring from [r0] to [r1] round ([0], [0]) facing +z.
void _ring(_Kit n, double r0, double r1, int c, {double z = 0}) {
  const s = 20;
  Vector3 at(int j, double r) => Vector3(
    math.sin(j * 2 * math.pi / s) * r,
    math.cos(j * 2 * math.pi / s) * r,
    z,
  );
  for (var j = 0; j < s; j++) {
    n.face(
      [
        if (r0 > 0) at(j, r0),
        if (r0 > 0) at(j + 1, r0) else Vector3(0, 0, z),
        at(j + 1, r1),
        at(j, r1),
      ],
      Vector3(0, 0, z - 1),
      c: c,
    );
  }
}

/// The paper's rings, and all round them the paper: pieces side by side,
/// none over another.
void _rings(_Kit n) {
  const s = 20, r = 0.2;
  Vector3 rim(int j) {
    final a = j * 2 * math.pi / s, x = math.sin(a), y = math.cos(a);
    final m = math.min(
      x.abs() < 1e-6 ? 9.0 : _pw / x.abs(),
      y.abs() < 1e-6 ? 9.0 : _ph / y.abs(),
    );
    return Vector3(x * m, y * m, 0);
  }

  Vector3 round(int j) {
    final a = j * 2 * math.pi / s;
    return Vector3(math.sin(a) * r, math.cos(a) * r, 0);
  }

  final from = Vector3(0, 0, -1);
  for (var j = 0; j < s; j++) {
    final a = rim(j), b = rim(j + 1);
    // (Round a corner of the sheet the edge turns.)
    final corner =
        (a.x.abs() - _pw).abs() < 1e-6 != ((b.x.abs() - _pw).abs() < 1e-6);
    n.face(
      [
        round(j),
        round(j + 1),
        b,
        if (corner) Vector3(_pw * (a.x + b.x).sign, _ph * (a.y + b.y).sign, 0),
        a,
      ],
      from,
      c: _paper.mid,
    );
  }
  _ring(n, 0.19, 0.2, _coral.mid);
  _ring(n, 0.155, 0.19, _paper.light);
  _ring(n, 0.145, 0.155, _coral.mid);
  _ring(n, 0.105, 0.145, _paper.light);
  _ring(n, 0.07, 0.105, _coral.mid);
  _ring(n, 0.034, 0.07, _coral.light);
  _ring(n, 0, 0.034, _yellow.light);
}

/// A plain head and shoulders on the paper: strips across it.
void _figure(_Kit n) {
  const rows = <(double, double)>[
    (-_ph, 0.0), (-0.27, 0.0), (-0.27, 0.15), (-0.02, 0.165), //
    (0.05, 0.15), (0.085, 0.09), (0.1, 0.046), (0.125, 0.046),
    (0.145, 0.066), (0.2, 0.07), (0.235, 0.052), (0.255, 0.02),
    (0.255, 0.0), (_ph, 0.0),
  ];
  final from = Vector3(0, 0, -1);
  Vector3 v(double x, double y) => Vector3(x, y, 0);
  for (var i = 0; i + 1 < rows.length; i++) {
    final (y0, x0) = rows[i];
    final (y1, x1) = rows[i + 1];
    if (y0 == y1) continue;
    for (final s in const [-1.0, 1.0]) {
      n.face(
        [v(s * x0, y0), v(s * _pw, y0), v(s * _pw, y1), v(s * x1, y1)],
        from,
        c: _paper.mid,
      );
    }
    n.face([v(-x0, y0), v(x0, y0), v(x1, y1), v(-x1, y1)], from, c: _teal.dark);
  }
}

/// Holes in the paper's front (look 1): dark, with a torn edge.
void _holes(_Kit n, List<(double, double)> at) {
  n.look = 1;
  for (final (i, (x, y)) in at.indexed) {
    List<Vector3> spot(double r, double z, int s) => [
      for (var j = 0; j < s; j++)
        Vector3(
          x + math.sin(j * 2 * math.pi / s + i) * r * (j.isEven ? 1 : 0.8),
          y + math.cos(j * 2 * math.pi / s + i) * r * (j.isEven ? 1 : 0.8),
          z,
        ),
    ];
    final from = Vector3(x, y, -1);
    n.face(spot(0.013, 0.002, 8), from, c: _torn);
    n.face(spot(0.0085, 0.004, 6), from, c: _hole);
  }
  n.look = null;
}

const _ringHits = [
  (0.012, 0.018), (-0.04, 0.03), (0.05, -0.022), (-0.018, -0.062), //
  (0.092, 0.07), (-0.12, -0.028), (0.03, 0.128), (-0.165, 0.2),
];
const _figureHits = [
  (0.01, -0.03), (-0.045, -0.06), (0.052, -0.005), (0.02, -0.12), //
  (-0.085, 0.02), (0.012, 0.185), (0.185, 0.06),
];

/// A paper target ([rings], or the figure), both looks of it, its middle
/// at [at]'s origin.
void _sheet(_Kit n, bool rings) {
  rings ? _rings(n) : _figure(n);
  _holes(n, rings ? _ringHits : _figureHits);
  // (Its plain back.)
  n.face(
    [
      Vector3(-_pw, -_ph, -0.003),
      Vector3(_pw, -_ph, -0.003),
      Vector3(_pw, _ph, -0.003),
      Vector3(-_pw, _ph, -0.003),
    ],
    Vector3(0, 0, 1),
    c: _paper.dark,
  );
}

void Function(ShapeKit) _stand(bool rings) =>
    (k) => _build(k, (n) {
      // (Two laths in a foot each, a board across, clips at the top.)
      for (final s in const [-1.0, 1.0]) {
        n.box(0.045, 1.72, 0.025, s * 0.2, 0.05, -0.03, _oak, tex: _wood);
        n.box(0.06, 0.05, 0.46, s * 0.2, 0, 0, _oak, tex: _wood, taper: 0.94);
      }
      n.box(0.355, 0.05, 0.03, 0, 0.16, -0.03, _oak, tex: _wood);
      n.box(0.5, 0.64, 0.012, 0, 1.03, -0.011, _sand, tex: _wood);
      n.at = Matrix4.translationValues(0, 1.35, 0.0015);
      _sheet(n, rings);
      n.at = Matrix4.identity();
      for (final s in const [-1.0, 1.0]) {
        n.box(0.03, 0.05, 0.014, s * 0.16, 1.635, 0.003, _black);
      }
    });

/// A 2 m length of overhead rail along z; with [target], a carrier that
/// runs on it and a paper target hung from two clips. One with a target
/// and plain lengths end to end make a lane.
void Function(ShapeKit) _rail(bool target) =>
    (k) => _build(k, (n) {
      for (final z in const [-0.8, 0.8]) {
        n.box(0.12, 0.012, 0.12, 0, -0.012, z, _steel, tex: _iron);
        n.box(0.03, 0.16, 0.03, 0, -0.172, z, _steel, tex: _iron);
      }
      // (The rail: a channel, its lips turned in.)
      n.box(0.07, 0.012, 2, 0, -0.184, 0, _teal, tex: _iron);
      for (final s in const [-1.0, 1.0]) {
        n.box(0.01, 0.046, 2, s * 0.03, -0.23, 0, _teal, tex: _iron);
      }
      if (!target) return;
      // (Its length to run: to the far end and back.)
      k.moving['carrier'] = Movable(
        Vector3(0, -0.21, 0.8),
        slide: Vector3(0, 0, -1.6),
        info: const {
          'part': 'carrier',
          'runs': [0, 0, -1.6],
        },
      );
      n.group = 'carrier';
      n.box(0.03, 0.05, 0.16, 0, -0.25, 0.8, _black);
      for (final z in const [0.745, 0.855]) {
        n.bar(
          [
            (Vector3(-0.022, -0.21, z), 0.014),
            (Vector3(0.022, -0.21, z), 0.014),
          ],
          _steel,
          n: 8,
        );
      }
      n.box(0.05, 0.035, 0.12, 0, -0.285, 0.8, _yellow);
      n.box(0.42, 0.024, 0.024, 0, -0.309, 0.8, _steel, tex: _iron);
      for (final s in const [-1.0, 1.0]) {
        n.box(0.035, 0.07, 0.02, s * 0.15, -0.365, 0.8, _yellow);
      }
      n.at = Matrix4.translationValues(0, -0.655, 0.812);
      _sheet(n, true);
    });

/// Five round steel plates on a bar, each on a hinge: hit, it falls back.
void _plates(ShapeKit k) => _build(k, (n) {
  for (final s in const [-1.0, 1.0]) {
    for (final z in const [-1.0, 1.0]) {
      n.bar(
        [
          (Vector3(s * 0.62, 0.829, 0), 0.024),
          (Vector3(s * 0.66, 0.02, z * 0.21), 0.024),
        ],
        _steel,
        tex: _iron,
      );
      n.box(0.09, 0.02, 0.07, s * 0.66, 0, z * 0.21, _steel, tex: _iron);
    }
  }
  n.box(1.36, 0.07, 0.06, 0, 0.83, 0, _steel, tex: _iron);
  for (var i = 0; i < 5; i++) {
    final x = -0.52 + i * 0.26, name = 'plate${i + 1}';
    n.group = 'body';
    n.box(0.09, 0.03, 0.05, x, 0.9, 0, _black);
    k.moving[name] = Movable(
      Vector3(x, 0.93, 0),
      axis: Vector3(1, 0, 0),
      angle: -1.5,
      info: {'part': name, 'falls': true},
    );
    n.group = name;
    n.box(0.05, 0.03, 0.01, x, 0.931, 0, _black);
    final t = i.isEven ? _coral : _paper;
    List<Vector3> disc(double z, double r) => [
      for (var j = 0; j < 14; j++)
        Vector3(
          x + math.sin((j + 0.5) * math.pi / 7) * r,
          1.07 + math.cos((j + 0.5) * math.pi / 7) * r,
          z,
        ),
    ];
    n.sweep([disc(-0.008, 0.108), disc(0.008, 0.108)], t, tex: _iron);
  }
  n.group = 'body';
});

// ----------------------------------------------------------- the lanes

/// A wall between two lanes, 2 m long and 1.9 m high: a steel frame on
/// feet, a painted lower panel, sound pads above with a band between.
void _divider(ShapeKit k) => _build(k, (n) {
  for (final z in const [-0.96, 0.0, 0.96]) {
    n.box(0.06, 1.84, 0.06, 0, 0.03, z, _steel, tex: _iron);
    n.box(0.4, 0.03, 0.09, 0, 0, z, _steel, tex: _iron, taper: 0.9);
  }
  n.box(0.07, 0.04, 1.98, 0, 1.87, 0, _steel, tex: _iron);
  for (final z in const [-0.48, 0.48]) {
    n.box(0.03, 0.72, 0.9, 0, 0.12, z, _teal, tex: _iron);
    n.box(0.04, 0.09, 0.9, 0, 0.84, z, _yellow, tex: _iron);
    n.box(0.028, 0.94, 0.9, 0, 0.93, z, _black);
    // (The pads: a low pyramid each, both sides.)
    for (final s in const [-1.0, 1.0]) {
      for (var i = 0; i < 4; i++) {
        for (var j = 0; j < 4; j++) {
          final y = 0.945 + i * 0.228 + 0.112, zz = z - 0.336 + j * 0.224;
          List<Vector3> pad(double x, double r) => [
            Vector3(s * x, y - r, zz - r),
            Vector3(s * x, y + r, zz - r),
            Vector3(s * x, y + r, zz + r),
            Vector3(s * x, y - r, zz + r),
          ];
          n.sweep([pad(0.014, 0.108), pad(0.05, 0.05)], _violet, first: false);
        }
      }
    }
  }
});

const _benchTop = 0.92;

/// A bench to shoot from: a padded top with a raised lip toward the
/// targets (-z), steel legs, a shelf under it.
void _bench(ShapeKit k) => _build(k, (n) {
  n.box(1.46, 0.05, 0.66, 0, 0.84, 0, _oak, tex: _wood);
  n.box(1.38, 0.03, 0.56, 0, 0.89, 0.03, _teal, tex: _cloth, taper: 0.985);
  n.box(1.46, 0.07, 0.035, 0, 0.89, -0.3125, _yellow, tex: _iron);
  for (final x in const [-0.66, 0.66]) {
    for (final z in const [-0.27, 0.27]) {
      n.box(0.05, 0.81, 0.05, x, 0.03, z, _steel, tex: _iron);
      n.box(0.08, 0.03, 0.08, x, 0, z, _black);
    }
    n.box(0.04, 0.04, 0.48, x, 0.2, 0, _steel, tex: _iron);
  }
  n.box(1.26, 0.03, 0.5, 0, 0.24, 0, _oak, tex: _wood);
  n.box(1.26, 0.05, 0.03, 0, 0.78, 0.27, _steel, tex: _iron);
});

/// A tin bucket heaped with empty brass, a few on the floor.
void _bucket(ShapeKit k) => _build(k, (n) {
  Vector3 v(double x, double y, double z) => Vector3(x, y, z);
  n.bar(
    [
      (v(0, 0, 0), 0.105),
      (v(0, 0.24, 0), 0.14),
      (v(0, 0.2401, 0), 0.15),
      (v(0, 0.262, 0), 0.15),
    ],
    _coral,
    n: 12,
    tex: _iron,
  );
  n.bar(
    [
      (v(0, 0.095, 0), 0.1215),
      (v(0, 0.0951, 0), 0.1255),
      (v(0, 0.13, 0), 0.1305),
      (v(0, 0.1301, 0), 0.1265),
    ],
    _paper,
    n: 12,
    ends: false,
  );
  n.bar(
    [(v(0, 0.262, 0), 0.136), (v(0, 0.285, 0), 0.1), (v(0, 0.3, 0), 0.04)],
    (light: _brass.mid, mid: _brass.dark, dark: _brass.dark),
    n: 12,
  );
  for (final s in const [-1.0, 1.0]) {
    n.box(0.02, 0.045, 0.035, s * 0.1515, 0.19, 0, _steel, tex: _iron);
  }
  // (The handle, down at the front.)
  n.bar(
    [
      for (var i = 0; i <= 8; i++)
        (
          v(
            -math.cos(i * math.pi / 8) * 0.166,
            0.225 - math.sin(i * math.pi / 8) * 0.075,
            math.sin(i * math.pi / 8) * 0.166,
          ),
          0.006,
        ),
    ],
    _steel,
    n: 4,
  );
  void shell(double x, double y, double z, double turn, double tip) {
    final w = v(
      math.sin(turn) * math.cos(tip),
      math.sin(tip),
      math.cos(turn) * math.cos(tip),
    );
    final at = v(x, y, z);
    n.bar(
      [(at - w * 0.02, 0.0085), (at + w * 0.02, 0.0085)],
      _brass,
      n: 5,
      end: _brass.dark,
    );
  }

  // (Lying on the heap, side on to its slope: none sunk into it, none
  // in another.)
  for (final (count, r, y, from) in const [
    (7, 0.112, 0.2795, 0.3),
    (5, 0.072, 0.2925, 0.0),
  ]) {
    for (var i = 0; i < count; i++) {
      final a = from + i * 2 * math.pi / count;
      shell(
        math.sin(a) * r,
        y + 0.0085,
        math.cos(a) * r,
        a + math.pi / 2 + 0.35 * math.sin(i * 2.6),
        0,
      );
    }
  }
  shell(0, 0.3095, 0, 0.8, 0);
  shell(0.17, 0.0085, 0.13, 0.7, 0);
  shell(-0.14, 0.0085, 0.17, 2.1, 0);
  shell(0.05, 0.0085, 0.2, 1.4, 0);
});

/// A sandbag to rest a gun on: a wide bag, and on it two ears with the
/// gun's place between them.
void _rest(ShapeKit k) => _build(k, (n) {
  void bag(double w, double h, double d, double x, double y, _Tones t) {
    List<Vector3> loop(double u, double half, double deep) => [
      for (var j = 0; j < 10; j++)
        () {
          final a = (j + 0.5) * math.pi / 5;
          double p(double q) => q.sign * math.pow(q.abs(), 0.55).toDouble();
          return Vector3(
            x + p(math.sin(a)) * w / 2 * half,
            y + h * u,
            p(math.cos(a)) * d / 2 * deep,
          );
        }(),
    ];
    n.sweep(
      [
        loop(0, 0.9, 0.86),
        loop(0.3, 1, 1),
        loop(0.7, 0.97, 0.97),
        loop(1, 0.8, 0.7),
      ],
      t,
      tex: _cloth,
    );
  }

  bag(0.3, 0.075, 0.2, 0, 0, _teal);
  bag(0.1, 0.075, 0.17, -0.085, 0.0765, _yellow);
  bag(0.1, 0.075, 0.17, 0.085, 0.0765, _yellow);
  // (The seam round it and its two tied corners.)
  for (final s in const [-1.0, 1.0]) {
    n.box(0.03, 0.02, 0.045, s * 0.1665, 0.028, 0, _black, taper: 0.8);
  }
});

/// A cleaning kit laid out on its cloth: a tin with an oil bottle and
/// three brushes in it, a rod beside it, patches in a pile.
void _kit(ShapeKit k) => _build(k, (n) {
  Vector3 v(double x, double y, double z) => Vector3(x, y, z);
  n.box(0.44, 0.005, 0.3, 0, 0, 0, _violet, tex: _cloth);
  // (The tin: a floor and four sides.)
  n.box(0.26, 0.006, 0.13, -0.06, 0.005, -0.06, _teal, tex: _iron);
  for (final s in const [-1.0, 1.0]) {
    n.box(0.26, 0.035, 0.005, -0.06, 0.005, -0.06 + s * 0.0675, _teal);
    n.box(0.005, 0.035, 0.14, -0.06 + s * 0.1325, 0.005, -0.06, _teal);
  }
  n.bar(
    [
      (v(-0.145, 0.011, -0.06), 0.022),
      (v(-0.145, 0.075, -0.06), 0.022),
      (v(-0.145, 0.088, -0.06), 0.009),
      (v(-0.145, 0.108, -0.06), 0.006),
    ],
    _yellow,
    n: 8,
  );
  for (var i = 0; i < 3; i++) {
    final z = -0.095 + i * 0.035;
    n.bar(
      [(v(-0.1, 0.018, z), 0.0055), (v(-0.02, 0.018, z), 0.0055)],
      _oak,
      n: 5,
    );
    n.bar(
      [(v(-0.02, 0.02, z), 0.0095), (v(0.045, 0.02, z), 0.0095)],
      [_brass, _paper, _black][i],
      n: 6,
    );
  }
  // (The rod: a handle, its length, a loop's end.)
  n.bar(
    [(v(-0.19, 0.017, 0.06), 0.012), (v(-0.1, 0.017, 0.06), 0.012)],
    _coral,
    n: 7,
  );
  n.bar(
    [(v(-0.1, 0.017, 0.06), 0.004), (v(0.19, 0.017, 0.06), 0.004)],
    _steel,
    n: 5,
  );
  for (var i = 0; i < 4; i++) {
    n.at = Matrix4.translationValues(0.145, 0.005 + i * 0.004, -0.06)
      ..rotateY(i * 0.35 - 0.4);
    n.box(0.075, 0.004, 0.075, 0, 0, 0, _paper);
  }
  n.at = Matrix4.identity();
  n.bar(
    [(v(0.06, 0.005, 0.115), 0.014), (v(0.06, 0.03, 0.115), 0.014)],
    _paper,
    n: 8,
  );
});

// ------------------------------------------------------------- storage

const _cw = 0.42, _cd = 0.19;

/// A long hard case for a gun: ribs, two catches, a handle, and foam
/// inside. Its lid opens.
void _case(ShapeKit k) => _build(k, (n) {
  Vector3 v(double x, double y, double z) => Vector3(x, y, z);
  const lip = 0.07;
  void half(double y0, double y1, bool up) {
    // (Four walls round the foam, and the outer face.)
    List<Vector3> loop(double y, double g) => [
      v(-_cw + g * 1.6, y, -_cd + g * 0.4),
      v(-_cw + g * 0.4, y, -_cd + g * 1.6),
      v(-_cw + g * 0.4, y, _cd - g * 1.6),
      v(-_cw + g * 1.6, y, _cd - g * 0.4),
      v(_cw - g * 1.6, y, _cd - g * 0.4),
      v(_cw - g * 0.4, y, _cd - g * 1.6),
      v(_cw - g * 0.4, y, -_cd + g * 1.6),
      v(_cw - g * 1.6, y, -_cd + g * 0.4),
    ];
    final far = up ? y1 : y0, near = up ? y0 : y1;
    final s = up ? 1.0 : -1.0;
    n.sweep(
      [loop(far, 0.02), loop(far - s * 0.012, 0.012), loop(near, 0.012)],
      _teal,
      last: false,
    );
    final rim = loop(near, 0.012), inner = loop(near, 0.028);
    for (var j = 0; j < 8; j++) {
      final i = (j + 1) % 8;
      n.face(
        [rim[j], rim[i], inner[i], inner[j]],
        v(0, near + s, 0),
        c: _teal.dark,
      );
    }
    // (The foam: ridges along it, a little below the rim.)
    final foam = near + s * 0.008;
    final sunk = [for (final p in inner) Vector3(p.x, foam, p.z)];
    for (var j = 0; j < 8; j++) {
      final i = (j + 1) % 8;
      // (The rim's inner side, seen from the middle.)
      n.face(
        [inner[j], inner[i], sunk[i], sunk[j]],
        (inner[j] + inner[i]) * 2,
        c: _black.dark,
      );
    }
    n.face(sunk, v(0, near + s, 0), c: _black.dark);
    for (var i = 0; i < 6; i++) {
      final z = -0.125 + i * 0.05;
      final o = near + s * 0.003;
      n.face(
        [
          v(-0.37, o, z - 0.017),
          v(0.37, o, z - 0.017),
          v(0.37, o, z + 0.017), //
          v(-0.37, o, z + 0.017),
        ],
        v(0, foam + s, 0),
        c: _violet.mid,
      );
    }
    // (Ribs across the outer face.)
    for (final x in const [-0.27, -0.09, 0.09, 0.27]) {
      n.box(0.05, 0.008, 0.3, x, up ? far : 0, 0, _teal);
    }
  }

  half(0.008, lip, false);
  // (Little feet, so its ribs are off the floor.)
  for (final x in const [-0.27, 0.27]) {
    n.box(0.05, 0.008, 0.3, x, 0, 0, _black);
  }
  for (final x in const [-0.22, 0.22]) {
    n.box(0.06, 0.035, 0.014, x, 0.033, _cd + 0.002, _yellow, tex: _iron);
  }
  n.box(0.02, 0.022, 0.03, -0.07, 0.03, _cd + 0.01, _black);
  n.box(0.02, 0.022, 0.03, 0.07, 0.03, _cd + 0.01, _black);
  n.box(0.16, 0.024, 0.018, 0, 0.029, _cd + 0.0345, _black);
  k.moving['lid'] = Movable(
    v(0, lip, -_cd + 0.005),
    axis: v(1, 0, 0),
    angle: -1.8,
  );
  // (Where a gun lies in it: on its side, the muzzle to -x.)
  k.moving['gun'] = Movable(
    v(0, lip, 0),
    info: const {
      'part': 'gun',
      'place': 'gun',
      'aim': [-1, 0, 0],
      'top': [0, 0, -1],
    },
  );
  n.group = 'lid';
  half(lip + 0.001, 0.125, true);
  for (final x in const [-0.22, 0.22]) {
    n.box(0.05, 0.03, 0.014, x, lip + 0.003, _cd + 0.002, _yellow, tex: _iron);
  }
  n.group = 'body';
});

/// A rack for five long guns, standing (half a metre to 70 cm long, as
/// the Weapon Creator's are): a cupboard, on it a felt-lined trough for
/// their butts, a notched bar behind their barrels.
void _rack(ShapeKit k) => _build(k, (n) {
  n.longest = 0.26;
  for (final s in const [-1.0, 1.0]) {
    n.box(0.05, 1.12, 0.34, s * 0.68, 0, 0, _oak, tex: _wood, taper: 0.96);
  }
  n.box(1.31, 0.42, 0.3, 0, 0.03, -0.01, _oak, tex: _wood);
  // (Its two doors and their pulls.)
  for (final s in const [-1.0, 1.0]) {
    n.box(0.6, 0.33, 0.016, s * 0.32, 0.07, 0.148, _oak, tex: _wood);
    n.box(0.02, 0.1, 0.02, s * 0.06, 0.2, 0.1665, _yellow, tex: _iron);
  }
  n.box(1.31, 0.012, 0.243, 0, 0.45, -0.0085, _teal, tex: _cloth);
  n.box(1.31, 0.07, 0.025, 0, 0.45, 0.1275, _oak, tex: _wood);
  n.box(1.31, 0.6, 0.02, 0, 0.45, -0.14, _oak, tex: _wood);
  // (The bar, and between its teeth the barrels' places.)
  n.box(1.31, 0.09, 0.05, 0, 0.76, -0.105, _oak, tex: _wood);
  for (var i = 0; i < 6; i++) {
    final x = -0.6 + i * 0.24;
    n.box(0.13, 0.055, 0.075, x, 0.778, -0.0425, _oak, tex: _wood);
    n.box(0.124, 0.012, 0.069, x, 0.8335, -0.0425, _teal, tex: _cloth);
  }
  for (var i = 0; i < 5; i++) {
    k.moving['gun${i + 1}'] = Movable(
      Vector3(-0.48 + i * 0.24, 0.462, 0.02),
      info: {
        'part': 'gun${i + 1}',
        'place': 'gun',
        'rests': 'butt',
        'aim': const [0, 1, 0],
        'top': const [0, 0, -1],
      },
    );
  }
});

/// A picture sign for a wall: ear defenders, an eye with glasses, or
/// (its third look) blank for a game's own.
void _sign(ShapeKit k) => _build(k, (n) {
  Vector3 v(double x, double y, double z) => Vector3(x, 1.6 + y, z);
  const r = 0.22;
  List<Vector3> plate(double g, double z) => [
    v(-r + g + 0.03, -r + g, z), v(r - g - 0.03, -r + g, z), //
    v(r - g, -r + g + 0.03, z), v(r - g, r - g - 0.03, z),
    v(r - g - 0.03, r - g, z), v(-r + g + 0.03, r - g, z),
    v(-r + g, r - g - 0.03, z), v(-r + g, -r + g + 0.03, z),
  ];
  final from = v(0, 0, -1);
  n.sweep([plate(0, 0.012), plate(0, 0.024)], _paper, last: false);
  final a = plate(0, 0.024), b = plate(0.018, 0.024);
  for (var j = 0; j < 8; j++) {
    final i = (j + 1) % 8;
    n.face([a[j], a[i], b[i], b[j]], from, c: _paper.mid);
  }
  n.face(b, from, c: _teal.mid);
  for (final s in const [-1.0, 1.0]) {
    n.bar([
      (v(s * 0.18, 0.18, 0.02), 0.009),
      (v(s * 0.18, 0.18, 0.03), 0.007),
    ], _steel);
  }
  List<Vector3> oval(double x, double y, double rx, double ry, double z) => [
    for (var j = 0; j < 16; j++)
      v(
        x + math.sin(j * math.pi / 8) * rx,
        y + math.cos(j * math.pi / 8) * ry,
        z,
      ),
  ];
  // (A head from in front, ear defenders over it.)
  n.look = 0;
  n.face(oval(0, -0.02, 0.075, 0.1, 0.026), from, c: _paper.light);
  for (var j = 0; j < 8; j++) {
    Vector3 at(int i, double q) => v(
      -math.cos(i * math.pi / 8) * q,
      0.0 + math.sin(i * math.pi / 8) * (q + 0.012),
      0.026,
    );
    n.face(
      [at(j, 0.106), at(j + 1, 0.106), at(j + 1, 0.126), at(j, 0.126)],
      from,
      c: _yellow.mid,
    );
  }
  for (final s in const [-1.0, 1.0]) {
    n.face(oval(s * 0.105, -0.02, 0.033, 0.058, 0.028), from, c: _yellow.mid);
  }
  // (A head with glasses.)
  n.look = 1;
  n.face(oval(0, -0.005, 0.1, 0.132, 0.026), from, c: _paper.light);
  n.face(
    [
      v(-0.105, 0.028, 0.028), v(0.105, 0.028, 0.028), //
      v(0.105, 0.04, 0.028), v(-0.105, 0.04, 0.028),
    ],
    from,
    c: _yellow.mid,
  );
  for (final s in const [-1.0, 1.0]) {
    n.face(
      [
        v(s * 0.01, 0.04, 0.03), v(s * 0.092, 0.04, 0.03), //
        v(s * 0.086, -0.016, 0.03), v(s * 0.05, -0.028, 0.03),
        v(s * 0.018, -0.012, 0.03),
      ],
      from,
      c: _yellow.mid,
    );
  }
  n.look = null;
});

/// Ear defenders standing on their cups, the band up over them.
void _ears(ShapeKit k) => _build(k, (n) {
  Vector3 v(double x, double y, double z) => Vector3(x, y, z);
  for (final s in const [-1.0, 1.0]) {
    List<Vector3> oval(double x, double q) => [
      for (var j = 0; j < 10; j++)
        v(
          s * x,
          0.0385 + math.sin((j + 0.5) * math.pi / 5) * 0.0385 * q,
          math.cos((j + 0.5) * math.pi / 5) * 0.031 * q,
        ),
    ];
    n.sweep([oval(0.058, 0.86), oval(0.063, 1), oval(0.076, 1)], _black);
    n.sweep([oval(0.077, 0.94), oval(0.094, 0.9), oval(0.103, 0.6)], _coral);
  }
  n.sweep([
    for (var i = 0; i <= 10; i++)
      () {
        final a = i * math.pi / 10;
        Vector3 at(double r, double z) =>
            v(-math.cos(a) * r, 0.0785 + math.sin(a) * (r + 0.004), z);
        final w = i == 0 || i == 10 ? 0.007 : 0.013;
        return [at(0.084, -w), at(0.092, -w), at(0.092, w), at(0.084, w)];
      }(),
  ], _black);
});

/// Shooting glasses set down open, their arms behind.
void _glasses(ShapeKit k) => _build(k, (n) {
  Vector3 v(double x, double y, double z) => Vector3(x, y, z);
  double front(double x) => 0.055 - x * x * 5;
  for (final s in const [-1.0, 1.0]) {
    Vector3 at(double x, double y) => v(s * x, y, front(x));
    // (In strips, so it bends round; seen from both sides.)
    for (final (from, z) in [(v(0, 0.02, -1), 0.0), (v(0, 0.02, 1), -0.002)]) {
      for (final p in const [
        [
          (0.008, 0.026), (0.012, 0.008), (0.026, 0.0015), (0.026, 0.041), //
          (0.01, 0.04),
        ],
        [(0.026, 0.0015), (0.05, 0.004), (0.05, 0.042), (0.026, 0.041)],
        [(0.05, 0.004), (0.066, 0.018), (0.069, 0.04), (0.05, 0.042)],
      ]) {
        n.face(
          [for (final (x, y) in p) at(x, y)..z += z],
          from,
          c: s > 0 ? _yellow.light : _yellow.mid,
        );
      }
    }
    // (The brow bar over it, then the arm.)
    n.sweep([
      for (final x in const [0.0, 0.026, 0.05, 0.072])
        [
          v(s * x, 0.04, front(x) - 0.004),
          v(s * x, 0.049, front(x) - 0.004), //
          v(s * x, 0.049, front(x) + 0.004), v(s * x, 0.04, front(x) + 0.004),
        ],
    ], _black);
    n.sweep([
      for (final (x, y, z) in const [
        (0.071, 0.044, 0.028), (0.072, 0.044, -0.05), (0.07, 0.024, -0.085), //
      ])
        [
          v(s * x - 0.002, y - 0.005, z), v(s * x + 0.002, y - 0.005, z), //
          v(s * x + 0.002, y + 0.005, z), v(s * x - 0.002, y + 0.005, z),
        ],
    ], _black);
  }
});

// -------------------------------------------------------- the catalogue

const _group = 'Shooting range';
const _shot = RoomTags(swap: 'Shot');

/// The shooting range's pieces.
final rangeObjects = <RoomObjectType>[
  RoomObjectType(
    'rgRings',
    'Paper target, rings',
    _group,
    1,
    1,
    1.77,
    _stand(true),
    tags: _shot,
  ),
  RoomObjectType(
    'rgFigure',
    'Paper target, figure',
    _group,
    1,
    1,
    1.77,
    _stand(false),
    tags: _shot,
  ),
  RoomObjectType(
    'rgRail',
    'Target rail',
    _group,
    1,
    4,
    0.96,
    _rail(true),
    mount: RoomMount.ceiling,
    tags: _shot,
  ),
  RoomObjectType(
    'rgRailPlain',
    'Target rail, plain length',
    _group,
    1,
    4,
    0.24,
    _rail(false),
    mount: RoomMount.ceiling,
  ),
  RoomObjectType(
    'rgPlates',
    'Falling steel plates',
    _group,
    3,
    1,
    1.18,
    _plates,
  ),
  RoomObjectType('rgDivider', 'Lane divider', _group, 1, 4, 1.91, _divider),
  RoomObjectType(
    'rgBench',
    'Shooting bench',
    _group,
    3,
    2,
    0.96,
    _bench,
    tags: const RoomTags(surfaceTop: _benchTop),
  ),
  RoomObjectType('rgBucket', 'Bucket of brass', _group, 1, 1, 0.34, _bucket),
  RoomObjectType(
    'rgRest',
    'Sandbag rest',
    _group,
    1,
    1,
    0.15,
    _rest,
    small: true,
  ),
  RoomObjectType(
    'rgKit',
    'Gun cleaning kit',
    _group,
    1,
    1,
    0.12,
    _kit,
    small: true,
  ),
  RoomObjectType(
    'rgCase',
    'Gun case',
    _group,
    3,
    1,
    0.14,
    _case,
    small: true,
    tags: const RoomTags(container: 'lid'),
  ),
  RoomObjectType('rgRack', 'Gun rack', _group, 3, 1, 1.12, _rack),
  RoomObjectType(
    'rgSign',
    'Range sign',
    _group,
    1,
    1,
    1.82,
    _sign,
    mount: RoomMount.wall,
    tags: const RoomTags(swap: 'Glasses', looks: ['Blank']),
  ),
  RoomObjectType(
    'rgEars',
    'Ear defenders',
    _group,
    1,
    1,
    0.18,
    _ears,
    small: true,
  ),
  RoomObjectType(
    'rgGlasses',
    'Shooting glasses',
    _group,
    1,
    1,
    0.05,
    _glasses,
    small: true,
  ),
];

List<int> _all(_Tones t) => [t.mid, t.light, t.dark];

/// Their colour slots: `body` the biggest painted, cloth or wooden part,
/// `trim` and `accent` what is set against it, `metal` the steel. Holes
/// keep their colour.
final rangeSlots = <String, List<ColourSlot>>{
  for (final id in const ['rgRings', 'rgFigure'])
    id: [
      ColourSlot('body', _all(_paper)),
      ColourSlot('accent', id == 'rgRings' ? _all(_coral) : [_teal.dark]),
      if (id == 'rgRings') ColourSlot('trim', [_yellow.light]),
      ColourSlot('metal', [..._all(_oak), ..._all(_sand)]),
    ],
  'rgRailPlain': [
    ColourSlot('body', _all(_teal)),
    ColourSlot('metal', _all(_steel)),
  ],
  'rgRail': [
    ColourSlot('body', _all(_teal)),
    ColourSlot('accent', _all(_coral)),
    ColourSlot('trim', _all(_yellow)),
    ColourSlot('metal', _all(_steel)),
  ],
  'rgPlates': [
    ColourSlot('body', _all(_coral)),
    ColourSlot('trim', _all(_paper)),
    ColourSlot('metal', [..._all(_steel), ..._all(_black)]),
  ],
  'rgDivider': [
    ColourSlot('body', _all(_teal)),
    ColourSlot('trim', _all(_yellow)),
    ColourSlot('accent', _all(_violet)),
    ColourSlot('metal', _all(_steel)),
  ],
  'rgBench': [
    ColourSlot('body', _all(_oak)),
    ColourSlot('accent', _all(_teal)),
    ColourSlot('trim', _all(_yellow)),
    ColourSlot('metal', _all(_steel)),
  ],
  'rgBucket': [
    ColourSlot('body', _all(_coral)),
    ColourSlot('trim', _all(_paper)),
    ColourSlot('metal', _all(_steel)),
  ],
  'rgRest': [
    ColourSlot('body', _all(_teal)),
    ColourSlot('accent', _all(_yellow)),
    ColourSlot('trim', _all(_black)),
  ],
  'rgKit': [
    ColourSlot('body', _all(_violet)),
    ColourSlot('accent', _all(_teal)),
    ColourSlot('trim', [..._all(_yellow), ..._all(_coral)]),
  ],
  'rgCase': [
    ColourSlot('body', _all(_teal)),
    ColourSlot('accent', _all(_violet)),
    ColourSlot('trim', _all(_yellow)),
  ],
  'rgRack': [
    ColourSlot('body', _all(_oak)),
    ColourSlot('accent', _all(_teal)),
    ColourSlot('trim', _all(_yellow)),
  ],
  'rgSign': [
    ColourSlot('body', _all(_teal)),
    ColourSlot('trim', _all(_paper)),
    ColourSlot('accent', _all(_yellow)),
  ],
  'rgEars': [
    ColourSlot('body', _all(_coral)),
    ColourSlot('trim', _all(_black)),
  ],
  'rgGlasses': [
    ColourSlot('body', _all(_yellow)),
    ColourSlot('trim', _all(_black)),
  ],
};

/// Four more sets of colours for piece [type]: its id, label, and body,
/// trim, accent and metal (null: the slot's own colour).
List<RoomColourway> _ways(
  String type,
  List<(String, String, int, int?, int?, int?)> ways,
) => [
  for (final (id, label, body, trim, accent, metal) in ways)
    RoomColourway(
      id,
      label,
      colours: {
        for (final s in rangeSlots[type]!)
          s.name:
              switch (s.name) {
                'body' => body,
                'trim' => trim,
                'accent' => accent,
                _ => metal,
              } ??
              s.key,
      },
      muted: id == 'dust',
    ),
];

/// Their colourways.
final rangeColourways = <String, List<RoomColourway>>{
  'rgRings': _ways('rgRings', const [
    (
      'blue',
      'Blue rings, pink middle',
      0xFFF8F4EC,
      0xFFFF6CA0,
      0xFF2C6CD8,
      null,
    ),
    ('black', 'Black and white', 0xFFF4F0E8, 0xFFF4F0E8, 0xFF2C2A34, null),
    ('mint', 'Violet on mint', 0xFFD8F8E8, 0xFFFFD048, 0xFF7048C8, 0xFF98785C),
    ('dust', 'Old brown paper', 0xFFD8C09C, 0xFFB89468, 0xFF7C4C3C, 0xFF88705C),
  ]),
  'rgFigure': _ways('rgFigure', const [
    ('black', 'Black on white', 0xFFF4F0E8, null, 0xFF2C2A34, null),
    ('coral', 'Coral on cream', 0xFFFFF0D8, null, 0xFFE85848, null),
    ('violet', 'Violet on sky', 0xFFD4ECFC, null, 0xFF6440B8, 0xFF98785C),
    ('dust', 'Old brown paper', 0xFFD8C09C, null, 0xFF6C5448, 0xFF88705C),
  ]),
  // (The same four, so a lane matches.)
  'rgRailPlain': _ways('rgRailPlain', const [
    ('red', 'Red rail', 0xFFE04C44, null, null, null),
    ('navy', 'Navy rail', 0xFF34447C, null, null, 0xFFA0A4BC),
    ('orange', 'Orange rail', 0xFFFF8C3C, null, null, null),
    ('dust', 'Bare steel', 0xFF848090, null, null, 0xFF706C78),
  ]),
  'rgRail': _ways('rgRail', const [
    ('red', 'Red rail, blue rings', 0xFFE04C44, 0xFFFFD04C, 0xFF2C6CD8, null),
    ('navy', 'Navy and lime', 0xFF34447C, 0xFFB4E048, 0xFFFF6CA0, 0xFFA0A4BC),
    ('orange', 'Orange and violet', 0xFFFF8C3C, 0xFF8458CC, 0xFF34A49C, null),
    ('dust', 'Bare steel', 0xFF848090, 0xFF9C8C70, 0xFF8C4C44, 0xFF706C78),
  ]),
  'rgPlates': _ways('rgPlates', const [
    ('lime', 'Lime and violet', 0xFFA8DC44, 0xFF8458CC, null, 0xFF6C7090),
    ('sky', 'Sky and orange', 0xFF4CB4EC, 0xFFFF9440, null, 0xFF747890),
    ('pink', 'Pink and gold', 0xFFFF78A8, 0xFFF8C444, null, 0xFF8C7C94),
    ('dust', 'Rust and lead', 0xFFA06850, 0xFF98949C, null, 0xFF706878),
  ]),
  'rgDivider': _ways('rgDivider', const [
    ('red', 'Red, cream and navy', 0xFFE04C44, 0xFFFFF0D0, 0xFF3C5098, null),
    ('blue', 'Blue, lime and grey', 0xFF3C78DC, 0xFFB4E048, 0xFF6C6880, null),
    (
      'orange',
      'Orange, white and teal',
      0xFFFF8C3C,
      0xFFFCF4E4,
      0xFF2C9C98,
      null,
    ),
    (
      'dust',
      'Sage and charcoal',
      0xFF8C9C80,
      0xFFC8B890,
      0xFF4C4854,
      0xFF807C84,
    ),
  ]),
  'rgBench': _ways('rgBench', const [
    (
      'white',
      'White, coral pad',
      0xFFF0E8DC,
      0xFF34447C,
      0xFFF06C58,
      0xFF9094B0,
    ),
    (
      'blue',
      'Blue, yellow pad',
      0xFF4078D0,
      0xFFFF6CA0,
      0xFFFFCC44,
      0xFFA0A4C0,
    ),
    ('plum', 'Plum, mint pad', 0xFF744478, 0xFFFF9440, 0xFF78E0BC, 0xFF8C84A4),
    (
      'dust',
      'Grey boards, olive pad',
      0xFFA09484,
      0xFF6C6458,
      0xFF7C8058,
      0xFF78747C,
    ),
  ]),
  'rgBucket': _ways('rgBucket', const [
    ('blue', 'Blue, yellow band', 0xFF3C78DC, 0xFFFFD04C, null, null),
    ('mint', 'Mint, violet band', 0xFF60D4B0, 0xFF8458CC, null, null),
    ('yellow', 'Yellow, navy band', 0xFFF8C038, 0xFF34447C, null, null),
    ('dust', 'Galvanised', 0xFF989CA4, 0xFF787C88, null, 0xFF6C6C78),
  ]),
  'rgRest': _ways('rgRest', const [
    ('coral', 'Coral and cream', 0xFFF06C58, 0xFF5C2C48, 0xFFFFECCC, null),
    ('violet', 'Violet and lime', 0xFF8458CC, 0xFF302850, 0xFFB4E048, null),
    ('navy', 'Navy and orange', 0xFF34447C, 0xFFE8DCC4, 0xFFFF8C3C, null),
    ('dust', 'Canvas and leather', 0xFFB8A078, 0xFF5C4438, 0xFF98684C, null),
  ]),
  'rgKit': _ways('rgKit', const [
    ('red', 'Red cloth, sky tin', 0xFFE05048, 0xFFFFE068, 0xFF64B8F0, null),
    ('lime', 'Lime cloth, navy tin', 0xFFB4DC50, 0xFFFF7CA8, 0xFF34447C, null),
    (
      'blue',
      'Blue cloth, orange tin',
      0xFF4078D0,
      0xFFF4E8D0,
      0xFFFF8C3C,
      null,
    ),
    ('dust', 'Olive cloth, grey tin', 0xFF7C8058, 0xFFA87C50, 0xFF8C8C94, null),
  ]),
  'rgCase': _ways('rgCase', const [
    ('red', 'Red, grey foam', 0xFFD84840, 0xFFE8E4DC, 0xFF6C6880, null),
    ('yellow', 'Yellow, navy foam', 0xFFF8C038, 0xFF3C3A4C, 0xFF3C5098, null),
    ('violet', 'Violet, mint foam', 0xFF7C54C8, 0xFFFFD04C, 0xFF58C8A4, null),
    ('dust', 'Black, charcoal foam', 0xFF44424C, 0xFFA8A4AC, 0xFF5C5864, null),
  ]),
  'rgRack': _ways('rgRack', const [
    ('red', 'Cherry, blue felt', 0xFFA84838, null, 0xFF3C78DC, null),
    ('mint', 'Mint paint, pink felt', 0xFF70CCAC, null, 0xFFFF7CA8, null),
    ('ebony', 'Ebony, gold felt', 0xFF54404C, null, 0xFFF0B83C, null),
    ('dust', 'Grey boards, green felt', 0xFFA09484, null, 0xFF5C7860, null),
  ]),
  'rgSign': _ways('rgSign', const [
    ('blue', 'Blue and white', 0xFF2C6CD8, 0xFFF8F8FC, 0xFFFF9440, null),
    ('orange', 'Orange and navy', 0xFFFF8C3C, 0xFFFFF4E0, 0xFF2C3C78, null),
    ('violet', 'Violet and lime', 0xFF7048C0, 0xFFF0ECFC, 0xFFB4E048, null),
    ('dust', 'Faded green', 0xFF7C947C, 0xFFDCD4C0, 0xFF5C5048, null),
  ]),
  'rgEars': _ways('rgEars', const [
    ('lime', 'Lime and violet', 0xFFA8DC30, 0xFF6A48B0, null, null),
    ('sky', 'Sky and cream', 0xFF4FB4E4, 0xFFF4E8D0, null, null),
    ('yellow', 'Yellow and black', 0xFFF6C21C, 0xFF26262B, null, null),
    ('dust', 'Olive and rust', 0xFF66703C, 0xFFB4562C, null, null),
  ]),
  'rgGlasses': _ways('rgGlasses', const [
    ('rose', 'Rose, white frame', 0xFFFF6E8C, 0xFFF1EFEA, null, null),
    ('ice', 'Ice, violet frame', 0xFF9CDCF8, 0xFF6A48C8, null, null),
    ('green', 'Green, orange frame', 0xFF64D08C, 0xFFF07A1C, null, null),
    ('dust', 'Smoke, black frame', 0xFF6C7078, 0xFF26262B, null, null),
  ]),
};
