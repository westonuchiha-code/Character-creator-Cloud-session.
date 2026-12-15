/// The kitchen's objects (after the owner's second concept pack, sizes
/// translated to our grid and characters: cells 0.5 m, Juno 1.54 m, seats
/// 0.45 m, tables 0.76 m): a stickered fridge, a range with its hob and
/// a kettle that sits on it, a sink cabinet with a tiled top, two wall
/// shelves of sweet jars as one unit, a yellow cafe table, a pink school
/// chair and a blue wooden one, a hanging planter on a wall bracket.
///
/// Appliances stand back against the wall in their cells (their fronts
/// a little forward of the middle). Every layer stands off the one under
/// it (doors, frames, handles proud of their faces), blocks that meet
/// are pushed into each other so the builder cuts what is inside, and
/// crossing members differ in thickness (docs/MODEL_RULES.md). Every
/// picture on them is drawn in code (kg_graphics.dart).
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'catalogue.dart';
import 'skater_art.dart';
import 'kg_shapes.dart';

const _ink = 0xFF2A2436;
const _chrome = 0xFFC8D0DA;
const _dark = 0xFF3A3642;

/// A picture on a box's front: [w] × [h] metres from its top left.
TexMap _face(double w, double h) => TexMap(w, h, u0: -w / 2, v0: h / 2);

/// A handle: a bar [w] × [h] on two stand-offs, its back on the face at
/// [z], its middle at ([x], [y]); [upright]: the bar runs up and down.
void _handle(
  ShapeKit k,
  double x,
  double y,
  double z,
  double len, {
  bool upright = true,
}) {
  final (w, h) = upright ? (0.03, len) : (len, 0.03);
  k.box(w, h, 0.03, _chrome, x, y, z + 0.025);
  final off = len / 2 - 0.03;
  for (final s in [-1.0, 1.0]) {
    k.box(
      0.02,
      0.02,
      0.02,
      _chrome,
      upright ? x : x + s * off,
      upright ? y + s * off : y,
      z + 0.007,
    );
  }
}

/// Four dark feet under a body from [x0]..[x1] and [z0]..[z1], each a
/// cm into its bottom at [bottom].
void _feet(
  ShapeKit k,
  double x0,
  double x1,
  double z0,
  double z1,
  double bottom, {
  double s = 0.06,
}) {
  for (final x in [x0 + s / 2 + 0.01, x1 - s / 2 - 0.01]) {
    for (final z in [z0 + s / 2 + 0.01, z1 - s / 2 - 0.01]) {
      k.box(s, bottom + 0.01, s, _dark, x, (bottom + 0.01) / 2, z);
    }
  }
}

// ------------------------------------------------------------------ fridge

/// A mint fridge: a body with a stepped top, a freezer door and a main
/// door (stickered: drawn into their faces), chrome handles, feet.
void _fridge(ShapeKit k) {
  const c = 0xFF8CCBA0;
  // Body: z -0.47..0.23, y 0.06..1.66.
  k.box(0.76, 1.60, 0.70, c, 0, 0.86, -0.12, tex: 'worn', map: kgGrain);
  k.box(0.70, 0.07, 0.64, c, 0, 1.685, -0.13, tex: 'worn', map: kgGrain);
  _feet(k, -0.38, 0.38, -0.47, 0.23, 0.06);
  // Doors 3.5 cm proud, a 3 cm gap between them.
  const fw = 0.74;
  k.box(
    fw,
    0.44,
    0.04,
    0xFFFFFFFF,
    0,
    1.42,
    0.245,
    tex: 'kt_fridge_top',
    map: _face(fw, 0.44),
  );
  k.box(
    fw,
    1.07,
    0.04,
    0xFFFFFFFF,
    0,
    0.635,
    0.245,
    tex: 'kt_fridge_main',
    map: _face(fw, 1.07),
  );
  _handle(k, -0.31, 1.30, 0.265, 0.16);
  _handle(k, -0.31, 0.98, 0.265, 0.26);
}

// ------------------------------------------------------------------- range

