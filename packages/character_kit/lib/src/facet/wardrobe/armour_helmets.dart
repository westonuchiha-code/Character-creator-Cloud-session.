import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import '../body.dart';
import '../clear.dart';
import '../mesh.dart';
import '../painter.dart';
import '../parts.dart';
import '../spec.dart';
import 'armour_tops.dart' show armourShine;
import 'hats.dart';

const _white = 0xFFFFFFFF, _black = 0xFF000000;

/// A sallet (owner, 2026-12-17: armour is clothing; the sallet is a
/// Hat): a round steel skull with a ridge over the top, its edge at the
/// brows in front and sweeping down the back of the head into a tail
/// that flares out over the nape. Open in front, so the face shows.
///
/// (Its hat line follows the tail: hair is pressed in under all of it.)
const _salletLine = HatLine(0.42, tilt: 0.56, pad: 0.06);

/// A ring round the head [y] head heights above the chin at its middle,
/// rising [tilt] metres per metre to the front, [extra] head heights out
/// from the head, times [front] at the front and [back] at the back.
List<int> _ring(
  FacetBuilder b,
  FacetSpec s,
  double y,
  double extra, {
  double side = 1,
  double front = 1,
  double back = 1,
  double tilt = 0,
}) {
  final hh = s.head.height;
  final (w, f, bk) = headOutline(s, 0.6);
  final e = extra * hh;
  return [
    for (final p in ringPoints(
      Vector3(0, s.chinY + y * hh, 0),
      8,
      (w + e) * side,
      (f + e) * front,
      (bk + e) * back,
      square: 0.1,
    ))
      b.vert(Vector3(p.x, p.y + tilt * p.z, p.z), hatWt),
  ];
}

void _buildSallet(FacetBuilder b, FacetSpec s) {
  const t = 0.4, pad = 0.05;
  final top = _ring(b, s, 1.12, pad, side: 0.58, front: 0.58, back: 0.6);
  final crown = _ring(b, s, 1.02, pad, side: 0.88, front: 0.88, back: 0.9);
  final mid = _ring(
    b,
    s,
    0.84,
    pad,
    side: 1.02,
    front: 1.02,
    back: 1.04,
    tilt: t * 0.4,
  );
  // The edge: at the brows in front, low at the back.
  final edge = _ring(
    b,
    s,
    0.58,
    pad,
    side: 1.06,
    front: 1.04,
    back: 1.08,
    tilt: t,
  );
  // The tail: out and down at the back, a little out at the sides, a
  // narrow lip in front.
  final tail = _ring(
    b,
    s,
    0.4,
    pad,
    side: 1.22,
    front: 1.08,
    back: 1.7,
    tilt: t * 1.4,
  );
  b.tube(
    [top, crown, mid, edge],
    Tex.extra,
    [0.03, 0.2, 0.4, hatVBand],
    capStart: true,
  );
  final h = HatBuilder(b, s)..brim(edge, tail);
  // (Of glass there is no inside to close: the hair shows through it.)
  if (clearTint(s.clear[PartSlot.head.name]) == null) {
    // (Steeper than the hair's line: down to it at the nape, clear of the
    // brows in front; in the shadow of the under side.)
    h.lining(edge, const HatLine(0.47, tilt: 0.66), v: hatVUnder);
  }
}

/// The sallet's picture (`Tex.extra`): the skull wraps the top rows (the
/// front's middle at [hatFront] across), the tail's top below, its under
/// side last.
void _paintSallet(Painter p, FacetSpec s) {
  final c = s.palette;
  p.region(Tex.extra);
  final w = p.w, h = p.h;
  final band = hatVBand * h, b0 = hatVBrim0 * h, b1 = hatVBrim1 * h;
  final metal = c.hat;
  if (clearTint(s.clear[PartSlot.head.name]) != null) {
    _paintGlass(p, band, b0, b1);
    return;
  }
  p.plotEach(0, 0, w, h, (x, y) {
    // 0 at the front's middle, 1 at the back's.
    var d = (x / w - hatFront) % 1;
    if (d > 0.5) d = 1 - d;
    d *= 2;
    if (y < band) {
      // The skull: lit high on the front, darker round the back and low
      // at the sides; the ridge down its middle, front and back.
      final k = y / band;
      var t = 0.9 - d * 0.45 - math.max(0.0, k - 0.3) * 0.55;
      if (d < 0.05 || d > 0.95) t = 0.98; // the ridge
      if ((d - 0.2).abs() < 0.04 && k > 0.15 && k < 0.65) t = 1;
      if (band - y < 1.2) t = 0.94; // the rolled edge
      return armourShine(metal, t, x, y, false);
    }
    if (y < b0) return armourShine(metal, 0.2, x, y, false);
    if (y < b1) {
      // The tail's top: lit across, the rolled lip at its edge.
      var t = 0.75 - d * 0.25;
      if (b1 - y < 1.2) t = 0.95;
      return armourShine(metal, t, x, y, false);
    }
    // The under side: in the dark.
    return mixColor(metal, _black, 0.65);
  });
  // Rivets round the skull just above the edge (the lining's).
  for (var i = 0; i < 10; i++) {
    final x = (i + 0.5) * w / 10;
    final y = band - 3;
    p.rect(x - 0.5, y, x + 0.5, y + 0.8, mixColor(metal, _white, 0.6));
    p.rect(x - 0.5, y + 0.8, x + 0.5, y + 1.2, mixColor(metal, _black, 0.5));
  }
}

/// The sallet in glass (`FacetSpec.clear['head']`): clear (white: it
/// is drawn in its glass), its ridge, rolled edge and lip as lines in
/// the glass.
void _paintGlass(Painter p, double band, double b0, double b1) {
  final w = p.w, h = p.h;
  const line = 0xFFB4BCC8, soft = 0xFFD6DCE4;
  p.plotEach(0, 0, w, h, (x, y) {
    var d = (x / w - hatFront) % 1;
    if (d > 0.5) d = 1 - d;
    d *= 2;
    if (y < band) {
      if (d < 0.04 || d > 0.96) return soft; // the ridge
      if (band - y < 1.4) return line; // the rolled edge
      return _white;
    }
    if (y < b0) return line;
    if (y < b1) return b1 - y < 1.4 ? line : _white;
    return soft;
  });
}

/// Hats that can be made of glass (opt-in, as clear things are: owner,
/// 2026-12-14; `CharacterDesign.clear['head']`).
const glassHats = {'armour_sallet'};

/// The sallet, for the Hat page.
const armourSallet = AccessoryPart(
  id: 'armour_sallet',
  slot: PartSlot.head,
  label: 'Sallet',
  build: _buildSallet,
  paint: _paintSallet,
  hatLine: _salletLine,
  channels: [ColorChannel.hat],
  colorways: [
    Colorway('Steel', {ColorChannel.hat: 0xFFB4B8BE}),
    Colorway('Dark worn steel', {ColorChannel.hat: 0xFF5C5E64}),
    Colorway('Gold', {ColorChannel.hat: 0xFFD8B04A}),
    Colorway('Bronze', {ColorChannel.hat: 0xFFB0703A}),
    Colorway('Blued steel', {ColorChannel.hat: 0xFF3A4C80}),
    Colorway('Red enamel', {ColorChannel.hat: 0xFFB4232C}),
    Colorway('Verdigris', {ColorChannel.hat: 0xFF4FA08A}),
  ],
);
