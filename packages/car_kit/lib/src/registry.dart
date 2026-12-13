/// What a car is made of: its slots and their options, colour channels,
/// colourways and the creator's categories; and what makes a design
/// buildable ([CarKit.validate], [CarKit.repair], [CarKit.shuffle]).
library;

import 'dart:math' as math;

import 'bodies/bodies.dart';
import 'body_mounts.dart';
import 'design.dart';
import 'mounts.dart';

/// One choice in a slot.
class CarOption {
  const CarOption(
    this.id,
    this.label, {
    this.note = '',
    this.needs = const {},
    this.bodies = const [],
  });
  final String id, label, note;

  /// The mounts a body must publish for it to fit (a GT wing: a deck).
  final Set<MountKind> needs;

  /// Only on these bodies (empty: any that has its [needs]).
  final List<String> bodies;
}

/// A slot: one thing to choose.
class CarSlot {
  const CarSlot(
    this.id,
    this.label,
    this.options, {
    required this.area,
    this.keep = false,
  });
  final String id, label;
  final List<CarOption> options;

  /// The category ([CarArea.id]) the creator shows it under.
  final String area;

  /// Not changed by a shuffle of everything (the body, the drive side):
  /// only by shuffling its own area.
  final bool keep;

  /// What a design without a choice here is built with.
  String get start => options.first.id;

  bool has(String id) => options.any((o) => o.id == id);

  CarOption? option(String id) {
    for (final o in options) {
      if (o.id == id) return o;
    }
    return null;
  }

  /// The choice [d] makes here (its [start] if it makes none or one that
  /// does not exist).
  String valueIn(CarDesign d) {
    final v = d.parts[id];
    return v != null && has(v) ? v : start;
  }

  CarDesign setIn(CarDesign d, String option) => d.withPart(id, option);
}

/// A colour the owner picks (opaque ARGB).
class CarChannel {
  const CarChannel(
    this.id,
    this.label,
    this.start,
    this.swatches, {
    required this.area,
  });
  final String id, label;
  final int start;

  /// Colours to offer first (any colour is allowed).
  final List<int> swatches;
  final String area;

  int valueIn(CarDesign d) => 0xFF000000 | (d.colors[id] ?? start);
}

/// A named set of colours by channel id.
class CarColorway {
  const CarColorway(this.label, this.colors, {this.faithful = false});
  final String label;
  final Map<String, int> colors;

  /// The one colourway that copies a real car's usual look (at most one;
  /// the rest are our own pairings).
  final bool faithful;

  CarDesign applyTo(CarDesign d) =>
      d.copyWith(colors: {...d.colors, ...colors});
}

/// A category of the creator, and the camera shot that shows it.
class CarArea {
  const CarArea(this.id, this.label, this.shot);
  final String id, label, shot;
}

/// The words for what a part needs when a body lacks it ("needs a boot
/// lid or hatch top").
String mountNeed(MountKind k) => switch (k) {
  MountKind.headSocket => 'headlight sockets',
  MountKind.tailSocket => 'taillight sockets',
  MountKind.grille => 'a grille opening',
  MountKind.bumperF => 'a front bumper line',
  MountKind.bumperR => 'a rear bumper line',
  MountKind.sill => 'sills',
  MountKind.arch => 'wheel arches',
  MountKind.bonnet => 'a bonnet',
  MountKind.roof => 'a roof',
  MountKind.deck => 'a boot lid or hatch top',
  MountKind.mirror => 'mirror mounts',
  MountKind.door => 'doors',
  MountKind.hatch => 'a back opening',
  MountKind.exhaust => 'an exhaust cut-out',
  MountKind.engineBay => 'an engine bay',
  MountKind.cabin => 'a cabin',
  MountKind.cargo => 'a bed or cargo floor',
  MountKind.plateF => 'a front plate',
  MountKind.plateR => 'a rear plate',
  MountKind.under => 'a floor',
};

/// The car's slots, colours and rules.
abstract final class CarKit {
  static const areas = [
    CarArea('body', 'Body', 'side'),
    CarArea('paint', 'Paint', 'full'),
  ];

