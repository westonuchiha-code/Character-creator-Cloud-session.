/// A school's and a library's things ([schoolObjects]), for a school of
/// magic or any other: blackboards (on the wall and on a frame), a
/// lectern, a teacher's desk, pupils' desks with their seats, tall
/// bookcases that stand side by side with a rail along them, the ladder
/// that rolls on it, framed pictures (school_pictures.dart) and spell
/// rings for the floor; with their colour slots and colourways
/// ([schoolSlots], [schoolColourways]).
///
/// Old wood and brass with late-'90s brights. Blocks touch and never run
/// into each other; long ones are cut so nothing small sorts against a
/// long face. Each stands on y = 0, its front to +z (a desk's front is
/// the side away from whoever sits at it); the wall's things have the
/// wall's face at z = 0.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';
import 'package:font_kit/font_kit.dart';

import 'catalogue.dart';
import 'colourways.dart';
import 'photo_tiles.dart' show photoTexId;

const _woodTex = 'np_boards';
final _paintTex = photoTexId('enamel'), _hideTex = photoTexId('leather');
const _white = 0xFFFFFFFF;

typedef _Tones = ({int light, int mid, int dark});

const _Tones _oak = (light: 0xFFD89C64, mid: 0xFFB07444, dark: 0xFF744430);
const _Tones _plum = (light: 0xFF946074, mid: 0xFF6C4054, dark: 0xFF46283C);
const _Tones _brass = (light: 0xFFFFE08C, mid: 0xFFF0B440, dark: 0xFFB07838);
const _Tones _teal = (light: 0xFF6CD4CC, mid: 0xFF309C9C, dark: 0xFF1F6470);
const _Tones _pink = (light: 0xFFFF9CC4, mid: 0xFFE85C94, dark: 0xFFA43C6C);
const _slate = 0xFF26443F, _page = 0xFFF0E4C4, _pageDark = 0xFFC8B48C;
const _rubber = 0xFF34343C, _chalk = 0xFFF4F2E8;

class _S {
  _S(this.k);
  final ShapeKit k;

  /// A block, cut into lengths no more than 0.6 m (unless it is turned).
  void box(
    double w,
    double h,
    double d,
    int c,
    double x,
    double y,
    double z, {
    String g = 'body',
    String? tex,
    double turnX = 0,
    double turnZ = 0,
    Set<int>? looks,
  }) {
    final turn =
        Quaternion.axisAngle(Vector3(1, 0, 0), turnX) *
        Quaternion.axisAngle(Vector3(0, 0, 1), turnZ);
    final flat = turnX == 0 && turnZ == 0;
    int cut(double v) => flat ? math.max(1, (v / 0.6 - 1e-6).ceil()) : 1;
    final nx = cut(w), ny = cut(h), nz = cut(d);
    for (var i = 0; i < nx; i++) {
      for (var j = 0; j < ny; j++) {
        for (var l = 0; l < nz; l++) {
          k.parts.add(
            ShapePart(
              g,
              boxMesh(w / nx, h / ny, d / nz, split: 1),
              c,
              Matrix4.compose(
                Vector3(
                  x + ((i + 0.5) / nx - 0.5) * w,
                  y + ((j + 0.5) / ny - 0.5) * h,
                  z + ((l + 0.5) / nz - 0.5) * d,
                ),
                turn,
                Vector3.all(1),
              ),
              half: Vector3(w / nx / 2, h / ny / 2, d / nz / 2),
              tex: tex,
              map: tex == null ? null : const TexMap(0.7, 0.7),
              inLooks: looks,
            ),
          );
        }
      }
    }
  }

  void wood(
    double w,
    double h,
    double d,
    int c,
    double x,
    double y,
    double z, {
    String g = 'body',
    double turnX = 0,
    double turnZ = 0,
  }) =>
      box(w, h, d, c, x, y, z, g: g, tex: _woodTex, turnX: turnX, turnZ: turnZ);

  /// A mesh of its own colours or one, in its place already.
  void mesh(
    Mesh m,
    int c, {
    String g = 'body',
    String? tex,
    List<String>? pictures,
    Set<int>? looks,
    Matrix4? at,
  }) => k.parts.add(
    ShapePart(
      g,
      m,
      c,
      at ?? Matrix4.identity(),
      tex: pictures?.first ?? tex,
      altTex: pictures != null && pictures.length > 1 ? pictures[1] : null,
      lookTex: pictures != null && pictures.length > 2
          ? pictures.sublist(2)
          : null,
      map: pictures == null && tex == null ? null : const TexMap.mesh(),
      inLooks: looks,
    ),
  );

  /// A picture [w] x [h] facing +z, its middle at ([x], [y], [z]); one of
  /// [ids] for each look.
  void picture(
    List<String> ids,
    double w,
    double h,
    double x,
    double y,
    double z, {
    Set<int>? looks,
    bool back = false,
  }) {
    final m = MeshBuilder();
    final s = back ? -1.0 : 1.0;
    m.grid(
      [x - s * w / 2, y - h / 2, z],
      [s * w, 0, 0],
      [0, h, 0],
      math.max(1, (w / 0.4).round()),
      math.max(1, (h / 0.4).round()),
    );
    // (Pictures run down from their top row.)
    final b = m.build();
    for (var i = 1; i < b.uvs.length; i += 2) {
      b.uvs[i] = 1 - b.uvs[i];
    }
    mesh(b, _white, pictures: ids, looks: looks);
  }

  /// A rod of radius [r] from [a] to [b].
  void rod(
    Vector3 a,
    Vector3 b,
    double r,
    int c, {
    int seg = 6,
    String g = 'body',
    Set<int>? looks,
  }) {
    final d = b - a;
    k.parts.add(
      ShapePart(
        g,
        cylinderMesh(r, d.length, segments: seg),
        c,
        Matrix4.compose(
          a,
          Quaternion.fromTwoVectors(Vector3(0, 1, 0), d.normalized()),
          Vector3.all(1),
        ),
        inLooks: looks,
      ),
    );
  }
}

// ---------------------------------------------------------- blackboards

const _boardLooks = ['Rune writing', 'Star chart'];

/// A blackboard [w] x [h] (its slate) round ([y], [z]) in a wooden
/// frame, its picture on the front ([set]: which size's pictures).
void _slateBoard(_S s, String set, double w, double h, double y, double z) {
  const f = 0.07, t = 0.04;
  s.box(w, h, 0.02, _slate, 0, y, z - 0.004);
  s.picture(
    [
      'sc_board${set}Blank',
      'sc_board${set}Chalk',
      'sc_board${set}Runes',
      'sc_board${set}Stars',
    ],
    w,
    h,
    0,
    y,
    z + 0.01,
  );
  for (final e in const [-1.0, 1.0]) {
    s.wood(w + 2 * f, f, t, _oak.mid, 0, y + e * (h + f) / 2, z);
    s.wood(f, h, t, _oak.light, e * (w + f) / 2, y, z);
  }
  // (Brass corners.)
  for (final ex in const [-1.0, 1.0]) {
    for (final ey in const [-1.0, 1.0]) {
      s.box(
        0.09,
        0.09,
        0.008,
        _brass.mid,
        ex * (w / 2 + 0.03),
        y + ey * (h / 2 + 0.03),
        z + t / 2 + 0.004,
      );
    }
  }
}