/// The range: an orange body, a dark hob with two pairs of crossed
/// grates, a raised back splash, a control strip with four knobs, an
/// oven door with its window inset behind a frame and a bar handle,
/// side panels (bolt and checks), feet. Things stand on the grates.
const _rangeTop = 0.901;

void _range(ShapeKit k) {
  const c = 0xFFF08A3A, cDark = 0xFFC86A28;
  // Body: x ±0.38, z -0.40..0.26, y 0.06..0.86.
  k.box(0.76, 0.80, 0.66, c, 0, 0.46, -0.07, tex: 'worn', map: kgGrain);
  _feet(k, -0.38, 0.38, -0.40, 0.26, 0.06);
  // The hob (5 mm into the body's top), the splash behind it.
  k.box(0.74, 0.03, 0.625, _dark, 0, 0.87, -0.0525);
  k.box(
    0.76,
    0.13,
    0.04,
    0xFFFFFFFF,
    0,
    0.895,
    -0.38,
    tex: 'kt_range_splash',
    map: _face(0.76, 0.13),
  );
  // Grates: a bar each way per burner, the cross bar a little taller.
  for (final x in [-0.20, 0.20]) {
    for (final z in [-0.22, 0.08]) {
      k.box(0.22, 0.012, 0.02, 0xFF26222E, x, 0.891, z);
      k.box(0.02, 0.016, 0.22, 0xFF26222E, x, 0.893, z);
    }
  }
  // Control strip and knobs.
  k.box(0.76, 0.10, 0.03, cDark, 0, 0.80, 0.27, tex: 'worn', map: kgGrain);
  for (final x in [-0.27, -0.09, 0.09, 0.27]) {
    k.box(0.05, 0.05, 0.03, 0xFFE8E0D8, x, 0.80, 0.293);
    k.box(0.012, 0.03, 0.008, _ink, x, 0.80, 0.311);
  }
  // Oven door, its window set back in a frame, the bar handle.
  k.box(0.66, 0.50, 0.03, c, 0, 0.44, 0.27, tex: 'worn', map: kgGrain);
  k.box(
    0.48,
    0.22,
    0.012,
    0xFFFFFFFF,
    0,
    0.45,
    0.288,
    tex: 'kt_oven_glass',
    map: _face(0.48, 0.22),
  );
  for (final s in [-1.0, 1.0]) {
    k.box(0.53, 0.025, 0.02, cDark, 0, 0.45 + s * 0.1225, 0.29);
    k.box(0.025, 0.22, 0.02, cDark, s * 0.2525, 0.45, 0.29);
  }
  _handle(k, 0, 0.64, 0.285, 0.54, upright: false);
  // Kick strip.
  k.box(0.66, 0.09, 0.02, cDark, 0, 0.125, 0.265);
  // Side panels, 8 mm proud.
  for (final s in [-1.0, 1.0]) {
    k.box(
      0.014,
      0.74,
      0.62,
      0xFFFFFFFF,
      s * 0.384,
      0.47,
      -0.08,
      tex: 'kt_range_side',
      map: const TexMap(0.62, 0.74, u0: -0.31, v0: 0.37),
    );
  }
}

// ------------------------------------------------------------------ kettle

/// A blue enamel kettle: a ten-sided body with a lid and knob, a spout
/// angled up, a wrapped handle on two posts. Its base stands on y = 0.
void _kettle(ShapeKit k) {
  const c = 0xFF4A6EC8;
  k.mesh(
    kgLoft(
      const [
        KgRing(0, 0.085, 0.085),
        KgRing(0.03, 0.10, 0.10),
        KgRing(0.10, 0.096, 0.096),
        KgRing(0.155, 0.064, 0.064),
        KgRing(0.165, 0.056, 0.056),
      ],
      10,
      apexY: 0.165,
    ),
    c,
    tex: 'worn',
    map: kgGrain,
  );
  k.mesh(
    kgLoft(
      [const KgRing(0.0005, 0.085, 0.085)],
      10,
      apexY: 0.0005,
      inward: true,
    ),
    _dark,
  );
  // The lid: a drum on the top, a knob on it.
  kgDrum(k, 0.045, 0.165, 0.178, 0xFF3A5AA8, sides: 10);
  k.box(0.026, 0.026, 0.026, _ink, 0, 0.191, 0);
  // Spout: three chunky steps up and out from the body's side (its
  // first against the facet there, 9.4 cm out; each step thinner).
  k.box(0.036, 0.03, 0.028, c, 0.1125, 0.06, 0);
  k.box(0.032, 0.04, 0.024, c, 0.140, 0.09, 0);
  k.box(0.026, 0.036, 0.020, c, 0.163, 0.122, 0);
  // Handle: two posts up from the top (round the lid), a wrapped grip.
  for (final s in [-1.0, 1.0]) {
    k.box(0.010, 0.09, 0.010, 0xFF8C9096, 0, 0.21, s * 0.051);
  }
  k.box(0.03, 0.026, 0.14, 0xFF3A5AA8, 0, 0.262, 0);
}

