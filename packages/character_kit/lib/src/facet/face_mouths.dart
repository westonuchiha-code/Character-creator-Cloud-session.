import 'emotion.dart';
import 'painter.dart';
import 'spec.dart';

/// Talking mouths for lip sync ([Viseme]: a shape per sound, at normal
/// strength and shouted) and the later expression mouths (a cat's ":3",
/// a triangle shout, a tall scream, a worried grimace). All in PS1
/// texels of the face page, centred on the mouth's line, in the same
/// few colours as the rest of the mouths so a line of speech never
/// jumps in style.

const _white = 0xFFFFFFFF, _dark = 0xFF6E2630, _tongue = 0xFFE8747C;

bool _in(double x, double y, double cx, double cy, double rx, double ry) {
  final dx = (x - cx) / rx, dy = (y - cy) / ry;
  return dx * dx + dy * dy <= 1;
}

bool _inPoly(List<(double, double)> p, double x, double y) {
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

/// An octagon: a rectangle with its corners cut by [cut].
List<(double, double)> _octagon(
  double cx,
  double w,
  double top,
  double bottom,
  double cut,
) => [
  (cx - w + cut, top),
  (cx + w - cut, top),
  (cx + w, top + cut),
  (cx + w, bottom - cut),
  (cx + w - cut, bottom),
  (cx - w + cut, bottom),
  (cx - w, bottom - cut),
  (cx - w, top + cut),
];

/// The box a talking or expression mouth takes, like `gagMouthBox`:
/// half width, corners' height, top, bottom (heights from the mouth's
/// line) and whether it is open; null if [shape] is not one of them.
(double, double, double, double, bool)? talkMouthBox(
  MouthShape shape,
  double wide,
) => switch (shape) {
  MouthShape.vA => (2.6 * wide, 1.2, -2.0, 4.4, true),
  MouthShape.vI => (4.6 * wide, 0.4, -1.2, 2.0, true),
  MouthShape.vU => (1.5, 0.7, -1.1, 2.5, true),
  MouthShape.vE => (3.8 * wide, 0.6, -1.6, 2.8, true),
  MouthShape.vO => (2.2, 0.9, -2.0, 3.8, true),
  MouthShape.vN => (2.8 * wide, 0.1, 0.5, 0.5, false),
  MouthShape.vM => (2.6 * wide, 0.25, 0.25, 0.25, false),
  MouthShape.vF => (3.2 * wide, 0.4, -0.9, 2.6, true),
  MouthShape.vTH => (2.6 * wide, 0.5, -1.0, 2.1, true),
  MouthShape.vL => (2.4 * wide, 1.0, -1.6, 3.6, true),
  MouthShape.vW => (1.1, 0.6, -0.7, 1.9, true),
  MouthShape.vR => (2.0 * wide, 0.8, -1.0, 2.6, true),
  MouthShape.vSH => (2.4 * wide, 0.5, -0.8, 1.8, true),
  MouthShape.vS => (3.4 * wide, 0.4, -0.7, 1.5, true),
  MouthShape.xA => (4.4 * wide, 1.6, -3.4, 6.6, true),
  MouthShape.xI => (5.6 * wide, 0.3, -1.8, 2.6, true),
  MouthShape.xU => (1.8, 0.8, -2.4, 4.0, true),
  MouthShape.xE => (5.2 * wide, 0.5, -1.9, 2.9, true),
  MouthShape.xO => (3.4, 1.2, -3.0, 5.4, true),
  MouthShape.xN => (4.2 * wide, -0.4, 0.5, 0.5, false),
  MouthShape.xM => (4.8 * wide, 0.4, 0.4, 0.4, false),
  MouthShape.xF => (3.6 * wide, 0.6, -1.0, 3.4, true),
  MouthShape.xTH => (3.0 * wide, 0.4, -1.4, 4.8, true),
  MouthShape.xL => (3.4 * wide, 1.2, -2.4, 4.8, true),
  MouthShape.xW => (1.0, 0.7, -0.4, 1.8, true),
  MouthShape.xR => (3.4 * wide, 1.1, -2.0, 4.2, true),
  MouthShape.xSH => (3.6 * wide, 0.6, -1.2, 2.4, true),
  MouthShape.xS => (4.8 * wide, 0.2, -1.3, 1.7, true),
  MouthShape.catSmile => (4.0 * wide, -1.2, 0.4, 0.4, false),
  MouthShape.triangle => (4.5 * wide, -2.2, -2.2, 4.2, true),
  MouthShape.scream => (3.4 * wide, 1.6, -3.6, 6.8, true),
  MouthShape.grimace => (4.6 * wide, 1.4, -0.9, 2.8, true),
  _ => null,
};

/// Draws a talking or expression mouth ([MouthShape.vA] and after)
/// centred on [cx], its line at [my]; false if [look]'s mouth is not
/// one of them. [line] is the mouth's line colour, [light] the skin's
/// highlight.
bool paintTalkMouth(
  Painter p,
  FacetSpec s,
  FaceState look,
  double cx,
  double my,
  double wide,
  int line,
  int light,
) {
  final box = talkMouthBox(look.mouth, wide);
  if (box == null) return false;
  final c = s.palette;
  final (w, _, top0, bottom0, _) = box;
  final top = my + top0, bottom = my + bottom0;
  final grid = mixColor(_white, c.sockShade, 0.7);
  final lip = c.skinShade, lipLine = mixColor(c.skinShade, line, 0.45);

  // The opening, as a lens (an ellipse) or any shape.
  bool Function(double, double) lens(double rx, double ry, double cy) =>
      (x, y) => _in(x, y, cx, cy, rx, ry);
  void fill(bool Function(double, double) f, int col, double y0, double y1) =>
      p.shape(cx - w - 3, y0, cx + w + 3, y1, f, col);
  // Teeth: a white band of the opening, tooth lines through it.
  void teeth(
    bool Function(double, double) f,
    double y0,
    double y1, {
    bool lines = true,
  }) {
    fill(f, _white, y0, y1);
    if (!lines) return;
    for (var x = (cx - w + 1.5).ceilToDouble(); x < cx + w - 1; x += 2) {
      p.shape(x - 0.3, y0, x + 0.3, y1, f, grid);
    }
  }

  // The lips round an opening: a ring of shade, a light on the upper
  // lip's rim and the lower lip's belly.
  void lips(double rx, double ry, double cy, double thick, {double shine = 1}) {
    fill(
      (x, y) =>
          _in(x, y, cx, cy, rx + thick, ry + thick) &&
          !_in(x, y, cx, cy, rx, ry),
      lip,
      cy - ry - thick - 1,
      cy + ry + thick + 1,
    );
    if (shine <= 0) return;
    final hx = (cx - rx * 0.5).roundToDouble();
    p.rect(hx, cy - ry - thick + 0.2, hx + shine, cy - ry - thick + 1, light);
    p.rect(cx - 0.6, cy + ry + thick - 0.9, cx + 0.6, cy + ry + thick, light);
  }

  // Lines of strain pulling out from the corners.
  void pulled(double y, {double rise = 1.4}) {
    for (final d in [-1.0, 1.0]) {
      p.line(cx + d * w, y, cx + d * (w + 1.2), y - rise, line);
    }
  }

  void shadowUnder(double y, [double half = 1.4]) =>
      p.rect(cx - half, y, cx + half, y + 0.8, c.skinShade);
  void outline(bool Function(double, double) f, double y0, double y1) =>
      p.shape(
        cx - w - 3,
        y0 - 1,
        cx + w + 3,
        y1 + 1,
        (x, y) =>
            !f(x, y) &&
            (f(x - 0.8, y) || f(x + 0.8, y) || f(x, y - 0.8) || f(x, y + 0.8)),
        line,
      );
  // A tongue: a rounded tip at ([tx], [ty]), [rx] by [ry], its midline.
  void tongue(double tx, double ty, double rx, double ry, {bool mid = true}) {
    p.ellipse(tx, ty, rx, ry, _tongue);
    if (!mid) return;
    p.rect(
      tx - 0.35,
      ty - ry + 0.6,
      tx + 0.35,
      ty + ry * 0.5,
      mixColor(_tongue, _dark, 0.5),
    );
  }

  switch (look.mouth) {
    // -- The Japanese set.
    case MouthShape.vA:
      final o = lens(w, 3.2, my + 1.2);
      fill(o, _dark, top, bottom);
      teeth(o, top, my - 0.8, lines: false);
      fill(
        (x, y) => o(x, y) && _in(x, y, cx, my + 4.2, 2.0, 1.6),
        _tongue,
        my + 2.4,
        bottom,
      );
    case MouthShape.vI:
      final o = lens(w, 1.6, my + 0.4);
      fill(o, _dark, top, bottom);
      teeth(o, top, my + 0.6);
      p.shape(
        cx - w,
        my + 0.5,
        cx + w,
        my + 1.0,
        o,
        mixColor(_dark, grid, 0.5),
      );
    case MouthShape.vU:
      lips(1.5, 1.8, my + 0.7, 1.0);
      fill(lens(1.5, 1.8, my + 0.7), _dark, top, bottom);
    case MouthShape.vE:
      final o = lens(w, 2.2, my + 0.6);
      fill(o, _dark, top, bottom);
      teeth(o, top, my - 0.2, lines: false);
    case MouthShape.vO:
      final o = lens(2.2, 2.9, my + 0.9);
      lips(2.2, 2.9, my + 0.9, 0.9);
      fill(o, _dark, top, bottom);
      fill(
        (x, y) => o(x, y) && _in(x, y, cx, my + 3.6, 1.5, 1.3),
        _tongue,
        my + 2.2,
        bottom,
      );
    case MouthShape.vN:
      p.path(
        [
          (cx - w, my + 0.1),
          (cx - w * 0.4, my + 0.6),
          (cx + w * 0.4, my + 0.6),
          (cx + w, my + 0.1),
        ],
        line,
        width: 1.1,
      );
      shadowUnder(my + 2.0);
    case MouthShape.vM:
      p.rect(cx - w, my - 0.2, cx + w, my + 0.7, line);
      for (final d in [-1.0, 1.0]) {
        p.rect(cx + d * w - 0.4, my + 0.7, cx + d * w + 0.4, my + 1.3, line);
      }
      p.rect(cx - 1.4, my + 1.0, cx + 1.4, my + 1.6, light);
      shadowUnder(my + 2.2);
    // -- The English extras.
    case MouthShape.vF:
      final o = lens(w, 1.3, my + 0.4);
      fill(o, _dark, top, my + 1.7);
      // The lower lip tucked under the top teeth.
      p.ellipse(cx, my + 2.0, 2.9, 1.1, lip);
      p.rect(cx - 1.0, my + 2.0, cx + 0.2, my + 2.6, light);
      teeth(o, top, my + 1.0);
      p.line(
        cx - w * 0.9,
        my + 1.7,
        cx + w * 0.9,
        my + 1.7,
        lipLine,
        width: 0.8,
      );
    case MouthShape.vTH:
      final o = lens(w, 1.5, my + 0.5);
      fill(o, _dark, top, bottom);
      teeth(o, top, my - 0.1, lines: false);
      tongue(cx, my + 0.9, 1.1, 1.2, mid: false);
    case MouthShape.vL:
      final o = lens(w, 2.6, my + 1.0);
      fill(o, _dark, top, bottom);
      teeth(o, top, my - 0.8, lines: false);
      // The tongue up behind the teeth: its tip against them.
      p.rect(cx - 1.0, my - 0.4, cx + 1.0, my + 1.6, _tongue);
      p.ellipse(cx, my - 0.3, 1.1, 0.8, _tongue);
    case MouthShape.vW:
      lips(1.1, 1.3, my + 0.6, 1.2);
      fill(lens(1.1, 1.3, my + 0.6), _dark, top, bottom);
      for (final (dx, dy) in [
        (-1.0, -1.0),
        (1.0, -1.0),
        (-1.0, 1.0),
        (1.0, 1.0),
      ]) {
        p.line(
          cx + dx * 2.4,
          my + 0.6 + dy * 2.6,
          cx + dx * 3.4,
          my + 0.6 + dy * 3.6,
          lipLine,
          width: 0.8,
        );
      }
    case MouthShape.vR:
      final o = _octagon(cx, w, my - 1.0, my + 2.6, 0.8);
      final ring = _octagon(cx, w + 1.0, my - 2.0, my + 3.6, 1.2);
      p.poly(ring, lip);
      p.poly(o, _dark);
      teeth((x, y) => _inPoly(o, x, y), top, my - 0.1, lines: false);
      p.rect(cx - 1.4, my - 1.9, cx - 0.4, my - 1.2, light);
    case MouthShape.vSH:
      final o = lens(w, 1.3, my + 0.5);
      lips(w, 1.3, my + 0.5, 1.3);
      teeth(o, top, bottom);
      p.shape(cx - w, my + 0.2, cx + w, my + 0.8, o, _dark);
    case MouthShape.vS:
      final o = lens(w, 1.1, my + 0.4);
      outline(o, top, bottom);
      teeth(o, top, bottom);
      p.shape(cx - w, my + 0.1, cx + w, my + 0.7, o, _dark);
    // -- Shouted.
    case MouthShape.xA:
      final o = lens(w, 5.0, my + 1.6);
      fill(o, _dark, top, bottom);
      teeth(o, top, my - 1.6);
      fill(
        (x, y) => o(x, y) && _in(x, y, cx, my + 5.2, 2.8, 2.4),
        _tongue,
        my + 2.6,
        bottom,
      );
      p.rect(
        cx - 0.4,
        my + 3.4,
        cx + 0.4,
        my + 6.0,
        mixColor(_tongue, _dark, 0.5),
      );
    case MouthShape.xI:
      final g = [
        (cx - w, my + 0.3),
        (cx - w * 0.6, my - 1.8),
        (cx + w * 0.6, my - 1.8),
        (cx + w, my + 0.3),
        (cx + w * 0.7, my + 2.6),
        (cx - w * 0.7, my + 2.6),
      ];
      bool o(double x, double y) => _inPoly(g, x, y);
      p.poly(g, _dark);
      teeth(o, top, my + 0.4);
      teeth(o, my + 1.0, bottom);
      pulled(my + 0.3);
    case MouthShape.xU:
      lips(1.8, 3.2, my + 0.8, 1.5);
      fill(lens(1.8, 3.2, my + 0.8), _dark, top, bottom);
      for (final d in [-1.0, 1.0]) {
        p.line(
          cx + d * 3.4,
          my - 1.0,
          cx + d * 4.4,
          my - 1.8,
          lipLine,
          width: 0.8,
        );
        p.line(
          cx + d * 3.4,
          my + 2.6,
          cx + d * 4.4,
          my + 3.4,
          lipLine,
          width: 0.8,
        );
      }
    case MouthShape.xE:
      final o = lens(w, 2.4, my + 0.5);
      fill(o, _dark, top, bottom);
      teeth(o, top, my - 0.2);
      teeth(o, my + 1.5, bottom);
      pulled(my + 0.5);
    case MouthShape.xO:
      final o = lens(3.4, 4.2, my + 1.2);
      lips(3.4, 4.2, my + 1.2, 1.2);
      fill(o, _dark, top, bottom);
      fill(
        (x, y) => o(x, y) && _in(x, y, cx, my + 4.6, 2.2, 1.7),
        _tongue,
        my + 2.8,
        bottom,
      );
    case MouthShape.xN:
      // Shut, humming: a wide closed line over a lower lip pushed out.
      p.ellipse(cx, my + 2.1, 3.2, 1.6, lip);
      p.rect(cx - 1.2, my + 2.4, cx + 0.4, my + 3.1, light);
      p.path(
        [
          (cx - w, my - 0.4),
          (cx - w * 0.5, my + 0.5),
          (cx + w * 0.5, my + 0.5),
          (cx + w, my - 0.4),
        ],
        line,
        width: 1.2,
      );
    case MouthShape.xM:
      // Lips pressed hard and rolled in: a band of lip, a tight line
      // through it, dimples at the ends.
      p.rect(cx - w, my - 1.0, cx + w, my + 1.6, lip);
      p.rect(cx - w * 0.7, my - 1.0, cx - w * 0.1, my - 0.3, light);
      p.rect(cx - w, my + 0.1, cx + w, my + 0.8, line);
      for (final d in [-1.0, 1.0]) {
        p.rect(
          cx + d * (w + 0.6) - 0.5,
          my - 0.2,
          cx + d * (w + 0.6) + 0.5,
          my + 1.0,
          line,
        );
      }
    case MouthShape.xF:
      // Biting the bottom lip: big top teeth hanging over it.
      p.ellipse(cx, my + 2.2, 3.4, 1.5, lip);
      p.rect(cx - 1.4, my + 2.4, cx + 0.2, my + 3.2, light);
      final o = lens(w, 1.6, my + 0.6);
      fill(o, _dark, top, my + 2.2);
      final t = [
        (cx - w + 0.6, my - 0.8),
        (cx + w - 0.6, my - 0.8),
        (cx + w - 1.2, my + 1.9),
        (cx - w + 1.2, my + 1.9),
      ];
      teeth((x, y) => _inPoly(t, x, y), my - 0.8, my + 1.9);
      p.path(
        [(cx - w, my - 0.6), (cx, my - 1.0), (cx + w, my - 0.6)],
        line,
        width: 1,
      );
    case MouthShape.xTH:
      final o = lens(w, 1.8, my + 0.4);
      fill(o, _dark, top, my + 2.2);
      teeth(o, top, my - 0.4);
      // The tongue right out over the lower lip.
      p.rect(cx - 1.8, my + 0.2, cx + 1.8, my + 3.2, _tongue);
      tongue(cx, my + 3.2, 1.8, 1.6);
      p.rect(
        cx - 0.35,
        my + 0.6,
        cx + 0.35,
        my + 3.2,
        mixColor(_tongue, _dark, 0.5),
      );
    case MouthShape.xL:
      final o = lens(w, 3.6, my + 1.2);
      fill(o, _dark, top, bottom);
      teeth(o, top, my - 1.2);
      // The tongue curled up to the teeth.
      p.rect(cx - 1.0, my - 0.2, cx + 1.0, my + 3.2, _tongue);
      tongue(cx, my - 0.2, 1.7, 1.5, mid: false);
      p.rect(
        cx - 0.35,
        my + 0.4,
        cx + 0.35,
        my + 3.0,
        mixColor(_tongue, _dark, 0.5),
      );
    case MouthShape.xW:
      lips(1.0, 1.1, my + 0.7, 2.5, shine: 1.4);
      fill(
        (x, y) =>
            _in(x, y, cx, my + 0.7, 2.4, 2.6) &&
            !_in(x, y, cx, my + 0.7, 1.7, 1.9),
        lipLine,
        my - 2.2,
        my + 3.6,
      );
      fill(lens(1.0, 1.1, my + 0.7), _dark, top, bottom);
    case MouthShape.xR:
      final o = _octagon(cx, w, my - 2.0, my + 4.2, 1.4);
      final ring = _octagon(cx, w + 1.4, my - 3.4, my + 5.6, 1.8);
      p.poly(ring, lip);
      p.poly(o, _dark);
      bool inO(double x, double y) => _inPoly(o, x, y);
      teeth(inO, top, my - 0.6);
      fill(
        (x, y) => inO(x, y) && _in(x, y, cx, my + 4.0, 2.0, 1.5),
        _tongue,
        my + 2.4,
        bottom,
      );
      p.rect(cx - 2.0, my - 3.2, cx - 0.6, my - 2.4, light);
    case MouthShape.xSH:
      final o = lens(w, 1.8, my + 0.6);
      lips(w, 1.8, my + 0.6, 1.7, shine: 1.6);
      teeth(o, top, bottom);
      p.shape(cx - w, my + 0.2, cx + w, my + 1.0, o, _dark);
    case MouthShape.xS:
      final o = lens(w, 1.5, my + 0.2);
      outline(o, top, bottom);
      teeth(o, top, bottom);
      p.shape(cx - w, my - 0.2, cx + w, my + 0.6, o, _dark);
      pulled(my + 0.2, rise: 1.0);
    // -- Expression mouths.
    case MouthShape.catSmile:
      p.path(
        [
          (cx - w, my - 1.2),
          (cx - w * 0.5, my + 1.2),
          (cx, my - 0.2),
          (cx + w * 0.5, my + 1.2),
          (cx + w, my - 1.2),
        ],
        line,
        width: 1.3,
      );
      shadowUnder(my + 2.4, 1.2);
    case MouthShape.triangle:
      final g = [(cx - w, my - 2.2), (cx + w, my - 2.2), (cx, my + 4.2)];
      p.poly(g, _dark);
      teeth((x, y) => _inPoly(g, x, y), top, my - 1.0, lines: false);
      p.path([...g, g.first], line, width: 0.9);
    case MouthShape.scream:
      final o = lens(w, 5.2, my + 1.6);
      outline(o, top, bottom);
      fill(o, _dark, top, bottom);
      teeth(o, top, my - 1.6);
      teeth(o, my + 5.0, bottom);
    case MouthShape.grimace:
      final g = [
        (cx - w, my + 1.4),
        (cx - w * 0.55, my - 0.9),
        (cx - w * 0.18, my - 0.2),
        (cx + w * 0.18, my - 0.9),
        (cx + w * 0.55, my - 0.2),
        (cx + w, my + 1.4),
        (cx + w * 0.75, my + 2.8),
        (cx - w * 0.75, my + 2.8),
      ];
      bool o(double x, double y) => _inPoly(g, x, y);
      p.poly(g, _dark);
      teeth(o, top, my + 1.1);
      p.path(g.sublist(0, 6), line, width: 1.1);
    default:
      return false;
  }
  return true;
}