  static final List<CarSlot> slots = [
    CarSlot(
      'body',
      'Body',
      [for (final b in carBodies) CarOption(b.id, b.label, note: b.note)],
      area: 'body',
      keep: true,
    ),
    CarSlot(
      'drive',
      'Drive side',
      [
        CarOption(Drive.rhd.name, Drive.rhd.label),
        CarOption(Drive.lhd.name, Drive.lhd.label),
      ],
      area: 'body',
      keep: true,
    ),
  ];

  static const _swatches = [
    0xFFE8742A, 0xFF1E8C8A, 0xFF9EDFC0, 0xFF5B2E5E, 0xFFF2D640, //
    0xFF1D2B5C, 0xFFF07C6C, 0xFF4A5560, 0xFFB8A2E0, 0xFFB6E04A,
    0xFFF0F0EC, 0xFF2A2C30, 0xFFC8302C, 0xFF3C6E3A, 0xFFD8B47A,
  ];

  static const channels = [
    CarChannel('paint', 'Body colour', 0xFFF0F0EC, _swatches, area: 'paint'),
    CarChannel('paint2', 'Second colour', 0xFF2A2C30, _swatches, area: 'paint'),
    CarChannel('trim', 'Trim', 0xFF202226, [
      0xFF202226,
      0xFFC4C8CC,
      0xFFDCDCE0,
      0xFF1D2B5C,
      0xFF2A2440,
    ], area: 'paint'),
    CarChannel('rim', 'Wheels', 0xFFC4C8CC, _swatches, area: 'paint'),
    CarChannel('interior', 'Interior', 0xFF4A4C50, [
      0xFF4A4C50,
      0xFF3A2F4A,
      0xFF2E2A30,
      0xFF26304A,
      0xFF5C4038,
      0xFF3A3050,
    ], area: 'paint'),
  ];

  /// Bold pairings first (the owner's rule), one faithful look last.
  static const colorways = [
    CarColorway('Tangerine Teal', {
      'paint': 0xFFE8742A,
      'paint2': 0xFF1E8C8A,
      'trim': 0xFF202226,
      'rim': 0xFFF4F1E6,
      'interior': 0xFF3A2F4A,
    }),
    CarColorway('Mint Plum', {
      'paint': 0xFF9EDFC0,
      'paint2': 0xFF5B2E5E,
      'trim': 0xFFDCDCE0,
      'rim': 0xFF5B2E5E,
      'interior': 0xFF2E2A30,
    }),
    CarColorway('Lemon Navy', {
      'paint': 0xFFF2D640,
      'paint2': 0xFF1D2B5C,
      'trim': 0xFF1D2B5C,
      'rim': 0xFFF4F1E6,
      'interior': 0xFF26304A,
    }),
    CarColorway('Coral Slate', {
      'paint': 0xFFF07C6C,
      'paint2': 0xFF4A5560,
      'trim': 0xFF202226,
      'rim': 0xFFC4C8CC,
      'interior': 0xFF5C4038,
    }),
    CarColorway('Lilac Lime', {
      'paint': 0xFFB8A2E0,
      'paint2': 0xFFB6E04A,
      'trim': 0xFF2A2440,
      'rim': 0xFFB6E04A,
      'interior': 0xFF3A3050,
    }),
    CarColorway('Showroom White', {
      'paint': 0xFFF0F0EC,
      'paint2': 0xFF2A2C30,
      'trim': 0xFF202226,
      'rim': 0xFFC4C8CC,
      'interior': 0xFF4A4C50,
    }, faithful: true),
  ];

  static CarSlot? slot(String id) {
    for (final s in slots) {
      if (s.id == id) return s;
    }
    return null;
  }

  static CarChannel? channel(String id) {
    for (final c in channels) {
      if (c.id == id) return c;
    }
    return null;
  }

  /// What a new car starts as.
  static CarDesign get start => repair(
    CarDesign(name: carBodies.first.label, parts: {'body': carBodies.first.id}),
  );

