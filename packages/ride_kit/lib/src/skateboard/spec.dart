/// A skateboard design worked out into sizes and colours.
library;

import 'dart:math' as math;

import '../design.dart';
import '../registry.dart';
import 'graphics.dart';
import 'parts.dart';
import 'shapes.dart';
import 'snow.dart';
import 'template.dart';

/// Everything the builder and the painter need to know about a board.
/// The board lies along X (nose at +X), its wheels on y = 0.
class BoardSpec {
  BoardSpec(ItemDesign d)
    : snow = onSnow(d),
      shape = _shapeOf(d),
      deck = _v(d, RideSlotKind.material, 'deck'),
      edge = _v(d, RideSlotKind.style, 'edge'),
      grip = onSnow(d) ? 'none' : _v(d, RideSlotKind.part, 'grip'),
      marked = !onSnow(d) && _v(d, RideSlotKind.style, 'bolts') == 'marked',
      truck = _v(d, RideSlotKind.part, 'trucks'),
      truckWidth = _v(d, RideSlotKind.style, 'trucks'),
      truckFinish = _v(d, RideSlotKind.material, 'trucks'),
      risers = _v(d, RideSlotKind.part, 'risers'),
      wheel = _v(d, RideSlotKind.part, 'wheels'),
      wheelSize = _v(d, RideSlotKind.style, 'wheels'),
      compound = _v(d, RideSlotKind.material, 'wheels'),
      graphic = _graphicOf(d),
      graphicTop = _v(d, RideSlotKind.style, 'graphicTop') == 'on',
      word = _v(d, RideSlotKind.style, 'word'),
      wear = const [
        'new',
        'scuffed',
        'thrashed',
      ].indexOf(_v(d, RideSlotKind.style, 'wear')),
      extras = {
        for (final s in skateboardType.slots)
          if (s.kind == RideSlotKind.addOn && (s.id == 'snow') == onSnow(d))
            ...s.addOnsIn(d),
      },
      lengthId = _v(d, RideSlotKind.part, 'length'),
      profile = _v(d, RideSlotKind.part, 'profile'),
      bindings = _v(d, RideSlotKind.part, 'bindings'),
      decals = d.decals,
      colors = {for (final c in skateboardType.channels) c.id: c.valueIn(d)};

  /// The picked graphic; "paint your own" is the design's own painting
  /// (stretched to the deck if it is another size).
  static DeckGraphic? _graphicOf(ItemDesign d) {
    final id = _v(d, RideSlotKind.part, 'graphic');
    if (id != ownArt) return deckGraphic(id);
    final a = d.art[deckArt];
    if (a == null) return null;
    return DeckGraphic(ownArt, 'Paint your own', (k, x, y, word) {
      final c = a.at(
        (x * a.width / DeckTemplate.width).floor(),
        (y * a.height / DeckTemplate.height).floor(),
      );
      return (c >>> 24) < 128 ? null : c | 0xFF000000;
    }, const []);
  }

  static String _v(ItemDesign d, RideSlotKind kind, String id) =>
      skateboardType.slot(kind, id)!.valueIn(d);

  /// Whether [d] is ridden on snow (a shape that only goes on snow is).
  static bool onSnow(ItemDesign d) =>
      _v(d, RideSlotKind.part, 'rideOn') == 'snow' ||
      deckShape(_v(d, RideSlotKind.part, 'shape')).snowOnly;

  /// The deck's shape as it is ridden: a street deck as it is, a
  /// snowboard's cut to a street deck on trucks; on snow, any shape at
  /// the snowboard's length, width and bend.
  static DeckShape _shapeOf(ItemDesign d) {
    final s = deckShape(_v(d, RideSlotKind.part, 'shape'));
    if (!onSnow(d)) return deckShapes.contains(s) ? s : wheelForm(s);
    final l = snowLength(_v(d, RideSlotKind.part, 'length'));
    // (Shorter boards are narrower; two skis narrower than one board; a
    // street deck keeps half of how much stubbier or slimmer it is than
    // a popsicle, so a pig or a hammerhead stays fat on snow.)
    final w =
        snowWidths[_v(d, RideSlotKind.style, 'boardWidth')]! *
        (0.7 + 0.3 * math.min(1, l.length / 1.5)) *
        (s.gap > 0 ? 0.8 : 1) *
        streetProportion(s);
    return snowForm(
      s,
      length: l.length,
      width: w,
      profile: _v(d, RideSlotKind.part, 'profile'),
      stance: l.stance,
      setback:
          snowSetbacks[_v(d, RideSlotKind.style, 'setback')]! * l.length / 1.5,
    );
  }

  /// Ridden on snow: a snowboard (bindings, no trucks or wheels).
  final bool snow;

  /// On snow: the length option, the bend and the bindings.
  final String lengthId, profile, bindings;

  final DeckShape shape;
  final String deck, edge, grip, truck, truckWidth, truckFinish, risers;
  final String wheel, wheelSize, compound;
  final bool marked;

  /// The deck's graphic (null: none), whether the top has it too, and
  /// the word of the big type one.
  final DeckGraphic? graphic;
  final bool graphicTop;
  final String word;

  /// 0 new, 1 scuffed, 2 thrashed.
  final int wear;

  /// The add-ons it has ('rails', 'skid', 'noseGuard', 'copers').
  final Set<String> extras;
  final List<ItemDecal> decals;
  final Map<String, int> colors;

  int color(String channel) => colors[channel]!;

  bool get wood => !const {'plastic', 'clear'}.contains(deck);

  /// (Thicker than life, so the plies still read at PS1 sizes; a
  /// snowboard thinner than a street deck.)
  double get thickness => snow
      ? 0.011
      : switch (deck) {
          'plastic' => 0.02,
          'clear' => 0.016,
          _ => 0.015,
        };

  /// A wheel's radius, width and how much of its side is core.
  (double, double, double) get _wheel => switch (wheel) {
    'cruiser' => (0.03, 0.042, 0.42),
    'vintage' => (0.03, 0.05, 0.36),
    'rollerSkate' => (0.024, 0.028, 0.5),
    'conical' => (0.031, 0.044, 0.5),
    'longboard' => (0.035, 0.05, 0.6),
    _ => (0.026, 0.032, 0.46),
  };
  double get _size => switch (wheelSize) {
    'small' => 0.88,
    'large' => 1.14,
    _ => 1,
  };
  double get wheelRadius => _wheel.$1 * _size;
  double get wheelWidth => _wheel.$2 * (0.5 + _size / 2);
  double get coreShare => _wheel.$3;

  double get riserHeight => switch (risers) {
    'thin' => 0.006,
    'thick' => 0.013,
    _ => 0,
  };

  /// Axle centre to the truck's top.
  double get truckHeight => switch (truck) {
    'vintage' => 0.05,
    'longboard' => 0.06,
    _ => 0.05,
  };

  /// Heights of the flat of the deck (a snowboard's base is on the
  /// ground where it touches).
  double get deckBottomY => snow ? 0 : wheelRadius + truckHeight + riserHeight;
  double get deckTopY => deckBottomY + thickness;

  /// Outside of one wheel to the outside of the other.
  double get axleWidth =>
      shape.width *
      switch (truckWidth) {
        'narrow' => 0.78,
        'wide' => 1.16,
        _ => 0.98,
      } *
      (truck == 'vintage' ? 0.92 : 1);

  /// x of the rear and front trucks, and of an axle given its truck's.
  double xAt(double s) => (s - 0.5) * shape.length;
  double get rearX => xAt(shape.trucks.$1);
  double get frontX => xAt(shape.trucks.$2);
}