// -------------------------------------------------------------------- sink

/// The sink cabinet: a teal body on feet, a face frame with two recessed
/// doors (a star and a bolt), knobs, a tiled top round a steel basin, a
/// tap with its spout, a towel over the front.
void _sink(ShapeKit k) {
  const c = 0xFF2EA8B0, cDark = 0xFF1E7C88;
  // Body: x ±0.49, z -0.42..0.22, y 0.07..0.86.
  k.box(0.98, 0.79, 0.64, c, 0, 0.465, -0.10, tex: 'worn', map: kgGrain);
  _feet(k, -0.49, 0.49, -0.42, 0.22, 0.07, s: 0.07);
  // Face frame (front at 0.24), doors set back (front at 0.23).
  void rail(double w, double h, double x, double y) =>
      k.box(w, h, 0.025, cDark, x, y, 0.2275, tex: 'worn', map: kgGrain);
  rail(0.98, 0.06, 0, 0.78);
  rail(0.98, 0.06, 0, 0.12);
  for (final s in [-1.0, 1.0]) {
    rail(0.035, 0.60, s * 0.4725, 0.45);
  }
  rail(0.025, 0.60, 0, 0.45);
  for (final (s, tex) in [(-1.0, 'kt_door_star'), (1.0, 'kt_door_bolt')]) {
    k.box(
      0.4425,
      0.60,
      0.015,
      0xFFFFFFFF,
      s * 0.23375,
      0.45,
      0.2225,
      tex: tex,
      map: _face(0.4425, 0.60),
    );
    k.box(0.03, 0.03, 0.02, _chrome, s * 0.05, 0.50, 0.237);
  }
  // The tiled top round the basin's hole (x ±0.30, z -0.30..0.10).
  void top(double w, double d, double x, double z) => k.box(
    w,
    0.08,
    d,
    0xFFFFFFFF,
    x,
    0.90,
    z,
    tex: 'kt_counter_tile',
    map: kgGrain,
  );
  top(1.02, 0.15, 0, 0.175);
  top(1.02, 0.14, 0, -0.37);
  for (final s in [-1.0, 1.0]) {
    top(0.21, 0.40, s * 0.405, -0.10);
  }
  // The basin: a steel floor 7.5 cm down, steel liners inside the hole
  // (their tops 5 mm under the tiles).
  k.box(0.60, 0.01, 0.40, 0xFFA8B0BC, 0, 0.86, -0.10);
  k.box(0.60, 0.07, 0.012, 0xFFB8C0CC, 0, 0.90, 0.097);
  k.box(0.60, 0.07, 0.012, 0xFFB8C0CC, 0, 0.90, -0.297);
  for (final s in [-1.0, 1.0]) {
    k.box(0.012, 0.07, 0.388, 0xFFB8C0CC, s * 0.297, 0.90, -0.10);
  }
  // The tap: a base, a neck, the spout over the basin, two knobs.
  k.box(0.08, 0.03, 0.05, _chrome, 0, 0.95, -0.37);
  k.box(0.03, 0.16, 0.03, _chrome, 0, 1.04, -0.37);
  k.box(0.03, 0.03, 0.19, _chrome, 0, 1.105, -0.28);
  k.box(0.03, 0.045, 0.03, _chrome, 0, 1.0725, -0.20);
  for (final s in [-1.0, 1.0]) {
    k.box(0.04, 0.03, 0.04, _chrome, s * 0.11, 0.955, -0.37);
    k.box(0.06, 0.012, 0.014, _chrome, s * 0.11, 0.976, -0.37);
  }
  // A towel over the front edge: a fold on the top, the rest hanging.
  k.box(
    0.18,
    0.325,
    0.012,
    0xFFFFFFFF,
    0.22,
    0.7925,
    0.262,
    tex: 'kt_towel',
    map: _face(0.18, 0.325),
  );
  k.box(0.18, 0.015, 0.046, 0xFFE0408A, 0.22, 0.9475, 0.245);
}

