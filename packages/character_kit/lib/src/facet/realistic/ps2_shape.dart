// The non-anime characters as a console of the early 2000s built them:
// one low-poly skin, dressed. The clothes ARE the skin (a hoodie's hem,
// a jeans leg's stack over the shoe, a crop top's edge are corners of
// the one mesh, so nothing worn can cut through anything), the hands
// are mittens (one simple shape, no fingers), and every detail is painted in
// one small picture (`ps2_paint.dart`).
//
// It is made from the same figures as the detailed bodies
// (`body_figure.dart`: the same proportions, the same skeleton, bound
// with the arms in the same A), sampled coarsely, so every move plays
// and the body sliders reshape it by the very same rule (`RFit`).
import 'dart:math' as math;

import '../body.dart' show swordSlant;
import '../design.dart' show BodyTweaks;
import '../mesh.dart' show FJ;
import '../parts.dart' show PartSlot;
import '../spec.dart';
import 'body_figure.dart';
import 'body_shape.dart';
import 'body_spec.dart';
import 'ps2_reach.dart';
import 'low_panels.dart';
import 'low_shoe_panels.dart';
import 'low_top_panels.dart';
import 'low_parts.dart';
import 'low_skirt.dart' show LowSkirt, LowSkirtBody;
import 'ps2_paint.dart' show LowTopPaint;

part 'ps2_beard.dart';
part 'ps2_block_hands.dart';
part 'ps2_garments.dart';
part 'ps2_bags.dart';
part 'ps2_belts.dart';
part 'ps2_tied.dart';
part 'ps2_gear.dart';
part 'ps2_glasses.dart';
part 'ps2_hair.dart';
part 'ps2_hair_pieces.dart';
part 'ps2_hat_pieces.dart';
part 'ps2_hands.dart';
part 'ps2_block_hair.dart';
part 'ps2_plain_hair.dart';
part 'ps2_scarf.dart';
part 'ps2_shoes.dart';
part 'ps2_tailored.dart';
part 'ps2_tops.dart';
part 'ps2_trousers.dart';

/// A piece of the picture (texels of a [PAtlas.size] picture).
class PRect {
  const PRect(this.x, this.y, this.w, this.h, [this.pad = 2]);
  final double x, y, w, h;

  /// How far inside its edges the figure's corners are: what is past
  /// them is the edge painted on, so nothing of the piece beside it shows
  /// where the skin is seen at a slant or from far off.
  final double pad;
}

/// Where the picture's pieces are.
abstract final class PAtlas {
  static const size = 512.0;
  static const trunk = PRect(0, 0, 256, 208, 5);
  static const head = PRect(256, 0, 256, 144);
  static const cap = PRect(256, 144, 256, 64);
  static const leg = PRect(0, 208, 160, 304);
  static const arm = PRect(160, 208, 112, 208);
  static const shoe = PRect(272, 208, 128, 112);
  static const neck = PRect(400, 208, 112, 56, 8);
  static const ear = PRect(448, 320, 64, 64);
  static const band = PRect(400, 272, 64, 16);
  static const hand = PRect(160, 416, 64, 96);
  static const pony = PRect(224, 464, 48, 48);
  static const watch = PRect(400, 288, 112, 32);
  static const fist = PRect(272, 320, 128, 112);
  static const thumb = PRect(400, 320, 48, 64);
  static const palm = PRect(400, 384, 112, 112);
  static const fingers = PRect(272, 432, 128, 80);
  static const heel = PRect(224, 416, 48, 48);
}

/// A grid of corners, [rows] by [cols]: a tube (or a tube closed to a
/// point at an end), laid out straight in its piece of the picture.
class PSheet {
  PSheet(
    this.name,
    this.rect,
    this.rows,
    this.cols,
    this.ids,
    this.us,
    this.vs, {
    required this.colP,
    required this.rowP,
    this.twin = false,
  });

  /// What it is: 'trunk', 'leg', 'arm', 'hand', 'shoe', 'neck',
  /// 'head', 'cap', 'pony', 'band'.
  final String name;
  final PRect rect;
  final int rows, cols;

  /// Its corners' numbers, row by row.
  final List<int> ids;

  /// Each column's place across its piece and each row's down it (0-1).
  final List<double> us, vs;

  /// What a column and a row are on the figure (a column: degrees round;
  /// a row: its height, or how far along a limb), for the painter.
  final List<double> colP, rowP;

  /// The right side's copy of a left piece (it shares the picture).
  final bool twin;

  /// Squares left out (where an arm leaves the trunk).
  bool Function(int i, int j)? hole;

  /// What is drawn of its triangles (numbers into [ids], three a triangle)
  /// where some are out of sight or lie in one plane; each corner keeps the
  /// normal that all of them give it.
  List<int> Function(List<int> tris)? thin;

  /// Rows the triangles run straight past, from the row over each to the
  /// one under it: they are out of sight under a skirt.
  Set<int> joined = const {};

  /// The inner side of another sheet: wound the other way.
  bool flip = false;

  /// A flat piece, seen from above (1) or from under (-1); 0: a tube,
  /// seen from outside; 2: seen from in front.
  int face = 0;

  /// Wound as it was built (its rows and columns say which way it faces).
  bool built = false;

  /// Each corner's own place in the picture (0-1), where its columns and
  /// rows are not laid out evenly.
  List<(double, double)>? uv;

  /// The corner it faces away from (else each row's own middle).
  int? mid;

  /// Its corners are in the order that faces out already: never turned.
  bool wound = false;

  int at(int i, int j) => ids[i * cols + j];
}

double _lerp(double a, double b, double t) => a + (b - a) * t;

V3 _add(V3 a, V3 b) => (a.$1 + b.$1, a.$2 + b.$2, a.$3 + b.$3);
V3 _sub(V3 a, V3 b) => (a.$1 - b.$1, a.$2 - b.$2, a.$3 - b.$3);
V3 _mul(V3 a, double k) => (a.$1 * k, a.$2 * k, a.$3 * k);
V3 _cross(V3 a, V3 b) => (
  a.$2 * b.$3 - a.$3 * b.$2,
  a.$3 * b.$1 - a.$1 * b.$3,
  a.$1 * b.$2 - a.$2 * b.$1,
);
double _dot(V3 a, V3 b) => a.$1 * b.$1 + a.$2 * b.$2 + a.$3 * b.$3;
double _len(V3 a) => math.sqrt(_dot(a, a));
V3 _unit(V3 a) {
  final l = _len(a);
  return l < 1e-12 ? (0, 1, 0) : (a.$1 / l, a.$2 / l, a.$3 / l);
}

/// A dressed figure as modelled (the same however its sliders stand):
/// made once for each body, outfit and head.
class Ps2Model {
  Ps2Model._(this.sex, this.wear, this.outfit, this.form, this._headOf) {
    _build();
  }

  static final _made = <(RealisticSex, String, int?), Ps2Model>{};

  /// The figure in [outfit], or in just what [wear] says it has on.
  static Ps2Model of(
    RealisticSex sex,
    ROutfit outfit, [
    int? head,
    LowWear? wear,
  ]) {
    final on = wear ?? LowWear.of(outfit, sex);
    final key = (sex, '${outfit.name} ${on.paintKey}', head);
    if (_made.length > 40) _made.clear();
    return _made[key] ??= Ps2Model._(
      sex,
      on,
      outfit,
      RForm.of(sex, head),
      head,
    );
  }

  final RealisticSex sex;

  /// What it has on, piece by piece: each says how it is cut
  /// (`low_parts.dart`).
  final LowWear wear;
  final ROutfit outfit;
  final RForm form;
  final int? _headOf;
  RFigure get f => form.f;

  final corners = <RCorner>[];
  final sheets = <PSheet>[];

  /// Every hand shape but the open one (which is the 'hand' sheets): its
  /// sheets, the left hand's then the right's (`ps2_hands.dart`).
  final handSheets = <String, List<PSheet>>{};

  /// The hair and the hat that are pieces of their own, each on a picture
  /// of its own ([HAtlas], `ps2_hair.dart`).
  final hairSheets = <PSheet>[], hatSheets = <PSheet>[];

  /// The beard that is a piece of its own ([BeardAtlas], `ps2_beard.dart`),
  /// and how long its front is from edge to end (metres).
  final beardSheets = <PSheet>[];
  double beardLong = 0;

  /// The columns of a block of hair ([LowBlock]), as its picture has them
  /// from left to right: degrees round the head, and whether its end
  /// there is on the hairline (in the head itself).
  final hairColumns = <(double, bool)>[];

  /// The glasses' frame and their lenses ([GAtlas], `ps2_glasses.dart`).
  final glassSheets = <PSheet>[], lensSheets = <PSheet>[];

  /// Jewellery and what else is worn over the clothes ([WAtlas],
  /// `ps2_gear.dart`), a list to each slot.
  final gear = <PartSlot, List<PSheet>>{};
  final gearSheets = <PSheet>[];
  List<PSheet> get allGear => [for (final g in gear.values) ...g];

  /// The pictures [gear] is on, each with the slots that share it: one, and
  /// another for what would lie where something else worn already is (a
  /// scarf's ends, a belt).
  late final List<List<PartSlot>> gearPages = () {
    bool clash(PartSlot a, PartSlot b) => gear[a]!.any(
      (s) => gear[b]!.any((o) {
        final p = s.rect, q = o.rect;
        return s.name == o.name ||
            p.x < q.x + q.w &&
                q.x < p.x + p.w &&
                p.y < q.y + q.h &&
                q.y < p.y + p.h;
      }),
    );
    final pages = <List<PartSlot>>[];
    for (final slot in gear.keys) {
      final free = pages.where((p) => !p.any((o) => clash(slot, o)));
      free.isEmpty ? pages.add([slot]) : free.first.add(slot);
    }
    return pages;
  }();

  // Corners lit as another one is, and ones lit straight out from another
  // (`ps2_plain_hair.dart`).
  final _likeBase = <int, int>{}, _outward = <int, int>{};
  final _likeBases = <int, List<(int, double)>>{};

