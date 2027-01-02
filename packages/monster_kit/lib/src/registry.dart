/// What each kind of monster is made of: its slots and their options,
/// sliders, colour channels and colourways, for the creator to list; and
/// what makes a design buildable ([MonsterKit.validate], [repair],
/// [shuffle]).
library;

import 'dart:math' as math;

import 'bat/parts.dart';
import 'cat/parts.dart';
import 'dog/parts.dart';
import 'fairy/parts.dart';
import 'mushroom/parts.dart';
import 'rat/parts.dart';
import 'scorpion_crab/parts.dart';
import 'slime/parts.dart';
import 'design.dart';
import 'junk_ape/parts.dart';
import 'junk_bird/parts.dart';
import 'junk_snake/parts.dart';
import 'junk_cat/parts.dart';
import 'junk_dog/parts.dart';
import 'spider/parts.dart';

/// One choice in a slot.
class MonsterOption {
  const MonsterOption(this.id, this.label, {this.note = ''});
  final String id, label, note;
}

/// A slot: one thing to choose.
class MonsterSlot {
  const MonsterSlot(
    this.id,
    this.label,
    this.options, {
    required this.area,
    this.fits,
    this.extra = false,
  });
  final String id, label;
  final List<MonsterOption> options;

  /// A finish only some looks use (a rare colour's material): a design
  /// that leaves it at its start does not carry it ([MonsterKit.repair]),
  /// and a shuffle never touches it, so every other design, mix and file
  /// stays as it was before the slot existed. It must not change the
  /// shape (only what is painted).
  final bool extra;

  /// The category ([MonsterArea.id]) the creator shows it under.
  final String area;

  /// Why [option] cannot go with the rest of [d] (null: it fits). Null:
  /// every option fits everything.
  final String? Function(MonsterDesign d, String option)? fits;

  String get start => options.first.id;

  bool has(String id) => options.any((o) => o.id == id);

  MonsterOption? option(String id) {
    for (final o in options) {
      if (o.id == id) return o;
    }
    return null;
  }

  /// Why [option] cannot be chosen for [d] now (null: it can).
  String? whyNot(MonsterDesign d, String option) => fits?.call(d, option);

  /// The choice [d] makes here (the start if none, or one that does not
  /// exist).
  String valueIn(MonsterDesign d) {
    final v = d.parts[id];
    return v != null && has(v) ? v : start;
  }

  MonsterDesign setIn(MonsterDesign d, String option) =>
      d.copyWith(parts: {...d.parts, id: option});
}

/// A number to set (a size or proportion).
class MonsterSlider {
  const MonsterSlider(
    this.id,
    this.label, {
    required this.min,
    required this.max,
    required this.start,
    required this.area,
    this.unit = '',
    this.rollMax,
  });
  final String id, label, area;
  final double min, max, start;

  /// 'm' for metres; '' for a share (shown as a percentage).
  final String unit;

  /// The most "shuffle" gives it (null: [max]).
  final double? rollMax;

  double valueIn(MonsterDesign d) {
    final v = d.sizes[id];
    return v == null || !v.isFinite ? start : v.clamp(min, max).toDouble();
  }

  MonsterDesign setIn(MonsterDesign d, double v) =>
      d.copyWith(sizes: {...d.sizes, id: v.clamp(min, max).toDouble()});
}

/// A colour the owner picks (opaque ARGB).
class MonsterChannel {
  const MonsterChannel(
    this.id,
    this.label,
    this.start,
    this.swatches, {
    required this.area,
  });
  final String id, label, area;
  final int start;

  /// Colours to offer first (any colour is allowed).
  final List<int> swatches;

  int valueIn(MonsterDesign d) => 0xFF000000 | (d.colors[id] ?? start);
}

/// A named set of colours by channel id, and the finishes that go with
/// them (slot id to option: a see-through colourway's clear legs).
class MonsterColorway {
  const MonsterColorway(this.label, this.colors, {this.parts = const {}});
  final String label;
  final Map<String, int> colors;
  final Map<String, String> parts;

  MonsterDesign applyTo(MonsterDesign d) => d.copyWith(
    colors: {...d.colors, ...colors},
    parts: {...d.parts, ...parts},
  );
}

/// A category of the creator, and the camera shot that shows it.
class MonsterArea {
  const MonsterArea(this.id, this.label, this.shot);
  final String id, label, shot;
}

/// A move a kind of monster has (every one goes into its .glb as a clip
/// of this [id]).
class MonsterMoveInfo {
  const MonsterMoveInfo(this.id, this.label);
  final String id, label;
}

/// A kind of monster: everything the creator needs to list its choices.
class MonsterType {
  const MonsterType({
    required this.id,
    required this.label,
    required this.areas,
    required this.slots,
    required this.sliders,
    required this.channels,
    required this.colorways,
    required this.start,
    required this.presets,
    required this.moves,
    this.showMove = 'idle',
    this.picturePose = 'idle',
  });
  final String id, label;

  /// Its moves, in the order its .glb has them.
  final List<MonsterMoveInfo> moves;

  /// The move the preview plays first.
  final String showMove;

  /// The move its pictures are posed in, at its start (null: at rest; a
  /// bat at rest has its wings spread).
  final String? picturePose;
  final List<MonsterArea> areas;
  final List<MonsterSlot> slots;
  final List<MonsterSlider> sliders;
  final List<MonsterChannel> channels;
  final List<MonsterColorway> colorways;