  /// One ready-made car per body, each in a colourway.
  static List<CarDesign> get presets => [
    for (final (i, b) in carBodies.indexed)
      repair(
        colorways[i % colorways.length].applyTo(
          CarDesign(name: b.label, parts: {'body': b.id}),
        ),
      ),
  ];

  static final _mounts = <String, CarMounts>{};

  /// The mounts [b] publishes (right-hand drive; the drive side moves
  /// only the cabin).
  static CarMounts mountsOf(CarBody b) =>
      _mounts[b.id] ??= mountsFor(b, Drive.rhd);

  /// Why [o] cannot go on [b] in words (null: it fits).
  static String? fitProblem(CarOption o, CarBody b) {
    if (o.bodies.isNotEmpty && !o.bodies.contains(b.id)) {
      return 'Not made for the ${b.label}';
    }
    final m = mountsOf(b);
    for (final k in o.needs) {
      if (!m.has(k)) return 'Needs ${mountNeed(k)}';
    }
    return null;
  }

  /// The body [d] is built on.
  static CarBody bodyOf(CarDesign d) => carBody(d.body) ?? carBodies.first;

  /// What is wrong with [d] in words (empty: it can be built). A slot or
  /// colour left out is fine (it is built with the slot's start); one
  /// that does not exist, or a part that does not fit the body, is not.
  static List<String> validate(CarDesign d) {
    final out = <String>[];
    final body = bodyOf(d);
    for (final e in d.parts.entries) {
      final s = slot(e.key);
      if (s == null) {
        out.add('A car has no part "${e.key}"');
        continue;
      }
      final o = s.option(e.value);
      if (o == null) {
        out.add('Unknown ${s.label.toLowerCase()}: ${e.value}');
      } else if (fitProblem(o, body) case final why?) {
        out.add('${o.label} on the ${body.label}: $why');
      }
    }
    for (final e in d.colors.entries) {
      if (channel(e.key) == null) {
        out.add('A car has no colour "${e.key}"');
      } else if ((e.value >> 24) & 255 != 255) {
        out.add('The colour "${e.key}" must be solid');
      }
    }
    return out;
  }

  /// [d] made buildable and complete: every slot and colour filled in,
  /// anything that does not exist or does not fit the body swapped for
  /// the first option that does, unknown keys dropped.
  static CarDesign repair(CarDesign d) {
    final body = bodyOf(d);
    final parts = <String, String>{};
    for (final s in slots) {
      if (s.id == 'body') {
        parts['body'] = body.id;
        continue;
      }
      final v = s.option(s.valueIn(d))!;
      parts[s.id] = fitProblem(v, body) == null
          ? v.id
          : s.options.firstWhere((o) => fitProblem(o, body) == null).id;
    }
    return CarDesign(
      name: d.name,
      parts: parts,
      colors: {for (final c in channels) c.id: c.valueIn(d)},
    );
  }

  /// [d] with the choices and colours of [area] (a [CarArea.id], or
  /// null: everything but the [CarSlot.keep] slots) picked at random; the
  /// same for the same [seed]. Only options that fit the body are picked.
  static CarDesign shuffle(CarDesign d, String? area, int seed) {
    final r = math.Random(seed);
    var out = repair(d);
    for (final s in slots) {
      if (area == null ? s.keep : s.area != area) continue;
      final body = bodyOf(out);
      final pool = [
        for (final o in s.options)
          if (fitProblem(o, body) == null) o,
      ];
      out = s.setIn(out, pool[r.nextInt(pool.length)].id);
    }
    if (area == null || area == 'paint') {
      final colors = {...out.colors};
      for (final c in channels) {
        if (area != null && c.area != area) continue;
        colors[c.id] = c.swatches[r.nextInt(c.swatches.length)];
      }
      out = out.copyWith(colors: colors);
      // Half the time a whole colourway instead.
      if (r.nextBool()) {
        out = colorways[r.nextInt(colorways.length)].applyTo(out);
      }
    }
    return repair(out);
  }
}