// ----------------------------------------------------------- jar shelves

/// Two wall shelves on L brackets, four jars of sweets on each (one
/// unit: wall face at z = 0, things 1 cm or more off it).
void _jarShelves(ShapeKit k) {
  const wood = 0xFFC08850, metal = 0xFF8C9096;
  for (final (i, y) in [1.40, 1.76].indexed) {
    k.box(0.96, 0.04, 0.24, wood, 0, y, 0.13, tex: 'wood', map: kgGrain);
    for (final s in [-1.0, 1.0]) {
      k.box(0.025, 0.20, 0.012, metal, s * 0.36, y - 0.115, 0.016);
      k.box(0.025, 0.02, 0.20, metal, s * 0.36, y - 0.025, 0.12);
    }
    for (var j = 0; j < 4; j++) {
      final kind = kgJarKinds[i * 4 + j];
      final h = 0.13 + (j.isEven ? 0.02 : 0.0) + (i == 1 && j == 2 ? 0.02 : 0);
      final x = -0.33 + j * 0.22;
      k.box(
        0.095,
        h,
        0.09,
        0xFFFFFFFF,
        x,
        y + 0.02 + h / 2,
        0.13,
        tex: 'kt_jar_$kind',
        map: _face(0.095, h),
      );
      k.box(
        0.085,
        0.025,
        0.08,
        j.isOdd ? 0xFFE8E0D8 : 0xFFB8B4C0,
        x,
        y + 0.02 + h + 0.0095,
        0.13,
        tex: 'worn',
        map: kgGrain,
      );
    }
  }
}

// ------------------------------------------------------------------- table

/// The yellow cafe table: a twelve-sided top with a checked edge, a
/// pedestal with a collar, a cross of feet with pads.
void _table(ShapeKit k) {
  const c = 0xFFF2CC40, r = 0.475;
  k.mesh(
    kgLoft(const [KgRing(0.76, r, r)], 12, apexY: 0.76),
    c,
    tex: 'worn',
    map: const TexMap.mesh(),
  );
  // (The edge: u 0..1 across each panel, v 0..1 down it.)
  final panel = 2 * r * math.sin(math.pi / 12);
  k.mesh(
    kgLoft(
      const [KgRing(0.715, r, r), KgRing(0.76, r, r)],
      12,
      mu: panel,
      mv: 0.045,
    ),
    0xFFFFFFFF,
    tex: 'kt_table_edge',
    map: const TexMap.mesh(),
  );
  k.mesh(
    kgLoft(const [KgRing(0.715, r, r)], 12, apexY: 0.715, inward: true),
    0xFFD8B030,
  );
  k.box(0.07, 0.62, 0.07, c, 0, 0.402, 0, tex: 'worn', map: kgGrain);
  k.box(0.11, 0.05, 0.11, c, 0, 0.085, 0, tex: 'worn', map: kgGrain);
  k.box(0.68, 0.04, 0.05, c, 0, 0.04, 0, tex: 'worn', map: kgGrain);
  k.box(0.05, 0.045, 0.68, c, 0, 0.0405, 0, tex: 'worn', map: kgGrain);
  for (final (x, z) in const [
    (0.31, 0.0),
    (-0.31, 0.0),
    (0.0, 0.31),
    (0.0, -0.31),
  ]) {
    k.box(0.07, 0.025, 0.07, _ink, x, 0.0125, z);
  }
}