  // The body so far, as triangles: what hair lies on.
  late final List<(V3, V3, V3)> _solid = () {
    final at = [for (final c in corners) c.at];
    final out = <(V3, V3, V3)>[];
    for (final s in sheets) {
      if (!const {'trunk', 'arm', 'neck'}.contains(s.name)) continue;
      final t = triangles(s, at);
      for (var i = 0; i < t.length; i += 3) {
        out.add((at[s.ids[t[i]]], at[s.ids[t[i + 1]]], at[s.ids[t[i + 2]]]));
      }
    }
    return out;
  }();

  /// What the hand shapes' pieces of the picture are painted from.
  final handPaint = <PSheet>[];

  /// The point a holding hand is closed round, in the left hand's own
  /// frame (metres: along the hand from the wrist, out of its back,
  /// toward the thumb's side): where every character's fist closes
  /// (`fistGrip`), so what is held sits the same.
  V3 get handGrip => (0.56 * f.handLen, -0.24 * f.handW, 0.003);

  final _twins = <int, int>{};

  /// How many columns go round the trunk, a leg, an arm and the head.
  static const trunkCols = 16, armCols = 8, headCols = 16;

  LowTopCut get top {
    final cut = wear.top.cut as LowTopCut;
    if (bottom.bib || dress) return cut.inside;
    return braced ? cut.braced : cut;
  }

  /// Whether its skirt is a dress's, with a bodice over the top.
  bool get dress => switch (wear.skirt?.cut) {
    final LowBottomCut c => c.bib,
    _ => false,
  };

  LowBottomCut get bottom => wear.bottom.cut as LowBottomCut;
  LowShoeCut get shoes => wear.shoes.cut as LowShoeCut;
  LowHairCut get hair => wear.hair.cut as LowHairCut;
  LowGlasses? get glasses =>
      (wear.at(PartSlot.face)?.cut as LowGlassesCut?)?.shape;
  LowHat? get hat => (wear.at(PartSlot.head)?.cut as LowHatCut?)?.shape;

  /// Whether the top has a collar the neck comes up out of (else the skin
  /// runs on from the neck), long sleeves over the wrists, and a hem over
  /// the trousers (else their waist is seen).
  bool get covered => top.covered;
  bool get longSleeves => top.longSleeves;
  bool get overHips => top.overHips;

  /// Whether the trousers are loose ones, stacking on the shoe.
  bool get loose => bottom.loose;

  /// Whether a leotard shows over what is on the legs.
  bool get suited =>
      bottom.bare || identical(bottom.shape, LowLegCuts.leggings);

  /// How big the figure is against the one its clothes were drawn on.
  double get _size => f.height / (f.female ? 1.66 : 1.78);

  // ------------------------------------------------------------ corners

  int _c(
    V3 p,
    Map<int, double> w, {
    double head = 0,
    double arm = 0,
    double leg = 0,
    int side = 0,
    bool hand = false,
    bool foot = false,
  }) {
    corners.add(
      RCorner(p, w)
        ..head = head
        ..arm = arm
        ..leg = leg
        ..side = side
        ..hand = hand
        ..foot = foot,
    );
    return corners.length - 1;
  }

  // The right side's copy of a corner (itself, on the middle line).
  int _twin(int id) => _twins.putIfAbsent(id, () {
    final c = corners[id];
    if (c.at.$1.abs() < 1e-9 && c.side == 0) return id;
    final t = _c(
      (-c.at.$1, c.at.$2, c.at.$3),
      {for (final e in c.weight.entries) FJ.mirror(e.key): e.value},
      head: c.head,
      arm: c.arm,
      leg: c.leg,
      side: -c.side,
      hand: c.hand,
      foot: c.foot,
    );
    _twins[t] = id;
    return t;
  });

  PSheet _sheet(
    String name,
    PRect rect,
    List<List<int>> grid, {
    required List<double> colP,
    required List<double> rowP,
    List<double>? us,
    bool both = false,
    List<PSheet>? into,
  }) {
    final rows = grid.length, cols = grid.first.length;
    // Rows are set down the picture by how far apart they are on the
    // figure (a hem's under side still gets a few texels of its own).
    final d = <double>[0];
    for (var i = 1; i < rows; i++) {
      var sum = 0.0, most = 0.0;
      for (var j = 0; j < cols; j++) {
        final l = _len(
          _sub(corners[grid[i][j]].at, corners[grid[i - 1][j]].at),
        );
        sum += l;
        most = math.max(most, l);
      }
      // (Over the shoulders the rows run far out to the side but hardly
      // down in front: by the middle of them a strap there would be
      // painted on two texels.)
      final mean = sum / cols;
      d.add(name == 'trunk' && i <= 4 ? (mean + most) / 2 : mean);
    }
    final total = d.fold(0.0, (a, b) => a + b);
    var run = 0.0;
    final vs = <double>[];
    final least = total * 0.014;
    final all = d.skip(1).fold(0.0, (a, b) => a + math.max(b, least));
    for (var i = 0; i < rows; i++) {
      if (i > 0) run += math.max(d[i], least);
      vs.add(run / all);
    }
    final s = PSheet(
      name,
      rect,
      rows,
      cols,
      [for (final r in grid) ...r],
      us ?? [for (var j = 0; j < cols; j++) j / (cols - 1)],
      vs,
      colP: colP,
      rowP: rowP,
    );
    (into ?? sheets).add(s);
    if (both) {
      sheets.add(
        PSheet(
          name,
          rect,
          rows,
          cols,
          [for (final id in s.ids) _twin(id)],
          s.us,
          vs,
          colP: colP,
          rowP: rowP,
          twin: true,
        ),
      );
    }
    return s;
  }

  // ------------------------------------------------------------ the trunk

  static double trunkDeg(int j) => -90 + 360 * j / trunkCols;

  ({double w, double zf, double zb, double zm, double sq}) _body(double y) => (
    w: form.trunkOutline(90, y).$1,
    zf: form.trunkOutline(0, y).$3,
    zb: form.trunkOutline(180, y).$3,
    zm: form.trunkOutline(90, y).$3,
    sq: rTab(f.trunk, y, stride: 6, col: 5),
  );

  static V3 _ring(
    double deg,
    double y,
    double w,
    double zf,
    double zb,
    double zm,
    double sq,
  ) {
    final th = deg * math.pi / 180;
    final s = math.sin(th), c = math.cos(th);
    final e = 2 / sq;
    final ax = w * math.pow(s.abs(), e);
    final z = c >= 0
        ? zm + (zf - zm) * math.pow(c, e)
        : zm - (zm - zb) * math.pow(-c, e);
    return ((s.abs() < 1e-9 ? 0.0 : s.sign) * ax, y, z);
  }

  // The skin itself, [off] out from it.
  V3 _skin(double deg, double y, double off, {bool breasts = true}) {
    var d = deg;
    while (d > 180) {
      d -= 360;
    }
    if ((d.abs() - 180).abs() < 1e-9) d = 180;
    var p = form.trunkPoint(d, y, breasts: breasts);
    if (d == 0 || d == 180) p = (0, p.$2, p.$3);
    if (off == 0) return p;
    final zm = form.trunkOutline(90, y).$3;
    final n = _unit((p.$1, 0, p.$3 - zm));
    return _add(p, _mul(n, off));
  }

  Map<int, double> _trunkWeight(double y) {
    final w = <int, double>{};
    if (y <= f.hipsY) {
      w[FJ.hips] = 1;
    } else if (y <= f.spineY) {
      final t = (y - f.hipsY) / (f.spineY - f.hipsY);
      w[FJ.hips] = 1 - t;
      w[FJ.spine] = t;
    } else if (y <= f.chestY) {
      final t = (y - f.spineY) / (f.chestY - f.spineY);
      w[FJ.spine] = 1 - t;
      w[FJ.chest] = t;
    } else {
      w[FJ.chest] = 1;
    }
    return w;
  }

  /// The seat's cheeks: how far each one's middle is from the figure's,
  /// how high it is, and how far it runs to the side, up and down.
  ({double x, double y, double wide, double up, double down}) get cheek => (
    x: f.female ? 0.072 : 0.07,
    y: _crotchY + (f.female ? 0.026 : 0.03),
    wide: f.female ? 0.066 : 0.064,
    up: f.female ? 0.108 : 0.105,
    down: f.female ? 0.056 : 0.055,
  );

  // The seat: two round cheeks standing out behind, each its own, fullest
  // low down and rounded under into the thigh, a dip between them.
  V3 _seat(V3 p, [double k = 1]) {
    if (p.$3 > 0) return _groin(p, k);
    final c = cheek;
    final dy = p.$2 - c.y;
    final high = rBell(dy, dy > 0 ? c.up : c.down);
    final round = rBell(p.$1.abs() - c.x, c.wide);
    final out =
        (f.female ? 0.043 : 0.027) * k * high * round -
        (f.female ? 0.01 : 0.005) * k * high * rBell(p.$1, 0.02);
    return (p.$1, p.$2, p.$3 - out * rSmooth(0, -0.05, p.$3));
  }

  // The front of the pelvis is nothing like the seat: one round form,
  // fullest in the middle, falling back on either side to a shallow fold
  // where the thigh begins.
  V3 _groin(V3 p, double k) {
    final low = rBell(p.$2 - _crotchY - 0.012, 0.085);
    final out =
        (f.female ? 0.009 : 0.013) * rBell(p.$1, 0.05) -
        0.005 * rBell(p.$1.abs() - 0.082, 0.045);
    return (p.$1, p.$2, p.$3 + k * low * out * rSmooth(0, 0.05, p.$3));
  }

  // The same over her chest: two corners to each side's crown, one
  // at its outer edge.
  static double _bustDeg(double deg) {
    var d = deg;
    while (d > 180) {
      d -= 360;
    }
    const at = [0.0, 0.0, 22.5, 13.5, 45.0, 31.0, 67.5, 58.0, 90.0, 90.0];
    if (d.abs() >= 90) return d;
    return d < 0 ? -rTab(at, -d) : rTab(at, d);
  }

