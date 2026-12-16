/// The game data of an item as JSON: in its .glb's extras and in the
/// sidecar `<name>.item.json` (apps/character_creator/EXPORTS.md,
/// "Items: potions").
library;

import 'dart:convert';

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
      ..._size(lo, hi),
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
    'hold': {'point': _v(i.hold), 'radius': _r(i.holdRadius)},
    'spout': _v(i.spout),
    ..._size(lo, hi),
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
