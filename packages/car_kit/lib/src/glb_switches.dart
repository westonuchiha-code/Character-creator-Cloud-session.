/// Switching a car read from its .glb (`exportCarGlb`, read with
/// engine3d's `loadGltfModel`) the way the creator switches the car it
/// builds: its lamps lit as [CarLights] says, the underglow's light on the
/// ground, the engine bay shown while its cover is open (EXPORTS.md, Cars:
/// Switching). Everything it needs is in the file.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

import 'lights.dart';
import 'model.dart' show carGlowLight;

/// The switches of a car read from [glb] into [root].
class CarGlbSwitches {
  CarGlbSwitches(this.root, Uint8List glb) {
    final bd = ByteData.sublistView(glb);
    final len = bd.getUint32(12, Endian.little);
    final json = jsonDecode(
      utf8.decode(Uint8List.sublistView(glb, 20, 20 + len)),
    ) as Map<String, Object?>;
    final extras = (json['extras'] as Map?) ?? const {};
    _walk(root, (n) => _named.putIfAbsent(n.name, () => n));
    for (final n in (json['nodes'] as List).cast<Map<String, Object?>>()) {
      final e = n['extras'];
      if (e is! Map || e['lamp'] == null || e['litOf'] != null) continue;
      final kind = LampKind.values.byName(e['lamp'] as String);
      final unlit = _named[n['name']], lit = _named[e['litNode']];
      if (unlit == null || lit == null) continue;
      _lamps.add((CarLamp(kind, (e['side'] as num).toInt()), unlit, lit));
    }
    final levels = (extras['lampLevels'] as Map?) ?? const {};
    for (final l in LampLevel.values) {
      _levels[l] = (levels[l.name] as num?)?.toDouble() ?? l.shade;
    }
    if (extras['bay'] case {'node': final String b}) {
      _bay = _named[b];
      bayCover = extras['bay']['shownWhenOpen'] as String?;
    }
    if (extras['underglow'] case {
      'node': final String g,
      'color': final num c,
    }) {
      _glow = _named[g];
      glowColor = c.toInt();
      // (Its light laid over the ground, fading by its picture's alpha,
      // over the ground's base: as the creator draws it.)
      if (_glow case final glow?) {
        _walk(glow, (n) {
          if (n.mesh == null) return;
          n
            ..material = Surface(
              color: glowColor,
              texture: n.material?.texture,
              lit: false,
              doubleSided: true,
              clear: carGlowLight,
              name: 'car glow',
            )
            ..layer = -1;
        });
      }
    }
  }

  final Node root;
  final _named = <String, Node>{};
  final _lamps = <(CarLamp, Node, Node)>[];
  final _levels = <LampLevel, double>{};
  Node? _bay, _glow;

  /// What opens to show the engine bay (a part's id, or 'engineCover'
  /// for a body that shows it cut away), if it has one.
  String? bayCover;

  /// The underglow's colour (ARGB).
  int glowColor = 0xFF40F0FF;

  /// The lit looks made so far, by their texture and shade.
  final _looks = <(Object?, int), Surface>{};

  CarLights _lights = CarLights.off;

  /// Which lights are on.
  CarLights get lights => _lights;
  set lights(CarLights l) {
    _lights = l;
    for (final (lamp, unlit, lit) in _lamps) {
      final level = l.level(lamp);
      unlit.visible = level == LampLevel.off;
      lit.visible = level != LampLevel.off;
      if (level == LampLevel.off) continue;
      final glows =
          lamp.kind == LampKind.glow || lamp.kind == LampKind.dashGlow;
      final s = (_levels[level]! * 255).round();
      final color = glows ? glowColor : (0xFF000000 | s << 16 | s << 8 | s);
      _walk(lit, (n) {
        final base = n.material;
        if (n.mesh == null || base == null) return;
        n.material = _looks[(base.texture, color)] ??= Surface(
          color: color,
          texture: base.texture,
          lit: false,
          name: 'car lamp lit',
        );
      });
    }
    _glow?.visible = l.glow;
  }

  /// Whether the engine bay is shown (with its cover open).
  bool get bayShown => _bay?.visible ?? false;
  set bayShown(bool on) => _bay?.visible = on;
}

void _walk(Node n, void Function(Node) f) {
  f(n);
  for (final c in n.children) {
    _walk(c, f);
  }
}