/// The ledge under a board, [w] long: chalks and a duster on it.
void _chalkLedge(_S s, double w, double y, double z) {
  s.wood(w, 0.03, 0.09, _oak.dark, 0, y, z + 0.045);
  s.wood(w, 0.02, 0.015, _oak.mid, 0, y + 0.025, z + 0.0825);
  for (final (x, long, c) in [
    (-0.36 * w, 0.08, _chalk),
    (-0.27 * w, 0.06, _pink.light),
    (-0.2 * w, 0.07, _teal.light),
  ]) {
    s.box(long, 0.016, 0.016, c, x, y + 0.023, z + 0.04);
  }
  s.wood(0.15, 0.025, 0.05, _plum.mid, 0.3 * w, y + 0.045, z + 0.04);
  s.box(0.15, 0.0175, 0.05, _page, 0.3 * w, y + 0.02375, z + 0.04);
}

void _boardWall(ShapeKit k) {
  final s = _S(k);
  _slateBoard(s, 'Wide', 2.2, 1.1, 1.5, 0.034);
  _chalkLedge(s, 2.2, 0.855, 0.014);
}

void _boardStand(ShapeKit k) {
  final s = _S(k);
  const y = 1.3;
  _slateBoard(s, 'Stand', 1.3, 0.9, y, 0);
  // (Its back: plain slate.)
  _chalkLedge(s, 1.3, 0.765, 0.02);
  for (final e in const [-1.0, 1.0]) {
    final x = e * 0.78;
    s.wood(0.06, 1.8, 0.06, _plum.mid, x, 0.98, 0);
    s.box(0.075, 0.05, 0.075, _brass.mid, x, 1.905, 0);
    s.wood(0.07, 0.07, 0.72, _plum.dark, x, 0.045, 0);
    for (final z in const [-0.3, 0.3]) {
      s.box(0.05, 0.01, 0.06, _rubber, x, 0.005, z);
    }
    // (The knob it turns on.)
    s.box(0.03, 0.05, 0.05, _brass.light, e * 0.735, y, 0);
    s.box(0.03, 0.09, 0.09, _brass.mid, e * 0.825, y, 0);
  }
  s.wood(1.5, 0.05, 0.04, _plum.light, 0, 0.32, 0);
}

// ----------------------------------------------- lectern, teacher's desk

void _lectern(ShapeKit k) {
  final s = _S(k);
  s.wood(0.54, 0.07, 0.44, _plum.dark, 0, 0.035, 0);
  s.wood(0.44, 0.05, 0.36, _oak.mid, 0, 0.095, 0);
  s.wood(0.32, 0.78, 0.25, _oak.mid, 0, 0.51, 0);
  // (A painted panel on its front with a star in brass.)
  s.box(0.22, 0.6, 0.012, _teal.mid, 0, 0.52, 0.131, tex: _paintTex);
  final star = MeshBuilder();
  final p = [
    for (var i = 0; i < 16; i++)
      () {
        final a = i / 8 * math.pi,
            r = i.isOdd ? 0.03 : (i % 4 == 0 ? 0.1 : 0.06);
        return (r * math.sin(a), 0.6 + r * math.cos(a));
      }(),
  ];
  for (var i = 0; i < 16; i++) {
    final (ax, ay) = p[i];
    final (bx, by) = p[(i + 1) % 16];
    final o = star.vertex(0, 0.6, 0.147, 0, 0, 1, 0, 0);
    star.vertex(bx, by, 0.141, 0, 0, 1, 0, 0);
    star.vertex(ax, ay, 0.141, 0, 0, 1, 0, 0);
    star.triangle(o, o + 1, o + 2);
  }
  s.mesh(star.build(), _brass.light);
  s.wood(0.42, 0.06, 0.33, _oak.dark, 0, 0.93, 0);
  // (The sloping top: low on the speaker's side.)
  const tilt = -0.42;
  Vector3 on(double y, double z) => Vector3(
    0,
    1.07 + y * math.cos(tilt) - z * math.sin(tilt),
    y * math.sin(tilt) + z * math.cos(tilt),
  );
  s.wood(0.3, 0.09, 0.14, _oak.mid, 0, 1.005, 0);
  void lay(
    double w,
    double h,
    double d,
    int c,
    double x,
    double y,
    double z, {
    String? tex,
    Set<int>? looks,
    double turnZ = 0,
  }) {
    final at = on(y, z);
    s.box(
      w,
      h,
      d,
      c,
      x,
      at.y,
      at.z,
      tex: tex,
      turnX: tilt,
      looks: looks,
      turnZ: turnZ,
    );
  }

  lay(0.6, 0.035, 0.44, _oak.light, 0, 0.0175, 0, tex: _woodTex);
  lay(0.6, 0.03, 0.025, _brass.mid, 0, 0.05, -0.2075);
  // An open book: its cover, two leaves of pages, a ribbon.
  // (Clear of the top by the few millimetres that keep the top whole in
  // both looks: build.dart trims what lies right under a block.)
  const book = {1};
  lay(0.46, 0.012, 0.31, _pink.dark, 0, 0.0455, -0.03, looks: book);
  for (final e in const [-1.0, 1.0]) {
    lay(0.21, 0.02, 0.28, _page, e * 0.1075, 0.0615, -0.03, looks: book);
    for (var i = 0; i < 5; i++) {
      lay(
        i == 4 ? 0.09 : 0.15,
        0.004,
        0.012,
        _pageDark,
        e * 0.1075 - (i == 4 ? 0.03 : 0),
        0.0735,
        0.06 - i * 0.045,
        looks: book,
      );
    }
  }
}

void _teacherDesk(ShapeKit k) {
  final s = _S(k);
  const w = 1.7, d = 0.8, top = 0.78;
  s.wood(w, 0.045, d, _oak.light, 0, top - 0.0225, 0);
  // (A leather top let into it.)
  s.box(1.1, 0.004, 0.5, _teal.dark, 0, top + 0.002, -0.05, tex: _hideTex);
  for (final e in const [-1.0, 1.0]) {
    final x = e * 0.58;
    s.wood(0.46, 0.06, 0.68, _plum.dark, x, 0.03, 0);
    // (The left one is hollow at the top for its drawer.)
    if (e > 0) {
      s.wood(0.42, 0.675, 0.64, _oak.mid, x, 0.3975, 0);
    } else {
      s.wood(0.42, 0.435, 0.64, _oak.mid, x, 0.2775, 0);
      s.wood(0.42, 0.03, 0.64, _oak.mid, x, 0.72, 0);
      for (final q in const [-0.195, 0.195]) {
        s.wood(0.03, 0.21, 0.64, _oak.mid, x + q, 0.6, 0);
      }
      s.wood(0.36, 0.21, 0.02, _oak.dark, x, 0.6, 0.31);
    }
    // (Drawer fronts on the teacher's side.)
    for (final (y, h) in const [(0.6, 0.17), (0.39, 0.17), (0.17, 0.19)]) {
      final opens = e < 0 && y == 0.6, g = opens ? 'drawer' : 'body';
      s.wood(0.36, h, 0.02, _oak.light, x, y, -0.33, g: g);
      s.box(0.1, 0.025, 0.02, _brass.mid, x, y, -0.35, g: g);
      if (!opens) continue;
      s.wood(0.34, 0.012, 0.56, _oak.dark, x, 0.52, -0.04, g: g);
      for (final q in const [-0.164, 0.164]) {
        s.wood(0.012, 0.12, 0.56, _oak.dark, x + q, 0.586, -0.04, g: g);
      }
      s.wood(0.316, 0.12, 0.012, _oak.dark, x, 0.586, 0.234, g: g);
      k.movable(
        'drawer',
        Movable(Vector3(x, 0.6, -0.33), slide: Vector3(0, 0, -0.34)),
      );
    }
    // (Painted panels on the front, framed in brass studs.)
    s.box(0.32, 0.5, 0.012, _teal.mid, x, 0.4, 0.326, tex: _paintTex);
    s.box(0.07, 0.07, 0.012, _brass.mid, x, 0.4, 0.338, turnZ: math.pi / 4);
  }
  s.wood(0.74, 0.5, 0.03, _oak.dark, 0, 0.5, 0.28);
  s.box(0.6, 0.32, 0.012, _teal.mid, 0, 0.5, 0.301, tex: _paintTex);
  for (final x in const [-0.18, 0.0, 0.18]) {
    s.box(0.06, 0.06, 0.012, _brass.mid, x, 0.5, 0.313, turnZ: math.pi / 4);
  }
}

