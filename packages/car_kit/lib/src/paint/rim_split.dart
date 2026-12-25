/// Rims in one colour at the front and another at the back. The four
/// wheels share one picture (the page's wheel tiles), so a split is
/// done in the wheels' own vertex colours: the tiles are painted in a
/// colour both rim colours can be tinted down from ([rimBase]), and each
/// wheel's rim faces are tinted to their own ([tintRims]). A car with
/// no split is built exactly as before.
library;

import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

import '../design.dart';
import '../geometry.dart' show Tex;
import 'page.dart';

/// Whether the rear rims have a colour of their own (the channel
/// 'rimRear') or the front's ('rim').
enum RimSplit {
  match('Same as the front', 'All four rims in the rims\' colour'),
  own(
    'Their own colour',
    'The rear rims in the rear rims\' colour (painted rims; a chrome, '
        'gold or gunmetal finish is one metal all round)',
  );

  const RimSplit(this.label, this.note);
  final String label, note;

  static const slot = 'rimRear';

  /// The rear rims' colour channel.
  static const channel = 'rimRear';

  static RimSplit of(CarDesign d) => d.parts[slot] == own.name ? own : match;
}

/// The colour the wheel tiles are painted in for rims of [front] and
/// [rear]: each channel the brighter of the two, so both can be reached
/// by tinting down.
int rimBase(int front, int rear) {
  int hi(int s) {
    final a = front >> s & 255, b = rear >> s & 255;
    return a > b ? a : b;
  }

  return 0xFF000000 | hi(16) << 16 | hi(8) << 8 | hi(0);
}

bool _in(Tex t, double u, double v) =>
    u >= t.x && u <= t.x + t.w && v >= t.y && v <= t.y + t.h;

/// Tints [m]'s rim faces (a wheel's mesh, its light baked) from [base]
/// to [color]: the faces skinned from the rims' paint tiles, and those
/// of the wheel's round picture inside [reach] of the tyre's radius
/// (the rim's edge; inside a polished lip: [lip] false). The tyre, the
/// brake and the dark parts keep their own.
void tintRims(
  Mesh m,
  int color,
  int base, {
  required double reach,
  required bool lip,
}) {
  final colors = m.colors;
  if (colors == null || color == base) return;
  double k(int s) {
    final b = base >> s & 255;
    return b == 0 ? 1 : (color >> s & 255) / b;
  }

  final kr = k(16), kg = k(8), kb = k(0);
  final uv = m.uvs, idx = m.indices;
  final done = Uint8List(colors.length);
  const w = Atlas.wheel;
  for (var i = 0; i + 2 < idx.length; i += 3) {
    // (Where the triangle's middle is on the page, in texels.)
    var u = 0.0, v = 0.0;
    for (var j = 0; j < 3; j++) {
      u += uv[idx[i + j] * 2] * pageTexels / 3;
      v += uv[idx[i + j] * 2 + 1] * pageTexels / 3;
    }
    var rim =
        _in(Atlas.rimPaint, u, v) ||
        _in(Atlas.rimDeep, u, v) ||
        (lip && _in(Atlas.rimLip, u, v));
    if (!rim && _in(w, u, v)) {
      final dx = (u - w.x) / w.w - 0.5, dy = (v - w.y) / w.h - 0.5;
      rim = dx * dx + dy * dy < reach * reach / 4;
    }
    if (!rim) continue;
    for (var j = 0; j < 3; j++) {
      final at = idx[i + j];
      if (done[at] != 0) continue;
      done[at] = 1;
      final c = colors[at];
      colors[at] =
          c & 0xFF000000 |
          ((c >> 16 & 255) * kr).round().clamp(0, 255) << 16 |
          ((c >> 8 & 255) * kg).round().clamp(0, 255) << 8 |
          ((c & 255) * kb).round().clamp(0, 255);
    }
  }
}
