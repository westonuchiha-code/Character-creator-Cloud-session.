/// The game data of an item as JSON: in its .glb's extras and in the
/// sidecar `<name>.item.json` (apps/character_creator/EXPORTS.md,
/// "Items: potions").
library;

import 'dart:convert';
import 'dart:math' as math;

import 'package:character_kit/facet.dart' show ExportBox;
import 'package:engine3d/engine3d.dart' show Vector3;

import 'model.dart';

double _r(double v) => (v * 10000).round() / 10000;
List<double> _v(Vector3 v) => [_r(v.x), _r(v.y), _r(v.z)];

/// The item's `size` and `bounds`, written as every creator writes them
/// (EXPORTS.md, Size).
Map<String, Object?> _size(Vector3 lo, Vector3 hi) =>
    (ExportBox()
          ..add(lo.x, lo.y, lo.z)
          ..add(hi.x, hi.y, hi.z))
        .toJson();
String _hex(int c) => '#${(c & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

/// A rough size word for a game's shop or inventory.
String volumeHint(double ml) => ml < 100
    ? 'sip'
    : ml < 400
    ? 'small'
    : ml < 1000
    ? 'regular'
    : ml < 2500
    ? 'big'
    : 'huge';

/// The angle the item's inventory icon is drawn from ([IconView]).
Map<String, Object?> _icon(IconView v) => {
  'yaw': _r(v.yaw),
  'pitch': _r(v.pitch),
  'roll': _r(v.roll),
};

/// What a game needs to show, hold and drink (or turn, spend, set) [m]
/// (no design).
Map<String, Object?> itemGameJson(ItemModel m) {
  final i = m.info;
  final (lo, hi) = i.bounds;
  final id = m.design.name
      .toLowerCase()
      .replaceAll(RegExp('[^a-z0-9]+'), '_')
      .replaceAll(RegExp(r'^_+|_+$'), '');
  if (i.family != 'potion') {
    return {
      'units': 'metres',
      'up': '+Y',
      'forward': '+Z',
      'id': id,
      'family': i.family,
      'material': i.material,
      ...i.game,
      'hold': {'point': _v(i.hold), 'radius': _r(i.holdRadius)},
      for (final e in i.points.entries) e.key: _v(e.value),
      if (i.inMouth case final m?) ...{
        'bite': _v(i.bite!.$1),
        'inMouth': {
          'attach': 'mouth',
          'position': _v(m.position),
          'rotation': [
            for (final x in [
              m.rotation.x,
              m.rotation.y,
              m.rotation.z,
              m.rotation.w,
            ])
              _r(x),
          ],
        },
      },
      ..._size(lo, hi),
      'iconView': _icon(m.iconView),
      'extra': i.carrier,
    };
  }
  return {
    'units': 'metres',
    'up': '+Y',
    'forward': '+Z',
    'id': id,
    'family': i.family,
    'container': i.container,
    'material': i.material,
    'cap': i.cap,
    'label': i.label,
    'volumeMl': i.volumeMl.round(),
    'volumeHint': volumeHint(i.volumeMl),
    'liquid': {
      'color': _hex(i.liquidColor),
      'clarity': i.clarity,
      'glow': i.glow,
      'fizz': i.fizz,
      'fillMl': i.liquidMl.round(),
      'fill': i.volumeMl <= 0 ? 0 : _r(i.liquidMl / i.volumeMl),
      'smoke': i.smoke == null ? null : {'color': _hex(i.smoke!)},
    },
    'floaties': [
      for (final f in i.floaties)
        {
          'kind': f.kind,
          'count': f.count,
          'behaviour': f.behaviour,
          'color': _hex(f.color),
        },
    ],
    if (m.room != null) 'floatRoom': floatRoomJson(m.room!),
    if (m.pieces.any((p) => p.motion == Motion.smoke))
      'smokeSpinRadPerSec': smokeSpin,
    'hold': {'point': _v(i.hold), 'radius': _r(i.holdRadius)},
    'spout': _v(i.spout),
    ..._size(lo, hi),
    'iconView': _icon(m.iconView),
    'carrier': i.carrier,
  };
}

/// The sidecar file's text: the game data and the design.
String itemSidecar(ItemModel m) => const JsonEncoder.withIndent('  ').convert({
  'kind': 'item.game',
  'version': 1,
  'name': m.design.name,
  ...itemGameJson(m),
  'design': m.design.toJson(),
});

/// The liquid a floatie moves in (the item's own frame, built upright):
/// its lowest and highest heights, the furthest from the axis at each
/// height (`profile`, linear between), the closest (round a straw) and
/// the floaties' radius. Everything a game needs to run
/// [floatieMotionJson]'s motion without this code.
Map<String, Object?> floatRoomJson(FloatRoom r) => {
  'lo': _r(r.lo),
  'hi': _r(r.hi),
  'profile': [
    for (var k = 0; k < r.ys.length; k++)
      {'y': _r(r.ys[k]), 'rMax': _r(r.rMax[k])},
  ],
  'rMin': _r(r.rMin),
  'ball': _r(r.ball),
};

/// A moving piece's numbers (the node's `extras.motionData`): the
/// seed and what the seed gives (`speed`, `phase`: the same as
/// [floatieAt] draws), so a game need not repeat Dart's random numbers.
/// The rest-place is the node's translation (after the item's placing).
Map<String, Object?> floatieMotionJson(ItemPiece p) {
  final r = math.Random(p.seed);
  final speed = 0.6 + r.nextDouble() * 0.8, phase = r.nextDouble() * 6.3;
  // (Boba's hop draws a third number: floatieAt.)
  final hop = 0.5 + r.nextDouble();
  return {
    'name': p.motion.name,
    'seed': p.seed,
    'speed': _r(speed),
    'phase': _r(phase),
    if (p.motion == Motion.boba) 'hopScale': _r(hop),
    if (p.motion == Motion.smoke) 'spinRadPerSec': smokeSpin,
  };
}