/// A pupil's desk and seat in one, [w] wide for [seats]: painted iron
/// sides, a lid over a shelf for books, a bench with a back.
void _pupilDesk(ShapeKit k, double w, List<double> seats) {
  final s = _S(k);
  final side = w / 2 - 0.03;
  for (final e in const [-1.0, 1.0]) {
    final x = e * side;
    s.box(0.04, 0.04, 0.94, _teal.dark, x, 0.02, 0, tex: _paintTex);
    s.box(0.04, 0.56, 0.05, _teal.mid, x, 0.32, 0.25, tex: _paintTex);
    s.box(0.04, 0.35, 0.05, _teal.mid, x, 0.215, -0.24, tex: _paintTex);
    s.box(0.04, 0.025, 0.36, _teal.mid, x, 0.4025, -0.25, tex: _paintTex);
    s.box(0.04, 0.4, 0.03, _teal.mid, x, 0.615, -0.415, tex: _paintTex);
    // (A stay between the two.)
    s.box(0.03, 0.03, 0.44, _teal.dark, x, 0.18, 0.005, tex: _paintTex);
  }
  // The desk: a shelf, its back and ends, the lid with a pen groove.
  s.wood(w - 0.02, 0.02, 0.4, _oak.dark, 0, 0.61, 0.25);
  s.wood(w - 0.02, 0.09, 0.02, _oak.mid, 0, 0.665, 0.44);
  for (final e in const [-1.0, 1.0]) {
    s.wood(0.02, 0.09, 0.38, _oak.mid, e * (w / 2 - 0.02), 0.665, 0.24);
  }
  s.wood(w, 0.03, 0.45, _oak.light, 0, 0.725, 0.25);
  s.box(w - 0.16, 0.003, 0.02, _oak.dark, 0, 0.7415, 0.43);
  for (final x in seats) {
    // (An inkwell, and what is kept on the shelf.)
    s.box(0.06, 0.012, 0.06, _brass.mid, x + 0.2, 0.746, 0.39);
    s.box(0.034, 0.003, 0.034, _rubber, x + 0.2, 0.7535, 0.39);
    s.box(0.2, 0.03, 0.26, _pink.mid, x - 0.06, 0.635, 0.24);
    s.box(0.18, 0.025, 0.24, _brass.light, x - 0.05, 0.6625, 0.24);
  }
  // The bench and its back.
  s.wood(w, 0.03, 0.17, _oak.light, 0, 0.43, -0.17);
  s.wood(w, 0.03, 0.17, _oak.mid, 0, 0.43, -0.345);
  s.wood(w, 0.13, 0.025, _oak.light, 0, 0.745, -0.3875);
}

// ------------------------------------------------------------ library

/// How high the rail runs that the rolling ladder hangs on, and how far
/// out from the bookcase's middle.
const _railY = 2.13, _railZ = 0.225;

void _bookcase(ShapeKit k) {
  final s = _S(k);
  const back = -0.235,
      front = 0.165,
      d = front - back,
      mid = (front + back) / 2;
  const high = 2.4, t = 0.04, rows = 6, foot = 0.12, cap = 0.1;
  for (final e in const [-1.0, 1.0]) {
    s.wood(
      t,
      high - foot - cap,
      d,
      _oak.mid,
      e * (0.5 - t / 2),
      foot + (high - foot - cap) / 2,
      mid,
    );
  }
  s.wood(1, foot, d, _plum.dark, 0, foot / 2, mid);
  s.wood(1, cap, d, _oak.light, 0, high - cap / 2, mid);
  // (A painted board along the top, studded.)
  s.box(
    0.9,
    0.05,
    0.012,
    _teal.mid,
    0,
    high - 0.05,
    front + 0.006,
    tex: _paintTex,
  );
  for (final x in const [-0.3, 0.0, 0.3]) {
    s.box(
      0.03,
      0.03,
      0.01,
      _brass.mid,
      x,
      high - 0.05,
      front + 0.017,
      turnZ: math.pi / 4,
    );
  }
  const inside = 1 - 2 * t;
  s.box(
    inside,
    high - foot - cap,
    0.02,
    _teal.dark,
    0,
    foot + (high - foot - cap) / 2,
    back + 0.01,
    tex: _woodTex,
  );
  const each = (high - foot - cap) / rows;
  for (var r = 1; r < rows; r++) {
    s.wood(
      inside,
      0.025,
      d - 0.03,
      _oak.light,
      0,
      foot + r * each,
      mid + 0.005,
    );
  }
  // The rail for the ladder, end to end so that it carries on along the
  // next one.
  s.rod(
    Vector3(-0.5, _railY, _railZ),
    Vector3(0.5, _railY, _railZ),
    0.014,
    _brass.mid,
  );
  for (final x in const [-0.48, 0.48]) {
    s.box(
      0.025,
      0.04,
      _railZ - 0.014 - front,
      _brass.dark,
      x,
      _railY,
      (_railZ - 0.014 + front) / 2,
    );
  }

  // What stands on it: [x0] to [x1] of books [h] tall on the shelf at
  // [y], the spines [from] (0-1) along picture [pic].
  void books(
    double x0,
    double x1,
    double y,
    double h,
    String pic,
    double from,
    Set<int> looks,
  ) {
    const deep = 0.25, z = front - 0.05;
    s.box(
      x1 - x0,
      h,
      deep,
      _pageDark,
      (x0 + x1) / 2,
      y + h / 2,
      z - deep / 2,
      looks: looks,
    );
    final m = MeshBuilder();
    final u1 = from + (x1 - x0) / 0.92;
    final i = m.vertex(x0, y, z + 0.004, 0, 0, 1, from, 1);
    m.vertex(x1, y, z + 0.004, 0, 0, 1, u1, 1);
    m.vertex(x1, y + h, z + 0.004, 0, 0, 1, u1, 0);
    m.vertex(x0, y + h, z + 0.004, 0, 0, 1, from, 0);
    m.triangle(i, i + 1, i + 2);
    m.triangle(i, i + 2, i + 3);
    s.mesh(m.build(), _white, tex: pic, looks: looks);
  }

  for (var r = 0; r < rows; r++) {
    final y = foot + r * each + (r == 0 ? 0 : 0.0125) + 0.0045;
    // (Clear of the shelf by what keeps it whole in every look. Three
    // runs of books of three heights, cut at other places on each
    // shelf; two whole sets of them.)
    for (final (look, set) in const [(0, 0), (2, 1)]) {
      final n = r + set * 3;
      final a = -0.16 + 0.05 * (n * 3 % 5), b = 0.13 + 0.05 * (n * 2 % 5);
      final hs = [
        for (var i = 0; i < 3; i++) 0.24 + 0.024 * ((n * 2 + i * 3) % 4),
      ];
      final pic = (n + set).isEven ? 'sc_spinesA' : 'sc_spinesB';
      books(-0.455, a, y, hs[0], pic, 0, {look});
      books(a, b, y, hs[1], pic, (a + 0.455) / 0.92, {look});
      // (A gap on two of them, a stack laid flat in one.)
      final end = n % 3 == 1 ? 0.34 : 0.455;
      books(b, end, y, hs[2], pic, (b + 0.455) / 0.92, {look});
    }
    // Scrolls, jars and a few books.
    const odd = {3};
    if (r.isEven) {
      final pic = r % 4 == 0 ? 'sc_spinesA' : 'sc_spinesB';
      books(-0.455, -0.1, y, 0.26, pic, 0.1, odd);
      for (final (i, x) in const [0.0, 0.14, 0.28, 0.41].indexed) {
        final c = [_teal.light, _pink.mid, _brass.mid, _teal.mid][(i + r) % 4];
        final h = 0.13 + 0.03 * ((i + r) % 3), z = front - 0.13;
        s.rod(
          Vector3(x, y, z),
          Vector3(x, y + h, z),
          0.05,
          c,
          seg: 8,
          looks: odd,
        );
        s.rod(
          Vector3(x, y + h, z),
          Vector3(x, y + h + 0.03, z),
          0.032,
          _oak.dark,
          seg: 8,
          looks: odd,
        );
      }
    } else {
      // (Scrolls lying in a heap, their ends out.)
      for (final (x, up) in const [
        (-0.38, 0),
        (-0.28, 0),
        (-0.18, 0),
        (-0.33, 1),
        (-0.23, 1),
        (-0.28, 2),
      ]) {
        final at = y + 0.05 + up * 0.0867;
        s.rod(
          Vector3(x, at, front - 0.32),
          Vector3(x, at, front - 0.05),
          0.047,
          up.isEven ? _page : _pageDark,
          seg: 8,
          looks: odd,
        );
      }
      books(0.0, 0.455, y, 0.24, 'sc_spinesB', 0.4, odd);
    }
  }
}

