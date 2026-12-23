/// Switching a car read from its .glb (`exportCarGlb`, read with
/// engine3d's `loadGltfModel`) the way the creator switches the car it
/// builds: its lamps lit as [CarLights] says, the underglow's light on the
/// ground, the engine bay shown while its cover is open (EXPORTS.md, Cars:
/// Switching). Everything it needs is in the file.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

import 'damage/damage.dart' show DamageStage;
import 'lights.dart';
import 'parts/tyres.dart' show TyreLean, tyreLeanOf;
import 'parts/wheels.dart' show TyreState;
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
    // (A part that opens shares its id with its panel: the panel's node is
    // the one that holds only itself, its mesh, under its name.)
    final meshNamed = <String, Node>{};
    _walk(root, (n) {
      final own =
          n.mesh != null ||
          (n.parts?.isNotEmpty ?? false) ||
          (n.children.isNotEmpty && n.children.every((c) => c.name == n.name));
      if (own) meshNamed.putIfAbsent(n.name, () => n);
    });
    if (extras['damage'] case {'parts': final Map parts}) {
      for (final e in parts.entries) {
        final part = e.key as String;
        final nodes = (e.value as Map)['nodes'] as Map;
        final stages = <DamageStage, List<Node>>{};
        for (final s in DamageStage.values) {
          final list = stages[s] = <Node>[];
          for (final name in (nodes[s.name] as List?) ?? const []) {
            final n = meshNamed[name] ?? _named[name];
            if (n == null) continue;
            list.add(n);
            _stageOf[n] = (part, s);
          }
        }
        _parts[part] = stages;
        _damage[part] = DamageStage.of((e.value as Map)['stage'] as String?);
      }
    }
    if (extras['tyres'] case {'wheels': final Map wheels}) {
      for (final e in wheels.entries) {
        final wheel = e.key as String;
        final w = e.value as Map;
        final nodes = (w['nodes'] as Map?) ?? const {};
        _tyres[wheel] = {
          for (final s in TyreState.values)
            s: [
              for (final name in (nodes[s.name] as List?) ?? const [])
                ?(meshNamed[name] ?? _named[name]),
            ],
        };
        _tyre[wheel] = TyreState.of(w['state'] as String?);
        _drops[wheel] = {
          for (final s in TyreState.values)
            s: ((w['drop'] as Map?)?[s.name] as num?)?.toDouble() ?? 0,
        };
        final hub = ((w['hub'] as List?) ?? const [0, 0, 0]).cast<num>();
        _hubs[wheel] = Vector3(
          hub[0].toDouble(),
          hub[1].toDouble(),
          hub[2].toDouble(),
        );
      }
    }
    for (final n in (json['nodes'] as List).cast<Map<String, Object?>>()) {
      final e = n['extras'];
      if (e is! Map || e['lamp'] == null || e['litOf'] != null) continue;
      final kind = LampKind.values.byName(e['lamp'] as String);
      final unlit = meshNamed[n['name']] ?? _named[n['name']];
      final lit = meshNamed[e['litNode']] ?? _named[e['litNode']];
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
      // (A lamp of a damage stage not shown is neither.)
      final shown = switch (_stageOf[unlit]) {
        (final part, final stage) => _damage[part] == stage,
        null => true,
      };
      final level = shown ? l.level(lamp) : LampLevel.off;
      unlit.visible = shown && level == LampLevel.off;
      lit.visible = shown && level != LampLevel.off;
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

  /// Each damage part's nodes at each stage (EXPORTS.md, Cars: Damage).
  final _parts = <String, Map<DamageStage, List<Node>>>{};
  final _stageOf = <Node, (String, DamageStage)>{};
  final _damage = <String, DamageStage>{};

  /// The parts that take damage (their ids, in the file's order).
  List<String> get damageParts => [..._parts.keys];

  /// Each part's damage stage now.
  Map<String, DamageStage> get damage => Map.unmodifiable(_damage);

  /// Sets each part named to its stage, every other part to good: the
  /// part's nodes of that stage shown, its others hidden (lamps lit as
  /// [lights] says; a wrecked lamp stays dark).
  set damage(Map<String, DamageStage> stages) {
    for (final part in _parts.keys) {
      setDamage(part, stages[part] ?? DamageStage.good);
    }
  }

  /// Each wheel's nodes at each tyre state (EXPORTS.md, Cars: Tyres).
  final _tyres = <String, Map<TyreState, List<Node>>>{};
  final _tyre = <String, TyreState>{};
  final _drops = <String, Map<TyreState, double>>{};
  final _hubs = <String, Vector3>{};

  /// The wheels (their ids, in the file's order).
  List<String> get tyreWheels => [..._tyres.keys];

  /// Each wheel's tyre state now.
  Map<String, TyreState> get tyres => Map.unmodifiable(_tyre);

  /// Sets each wheel named to its state, every other wheel to good.
  set tyres(Map<String, TyreState> states) {
    for (final w in _tyres.keys) {
      setTyre(w, states[w] ?? TyreState.good);
    }
  }

  /// Sets [wheel]'s tyre alone: its nodes of that state shown, its other
  /// states' hidden. (How far its corner sinks: [tyreDrop]; how the body
  /// leans on all four: [tyreLean].)
  void setTyre(String wheel, TyreState state) {
    final nodes = _tyres[wheel];
    if (nodes == null || nodes[state]!.isEmpty) return;
    _tyre[wheel] = state;
    for (final e in nodes.entries) {
      for (final n in e.value) {
        n.visible = e.key == state;
      }
    }
  }

  /// How far [wheel]'s corner sinks with its tyre now (metres).
  double tyreDrop(String wheel) => _drops[wheel]?[_tyre[wheel]] ?? 0;

  /// How the body leans on the tyres now (the file's axes), as the
  /// creator shows it: for a game that does not let its suspension do
  /// it. (The root's children turned and lowered by it, each wheel's
  /// pieces let down by its share.)
  TyreLean get tyreLean => tyreLeanOf(
    {for (final w in _tyres.keys) w: tyreDrop(w)},
    {for (final e in _hubs.entries) e.key: e.value},
  );

  /// The wheels' pieces where they stand in the file, each with its
  /// wheel (to let it down by its share of the lean).
  late final _corners = <(Node, String, Vector3)>[
    for (final n in _named.values)
      if (_cornerOf(n.name) case final w?) (n, w, n.position.clone()),
  ];

  static String? _cornerOf(String name) {
    final p = name.split('.');
    if (p.length < 3 || !const {'wheel', 'tyre', 'caliper'}.contains(p[0])) {
      return null;
    }
    return '${p[1]}.${p[2]}';
  }

  /// Settles the car on its tyres as the creator shows it: each wheel's
  /// pieces let down (or up) by its share of [tyreLean] (its
  /// suspension), and the lean itself returned, for the game to give the
  /// car's node (`TyreLean.turn`, lowered by `TyreLean.down`). All good:
  /// every wheel back where the file has it.
  TyreLean settleOnTyres() {
    final lean = tyreLean;
    for (final (n, w, home) in _corners) {
      n.position = home - Vector3(0, lean.wheel[w] ?? 0, 0);
    }
    return lean;
  }

  /// Sets [part]'s stage alone.
  void setDamage(String part, DamageStage stage) {
    final nodes = _parts[part];
    if (nodes == null) return;
    _damage[part] = stage;
    for (final e in nodes.entries) {
      for (final n in e.value) {
        n.visible = e.key == stage;
      }
    }
    lights = _lights;
  }
}

void _walk(Node n, void Function(Node) f) {
  f(n);
  for (final c in n.children) {
    _walk(c, f);
  }
}