// ------------------------------------------------------------------ chairs

/// The pink school chair: a seat at 0.45 m (cream checks at the front),
/// splayed steel legs with dark feet, two back posts, a backrest with a
/// lime bolt.
void _schoolChair(ShapeKit k) {
  const steel = 0xFFB8B4C0;
  k.box(
    0.42,
    0.035,
    0.40,
    0xFFFFFFFF,
    0,
    0.4425,
    0,
    tex: 'kt_chair_seat',
    map: const TexMap(0.42, 0.40, u0: -0.21, v0: -0.20),
  );
  for (final sx in [-1.0, 1.0]) {
    for (final sz in [-1.0, 1.0]) {
      kgLeg(
        k,
        sx * 0.16,
        0.423,
        sz * 0.15,
        sx * 0.19,
        sz * 0.18,
        0.026,
        steel,
        _ink,
      );
    }
    k.box(0.025, 0.36, 0.025, steel, sx * 0.17, 0.635, -0.17);
  }
  k.box(
    0.40,
    0.17,
    0.03,
    0xFFFFFFFF,
    0,
    0.72,
    -0.145,
    tex: 'kt_chair_back',
    map: _face(0.40, 0.17),
  );
}

/// The blue wooden chair: a seat of three planks at 0.45 m, square legs
/// (the back ones run up into the back), side and front stretchers, two
/// back slats.
void _woodChair(ShapeKit k) {
  const c = 0xFF4A78C0, cDark = 0xFF3A60A0;
  for (final z in [-0.14, 0.0, 0.14]) {
    k.box(0.44, 0.035, 0.13, c, 0, 0.4425, z, tex: 'worn', map: kgGrain);
  }
  for (final x in [-0.19, 0.19]) {
    k.box(0.045, 0.44, 0.045, cDark, x, 0.22, 0.17, tex: 'worn', map: kgGrain);
    k.box(0.045, 0.86, 0.045, cDark, x, 0.43, -0.18, tex: 'worn', map: kgGrain);
    k.box(0.03, 0.03, 0.33, cDark, x, 0.15, -0.005, tex: 'worn', map: kgGrain);
  }
  k.box(0.36, 0.035, 0.03, cDark, 0, 0.20, 0.17, tex: 'worn', map: kgGrain);
  for (final y in [0.62, 0.77]) {
    k.box(0.40, 0.07, 0.025, c, 0, y, -0.18, tex: 'worn', map: kgGrain);
  }
}

// ----------------------------------------------------------------- planter