/// The rolling ladder: two rails leaning from the wheels up to the
/// hooks over the bookcases' rail, with flat rungs.
const _ladderFoot = 0.36, _ladderTop = -0.45, _ladderHigh = 2.3;
const _rungs = 7;

void _ladder(ShapeKit k) {
  final s = _S(k);
  const y0 = 0.15;
  final run = _ladderTop - _ladderFoot, rise = _ladderHigh - y0;
  final long = math.sqrt(run * run + rise * rise);
  final lean = math.atan2(run, rise);
  double zAt(double y) => _ladderFoot + run * (y - y0) / rise;
  for (final e in const [-1.0, 1.0]) {
    final x = e * 0.2;
    // (In lengths, one to a rung.)
    for (var i = 0; i < 8; i++) {
      final t = (i + 0.5) / 8;
      s.box(
        0.04,
        long / 8,
        0.07,
        _oak.mid,
        x,
        y0 + rise * t,
        _ladderFoot + run * t,
        tex: _woodTex,
        turnX: lean,
      );
    }
    // (Wheels, their forks, and the hooks over the rail.)
    s.rod(
      Vector3(x - 0.018, 0.065, _ladderFoot + 0.02),
      Vector3(x + 0.018, 0.065, _ladderFoot + 0.02),
      0.065,
      _rubber,
      seg: 10,
    );
    for (final q in const [-0.0275, 0.0275]) {
      s.box(0.01, 0.16, 0.045, _brass.dark, x + q, 0.125, _ladderFoot + 0.01);
    }
    // (On the rails' outer sides, over the bookcase's rail: down behind
    // it is the bookcase, so they only lap its top.)
    const z = 0.225 - 0.75;
    s.box(0.026, 0.02, 0.17, _brass.mid, e * 0.235, _railY + 0.026, z + 0.07);
    s.box(
      0.026,
      0.0455,
      0.016,
      _brass.mid,
      e * 0.235,
      _railY - 0.0065,
      z + 0.026,
    );
  }
  for (var i = 0; i < _rungs; i++) {
    final y = 0.36 + i * 0.28;
    s.wood(0.36, 0.028, 0.1, i.isEven ? _oak.light : _oak.dark, 0, y, zAt(y));
  }
  // (A brass rod to hold across its top.)
  s.box(0.36, 0.03, 0.03, _brass.mid, 0, 2.24, zAt(2.24));
}

// ------------------------------------------------------ framed pictures

/// A picture [w] x [h] whose middle is [y] up, in a frame [f] wide: a
/// thick outer moulding and a thin inner one in brass.
void _frame(
  _S s,
  List<String> pics,
  double w,
  double h,
  double y,
  double f,
  _Tones t, {
  bool studs = false,
}) {
  const z = 0.012;
  final inner = 0.018, ow = w + 2 * inner, oh = h + 2 * inner;
  s.box(w, h, 0.012, _plum.dark, 0, y, z + 0.006);
  s.picture(pics, w, h, 0, y, z + 0.016);
  for (final e in const [-1.0, 1.0]) {
    s.box(ow, inner, 0.024, _brass.mid, 0, y + e * (h + inner) / 2, z + 0.012);
    s.box(inner, h, 0.024, _brass.light, e * (w + inner) / 2, y, z + 0.012);
    s.wood(
      ow + 2 * f,
      f,
      0.04,
      e > 0 ? t.light : t.dark,
      0,
      y + e * (oh + f) / 2,
      z + 0.02,
    );
    s.wood(f, oh, 0.04, t.mid, e * (ow + f) / 2, y, z + 0.02);
  }
  if (!studs) return;
  for (final ex in const [-1.0, 1.0]) {
    for (final ey in const [-1.0, 1.0]) {
      s.box(
        f * 0.75,
        f * 0.75,
        0.014,
        _brass.mid,
        ex * (ow + f) / 2,
        y + ey * (oh + f) / 2,
        z + 0.047,
      );
    }
  }
}

List<String> _pics(String set) => [for (var i = 0; i < 4; i++) 'sc_$set$i'];