  // A trunk column's degrees over the seat: the ones behind drawn in, so
  // each cheek has corners of its own on both sides of its middle.
  static double _seatDeg(double deg) {
    var d = deg;
    while (d > 180) {
      d -= 360;
    }
    final a = d.abs();
    final to = rTab(const [
      0,
      0,
      90,
      90,
      112.5,
      116,
      135,
      145,
      157.5,
      165,
      180,
      180,
    ], a);
    return d < 0 ? -to : to;
  }

  // The seat and the hips' sides go with the thigh, more the lower they
  // are, down through the ring the legs begin at to the thigh itself
  // (`_legWeight`): a ring that stayed with the hips between two that
  // turn with the leg stood in or out of the outline as a notch.
  //
  // In front the cloth folds where a thigh does: along the groin, from the
  // hip joint's own height at the side down to the crotch in the middle.
  // What lies under that line goes with the thigh and what lies over it
  // stays. (Folded at the crotch, a hand's breadth under the joint, a
  // raised thigh pushed out forward as a block of its own.)
  Map<int, double> _hipWeight(V3 p) {
    final y = p.$2, ax = p.$1.abs();
    final behind = 0.5 * rSmooth(f.hipsY, _crotchY, y) * rSmooth(0.03, 0.1, ax);
    final front = math.min(_groinWeight(y, ax), _underWaist(y, p.$3));
    final k = _lerp(behind, front, _ahead(p.$3));
    if (k <= 0) return {FJ.hips: 1};
    return {FJ.hips: 1 - k, (p.$1 > 0 ? FJ.upperLegL : FJ.upperLegL + 3): k};
  }

  // How low what hangs over the trousers ends, where it does.
  double _over = double.infinity;

  // The same of a ribbed band, close round the hips.
  double? _band;

  // How far what is over the trousers lies down on the thighs (a long tee):
  // it is lifted by a thigh and hides the fold, so there cloth and leg go
  // on bending together, both by the crotch.
  double get _draped =>
      _over.isFinite ? rSmooth(0.03, 0.08, f.legTopY - _over) : 0;

  // The height a thigh folds at to the side: its joint's, or just under a
  // hem that hangs a little lower, so the thigh comes out from beneath it.
  double get _foldY {
    final down = f.legTopY - _over;
    if (down <= 0) return f.legTopY;
    return math.max(_crotchY, _over - 0.05 * rSmooth(0, 0.03, down));
  }

  // How far the front may go with a thigh and still stay under what is
  // round the hips over it (a band that stays with the hips, or with
  // the waist bare the belt; a loose hem goes up with the thigh): what
  // lies ahead of the hip joint swings up as the thigh does, and cut
  // through both when the thigh came high in a run.
  double _underWaist(double y, double z) {
    const sin = 0.94, cos = 0.34; // (A thigh raised 70 degrees.)
    final top = _band ?? (_over.isFinite ? null : f.hipsY - 0.045);
    if (top == null) return 1;
    final up = z * sin + (f.legTopY - y) * (1 - cos);
    return up <= 0 ? 1 : ((top - y) / up).clamp(0.0, 1.0);
  }

  // How far a point is the front's, where the fold shows.
  double _ahead(double z) => rSmooth(-0.02, 0.06, z) * (1 - _draped);

  // How far the front goes with the thigh, [ax] from the middle.
  double _groinWeight(double y, double ax) {
    final fold = _lerp(_crotchY, _foldY, rSmooth(0.0, 0.1, ax));
    return 0.96 * rSmooth(fold + 0.05, fold - 0.05, y) * rSmooth(0.0, 0.05, ax);
  }

  // How much narrower than the figure her hips are drawn, by the height
  // over the hips' joint.
  static const _hipIn = [
    -0.14, 0.965, -0.099, 0.96, -0.073, 0.95, -0.043, 0.945, //
    -0.012, 0.955, 0.022, 1.0, 0.045, 1.035, 0.08, 1.06, 0.13, 1.07, 0.18, //
    1.05, 0.23, 1.0,
  ];

  late double _crotchY;
  late List<int> _crotchRing, _neckRing, _armLoop;

  /// The height the legs part from the trunk at.
  double get crotchTop => _crotchY;

  /// The trunk's rows a painter needs to know: where a hem, its under
  /// side and the jeans' top are.
  final marks = <String, int>{};

  /// What is worn round the legs ('sock', 'boot', 'over'), innermost first
  /// (`ps2_shoes.dart`).
  final legLayers = <String, LegLayer>{};

  /// How high up its trousers are seen: to the top's hem where that hangs
  /// over them, all the way else (infinity). Null where there is no pocket
  /// to put a hand in: bare legs, a skirt, leggings, a bib.
  double? get trousersSeenTo {
    final b = bottom;
    if (b.bare || b.bib || identical(b.shape, LowLegCuts.leggings)) return null;
    final row = marks['hem'];
    if (!overHips || row == null) return double.infinity;
    return sheets.firstWhere((s) => s.name == 'trunk').rowP[row];
  }

  /// The hoodie's hem.
  double get hoodieHem => f.hipsY - 0.075;

  void _trunk() {
    final cr = f.crotchY;
    final grid = <List<int>>[];
    final rowP = <double>[];
    void row(
      double y,
      V3 Function(double deg) at, {
      Map<int, double> Function(V3 p)? weight,
      String? mark,
    }) {
      if (mark != null) marks[mark] = grid.length;
      final r = <int>[];
      for (var j = 0; j < trunkCols; j++) {
        final p = at(trunkDeg(j));
        r.add(_c(p, weight?.call(p) ?? _trunkWeight(p.$2)));
      }
      r.add(r.first);
      grid.add(r);
      rowP.add(y);
    }

    // (Where the legs part, which the seat hangs from.)
    // (On the body the trousers' crotch is the body's.)
    _crotchY = bottom.close && !overHips ? f.crotchY - 0.014 : top.crotch(this);

    final skirt = (wear.skirt?.cut as LowBottomCut?)?.skirt;
    final short = skirt != null && !skirt.long;
    // The trousers' own top, [ease] off the body.
    V3 Function(double) lower(double y, double off) {
      final ease = bottom.bare
          ? off * 0.25
          : bottom.close
          ? off * 0.5
          : off;
      final b = _body(math.max(y, cr));
      V3 at(double deg) => _seat(
        _ring(
          _seatDeg(deg),
          y,
          b.w + ease,
          b.zf + ease,
          b.zb - ease,
          b.zm,
          2.6,
        ),
      );
      // (In a short skirt her hips are as with no top over them: the skirt
      // is cut to those.)
      return short ? (deg) => _waistRound(at(deg)) : at;
    }

    top.trunk(this, row, lower);
    // (Each side's corner is the other's twin.)
    for (final r in grid) {
      for (var j = 0; j < trunkCols; j++) {
        _twins[r[j]] = r[(trunkCols ~/ 2 - j) % trunkCols];
      }
    }
    _crotchRing = grid.last;
    _neckRing = grid.first;
    // The arms' openings: the corners round each are the arm's own first
    // ring, so the shoulder is one skin with no seam in it.
    final r0 = marks['arm']!;
    _armLoop = [
      grid[r0 + 2][8], grid[r0 + 2][7], grid[r0 + 1][7], grid[r0][7], //
      grid[r0][8], grid[r0][9], grid[r0 + 1][9], grid[r0 + 2][9],
    ];
    for (final (k, id) in _armLoop.indexed) {
      final psi = armPsi[k];
      final share =
          0.3 + 0.14 * rSmooth(0.2, -0.8, math.sin(psi * math.pi / 180));
      final t = _twin(id);
      corners[id]
        ..at = _armRoot(psi)
        ..weight = {FJ.chest: 1 - share, FJ.upperArmL: share}
        ..arm = 0.5
        ..side = 1;
      final p = corners[id].at;
      corners[t]
        ..at = (-p.$1, p.$2, p.$3)
        ..weight = {FJ.chest: 1 - share, FJ.upperArmL + 3: share}
        ..arm = 0.5
        ..side = -1;
    }
    _sheet(
        'trunk',
        PAtlas.trunk,
        grid,
        colP: [for (var j = 0; j <= trunkCols; j++) trunkDeg(j)],
        rowP: rowP,
      )
      ..hole = ((i, j) =>
          i >= r0 &&
          i < r0 + 2 &&
          (j == 7 || j == 8 || j == 0 || j == trunkCols - 1))
      ..joined = _underSkirt();
  }

  // Under a skirt every other row of her hips is left out, from just
  // under its waist (every skirt's is higher) down to where the legs
  // begin: what is left lies within a few mm of the same shape. (A top
  // that hangs over the skirt closes in under it: it has no such rows.)
  Set<int> _underSkirt() {
    final jeans = marks['jeans'];
    if (!f.female || wear.skirt == null || overHips || jeans == null) {
      return const {};
    }
    // (Never the row where a top's own hem goes in.)
    return {
      if (marks.containsKey('waist')) jeans - 2,
      jeans - 1,
      jeans + 1,
      jeans + 3,
    }..remove(marks['under']);
  }

  // ------------------------------------------------------------ the legs

  /// A leg's columns: degrees round it (0 the front, 90 out, 180 the
  /// back, 270 in, where the picture's seam is).
  static const legPsi = <double>[
    270, 292.5, 315, 337.5, 365, 405, 450, 495, 535, 562.5, 585, 607.5, 630, //
  ];

  // The bare leg at height [y]: its middle and how far its skin is from
  // it to the front, out, the back and in.
  ({double cx, double cz, double front, double out, double back, double inn})
  _legBody(double y) {
    final t = math.max(form.legLine(y).$2, 0.3);
    final yy = form.legHeight(t);
    final a = form.legPoint(t, 0), b = form.legPoint(t, 90);
    final c = form.legPoint(t, 180), d = form.legPoint(t, 270);
    final cx = form.legLine(y).$1 + (a.$1 - form.legLine(yy).$1);
    return (
      cx: cx,
      cz: (b.$3 + d.$3) / 2,
      front: a.$3 - (b.$3 + d.$3) / 2,
      out: b.$1 - a.$1,
      back: (b.$3 + d.$3) / 2 - c.$3,
      inn: a.$1 - d.$1,
    );
  }