/// A hanging planter: a wall bracket and its arm, three cords down to a
/// checked pot, a tassel under it, trailing vines (wall face at z = 0).
void _planter(ShapeKit k) {
  const metal = 0xFF5A5662, cord = 0xFFD8C4A0;
  const z = 0.25, rim = 1.52;
  k.box(0.05, 0.12, 0.012, metal, 0, 2.02, 0.016);
  k.box(0.03, 0.03, 0.26, metal, 0, 2.05, 0.14);
  k.box(0.012, 0.05, 0.012, metal, 0, 2.02, z);
  // Cords from under the hook down to the rim (each starts 6 mm out from
  // the hook's line: they touch nowhere but the pot).
  for (var i = 0; i < 3; i++) {
    final t = i * 2 * math.pi / 3 + 0.3;
    final sx = math.sin(t), sz = math.cos(t);
    kgRod(
      k,
      Vector3(sx * 0.010, 1.988, z + sz * 0.010),
      Vector3(sx * 0.11, rim + 0.007, z + sz * 0.11),
      0.008,
      cord,
    );
  }
  // The pot (eight sides, the checks a panel each), its soil, its bottom.
  k.mesh(
    kgLoft(
      const [
        KgRing(1.40, 0.065, 0.065, cz: z),
        KgRing(1.47, 0.11, 0.11, cz: z),
        KgRing(rim, 0.12, 0.12, cz: z),
        KgRing(rim, 0.10, 0.10, cz: z),
        KgRing(1.505, 0.10, 0.10, cz: z),
      ],
      8,
      mu: 0.09,
      mv: 0.06,
    ),
    0xFFFFFFFF,
    tex: 'kt_pot',
    map: const TexMap.mesh(),
  );
  k.mesh(
    kgLoft(
      const [KgRing(1.40, 0.065, 0.065, cz: z)],
      8,
      apexY: 1.40,
      inward: true,
    ),
    0xFFC8306A,
  );
  k.mesh(
    kgLoft(const [KgRing(1.505, 0.10, 0.10, cz: z)], 8, apexY: 1.505),
    0xFF4A3424,
  );
  k.box(0.03, 0.10, 0.03, cord, 0, 1.35, z);
  // Leaves: a few up from the soil, strands trailing down the sides.
  for (var i = 0; i < 4; i++) {
    final a = i * math.pi / 2 + 0.4;
    k.box(
      0.05,
      0.07,
      0.008,
      i.isEven ? 0xFF5AB04A : 0xFF3E8A3A,
      math.sin(a) * 0.05,
      1.545,
      z + math.cos(a) * 0.05,
      turnY: a,
    );
  }
  for (final (a, n) in const [(0.9, 5), (2.6, 4), (4.4, 6), (5.6, 3)]) {
    final r = 0.15, x = math.sin(a) * r, zz = z + math.cos(a) * r;
    final len = n * 0.065;
    k.box(0.006, len, 0.006, 0xFF3E8A3A, x, rim - len / 2, zz);
    for (var j = 0; j < n; j++) {
      k.box(
        0.045,
        0.045,
        0.008,
        j.isEven ? 0xFF5AB04A : 0xFF8CD05A,
        x + (j.isEven ? -0.031 : 0.031) * math.cos(a),
        rim - 0.03 - j * 0.065,
        zz - (j.isEven ? -0.031 : 0.031) * math.sin(a),
        turnY: a,
      );
    }
  }
}

// --------------------------------------------------------------- catalogue

/// The kitchen's objects, in the order of the picture grid.
final kitchenObjects = <RoomObjectType>[
  // 2 × 2 cells: 0.76 × 0.70 × 1.72 m, taller than Juno (1.54 m).
  RoomObjectType(
    'ktFridge',
    'Stickered fridge',
    'Kitchen',
    2,
    2,
    1.72,
    _fridge,
    tags: const RoomTags(storage: true),
  ),
  // The hob 0.90 m up (a counter's height); a kettle or a pot stands on
  // its grates.
  RoomObjectType(
    'ktRange',
    'Range',
    'Kitchen',
    2,
    2,
    0.96,
    _range,
    tags: const RoomTags(surfaceTop: _rangeTop),
  ),
  RoomObjectType(
    'ktKettle',
    'Kettle',
    'Kitchen',
    1,
    1,
    0.275,
    _kettle,
    small: true,
  ),
  RoomObjectType('ktSink', 'Sink cabinet', 'Kitchen', 2, 2, 1.12, _sink),
  // Two shelves of jars, one wall thing (2 cells: 0.96 m).
  RoomObjectType(
    'ktJarShelves',
    'Jar shelves',
    'Wall',
    2,
    1,
    1.97,
    _jarShelves,
    mount: RoomMount.wall,
  ),
  // 0.95 m across, its top at 0.76 m.
  RoomObjectType(
    'ktTable',
    'Yellow cafe table',
    'Furniture',
    2,
    2,
    0.76,
    _table,
    tags: const RoomTags(surfaceTop: 0.76),
  ),
  RoomObjectType(
    'ktSchoolChair',
    'Pink school chair',
    'Seats',
    1,
    1,
    0.815,
    _schoolChair,
    tags: const RoomTags(seats: [SeatSpot(0, 0.46, 0.03)]),
  ),
  RoomObjectType(
    'ktWoodChair',
    'Blue wooden chair',
    'Seats',
    1,
    1,
    0.86,
    _woodChair,
    tags: const RoomTags(seats: [SeatSpot(0, 0.46, 0.03)]),
  ),
  RoomObjectType(
    'ktPlanter',
    'Hanging planter',
    'Wall',
    1,
    1,
    2.08,
    _planter,
    mount: RoomMount.wall,
  ),
];