void _frameRound(ShapeKit k) {
  final s = _S(k);
  const y = 1.55, r = 0.24, r1 = 0.262, r2 = 0.33, z = 0.012, n = 16;
  (double, double) at(double r, int i) {
    final a = 2 * math.pi * (i + 0.5) / n;
    return (r * math.sin(a), r * math.cos(a));
  }

  final pic = MeshBuilder();
  final o = pic.vertex(0, y, z + 0.016, 0, 0, 1, 0.5, 0.5);
  for (var i = 0; i < n; i++) {
    final (px, py) = at(r, i);
    pic.vertex(
      px,
      y + py,
      z + 0.016,
      0,
      0,
      1,
      0.5 + px / r / 2,
      0.5 - py / r / 2,
    );
  }
  for (var i = 0; i < n; i++) {
    pic.triangle(o, o + 1 + (i + 1) % n, o + 1 + i);
  }
  s.mesh(pic.build(), _white, pictures: _pics('round'));
  // (Two rings: a thin brass one, a fat wooden one; front, in and out.)
  void ring(
    double a,
    double b,
    double high,
    int Function(int i) c,
    String? tex,
  ) {
    for (var i = 0; i < n; i++) {
      final m = MeshBuilder();
      final (ax, ay) = at(a, i);
      final (bx, by) = at(a, i + 1);
      final (cx, cy) = at(b, i);
      final (dx, dy) = at(b, i + 1);
      final mid = 2 * math.pi * (i + 1) / n;
      final sx = math.sin(mid), sy = math.cos(mid);
      // Four corners round a face looking along ([nx], [ny], [nz]).
      void quad(List<List<double>> p, double nx, double ny, double nz) {
        final v = [
          for (final (j, q) in p.indexed)
            m.vertex(
              q[0],
              y + q[1],
              z + q[2],
              nx,
              ny,
              nz,
              j == 1 || j == 2 ? 0.2 : 0,
              j > 1 ? 0.1 : 0,
            ),
        ];
        m.triangle(v[0], v[1], v[2]);
        m.triangle(v[0], v[2], v[3]);
      }

      final a0 = [ax, ay, high], a1 = [bx, by, high];
      final b0 = [cx, cy, high], b1 = [dx, dy, high];
      quad([a0, a1, b1, b0], 0, 0, 1);
      quad(
        [
          b0,
          b1,
          [dx, dy, 0],
          [cx, cy, 0],
        ],
        sx,
        sy,
        0,
      );
      quad(
        [
          a0,
          a1,
          [bx, by, 0],
          [ax, ay, 0],
        ],
        -sx,
        -sy,
        0,
      );
      s.mesh(_facing(m.build()), c(i), tex: tex);
    }
  }

  ring(r, r1, 0.024, (i) => i.isEven ? _brass.mid : _brass.light, null);
  ring(r1, r2, 0.04, (i) => i < 4 || i > 11 ? _oak.light : _oak.mid, _woodTex);
}

/// [m] with every triangle wound to agree with its normals.
Mesh _facing(Mesh m) {
  final p = m.positions, n = m.normals, t = m.indices;
  Vector3 v(List<double> l, int i) =>
      Vector3(l[i * 3], l[i * 3 + 1], l[i * 3 + 2]);
  for (var i = 0; i < t.length; i += 3) {
    final a = v(p, t[i]);
    final cross = (v(p, t[i + 1]) - a).cross(v(p, t[i + 2]) - a);
    if (cross.dot(v(n, t[i])) < 0) {
      final x = t[i + 1];
      t[i + 1] = t[i + 2];
      t[i + 2] = x;
    }
  }
  return m;
}

// --------------------------------------------------------- spell rings

const _ringLine = 0xFF48E4DC, _ringSign = 0xFFFF78C0, _ringHeart = 0xFFFFD84C;

/// The rings' middles after the first ('Star').
const _ringLooks = ['Sun and moon', 'Bolts'];

/// The signs round each look's ring: our own runes.
const _ringSigns = [
  'SPARKLEANDSMOKED',
  'ROUNDANDROUNDWEG',
  'MOONLIGHTANDSUNS',
  'THUNDERONTHEROOF',
];

/// A spell ring [across] metres wide, flat on the floor: two lines with
/// runes between them and one of four signs in the middle, all of it the
/// part that glows.
void _spellRing(ShapeKit k, double across) {
  final s = _S(k);
  final r = across / 2 - 0.03, line = (across * 0.018).clamp(0.032, 0.07);
  const y = 0.008;
  final meshes = <(int, int?), MeshBuilder>{};
  // A flat face up through [p], in [c], in every look or only [look].
  void face(List<(double, double)> p, int c, [int? look]) {
    final m = meshes[(c, look)] ??= MeshBuilder();
    var area = 0.0;
    for (var i = 0; i < p.length; i++) {
      final (x0, z0) = p[i];
      final (x1, z1) = p[(i + 1) % p.length];
      area += z0 * x1 - x0 * z1;
    }
    final o = area < 0 ? p.reversed.toList() : p;
    final at = [for (final (x, z) in o) m.vertex(x, y, z, 0, 1, 0, 0, 0)];
    for (var i = 1; i + 1 < at.length; i++) {
      m.triangle(at[0], at[i], at[i + 1]);
    }
  }

  (double, double) at(double r, double turn) =>
      (r * math.sin(turn * 2 * math.pi), r * math.cos(turn * 2 * math.pi));
  final seg = (across * 8).round().clamp(24, 48);
  void ring(
    double a,
    double b,
    int c, {
    int? look,
    double from = 0,
    double to = 1,
  }) {
    final n = math.max(2, (seg * (to - from)).round());
    for (var i = 0; i < n; i++) {
      final t0 = from + (to - from) * i / n,
          t1 = from + (to - from) * (i + 1) / n;
      face([at(a, t0), at(b, t0), at(b, t1), at(a, t1)], c, look);
    }
  }

  ring(r - line, r, _ringLine);
  ring(r * 0.72 - line * 0.7, r * 0.72, _ringLine);

  // The runes, each a glyph of the Runes font drawn dot by dot (its dots
  // in a row are one face), their feet to the middle.
  final font = buildRunesFont();
  final room = r * 0.28 - line, high = room * 0.68;
  final dot = high / 9, base = r * 0.72 + room * 0.17;
  for (var look = 0; look < _ringSigns.length; look++) {
    final signs = _ringSigns[look];
    for (var i = 0; i < signs.length; i++) {
      final turn = i / signs.length;
      final g = font.glyphs[signs.codeUnitAt(i)]!;
      for (var gy = 0; gy < g.height; gy++) {
        var gx = 0;
        while (gx < g.width) {
          if (!g.ink(gx, gy)) {
            gx++;
            continue;
          }
          var end = gx;
          while (end < g.width && g.ink(end, gy)) {
            end++;
          }
          final x0 = (gx - g.width / 2) * dot, x1 = (end - g.width / 2) * dot;
          final z0 = base + high - gy * dot, z1 = z0 - dot;
          final a = turn * 2 * math.pi, c = math.cos(a), n = math.sin(a);
          (double, double) p(double x, double z) =>
              (x * c + z * n, z * c - x * n);
          face([p(x0, z0), p(x1, z0), p(x1, z1), p(x0, z1)], _ringSign, look);
          gx = end;
        }
      }
    }
  }

  final m = r * 0.72 - line * 0.7;
  // 0, the star: one line in and out of eight points, a ring and a dot.
  for (var i = 0; i < 16; i++) {
    double rad(int j) => m * (j.isOdd ? 0.42 : (j % 4 == 0 ? 0.96 : 0.76));
    final w = line * 0.9;
    double thin(int j) => j.isOdd ? w : w * 2.2;
    final a = i / 16, b = (i + 1) / 16;
    face(
      [
        at(rad(i), a),
        at(rad(i + 1), b),
        at(rad(i + 1) - thin(i + 1), b),
        at(rad(i) - thin(i), a),
      ],
      _ringHeart,
      0,
    );
  }
  ring(m * 0.24 - line * 0.7, m * 0.24, _ringLine, look: 0);
  ring(0.0001, m * 0.1, _ringSign, look: 0);
  // 1, the record: grooves with gaps, a label and its hole.
  for (final (i, q) in const [0.92, 0.8, 0.68, 0.56].indexed) {
    for (final h in const [0.0, 0.5]) {
      ring(
        m * q - line * 0.6,
        m * q,
        i.isEven ? _ringLine : _ringHeart,
        look: 1,
        from: h + i * 0.07,
        to: h + i * 0.07 + 0.4,
      );
    }
  }
  ring(m * 0.12, m * 0.38, _ringHeart, look: 1);
  ring(m * 0.05, m * 0.09, _ringSign, look: 1);
  // 2, the sun round a moon.
  ring(m * 0.56 - line * 0.7, m * 0.56, _ringHeart, look: 2);
  for (var i = 0; i < 12; i++) {
    face(
      [
        at(m * (i.isEven ? 0.96 : 0.82), i / 12),
        at(m * 0.62, i / 12 - 0.022),
        at(m * 0.62, i / 12 + 0.022),
      ],
      _ringHeart,
      2,
    );
  }
  for (var i = 0; i < 10; i++) {
    // (Between a circle's edge and a smaller one's, set to one side.)
    (double, double) out(int j) => at(m * 0.42, 0.08 + 0.84 * j / 10);
    (double, double) inn(int j) {
      final (x, z) = at(m * 0.31, 0.08 + 0.84 * j / 10);
      return (x, z + m * 0.16);
    }

    face([out(i), out(i + 1), inn(i + 1), inn(i)], _ringLine, 2);
  }
  // 3, four bolts from a square.
  for (var i = 0; i < 4; i++) {
    final a = i * math.pi / 2, c = math.cos(a), n = math.sin(a);
    (double, double) p(double x, double z) =>
        (m * (x * c + z * n), m * (z * c - x * n));
    face(
      [p(-0.1, 0.3), p(0.08, 0.3), p(0.16, 0.6), p(-0.02, 0.6)],
      _ringHeart,
      3,
    );
    face([p(0.16, 0.6), p(-0.12, 0.6), p(-0.02, 0.96)], _ringHeart, 3);
    final o = a + math.pi / 4, oc = math.cos(o), on = math.sin(o);
    (double, double) q(double x, double z) =>
        (m * (x * oc + z * on), m * (z * oc - x * on));
    face([q(0, 0.9), q(0.07, 0.8), q(0, 0.7), q(-0.07, 0.8)], _ringSign, 3);
  }
  face(
    [
      for (final a in const [0.125, 0.375, 0.625, 0.875]) at(m * 0.24, a),
    ],
    _ringLine,
    3,
  );

  for (final MapEntry(key: (c, look), value: b) in meshes.entries) {
    s.mesh(b.build(), c, g: 'glow', looks: look == null ? null : {look});
  }
}