  Map<int, double> _legWeight(double y, [double z = -1, double ax = 1]) {
    const up = FJ.upperLegL, low = FJ.lowerLegL;
    if (y < f.kneeY - 0.07) return {low: 1};
    final k = rSmooth(f.kneeY - 0.07, f.kneeY + 0.07, y);
    // (Its inside, close to the middle, comes away from the hips over a
    // hand's breadth: gone with the thigh at once, it folded in behind the
    // cloth over it, whose edge then showed as a flap's.)
    final inside =
        0.9 * rSmooth(0.08, 0.01, ax) * rSmooth(-0.06, 0.02, z) * (1 - _draped);
    final h = math.max(
      _lerp(0.3, 0.04, _ahead(z)) * rSmooth(_crotchY - 0.11, _crotchY, y),
      inside * rSmooth(_crotchY - 0.16, _crotchY + 0.01, y),
    );
    return {
      if (h > 0) FJ.hips: h,
      up: k * (1 - h),
      if (k < 1) low: (1 - k) * (1 - h),
    };
  }

  void _legs() {
    final yc = _crotchY;
    final b0 = _body(math.max(yc, f.crotchY));
    final grid = <List<int>>[];
    final rowP = <double>[];
    // The top ring is the trunk's last, one side of it, closed under
    // the body by three corners both legs share.
    final under = [
      _c((0, yc - 0.012, b0.zb * 0.55), {FJ.hips: 1}),
      _c((0, yc - 0.03, b0.zm), {FJ.hips: 1}),
      _c((0, yc - 0.012, b0.zf * 0.55), {FJ.hips: 1}),
    ];
    const q = trunkCols ~/ 4;
    grid.add([
      under[1],
      under[2],
      for (var j = q; j <= 3 * q; j++) _crotchRing[j],
      under[0],
      under[1],
    ]);
    rowP.add(yc);

    void ring(
      double y,
      ({double front, double out, double back, double inn}) r, {
      double shift = 0,
      double? cz,
      double rise = 0,
      Map<int, double>? weight,
    }) {
      final b = _legBody(y);
      final cx = b.cx + shift;
      // (The two legs never run into each other.)
      final inn = math.min(r.inn, cx - 0.0006);
      final row = <int>[];
      for (var j = 0; j + 1 < legPsi.length; j++) {
        final psi = legPsi[j] * math.pi / 180;
        final sn = math.sin(psi), cs = math.cos(psi);
        // (In front a hem lies up on the shoe's laces, [rise] over where
        // it hangs at the sides: level all round, the shoe's tongue comes
        // out through the cloth. His shoe is wide across them, so his lies
        // up further round.)
        final up = rise * math.pow(math.max(0.0, cs), loose ? 0.75 : 1.4);
        final p = _seat((
          cx + sn * (sn >= 0 ? r.out : inn),
          y + up,
          (cz ?? b.cz) +
              cs * (cs >= 0 ? r.front : r.back) +
              up * (loose ? 0.0 : 0.16),
        ), 0.8);
        row.add(
          _c(
            p,
            weight ?? _legWeight(y, p.$3, p.$1.abs()),
            // (A bare leg thins or fills out over a longer way: under
            // no cloth, a step there shows.)
            leg: rSmooth(
              yc,
              yc - (bottom.bare || bottom.close ? 0.17 : 0.08),
              y,
            ),
            side: 1,
          ),
        );
      }
      row.add(row.first);
      grid.add(row);
      rowP.add(y);
    }

    _footedLegs(ring);
    _sheet(
      'leg',
      PAtlas.leg,
      grid,
      colP: legPsi,
      rowP: rowP,
      us: [for (final p in legPsi) (p - 270) / 360],
      both: true,
    );
  }

  // ------------------------------------------------------------ the arms

  static const armPsi = <double>[270, 315, 360, 405, 450, 495, 540, 585, 630];

  V3 get _shoulder => (f.shoulderX, f.shoulderY, 0.0);

  // The left arm's skin [t] along it, [psi] round it, [ease] off it.
  V3 _armPoint(double t, double psi, double ease) {
    double v(int col) => rTab(f.arm, math.max(t, 0.34), stride: 7, col: col);
    final r = psi * math.pi / 180;
    final s = math.sin(r), c = math.cos(r);
    final o = s * ((s >= 0 ? v(1) : v(2)) + ease);
    final z = c * ((c >= 0 ? v(3) : v(4)) + ease);
    final mid = _add(_shoulder, _mul(RForm.armAlong, form.armLength(t)));
    return _add(_add(mid, _mul(RForm.armOut, o + v(5))), (0, 0, z + v(6)));
  }

  // The edge of the arm's opening in the trunk's side, [psi] round it
  // (90 its top, 270 the armpit).
  V3 _armRoot(double psi) {
    final a = top.armRoot(this);
    final r = psi * math.pi / 180;
    final s = math.sin(r), c = math.cos(r);
    return (
      f.shoulderX + (a[0] + a[2]) / 2 + (a[0] - a[2]) / 2 * s,
      f.shoulderY + (a[1] + a[3]) / 2 + (a[1] - a[3]) / 2 * s,
      a[6] + c * (c >= 0 ? a[4] : a[5]),
    );
  }

  Map<int, double> _armWeight(double t) {
    const up = FJ.upperArmL, low = FJ.lowerArmL;
    final k = rSmooth(0.84, 1.16, t);
    if (t > _wristFrom) {
      // (Skin runs over the wrist: the arm's end goes with the hand, as
      // much as the hand's own first corners there do.)
      final h = rSmooth(_wristFrom, 2.06, t);
      return {if (h < 1) low: 1 - h, FJ.handL: h};
    }
    return {if (k < 1) up: 1 - k, if (k > 0) low: k};
  }

  // Where along the arm (2 the wrist) the skin starts to go with the hand,
  // and where the hand's own skin begins.
  static const _wristFrom = 1.7;
  // (Up the arm where it is bare; at the very mouth of a sleeve, or the
  // hand has widened before it is out of the cuff and stands through it.)
  double get _handStart => longSleeves ? -0.003 : -0.02;
  double get _handFrom => 2 + _handStart / f.foreArm;

  // The arm where the hand begins: half how thick and half how wide the
  // hand is there (metres), just over the arm's own skin (in the sleeve,
  // under the cuff).
  ({double out, double z, double zc}) get _wristSize {
    double v(int col) => rTab(f.arm, _handFrom, stride: 7, col: col);
    final e = longSleeves ? -0.001 : 0.0005;
    return (
      out: (v(1) + v(2)) / 2 + e,
      z: (v(3) + v(4)) / 2 + e,
      zc: v(6) + (v(3) - v(4)) / 2,
    );
  }

  void _arms() {
    final grid = <List<int>>[];
    final rowP = <double>[];
    void ring(double t, double ease) {
      final row = <int>[];
      for (var j = 0; j + 1 < armPsi.length; j++) {
        row.add(
          _c(_armPoint(t, armPsi[j], ease), _armWeight(t), arm: 1, side: 1),
        );
      }
      row.add(row.first);
      grid.add(row);
      rowP.add(t);
    }

    // The arm grows out of the trunk's opening: its first ring is that
    // opening's own corners, then two more round the shoulder's cap.
    final ease = top.armEase;
    grid.add([..._armLoop, _armLoop.first]);
    rowP.add(0);
    final swell = f.female ? 0.005 : 0.007;
    for (var r = 1; r <= 2; r++) {
      final row = <int>[];
      for (var j = 0; j + 1 < armPsi.length; j++) {
        final rad = armPsi[j] * math.pi / 180;
        final a = _armRoot(armPsi[j]), b = _armPoint(0.34, armPsi[j], ease);
        final k = r / 3, top = math.max(0.0, math.sin(rad));
        final out = swell * (r == 1 ? 0.8 : 1.0) * (0.25 + 0.75 * top);
        row.add(
          _c(
            (
              _lerp(a.$1, b.$1, k) + out * (0.75 * top + 0.1),
              _lerp(a.$2, b.$2, k) + out * 0.35 * top,
              _lerp(a.$3, b.$3, k) + out * 0.8 * math.cos(rad),
            ),
            r == 1
                ? {FJ.chest: 0.36, FJ.upperArmL: 0.64}
                : {FJ.chest: 0.1, FJ.upperArmL: 0.9},
            arm: r == 1 ? 0.85 : 1,
            side: 1,
          ),
        );
      }
      row.add(row.first);
      grid.add(row);
      rowP.add(0.11 * r);
    }

    top.sleeves(this, ring, () => marks['sleeve'] = grid.length);
    if (!longSleeves) {
      // (The very corners the hand's own skin begins with.)
      final cuff = _wristSize;
      final end = _add(
        _shoulder,
        _mul(RForm.armAlong, f.upperArm + f.foreArm + _handStart),
      );
      final last = <int>[
        for (var j = 0; j + 1 < armPsi.length; j++)
          () {
            final a = armPsi[j] * math.pi / 180;
            final s = math.sin(a), c = math.cos(a);
            return _c(
              _add(
                _add(
                  end,
                  _mul(RForm.armOut, s.abs() < 0.5 ? 0 : s.sign * cuff.out),
                ),
                (0, 0, cuff.zc + (s.abs() < 0.5 ? c.sign : c * 1.03) * cuff.z),
              ),
              _armWeight(_handFrom),
              arm: 1,
              side: 1,
            );
          }(),
      ];
      last.add(last.first);
      grid.add(last);
      rowP.add(_handFrom);
      // (In under the hand's own skin.)
      ring(2.04, -0.008);
    }
    _sheet('arm', PAtlas.arm, grid, colP: armPsi, rowP: rowP, both: true);
    if (wear.at(PartSlot.wrists)?.cut case final LowWristCut c
        when !top.coversWrists) {
      c.build(this);
    }
    _hands();
  }

  // A mitten: the palm and the fingers one simple shape, a little
  // curled.
  /// How big the hands are drawn on the figure as measured: thick
  /// blocks, as the consoles of that time built them. (The size they
  /// start at on a character is [realisticHands], through its
  /// measurements, so what is held goes with them.)
  double get handScale => f.handW / 0.09 * handBlock;