  /// What a new one starts as, and ready-made ones.
  final MonsterDesign start;
  final List<MonsterDesign> presets;

  MonsterSlot? slot(String id) {
    for (final s in slots) {
      if (s.id == id) return s;
    }
    return null;
  }

  MonsterSlider? slider(String id) {
    for (final s in sliders) {
      if (s.id == id) return s;
    }
    return null;
  }

  MonsterChannel? channel(String id) {
    for (final c in channels) {
      if (c.id == id) return c;
    }
    return null;
  }
}

/// The kinds of monster, and the rules their designs follow.
abstract final class MonsterKit {
  static final Map<String, MonsterType> types = {
    spiderType.id: spiderType,
    batType.id: batType,
    ratType.id: ratType,
    dogType.id: dogType,
    catType.id: catType,
    slimeType.id: slimeType,
    scorpionCrabType.id: scorpionCrabType,
    mushroomType.id: mushroomType,
    fairyType.id: fairyType,
    junkApeType.id: junkApeType,
    junkSnakeType.id: junkSnakeType,
    junkBirdType.id: junkBirdType,
    junkCatType.id: junkCatType,
    junkDogType.id: junkDogType,
  };

  static MonsterType? of(String type) => types[type];

  /// What is wrong with [d] in words (empty: it can be built). A slot,
  /// slider or colour left out is fine (it takes its start); one that
  /// does not exist, or does not fit, is not.
  static List<String> validate(MonsterDesign d) {
    final t = of(d.type);
    if (t == null) return ['Unknown kind of monster: ${d.type}'];
    final out = <String>[];
    final label = t.label.toLowerCase();
    for (final e in d.parts.entries) {
      final s = t.slot(e.key);
      if (s == null) {
        out.add('A $label has no "${e.key}"');
      } else if (!s.has(e.value)) {
        out.add('Unknown ${s.label.toLowerCase()}: ${e.value}');
      } else if (s.whyNot(d, e.value) case final why?) {
        out.add(why);
      }
    }
    for (final e in d.sizes.entries) {
      final s = t.slider(e.key);
      if (s == null) {
        out.add('A $label has no size "${e.key}"');
      } else if (!e.value.isFinite || e.value < s.min || e.value > s.max) {
        out.add('${s.label} must be ${s.min} to ${s.max}');
      }
    }
    for (final e in d.colors.entries) {
      if (t.channel(e.key) == null) {
        out.add('A $label has no colour "${e.key}"');
      } else if ((e.value >> 24) & 255 != 255) {
        out.add('The colour "${e.key}" must be solid');
      }
    }
    return out;
  }

  /// [d] made buildable and complete: every slot, slider and colour
  /// filled in; anything that does not exist or does not fit swapped
  /// for the slot's start (or its first option that fits). An unknown
  /// type becomes the spider's start.
  static MonsterDesign repair(MonsterDesign d) {
    final t = of(d.type);
    if (t == null) return spiderType.start.copyWith(name: d.name);
    var out = MonsterDesign(
      type: d.type,
      name: d.name,
      parts: {
        for (final s in t.slots)
          if (!s.extra || s.valueIn(d) != s.start) s.id: s.valueIn(d),
      },
      sizes: {for (final s in t.sliders) s.id: s.valueIn(d)},
      colors: {for (final c in t.channels) c.id: c.valueIn(d)},
    );
    for (final s in t.slots) {
      final v = s.valueIn(out);
      if (s.whyNot(out, v) == null) continue;
      final ok = s.options.firstWhere(
        (o) => s.whyNot(out, o.id) == null,
        orElse: () => s.options.first,
      );
      out = s.setIn(out, ok.id);
    }
    return out;
  }

  /// [d] with the choices, sizes and colours of [area] (a
  /// [MonsterArea.id], or null: everything) picked at random; the same
  /// for the same [seed]. Colours come from a colourway most of the time,
  /// else from each channel's swatches.
  static MonsterDesign shuffle(MonsterDesign d, String? area, int seed) {
    final t = of(d.type);
    if (t == null) return repair(d);
    final r = math.Random(seed);
    var out = repair(d);
    for (final s in t.slots) {
      if (s.extra) continue;
      if (area != null && s.area != area) continue;
      // (An element is chosen: a shuffle of everything leaves it.)
      if (area == null && s.area == 'element') continue;
      final pool = [
        for (final o in s.options)
          if (s.whyNot(out, o.id) == null) o,
      ];
      if (pool.isEmpty) continue;
      out = s.setIn(out, pool[r.nextInt(pool.length)].id);
    }
    for (final s in t.sliders) {
      if (area != null && s.area != area) continue;
      if (area == null && s.area == 'element') continue;
      // (Most land near the middle; now and then an extreme.)
      final k = r.nextInt(5) == 0
          ? r.nextDouble()
          : 0.5 + (r.nextDouble() - 0.5) * 0.6;
      out = s.setIn(out, s.min + ((s.rollMax ?? s.max) - s.min) * k);
    }
    final colorArea = t.channels.isEmpty ? null : t.channels.first.area;
    if (area == null || area == colorArea) {
      if (t.colorways.isNotEmpty && r.nextInt(4) != 0) {
        out = t.colorways[r.nextInt(t.colorways.length)].applyTo(out);
      } else {
        out = out.copyWith(
          colors: {
            for (final c in t.channels)
              c.id: c.swatches[r.nextInt(c.swatches.length)],
          },
        );
      }
    }
    return repair(out);
  }
}