RoomObjectType _ringType(String id, String size, double across) {
  final cells = (across * 2).round();
  return RoomObjectType(
    id,
    'Spell ring, $size',
    'School',
    cells,
    cells,
    0.01,
    (k) => _spellRing(k, across),
    cover: true,
    tags: RoomTags(
      light: LightTag(0, 0.5, 0, colour: 0xFF78F0E8, range: across / 2 + 1.5),
      stateList: const ['off', 'on'],
      swap: 'Record',
      looks: _ringLooks,
      effects: [EffectTag.ring(across)],
    ),
  );
}

// ----------------------------------------------------------- cauldron

const _Tones _iron = (light: 0xFF8088A0, mid: 0xFF5C6480, dark: 0xFF3C425C);

/// The brews: each look's own (look 1 is empty), its surface and its
/// bubbles.
const _brews = <int, (int, int)>{
  0: (0xFF6CD848, 0xFFC8FF80),
  2: (0xFFF060B0, 0xFFFFB8E0),
  3: (0xFFF8B030, 0xFFFFE890),
};

/// A shape turned round the middle: [rings] of (radius, height) from its
/// foot up its outside, [seg] sides.
Mesh _turned(List<(double, double)> rings, int seg, {double u = 1}) {
  final m = MeshBuilder();
  for (var j = 0; j + 1 < rings.length; j++) {
    final (r0, y0) = rings[j];
    final (r1, y1) = rings[j + 1];
    final l = math.sqrt((r1 - r0) * (r1 - r0) + (y1 - y0) * (y1 - y0));
    final out = (y1 - y0) / l, up = -(r1 - r0) / l;
    for (var i = 0; i < seg; i++) {
      final v = [
        for (final (r, y, k) in [
          (r0, y0, i),
          (r0, y0, i + 1),
          (r1, y1, i + 1),
          (r1, y1, i),
        ])
          () {
            final a = k / seg * 2 * math.pi;
            final s = math.sin(a), c = math.cos(a);
            return m.vertex(
              r * s,
              y,
              r * c,
              s * out,
              up,
              c * out,
              k / seg * u,
              y,
            );
          }(),
      ];
      if (r0 > 1e-6) m.triangle(v[0], v[1], v[2]);
      if (r1 > 1e-6) m.triangle(v[0], v[2], v[3]);
    }
  }
  return _facing(m.build());
}