  /// How much bigger that is than the hand's own measure.
  double get handBlock => f.female ? 1.62 : 1.34;

  /// How wide a hand is for its length (owner, 2026-12-26: too big for
  /// the body, odd at the wrist): about half as wide again as the wrist,
  /// not a paddle on a stick.
  double get handSlim => f.female ? 0.9 : 0.94;

  void _hands() {
    final wrist = _add(_shoulder, _mul(RForm.armAlong, f.upperArm + f.foreArm));
    final a = RForm.armAlong, o = RForm.armOut;
    // (Hers of the same build as his, a little slimmer.)
    final len = f.handLen * (f.female ? 1.3 : 1.12);
    final k = handScale;
    V3 at(double s, double out, double z) => _add(
      _add(wrist, _mul(a, s * len)),
      _add(_mul(o, out * k), (0.0, 0.0, z * k * handSlim)),
    );
    int c(V3 p, [Map<int, double> w = const {FJ.handL: 1.0}]) =>
        _c(p, w, arm: 1, side: 1, hand: true);
    final cuff = _wristSize;
    final grid = <List<int>>[];
    final rowP = <double>[];
    const angles = <double>[180, 240, 300, 360, 420, 480];
    // A rough model of a hand, as the consoles of that time built it:
    // one simple closed shape. The palm is a flat block, a little
    // thicker along its front edge where the thumb lies against it; the
    // fingers are one piece, curling in toward the thigh. The thumb, the
    // fingers and the knuckles themselves are painted.
    // (It begins as wide as the arm it runs on from, and widens evenly to
    // the knuckles.)
    for (final (n, (s, ho, hz, curl, zc, tb)) in [
      (
        _handStart / len,
        cuff.out / k,
        cuff.z / k / handSlim,
        0.0,
        cuff.zc / k / handSlim,
        0.0,
      ),
      (0.13, 0.0205, 0.031, 0.0005, 0.0, 0.004),
      (0.44, 0.0245, 0.045, -0.004, 0.0, 0.007),
      (0.72, 0.0195, 0.043, -0.02, -0.004, 0.0),
      (0.93, 0.013, 0.033, -0.044, -0.007, 0.0),
    ].indexed) {
      final row = <int>[
        for (final deg in angles)
          () {
            final r = deg * math.pi / 180;
            // (Flat on the back of the hand, rounder in the palm.)
            final sn = math.sin(r), cs = math.cos(r);
            if (n == 0) {
              final flat = sn.abs() < 0.5;
              return c(
                at(
                  s,
                  flat ? 0 : sn.sign * ho * 1.02,
                  zc + cs.sign * hz * (flat ? 1.02 : 0.76),
                ),
                _armWeight(_handFrom),
              );
            }
            return c(
              at(
                s,
                curl + ho * sn,
                zc +
                    hz * cs * (sn.abs() > 0.5 ? 0.82 : 1) +
                    tb * (cs > 0 ? cs * cs : 0),
              ),
            );
          }(),
      ];
      row.add(row.first);
      grid.add(row);
      rowP.add(s);
    }
    final tip = c(at(1.0, -0.056, -0.011));
    grid.add([for (var j = 0; j <= angles.length; j++) tip]);
    rowP.add(1.02);
    _sheet(
      'hand',
      PAtlas.hand,
      grid,
      colP: [...angles, 540],
      rowP: rowP,
      both: true,
    );
  }

  // ------------------------------------------------------------ the shoes

  // A sneaker: lofted heel to toe, its sole flat on the ground. The
  // hoodie's are chunky skate shoes; the other's are slimmer.
  void _sneakers({required bool chunky}) {
    final len = f.footLen * (chunky ? 1.2 : 1.16);
    final hw = f.footW * (chunky ? 0.66 : 0.62);
    final hk = (chunky ? 1.12 : 0.94) * f.footLen / 0.264;
    final cx = f.legX + f.stance;
    const w = {FJ.footL: 1.0};
    int c(V3 p) => _c(p, w, leg: 1, side: 1, foot: true);
    final grid = <List<int>>[];
    final rowP = <double>[];
    // (Along it: where, how wide, how high, the sole's lift.)
    final stations = <(double, double, double, double)>[
      (-0.3, 0.44, 0.046, 0.002),
      (-0.26, 0.6, 0.06, 0),
      (-0.08, 0.74, 0.088, 0),
      // (Narrow at the ankle: it goes up into the jeans.)
      (0.1, 0.84, 0.108, 0),
      (0.3, 1.02, 0.086, 0),
      (0.5, 1.06, 0.064, 0.002),
      (0.65, 0.82, 0.05, 0.007),
    ];
    V3 at(double z, double x, double y) =>
        (cx + x, y, z * len + (chunky ? 0.02 : 0.012));
    final heel = c(at(-0.312, 0, 0.026 * hk));
    grid.add([for (var j = 0; j <= 8; j++) heel]);
    rowP.add(-0.312);
    for (final (z, wide, high, lift) in stations) {
      final ww = hw * wide, h = high * hk;
      // (Its shoulders round off toward the ankle: square there, their
      // corners stand out through the hem over them.)
      final round = 0.93 - (chunky ? 0.13 : 0.05) * rSmooth(0.45, 0.1, z);
      final row = <int>[
        c(at(z, 0, lift)),
        c(at(z, ww * 0.94, lift)),
        c(at(z, ww, lift + (h - lift) * 0.36)),
        c(at(z, ww * 0.66, lift + (h - lift) * round)),
        c(at(z, 0, h)),
        c(at(z, -ww * 0.66, lift + (h - lift) * round)),
        c(at(z, -ww, lift + (h - lift) * 0.36)),
        c(at(z, -ww * 0.94, lift)),
      ];
      row.add(row.first);
      grid.add(row);
      rowP.add(z);
    }
    final toe = c(at(0.705, 0, 0.024 * hk));
    grid.add([for (var j = 0; j <= 8; j++) toe]);
    rowP.add(0.705);
    _sheet(
      'shoe',
      PAtlas.shoe,
      grid,
      colP: const [0, 1, 2, 3, 4, 5, 6, 7, 8],
      rowP: rowP,
      both: true,
    );
  }

  // ------------------------------------------------------------ the head

  static double headDeg(int j) => -180 + 360 * j / headCols;

  /// The heights of the head's rows (shares of its height above the
  /// chin).
  static const headRows = <double>[
    0, 0.07, 0.16, 0.26, 0.335, 0.4, 0.47, 0.545, 0.64, 0.76, 0.87, //
  ];

  /// Where what is on the head (the beanie, the hair) begins, by how far
  /// round from the front (shares of the head's height).
  double capLine(double deg) => rTab(hair.line, deg.abs());

  V3 _headAt(double deg, double h, [double off = 0]) {
    var d = deg;
    if (d <= -180) d += 360;
    final (x, z) = form.headShare(d, math.min(h, 1.0));
    final k = f.headH;
    final r = math.sqrt(x * x + z * z);
    final g = r < 1e-6 ? 1.0 : 1 + off / k / r;
    final mid = d == 0 || d == 180;
    // (Her face a little rounder than the head as measured: at this size
    // a lean face reads as gaunt.)
    final full = f.female
        ? 1 + (0.03 + 0.06 * rBell(h - 0.24, 0.2)) * rSmooth(-0.05, 0.08, h)
        // (His jaw comes in from its corners to the chin: straight down
        // to a level chin the front view is a box.)
        : 1 -
              0.13 *
                  rBell(h - 0.03, 0.13) *
                  rSmooth(8, 35, d.abs()) *
                  rSmooth(125, 85, d.abs());
    // (Her chin comes forward to under the lips and her jaw climbs from
    // it to the ear: level all the way back, with the chin behind the
    // mouth, the side view is one heavy block.)
    // (And both chins keep their front edge down to the underside: drawn
    // back under it, the side view has hardly a chin at all.)
    final chin =
        (f.female ? 0.026 * rBell(h - 0.05, 0.075) * rBell(d, 32) : 0.0) +
        0.035 * rBell(h, 0.045) * rBell(d, 30);
    final jaw = f.female
        ? 0.055 * rSmooth(25, 80, d.abs()) * rSmooth(150, 110, d.abs())
        : 0.045 * rSmooth(20, 75, d.abs()) * rSmooth(150, 110, d.abs());
    return (
      mid ? 0.0 : x * g * k * full,
      f.chinY + (h + jaw * rBell(h - 0.03, 0.11)) * k,
      f.headZ +
          z * g * k * (z > 0 ? 1 + (full - 1) * 0.4 : 1) +
          chin * k -
          (d == 0 ? 0.02 * k * rBell(h - 0.35, 0.07) : 0),
    );
  }

  /// The height (as [headRows]) the neck's piece of the picture ends at:
  /// the crease under the chin.
  static const neckTop = -0.045;

  // The ears: each a flap of its own standing off the head, as every
  // character's (`body.dart`), with a rim, a hollow and a lobe. Rows top
  // to lobe; columns from its front edge over the hollow and the rim to
  // its back, both edges inside the head.
  // A place on the left ear: [back] and [out] from the head's skin at the
  // height [h] (shares of the head's).
  V3 _earAt(double back, double h, double out) {
    final k = f.headH;
    // (Where the head's skin is that far back at that height.)
    final z = back + 0.055;
    var lo = 30.0, hi = 150.0;
    for (var i = 0; i < 18; i++) {
      final mid = (lo + hi) / 2;
      if ((_headAt(mid, h).$3 - f.headZ) / k > z) {
        lo = mid;
      } else {
        hi = mid;
      }
    }
    return (
      _headAt((lo + hi) / 2, h).$1 + out * k,
      f.chinY + h * k,
      f.headZ + z * k,
    );
  }

