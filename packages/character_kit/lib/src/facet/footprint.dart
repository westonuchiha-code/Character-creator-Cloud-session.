// What a character's foot leaves on the ground: how long and wide its own
// shoe's sole (or its bare foot) is and where it stands, measured on the
// mesh as it is built for that body and its sliders, so a print is always
// the size of that character's foot. The marks themselves (blood, mud...) are
// painted from it: vfx_kit's shoe prints.
import 'dart:math' as math;

import 'body.dart' show Tex, buildShoe;
import 'body_blood.dart' show BodyPoint, mainJointOf;
import 'mesh.dart';
import 'parts.dart';
import 'realistic/body_shape.dart';
import 'spec.dart';

/// The ground pattern of a sole: which tread is painted in its print.
const footTreads = <String, String>{
  'platform': 'bars',
  'skate': 'waffle',
  'highTop': 'diamond',
  'shoe_work_boot_timber': 'lug',
  'shoe_sneaker_white_chunky': 'wave',
  'shoe_heel_low': 'plain',
  'shoe_skate_puffy': 'waffle',
  'shoe_grind_plate': 'grind',
  'shoe_heel_wheel': 'wheel',
  'shoe_skate_suede_low': 'hex',
  'shoe_skate_mid': 'waffle',
  'shoe_runner_chunky_2k': 'runner',
  'shoe_platform_hi_quilted': 'bars',
  'shoe_barefoot': 'bare',
  'r_sneaker_white': 'wave',
  'r_hightop_black': 'diamond',
  'r_skate_navy': 'waffle',
  'r_boot_tan': 'lug',
  'r_bare': 'bare',
  'r_outfit': 'waffle',
};

/// The left foot's print: how big it is and where it is made.
class FootSole {
  const FootSole(
    this.shoe,
    this.label, {
    required this.length,
    required this.breadth,
    required this.x,
    required this.z,
  });

  /// The shoe's part id (`r_bare`: a realistic bare foot, `r_outfit`:
  /// the shoes of a realistic low-poly outfit), and its name.
  final String shoe, label;

  /// How long and wide the sole is on the ground, metres.
  final double length, breadth;

  /// The middle of the print from under the character's middle, metres
  /// ([x] out to its side, [z] forward), standing.
  final double x, z;

  /// The tread painted in it.
  String get tread => footTreads[shoe] ?? 'waffle';

  /// Measured on the corners [each] gives (metres, the foot to the +x
  /// side): the low part of them, all but the curl of the toe.
  static FootSole of(
    String shoe,
    String label,
    void Function(void Function(BodyPoint p) corner) each,
  ) {
    final all = <BodyPoint>[];
    each(all.add);
    var low = double.infinity;
    var z0 = double.infinity, z1 = -double.infinity;
    for (final p in all) {
      low = math.min(low, p.$2);
      z0 = math.min(z0, p.$3);
      z1 = math.max(z1, p.$3);
    }
    var x0 = double.infinity, x1 = -double.infinity;
    for (final p in all) {
      if (p.$2 > low + (z1 - z0) * 0.09) continue;
      x0 = math.min(x0, p.$1);
      x1 = math.max(x1, p.$1);
    }
    return FootSole(
      shoe,
      label,
      length: (z1 - z0) * 0.97,
      breadth: (x1 - x0) * 0.96,
      x: (x0 + x1) / 2,
      z: (z0 + z1) / 2,
    );
  }
}

/// The sole of the shoes [spec] wears.
FootSole facetSole(FacetSpec spec) {
  final s = spec.jointed();
  final id = s.shoePart ?? s.shoes.name;
  final b = FacetBuilder(Tex.page.toDouble());
  buildShoe(b, s, 1);
  return FootSole.of(id, FacetParts.shoes(id)?.label ?? id, (corner) {
    b.eachPoly((c) {
      for (final p in c) {
        corner((p.x, p.y, p.z));
      }
    });
  });
}

/// The sole of what a realistic [body] has on its feet.
FootSole realisticSole(RealisticBody body) {
  RPart? part;
  var id = 'r_bare', label = 'Bare feet';
  if (body.ps2 != null) {
    part = body.parts.first;
    id = 'r_outfit';
    label = 'Outfit shoes';
  }
  for (final p in body.parts) {
    if (body.ps2 == null && p.zone == 'footL') part = p;
  }
  for (final a in body.accessories) {
    if (a.slot != 'shoes') continue;
    part = a.part;
    id = a.id;
    label = a.label;
  }
  final p = part!;
  return FootSole.of(id, label, (corner) {
    for (var i = 0; i < p.count; i++) {
      if (mainJointOf(p.joints, p.weights, i) != FJ.footL) continue;
      corner((p.pos[i * 3], p.pos[i * 3 + 1], p.pos[i * 3 + 2]));
    }
  });
}