/// A round iron pot on three feet, [up] off the floor by them: empty, or
/// with one of three brews that bubble while it is on.
void _cauldron(ShapeKit k, double up) {
  final s = _S(k);
  void ring(List<(double, double)> r, int c, {String? tex}) => s.mesh(
    _turned([for (final (a, y) in r) (a, y + up)], 12, u: 4),
    c,
    tex: tex,
  );
  // Its outside, a painted band round its belly, its lip and its inside.
  ring([(0, 0.13), (0.2, 0.15)], _iron.dark, tex: _paintTex);
  ring([(0.2, 0.15), (0.34, 0.26), (0.39, 0.4)], _iron.dark, tex: _paintTex);
  ring([(0.39, 0.4), (0.385, 0.5)], _teal.mid, tex: _paintTex);
  ring([(0.385, 0.5), (0.35, 0.6), (0.32, 0.66)], _iron.mid, tex: _paintTex);
  ring([(0.32, 0.66), (0.38, 0.7), (0.38, 0.74)], _iron.light, tex: _paintTex);
  ring([(0.38, 0.74), (0.3, 0.74)], _iron.light, tex: _paintTex);
  ring([(0.3, 0.74), (0.29, 0.66)], _iron.dark, tex: _paintTex);
  // (Empty: the rest of its inside, down to the bottom.)
  s.mesh(
    _turned([
      (0.29, 0.66 + up),
      (0.31, 0.5 + up),
      (0.2, 0.24 + up),
      (0, 0.2 + up),
    ], 12),
    _iron.dark,
    looks: const {1},
  );
  // Brass studs on the band, and a ring to lift it by at each side.
  for (var i = 0; i < 6; i++) {
    final a = (i + 0.25) / 6 * 2 * math.pi;
    final at = Vector3(math.sin(a), 0, math.cos(a));
    s.rod(
      at * 0.3765 + Vector3(0, 0.45 + up, 0),
      at * 0.4 + Vector3(0, 0.45 + up, 0),
      0.028,
      _brass.mid,
    );
  }
  for (final e in const [-1.0, 1.0]) {
    s.box(0.05, 0.03, 0.05, _brass.dark, e * 0.4, 0.6 + up, 0);
    s.box(0.025, 0.11, 0.02, _brass.mid, e * 0.4375, 0.56 + up, -0.06);
    s.box(0.025, 0.11, 0.02, _brass.mid, e * 0.4375, 0.56 + up, 0.06);
    s.box(0.025, 0.02, 0.14, _brass.mid, e * 0.4375, 0.495 + up, 0);
    s.box(0.025, 0.02, 0.14, _brass.mid, e * 0.4375, 0.625 + up, 0);
  }
  // Three feet, out from under it.
  for (var i = 0; i < 3; i++) {
    final a = i / 3 * 2 * math.pi;
    final at = Vector3(math.sin(a), 0, math.cos(a));
    s.rod(
      at * 0.36 + Vector3(0, 0.03, 0),
      at * 0.27 + Vector3(0, 0.19 + up, 0),
      0.034,
      _iron.mid,
    );
    s.rod(at * 0.36, at * 0.36 + Vector3(0, 0.03, 0), 0.05, _iron.light);
  }
  for (final MapEntry(key: look, value: (brew, bubble)) in _brews.entries) {
    s.mesh(
      _turned([(0.294, 0.71 + up), (0, 0.71 + up)], 12),
      brew,
      looks: {look},
    );
    for (final (x, z, r) in const [
      (-0.12, 0.08, 0.055),
      (0.09, -0.11, 0.045),
      (0.13, 0.1, 0.035),
      (-0.06, -0.15, 0.03),
      (0.0, 0.19, 0.025),
    ]) {
      k.parts.add(
        ShapePart(
          'body',
          _turned([(r, 0), (r * 0.7, r * 0.6), (0, r * 0.85)], 6),
          bubble,
          Matrix4.translation(Vector3(x, 0.713 + up, z)),
          inLooks: {look},
          inStates: const {'on'},
        ),
      );
    }
  }
}

/// The cauldron on long feet over a fire of logs, that burns while it is
/// on.
void _cauldronFire(ShapeKit k) {
  _cauldron(k, 0.4);
  final s = _S(k);
  for (var i = 0; i < 3; i++) {
    final a = (i + 0.5) / 3 * 2 * math.pi;
    final at = Vector3(math.sin(a), 0, math.cos(a));
    s.rod(
      at * 0.44 + Vector3(0, 0.045, 0),
      at * 0.23 + Vector3(0, 0.055, 0),
      0.045,
      i == 1 ? _oak.dark : _oak.mid,
    );
  }
  for (final (x, z, r, h, c) in const [
    (0.0, 0.0, 0.08, 0.36, 0xFFFFD850),
    (-0.13, 0.05, 0.05, 0.26, 0xFFFF9838),
    (0.12, 0.07, 0.05, 0.22, 0xFFFF8030),
    (0.03, -0.14, 0.05, 0.27, 0xFFFF9838),
    (-0.09, -0.11, 0.035, 0.18, 0xFFFF6C30),
    (0.02, 0.14, 0.035, 0.17, 0xFFFF6C30),
  ]) {
    k.parts.add(
      ShapePart(
        'glow',
        _turned([(r * 0.7, 0), (r, h * 0.3), (r * 0.45, h * 0.7), (0, h)], 6),
        c,
        Matrix4.translation(Vector3(x, 0.02, z)),
        lit: true,
        inStates: const {'on'},
      ),
    );
  }
}

/// Bubbles in each brew's colour, and steam, [y] up.
List<EffectTag> _brewing(double y) => [
  for (final (look, tint) in const [
    (0, null),
    (2, 0xFFFF6EFF),
    (3, 0xFFFFAA50),
  ])
    EffectTag(
      'poison_bubbles',
      [((0, y, 0), 0)],
      scale: 0.8,
      tint: tint,
      inLooks: {look},
    ),
  EffectTag(
    'food_steam',
    [((0, y, 0), 0)],
    scale: 1.5,
    inLooks: const {0, 2, 3},
  ),
];

const _brewLooks = ['Pink brew', 'Gold brew'];

// ----------------------------------------------------------- the lists

/// The school's things.
final schoolObjects = <RoomObjectType>[
  RoomObjectType(
    'scBoardWall',
    'Blackboard',
    'School',
    5,
    1,
    2.12,
    _boardWall,
    mount: RoomMount.wall,
    tags: const RoomTags(swap: 'Chalk drawings', looks: _boardLooks),
  ),
  RoomObjectType(
    'scBoardStand',
    'Blackboard on a frame',
    'School',
    4,
    2,
    1.93,
    _boardStand,
    tags: const RoomTags(swap: 'Chalk drawings', looks: _boardLooks),
  ),
  RoomObjectType(
    'scLectern',
    'Lectern',
    'School',
    2,
    1,
    1.21,
    _lectern,
    tags: const RoomTags(swap: 'Open book'),
  ),
  RoomObjectType(
    'scTeacherDesk',
    "Teacher's desk",
    'School',
    4,
    2,
    0.784,
    _teacherDesk,
    tags: const RoomTags(surfaceTop: 0.784, container: 'drawer'),
  ),
  RoomObjectType(
    'scPupilDesk',
    "Pupil's desk and seat",
    'School',
    2,
    2,
    0.81,
    (k) => _pupilDesk(k, 0.72, const [0]),
    tags: const RoomTags(surfaceTop: 0.74, seats: [SeatSpot(0, 0.445, -0.22)]),
  ),
  RoomObjectType(
    'scPupilDesk2',
    "Pupils' desk and bench for two",
    'School',
    3,
    2,
    0.81,
    (k) => _pupilDesk(k, 1.36, const [-0.33, 0.33]),
    tags: const RoomTags(
      surfaceTop: 0.74,
      seats: [SeatSpot(-0.33, 0.445, -0.22), SeatSpot(0.33, 0.445, -0.22)],
    ),
  ),
  RoomObjectType(
    'scBookcase',
    'Library bookcase',
    'School',
    2,
    1,
    2.4,
    _bookcase,
    tags: const RoomTags(
      swap: 'Empty',
      looks: ['Other books', 'Scrolls, jars and books'],
    ),
  ),
  RoomObjectType(
    'scLadder',
    'Rolling library ladder',
    'School',
    1,
    2,
    2.35,
    _ladder,
    tags: const RoomTags(
      ladder: LadderTag(
        foot: (0, 0, _ladderFoot),
        top: (0, _ladderHigh, _ladderTop),
        first: 0.36,
        step: 0.28,
        rungs: _rungs,
        rolls: 'x',
      ),
    ),
  ),
  RoomObjectType(
    'scFrameSquare',
    'Framed picture, small',
    'School',
    1,
    1,
    1.8,
    (k) => _frame(_S(k), _pics('square'), 0.34, 0.34, 1.57, 0.045, _plum),
    mount: RoomMount.wall,
    tags: const RoomTags(swap: 'Jewel', looks: ['Orb', 'Mushroom']),
  ),
  RoomObjectType(
    'scFrameTall',
    'Framed portrait',
    'School',
    2,
    1,
    2.1,
    (k) =>
        _frame(_S(k), _pics('tall'), 0.54, 0.72, 1.6, 0.08, _plum, studs: true),
    mount: RoomMount.wall,
    tags: const RoomTags(swap: 'Pop star', looks: ['In pink', 'In black']),
  ),
  RoomObjectType(
    'scFrameWide',
    'Framed landscape',
    'School',
    3,
    1,
    2.1,
    (k) =>
        _frame(_S(k), _pics('wide'), 1.12, 0.63, 1.6, 0.07, _oak, studs: true),
    mount: RoomMount.wall,
    tags: const RoomTags(
      swap: 'Hills at dusk',
      looks: ['Snowy peaks', 'Red canyon'],
    ),
  ),
  RoomObjectType(
    'scFrameRound',
    'Framed picture, round',
    'School',
    2,
    1,
    1.9,
    _frameRound,
    mount: RoomMount.wall,
    tags: const RoomTags(swap: 'Bat', looks: ['Slime', 'Walking mushroom']),
  ),
  RoomObjectType(
    'scCauldron',
    'Cauldron',
    'School',
    2,
    2,
    0.76,
    (k) => _cauldron(k, 0),
    tags: RoomTags(
      stateList: const ['on', 'off'],
      swap: 'Empty',
      looks: _brewLooks,
      effects: _brewing(0.71),
    ),
  ),
  RoomObjectType(
    'scCauldronFire',
    'Cauldron over a fire',
    'School',
    2,
    2,
    1.16,
    _cauldronFire,
    tags: RoomTags(
      light: const LightTag(0, 0.25, 0, colour: 0xFFFFB060, range: 5),
      stateList: const ['off', 'on'],
      swap: 'Empty',
      looks: _brewLooks,
      effects: _brewing(1.11),
    ),
  ),
  _ringType('scRingS', '1.5 m', 1.5),
  _ringType('scRingM', '2.5 m', 2.5),
  _ringType('scRingL', '4 m', 4),
  _ringType('scRingXL', '6 m', 6),
];