  void _ears() {
    int c(double back, double h, double out) =>
        _c(_earAt(back, h, out), const {FJ.head: 1}, head: 1, side: 1);

    const rows = <List<(double, double, double)>>[
      [
        (-0.03, 0.535, -0.02),
        (-0.06, 0.552, 0.014),
        (-0.1, 0.558, 0.024),
        (-0.12, 0.53, -0.03),
      ],
      [
        (-0.004, 0.5, -0.02),
        (-0.055, 0.51, 0.018),
        (-0.152, 0.528, 0.052),
        (-0.125, 0.51, -0.03),
      ],
      [
        (0.0, 0.45, -0.02),
        (-0.055, 0.455, 0.018),
        (-0.168, 0.468, 0.066),
        (-0.125, 0.46, -0.03),
      ],
      [
        (-0.002, 0.39, -0.02),
        (-0.05, 0.395, 0.016),
        (-0.145, 0.395, 0.056),
        (-0.11, 0.4, -0.03),
      ],
      [
        (-0.012, 0.335, -0.02),
        (-0.045, 0.335, 0.018),
        (-0.095, 0.332, 0.036),
        (-0.09, 0.345, -0.03),
      ],
      [
        (-0.03, 0.315, -0.02),
        (-0.045, 0.302, 0.006),
        (-0.065, 0.306, 0.012),
        (-0.07, 0.325, -0.03),
      ],
    ];
    _sheet(
      'ear',
      PAtlas.ear,
      [
        for (final r in rows) [for (final (b, h, o) in r) c(b, h, o)],
      ],
      colP: const [0, 1, 2, 3],
      rowP: const [0, 1, 2, 3, 4, 5],
      us: const [0, 0.3, 0.8, 1],
      both: true,
    );
  }

  void _head() {
    final k = f.headH;
    // The neck and the head are one skin: the jaw's under side and the
    // skull's base run down into the neck, the neck spreads into the
    // shoulders.
    int skin(double deg, double h, [double wide = 1, double deep = 1]) {
      var p = _headAt(deg, h);
      // (The throat meets the jaw's underside level with the chin: any
      // lower and the line from the chin runs down to it, a double chin.)
      if (h == neckTop) {
        p = (
          p.$1,
          p.$2 - neckTop * 1.15 * k * rSmooth(75, 25, deg.abs()),
          p.$3,
        );
      }
      final zm = f.headZ + f.neck.$5 * k;
      final (_, face) = form.headRadius(deg, h);
      final turn = math.max(face, rSmooth(-0.08, 0.16, h));
      final low = rSmooth(-0.16, -0.36, h);
      return _c(
        (p.$1 * wide, p.$2, zm + (p.$3 - zm) * deep),
        {
          if (turn > 0) FJ.head: turn,
          if (turn < 1) FJ.neck: (1 - turn) * (1 - 0.6 * low),
          if (low > 0 && turn < 1) FJ.chest: (1 - turn) * 0.6 * low,
        },
        head: math.max(turn, rSmooth(-0.25, 0.05, h)),
      );
    }

    final colP = [for (var j = 0; j <= headCols; j++) headDeg(j)];
    List<int> ring(double h, [double wide = 1, double deep = 1]) {
      final row = <int>[
        for (var j = 0; j < headCols; j++) skin(headDeg(j), h, wide, deep),
      ];
      return row..add(row.first);
    }

    // (Her slim neck under a bare collar; out of a collar, as measured.)
    final join = covered ? ring(neckTop) : ring(neckTop, 0.94, 0.98);
    {
      final foot = (f.neckY - 0.035 - f.chinY) / k;
      final grid = <List<int>>[
        if (covered)
          ring(foot, top.neckFoot.$1, top.neckFoot.$2)
        else
          [
            // (The trunk's own top corners.)
            for (var j = 0; j <= headCols; j++)
              _neckRing[(j + 3 * trunkCols ~/ 4) % trunkCols],
          ],
        covered ? ring(-0.2, 1.03, 1.02) : ring(-0.13, 0.9, 0.96),
        join,
      ];
      _sheet(
        'neck',
        PAtlas.neck,
        grid,
        colP: colP,
        rowP: [
          covered ? foot : (f.neckY + 0.02 - f.chinY) / k,
          covered ? -0.2 : -0.13,
          neckTop,
        ],
      );
    }
    // The head, up to under what is on it.
    _sheet(
      'head',
      PAtlas.head,
      [join, for (final h in headRows) ring(h)],
      colP: colP,
      rowP: [neckTop, ...headRows],
    );
    if (hair.ears) _ears();
    final from = corners.length;
    // (A hat goes on in place of the beanie one of them has.)
    if (hat == null || !identical(hair, LowHairCut.beanie)) hair.build(this);
    if (hat case final h?) {
      if (hair.shape == null) {
        final tail = {
          for (final s in sheets)
            if (s.name == 'pony') ...s.ids,
        };
        for (var i = from; i < corners.length; i++) {
          if (tail.contains(i)) continue;
          corners[i].at = _pressed(corners[i].at);
        }
      }
      _hat(h);
      _heldIn(h);
    }
    if (hairSheets.isNotEmpty) _carriedByClothes();
    if (glasses case final g?) _glasses(g);
    for (final e in wear.parts.entries) {
      if (e.value.cut case final LowGearCut c) {
        c.build(this);
        if (gearSheets.isEmpty) continue;
        gear[e.key] = [...gearSheets];
        gearSheets.clear();
      }
    }
    if (beard case final b?) _beard(b);
  }

  // The bare scalp: the skull's own shape on up from the head's last row,
  // out of that row's very corners, so no edge shows.
  void _scalp() {
    final k = f.headH, head = sheets.firstWhere((s) => s.name == 'head');
    int c(V3 p) => _c(p, const {FJ.head: 1.0}, head: 1);
    final from = [
      for (var j = 0; j < head.cols; j++) head.at(head.rows - 1, j),
    ];
    final grid = [from], rowP = [headRows.last];
    for (final h in const [0.93, 0.972]) {
      final row = <int>[
        for (var j = 0; j < headCols; j++) c(_headAt(headDeg(j), h)),
      ];
      grid.add(row..add(row.first));
      rowP.add(h);
    }
    final z = (corners[grid.last[0]].at.$3 + corners[grid.last[8]].at.$3) / 2;
    final tip = c((0, f.chinY + 0.997 * k, z));
    grid.add([for (var j = 0; j <= headCols; j++) tip]);
    rowP.add(1);
    _sheet(
      'cap',
      PAtlas.cap,
      grid,
      colP: [for (var j = 0; j <= headCols; j++) headDeg(j)],
      rowP: rowP,
    );
  }

  // What is on the head (a beanie, or hair drawn back).
  void _capHair({required bool beanie}) {
    final k = f.headH;
    int c(V3 p) => _c(p, const {FJ.head: 1.0}, head: 1);
    // What is on it: a shell from its line up over the crown.
    {
      final grid = <List<int>>[];
      final rowP = <double>[];
      void ring(double s, double off, {double lift = 0}) {
        final row = <int>[
          for (var j = 0; j < headCols; j++)
            () {
              final deg = headDeg(j);
              final h = _lerp(capLine(deg), 0.965, s) + lift;
              // (Hair combed back lies flat over the brow and the
              // temples and is full behind.)
              // (Higher up it fills out all round, so the crown is one
              // dome and no knob on a band.)
              final flat =
                  0.08 +
                  0.28 * rSmooth(25, 90, deg.abs()) +
                  0.64 * rSmooth(85, 150, deg.abs());
              final full = beanie || off < 0
                  ? 1.0
                  : _lerp(
                      flat,
                      // (Less over the brow: as full as the sides there,
                      // it stood out past its own front edge, a peak.)
                      0.6 + 0.4 * rSmooth(20, 90, deg.abs()),
                      0.8 * rSmooth(0.15, 0.75, s),
                    );
              return c(_headAt(deg, h, off * full));
            }(),
        ];
        row.add(row.first);
        grid.add(row);
        rowP.add(s);
      }

      // The crown's last ring, rounded over: the ring before it drawn in.
      void crown(double at, double wide, double h, double z) {
        final last = grid.last, zm = f.headZ + z * k;
        final row = <int>[
          for (var j = 0; j < headCols; j++)
            () {
              final p = corners[last[j]].at;
              return c((p.$1 * wide, f.chinY + h * k, zm + (p.$3 - zm) * wide));
            }(),
        ];
        row.add(row.first);
        grid.add(row);
        rowP.add(at);
      }

      late final int top;
      if (beanie) {
        // The beanie: a turned-up band, then the knit up to a slouchy
        // crown.
        ring(0, 0.001);
        ring(0, 0.017);
        ring(0, 0.02, lift: 0.105);
        ring(0, 0.011, lift: 0.112);
        ring(0.55, 0.015, lift: 0.05);
        ring(0.9, 0.026, lift: 0.02);
        crown(1.1, 0.62, 1.055, -0.05);
        top = c((0, f.chinY + 1.085 * k, f.headZ - 0.07 * k));
      } else {
        // Her hair: drawn back off the face. It starts flat on the skin
        // (an edge standing off the brow reads as a cap's brim) and
        // fills out over the head.
        ring(0, -0.014);
        ring(0, 0.004);
        ring(0.25, 0.016);
        ring(0.62, 0.03);
        ring(0.95, 0.036);
        crown(1.04, 0.84, 1.018, -0.06);
        crown(1.12, 0.62, 1.066, -0.07);
        top = c((0, f.chinY + 1.09 * k, f.headZ - 0.08 * k));
      }
      grid.add([for (var j = 0; j <= headCols; j++) top]);
      rowP.add(1.2);
      _sheet(
        'cap',
        PAtlas.cap,
        grid,
        colP: [for (var j = 0; j <= headCols; j++) headDeg(j)],
        rowP: rowP,
      );
    }
    if (!beanie) {
      // Her ponytail, from the back of the head down to the shoulders.
      double back(double h) => f.headZ + form.headShare(180, h).$2 * k;
      final grid = <List<int>>[];
      final rowP = <double>[];
      // (Its root is inside the hair, so it comes out of it gathered.)
      // Under a hat it is tied lower: it hangs from below the hat's edge.
      final tie = math.min(0.72, tieUnder(180));
      double at(double h) => tie + (h - 0.72) * (tie + 0.36) / 1.08;
      double out(double h, double own) =>
          tie == 0.72 ? own : math.min(own, back(at(h).clamp(0.1, 0.7)) - 0.05);
      final root = c((
        0,
        f.chinY + tie * k,
        back(math.max(0.1, tie)) + (tie == 0.72 ? 0.01 : 0.025),
      ));
      grid.add([for (var j = 0; j <= 5; j++) root]);
      rowP.add(0.74);
      for (final (h, zc, r) in [
        (0.69, back(0.7) - 0.03, 0.032),
        (0.59, back(0.6) - 0.066, 0.043),
        (0.4, back(0.5) - 0.094, 0.05),
        (0.12, back(0.5) - 0.084, 0.043),
        (-0.1, back(0.45) - 0.058, 0.026),
      ]) {
        final row = <int>[
          for (var j = 0; j < 5; j++)
            c((
              r * 1.1 * math.sin(j * 2 * math.pi / 5),
              f.chinY + at(h) * k,
              out(h, zc) - r * 0.8 * math.cos(j * 2 * math.pi / 5),
            )),
        ];
        row.add(row.first);
        grid.add(row);
        rowP.add(h);
      }
      final tip = c((
        0,
        f.chinY + at(-0.26) * k,
        out(-0.26, back(0.45) - 0.045),
      ));
      grid.add([for (var j = 0; j <= 5; j++) tip]);
      rowP.add(-0.2);
      _sheet(
        'pony',
        PAtlas.pony,
        grid,
        colP: const [0, 72, 144, 216, 288, 360],
        rowP: rowP,
      );
    }
  }