List<int> _all(_Tones t) => [t.mid, t.light, t.dark];

/// Their colour slots: `body` the wood they are mostly made of (a ring's
/// lines), `trim` what is painted or darker, `accent` a second colour
/// (books, a cover, a ring's signs), `metal` the brass (a ring's middle).
final schoolSlots = <String, List<ColourSlot>>{
  'scBoardWall': [
    ColourSlot('body', _all(_oak)),
    ColourSlot('trim', [_plum.mid]),
    ColourSlot('metal', [_brass.mid]),
  ],
  'scBoardStand': [
    ColourSlot('body', _all(_oak)),
    ColourSlot('trim', _all(_plum)),
    ColourSlot('metal', [_brass.mid, _brass.light]),
  ],
  'scLectern': [
    ColourSlot('body', _all(_oak)),
    ColourSlot('trim', [_teal.mid]),
    ColourSlot('accent', [_pink.dark]),
    ColourSlot('metal', [_brass.mid, _brass.light]),
  ],
  'scTeacherDesk': [
    ColourSlot('body', _all(_oak)),
    ColourSlot('trim', [_teal.mid, _teal.dark]),
    ColourSlot('metal', [_brass.mid]),
  ],
  for (final id in const ['scPupilDesk', 'scPupilDesk2'])
    id: [
      ColourSlot('body', _all(_oak)),
      ColourSlot('trim', [_teal.mid, _teal.dark]),
      ColourSlot('accent', [_pink.mid]),
      ColourSlot('metal', [_brass.mid, _brass.light]),
    ],
  'scBookcase': [
    ColourSlot('body', _all(_oak)),
    ColourSlot('trim', [_teal.dark, _teal.mid, _teal.light]),
    ColourSlot('accent', [_pink.mid]),
    ColourSlot('metal', [_brass.mid, _brass.dark]),
  ],
  'scLadder': [
    ColourSlot('body', _all(_oak)),
    ColourSlot('metal', [_brass.mid, _brass.dark]),
  ],
  for (final id in const ['scFrameSquare', 'scFrameTall'])
    id: [
      ColourSlot('body', _all(_plum)),
      ColourSlot('metal', [_brass.mid, _brass.light]),
    ],
  'scFrameWide': [
    ColourSlot('body', _all(_oak)),
    ColourSlot('metal', [_brass.mid, _brass.light]),
  ],
  'scFrameRound': [
    ColourSlot('body', [_oak.mid, _oak.light]),
    ColourSlot('metal', [_brass.mid, _brass.light]),
  ],
  for (final id in const ['scCauldron', 'scCauldronFire'])
    id: [
      ColourSlot('body', _all(_iron)),
      ColourSlot('trim', [_teal.mid]),
      ColourSlot('metal', _all(_brass)),
    ],
  for (final id in const ['scRingS', 'scRingM', 'scRingL', 'scRingXL'])
    id: const [
      ColourSlot('body', [_ringLine], glows: true),
      ColourSlot('accent', [_ringSign], glows: true),
      ColourSlot('metal', [_ringHeart], glows: true),
    ],
};

RoomColourway _way(
  String id,
  String label,
  int body, {
  int? trim,
  int? accent,
  int? metal,
}) => RoomColourway(
  id,
  label,
  colours: {'body': body, 'trim': ?trim, 'accent': ?accent, 'metal': ?metal},
);

final _woodWays = [
  _way(
    'grape',
    'Grape, lime and chrome',
    0xFF7C50B4,
    trim: 0xFF94CC3C,
    accent: 0xFFFF9C3C,
    metal: 0xFFC8D0E0,
  ),
  _way(
    'cherry',
    'Cherry wood, aqua and gold',
    0xFF9C3C40,
    trim: 0xFF38B8D0,
    accent: 0xFFF8D048,
    metal: 0xFFF8C848,
  ),
  _way(
    'mint',
    'Mint, tangerine and copper',
    0xFF5CBC9C,
    trim: 0xFFF08038,
    accent: 0xFF6C5CC8,
    metal: 0xFFD87848,
  ),
  _way(
    'midnight',
    'Midnight, bubblegum and brass',
    0xFF44487C,
    trim: 0xFFE86CA8,
    accent: 0xFF50D8D0,
    metal: 0xFFF0B440,
  ),
];

final _ringWays = [
  _way('ember', 'Ember', 0xFFFF7038, accent: 0xFFFFC840, metal: 0xFFFF4878),
  _way('slime', 'Slime', 0xFFA0F040, accent: 0xFF40E0B0, metal: 0xFFF0F060),
  _way('violet', 'Violet', 0xFFA878FF, accent: 0xFF60C8FF, metal: 0xFFFF80E0),
  _way('chalk', 'Chalk', 0xFFF0F0E8, accent: 0xFFA8D8F8, metal: 0xFFF8B8D0),
];

/// Their colourways.
final schoolColourways = <String, List<RoomColourway>>{
  for (final id in schoolSlots.keys)
    id: id.startsWith('scRing') ? _ringWays : _woodWays,
};