  void _build() {
    _trunk();
    _legs();
    _arms();
    shoes.build(this);
    _head();

    _buildHandShapes();
    _keepShape();
    _straightWaist();
  }

  // A row left out under a skirt ([_underSkirt]) goes back in where her
  // shape would be a cm off without it.
  void _keepShape() {
    final s = sheets.firstWhere((s) => s.name == 'trunk');
    while (s.joined.isNotEmpty) {
      var worst = 0, off = 0.0095;
      for (final r in s.joined) {
        var up = r - 1, down = r + 1;
        while (s.joined.contains(up)) {
          up--;
        }
        while (s.joined.contains(down)) {
          down++;
        }
        for (var j = 0; j < s.cols; j++) {
          final a = corners[s.at(up, j)].at, b = corners[s.at(down, j)].at;
          final p = corners[s.at(r, j)].at;
          final k = (a.$2 - p.$2) / (a.$2 - b.$2);
          final x = a.$1 + (b.$1 - a.$1) * k - p.$1;
          final z = a.$3 + (b.$3 - a.$3) * k - p.$3;
          final far = math.sqrt(x * x + z * z);
          if (far > off) (worst, off) = (r, far);
        }
      }
      if (worst == 0) return;
      s.joined = {...s.joined}..remove(worst);
    }
  }

  /// The most triangles a figure is, all it wears with it.
  static const most = 3000;

  // The one top still over [most] on a skirt, its lining thinned: the row
  // of its waist that lies on the straight line between the two by it (to
  // a mm) is left out.
  void _straightWaist() {
    if (!f.female || wear.skirt == null || !overHips) return;
    const lining = 2 * LowSkirtBody.cols;
    if (_count() + LowSkirtBody.most - lining <= most) return;
    final s = sheets.firstWhere((s) => s.name == 'trunk');
    var best = 0, off = 0.0015;
    for (var r = marks['arm']! + 1; r < marks['hem']!; r++) {
      var far = 0.0;
      for (var j = 0; j < s.cols; j++) {
        final a = corners[s.at(r - 1, j)].at, b = corners[s.at(r + 1, j)].at;
        final way = _sub(b, a), to = _sub(corners[s.at(r, j)].at, a);
        final k = _dot(to, way) / _dot(way, way);
        far = math.max(far, _len(_sub(to, _mul(way, k))));
      }
      if (far < off) (best, off) = (r, far);
    }
    if (best > 0) s.joined = {best};
  }

  /// A sheet's triangles, wound facing out, as numbers into [s.ids].
  /// [whole]: the rows a skirt hides ([PSheet.joined]) too.
  List<int> triangles(PSheet s, List<V3> at, {bool whole = false}) {
    // Which way round faces out: by the faces' normals against the way
    // out from each row's middle (a tube is wound one way throughout).
    V3 p(int i, int j) => at[s.at(i, j)];
    var sum = 0.0;
    final tris = <int>[];
    for (var i = 0; i + 1 < s.rows; i++) {
      if (!whole && s.joined.contains(i)) continue;
      var next = i + 1;
      while (!whole && s.joined.contains(next)) {
        next++;
      }
      var mid = (0.0, 0.0, 0.0);
      for (var j = 0; j + 1 < s.cols; j++) {
        mid = _add(mid, _add(p(i, j), p(next, j)));
      }
      mid = _mul(mid, 1 / (2 * (s.cols - 1)));
      if (s.mid case final id?) mid = at[id];
      for (var j = 0; j + 1 < s.cols; j++) {
        if (s.hole?.call(i, j) ?? false) continue;
        final a = i * s.cols + j, b = next * s.cols + j, c = b + 1, d = a + 1;
        for (final (x, y, z) in [(a, b, c), (a, c, d)]) {
          final ix = s.ids[x], iy = s.ids[y], iz = s.ids[z];
          if (ix == iy || iy == iz || ix == iz) continue;
          final n = _cross(_sub(at[iy], at[ix]), _sub(at[iz], at[ix]));
          final m = _mul(_add(_add(at[ix], at[iy]), at[iz]), 1 / 3);
          sum += _dot(n, _sub(m, mid));
          tris.addAll([x, y, z]);
        }
      }
    }
    if (s.built) return tris;
    if (s.face != 0) {
      // (By which way it faces, up or down.)
      sum = 0;
      for (var i = 0; i < tris.length; i += 3) {
        final a = at[s.ids[tris[i]]];
        final n = _cross(
          _sub(at[s.ids[tris[i + 1]]], a),
          _sub(at[s.ids[tris[i + 2]]], a),
        );
        sum += s.face == 2 ? n.$3 : n.$2;
      }
      if (s.face < 0) sum = -sum;
    }
    if (!s.wound && (sum < 0) != s.flip) {
      for (var i = 0; i < tris.length; i += 3) {
        final t = tris[i + 1];
        tris[i + 1] = tris[i + 2];
        tris[i + 2] = t;
      }
    }
    return tris;
  }

  /// How many triangles it is.
  late final int triangleCount = _count();

  int _count() {
    final at = [for (final c in corners) c.at];
    return [
      ...sheets,
      ...hairSheets,
      ...beardSheets,
      ...hatSheets,
      ...glassSheets,
      ...lensSheets,
      ...allGear,
    ].fold(0, (a, s) => a + triangles(s, at).length ~/ 3);
  }

  // The sliders move the hips and the legs each by a rule of its own:
  // over the thighs' upper part what they do passes smoothly from the one
  // to the other, so the outline has no step where the legs begin.
  void _blendThighs(List<V3> at) {
    V3 moved(int id) => _sub(at[id], corners[id].at);
    for (final s in sheets) {
      if (s.name != 'leg') continue;
      final end = f.crotchY - 0.17 * f.height / 1.7;
      final side = s.cols ~/ 2;
      double y(int row) => corners[s.ids[row * s.cols + side]].at.$2;
      var last = 1;
      while (last + 1 < s.rows && y(last) > end) {
        last++;
      }
      // (Shorts that end up there have no thigh to pass on to.)
      if (y(last) > end + 0.05) continue;
      final top = y(0), low = y(last);
      for (var j = 0; j + 1 < s.cols; j++) {
        final a = moved(s.ids[j]), b = moved(s.ids[last * s.cols + j]);
        for (var i = 1; i < last; i++) {
          final id = s.ids[i * s.cols + j];
          final k = ((top - y(i)) / (top - low)).clamp(0.0, 1.0);
          at[id] = _add(corners[id].at, _add(_mul(a, 1 - k), _mul(b, k)));
        }
      }
    }
  }

  /// Where every corner is on [spec]'s body, and its normal.
  /// [shape] and [tweaks]: the figure's own sliders (`ps2_reach.dart`).
  (List<V3>, List<V3>) place(
    FacetSpec spec, {
    RBodyShape shape = const RBodyShape(),
    BodyTweaks tweaks = const BodyTweaks(),
  }) {
    final fit = RFit(f, realisticBase(sex), spec);
    final at = <V3>[];
    for (final c in corners) {
      var p = fit.place(
        c,
        ps2Shaped(c, f, cheek, shape, tweaks, drape: top.drape),
      );
      // (However thick the legs are made, each stays on its own side.)
      if (c.leg > 0 && c.side != 0 && !c.foot && p.$1 * c.side < 0.0006) {
        p = (0.0006 * c.side, p.$2, p.$3);
      }
      at.add(p);
    }
    _blendThighs(at);
    if (hairSheets.isNotEmpty) _overClothes(at);
    return (at, normalsAt(at));
  }

  /// Every corner's normal with the corners at [at].
  List<V3> normalsAt(List<V3> at) {
    final nor = List<V3>.filled(at.length, (0.0, 0.0, 0.0));
    for (final s in [
      ...sheets,
      ...hairSheets,
      ...beardSheets,
      ...hatSheets,
      ...glassSheets,
      ...lensSheets,
      ...allGear,
      ...handSheets.values.expand((l) => l),
    ]) {
      if (s.flip || s.face < 0) continue;
      final t = triangles(s, at);
      for (var i = 0; i < t.length; i += 3) {
        final a = s.ids[t[i]], b = s.ids[t[i + 1]], c = s.ids[t[i + 2]];
        final n = _cross(_sub(at[b], at[a]), _sub(at[c], at[a]));
        for (final v in [a, b, c]) {
          nor[v] = _add(nor[v], n);
        }
      }
    }
    _outward.forEach((c, mid) => nor[c] = _sub(at[c], at[mid]));
    _likeBase.forEach((c, base) => nor[c] = nor[base]);
    _likeBases.forEach((c, bases) {
      var n = (0.0, 0.0, 0.0);
      for (final (b, w) in bases) {
        n = _add(n, _mul(_unit(nor[b]), w));
      }
      nor[c] = n;
    });
    return [for (final n in nor) _unit(n)];
  }

  /// The one piece a body of [spec] is: every sheet, each corner written
  /// once for each sheet it is in (its place in the picture is the
  /// sheet's).
  ///
  /// Without [hands] it has none: they are pieces of their own
  /// ([handParts]). Without [face] it has a gap where the face goes, a
  /// piece of its own too ([facePart]). Without [trousers] it has a gap
  /// where they go (`LowPanelPiece.trousersPart`), without [top] one
  /// where that goes (`LowTopPiece.topPart`), without [shoes]
  /// where they do (`LowShoePiece.shoePart`). [whole]: with the rows a
  /// skirt hides, for the skirt to be cut to. [sided]: on a picture whose
  /// right half is the right limbs' own ([Ps2Picture.right]).
  RPart part(
    FacetSpec spec, {
    bool hands = true,
    bool face = true,
    bool trousers = true,
    bool top = true,
    bool shoes = true,
    bool whole = false,
    bool sided = false,
    RBodyShape shape = const RBodyShape(),
    BodyTweaks tweaks = const BodyTweaks(),
  }) {
    final (at, nor) = place(spec, shape: shape, tweaks: tweaks);
    final part = RPart('body', RPage.skin, zone: 'body');
    for (final s in sheets) {
      if (!hands && s.name == 'hand') continue;
      _write(
        part,
        s,
        at,
        nor,
        keep: !face && s.name == 'head'
            ? (i, j) => !_inFace(i, j)
            : (!trousers || !top || !shoes) &&
                  const ['trunk', 'leg', 'arm', 'shoe', 'heel'].contains(s.name)
            ? (i, j) =>
                  (trousers || !isTrousers(s, i, j)) &&
                  (top || !isTop(s, i, j)) &&
                  (shoes || !isShoe(s, i, j))
            : null,
        whole: whole,
        box: _half(s, sided),
      );
    }
    return part;
  }

  /// The part of the picture the face's own picture is of (texels of the
  /// whole one): the same texels, so the face runs into the head with no
  /// line round it.
  static const faceBox = PRect(320, 0, 128, 128, 0);

  // The head's squares that are the face: the front, chin to brow.
  static bool _inFace(int i, int j) =>
      i < 10 && j >= headCols ~/ 2 - 3 && j < headCols ~/ 2 + 3;

  /// The figure as it is under the clear plastic it has on (itself, if it
  /// has none on).
  late final Ps2Model inside = switch (wear.beneath) {
    final LowWear w => Ps2Model.of(sex, outfit, _headOf, w),
    _ => this,
  };

  /// The clear plastic it has on: a piece of its own (`film`) over
  /// [inside], on its own picture (`lowFilmPicture`); null: none.
  RPart? filmPart(
    FacetSpec spec, {
    RBodyShape shape = const RBodyShape(),
    BodyTweaks tweaks = const BodyTweaks(),
  }) {
    if (wear.beneath == null) return null;
    final top = wear.clearAt(PartSlot.top);
    final bottom = wear.clearAt(PartSlot.bottom);
    final (on, nor) = place(spec, shape: shape, tweaks: tweaks);
    // (Clear of what is beneath it: both lie close on the shoulders.)
    const off = 0.009;
    final at = [for (final (i, p) in on.indexed) _add(p, _mul(nor[i], off))];
    if (top) {
      // (From its collar's foot down over the shoulders what is beneath may
      // be cut higher, or stand further out, than it is: there it is as far
      // out from the same place on that.)
      final (under, out) = inside.place(spec, shape: shape, tweaks: tweaks);
      final own = sheets.firstWhere((s) => s.name == 'trunk');
      final its = inside.sheets.firstWhere((s) => s.name == 'trunk');
      final moved = <int>{};
      for (var r = -1; r <= 2; r++) {
        for (var j = 0; j < own.cols; j++) {
          final i = own.ids[(marks['arm']! + r) * own.cols + j];
          final k = its.ids[(inside.marks['arm']! + r) * its.cols + j];
          if (!moved.add(i)) continue;
          final short = off - _dot(_sub(at[i], under[k]), out[k]);
          if (short > 0) at[i] = _add(at[i], _mul(out[k], short));
        }
      }
    }
    final part = RPart(
      'film',
      RPage.film,
      slot: (top ? PartSlot.top : PartSlot.bottom).name,
    );
    for (final s in sheets) {
      if (!const {'trunk', 'arm', 'leg'}.contains(s.name)) continue;
      _write(
        part,
        s,
        at,
        nor,
        keep: (i, j) => top && isTop(s, i, j) || bottom && isTrousers(s, i, j),
      );
    }
    return part;
  }

  /// The face, a piece of its own (`body_face`) on its own picture, as
  /// on every character: another picture put there changes the face.
  RPart facePart(
    FacetSpec spec, {
    RBodyShape shape = const RBodyShape(),
    BodyTweaks tweaks = const BodyTweaks(),
  }) {
    final (at, nor) = place(spec, shape: shape, tweaks: tweaks);
    final part = RPart('body_face', RPage.face, zone: 'face');
    _write(
      part,
      sheets.firstWhere((s) => s.name == 'head'),
      at,
      nor,
      keep: _inFace,
      box: faceBox,
    );
    return part;
  }

  /// What the pieces in [gear] are called in a file.
  static const gearNames = {
    PartSlot.neck: 'necklace',
    PartSlot.ears: 'earrings',
    PartSlot.wrists: 'bracelets',
    PartSlot.waist: 'belt',
    PartSlot.back: 'bag',
  };

  /// The hair, the hat, the glasses and [gear] that are pieces of their own
  /// (`hair`, `hat`, `glasses` and `glasses_lens`),
  /// each on its own picture.
  List<RPart> headParts(
    FacetSpec spec, {
    RBodyShape shape = const RBodyShape(),
    BodyTweaks tweaks = const BodyTweaks(),
  }) {
    if (hairSheets.isEmpty &&
        hatSheets.isEmpty &&
        glassSheets.isEmpty &&
        beardSheets.isEmpty &&
        gear.isEmpty) {
      return const [];
    }
    final (at, nor) = place(spec, shape: shape, tweaks: tweaks);
    return [
      for (final (name, slot, page, all) in [
        ('hair', PartSlot.hair, RPage.hair, hairSheets),
        ('beard', PartSlot.beard, RPage.beard, beardSheets),
        ('hat', PartSlot.head, RPage.hat, hatSheets),
        ('glasses', PartSlot.face, RPage.frame, glassSheets),
        ('glasses_lens', PartSlot.face, RPage.lens, lensSheets),
        for (final e in gear.entries)
          (gearNames[e.key]!, e.key, RPage.gear, e.value),
      ])
        if (all.isNotEmpty)
          () {
            final part = RPart(name, page, slot: slot.name);
            for (final s in all) {
              _write(
                part,
                s,
                at,
                s.flip || s.face < 0 ? [for (final n in nor) _mul(n, -1)] : nor,
                box: HAtlas.whole,
              );
            }
            return part;
          }(),
    ];
  }

  /// Every hand shape on each side, each a piece of its own
  /// (`mesh_hand_<L|R>_<shape>`), in [ps2HandShapes]' order.
  List<({String side, PHandShape shape, RPart part})> handParts(
    FacetSpec spec, {
    bool sided = false,
  }) {
    final (at, nor) = place(spec);
    return [
      for (final side in const ['L', 'R'])
        for (final shape in ps2HandShapes)
          () {
            final part = RPart(
              'mesh_hand_${side}_${shape.name}',
              RPage.skin,
              zone: 'hand',
            );
            final all = shape.name == 'open'
                ? sheets.where((s) => s.name == 'hand')
                : handSheets[shape.name]!;
            for (final s in all) {
              if (s.twin == (side == 'R')) {
                _write(part, s, at, nor, box: _half(s, sided));
              }
            }
            return (side: side, shape: shape, part: part);
          }(),
    ];
  }

  // The picture [s] is on: the whole of it, or (each side with its own
  // half) its left or its right one.
  static PRect _half(PSheet s, bool sided) => PRect(
    sided && s.twin ? -PAtlas.size : 0,
    0,
    sided ? PAtlas.size * 2 : PAtlas.size,
    PAtlas.size,
    0,
  );

  // Only the squares [keep] says (all of them without it), on the
  // picture that is the part [box] of the whole one.
  void _write(
    RPart part,
    PSheet s,
    List<V3> at,
    List<V3> nor, {
    bool Function(int i, int j)? keep,
    PRect box = const PRect(0, 0, PAtlas.size, PAtlas.size, 0),
    bool whole = false,
  }) {
    final all = triangles(s, at, whole: whole);
    final tris = s.thin?.call(all) ?? all;
    // (A triangle's first corner is its square's.)
    final use = [
      for (var t = 0; t < tris.length; t += 3)
        if (keep?.call(tris[t] ~/ s.cols, tris[t] % s.cols) ?? true)
          for (var k = 0; k < 3; k++) tris[t + k],
    ];
    final used = keep == null && s.thin == null && (whole || s.joined.isEmpty)
        ? null
        : use.toSet();
    final to = <int, int>{};
    for (var i = 0; i < s.rows; i++) {
      for (var j = 0; j < s.cols; j++) {
        final c = i * s.cols + j;
        if (used != null && !used.contains(c)) continue;
        final n = s.ids[c];
        if (s.uv case final uv?) {
          to[c] = part.add(
            at[n],
            nor[n],
            uv[c].$1,
            uv[c].$2,
            corners[n].weight,
          );
          continue;
        }
        to[c] = part.add(
          at[n],
          nor[n],
          (s.rect.x +
                  s.rect.pad +
                  s.us[j] * (s.rect.w - 2 * s.rect.pad) -
                  box.x) /
              box.w,
          (s.rect.y +
                  s.rect.pad +
                  s.vs[i] * (s.rect.h - 2 * s.rect.pad) -
                  box.y) /
              box.h,
          corners[n].weight,
        );
      }
    }
    part.idx.addAll([for (final t in use) to[t]!]);
  }
}
