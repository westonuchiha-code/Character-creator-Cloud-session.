/// Switching a car read from its .glb (`exportCarGlb`, read with
/// engine3d's `loadGltfModel`) the way the creator switches the car it
/// builds: its lamps lit as [CarLights] says, the underglow's light on the
/// ground, the engine bay shown while its cover is open (EXPORTS.md, Cars:
/// Switching). Everything it needs is in the file.
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';

import 'damage/damage.dart' show DamageStage;
import 'paint/blood.dart'
    show
        BloodLevel,
        CarLayer,
        LayerWays,
        bloodLayer,
        bloodLifted,
        bloodNodeSuffix,
        carLayers,
        tintLayer,
        stackLayers;
import 'parts/interior_wear.dart' show InteriorWear;
import 'lamp_halo.dart';
import 'lights.dart';
import 'parts/tyres.dart' show TyreLean, tyreLeanOf;
import 'parts/wheels.dart' show TyreState;
import 'model.dart' show carGlowLight;

/// The switches of a car read from [glb] into [root].
class CarGlbSwitches {
  CarGlbSwitches(this.root, Uint8List glb) : _glb = glb {
    final bd = ByteData.sublistView(glb);
    final len = bd.getUint32(12, Endian.little);
    final json = jsonDecode(
      utf8.decode(Uint8List.sublistView(glb, 20, 20 + len)),
    ) as Map<String, Object?>;
    final extras = (json['extras'] as Map?) ?? const {};
    _json = json;
    _extras = extras;
    // (The binary chunk's data: after the JSON chunk and its own header.)
    _bin = 20 + len + 8;
    _walk(root, (n) => _named.putIfAbsent(n.name, () => n));
    // (In files from before a panel was `<part>.panel`, a part that opens
    // shares its id with its panel: the panel's node is the one that holds
    // only itself, its mesh, under its name.)
    final meshNamed = _meshNamed;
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
        if ((e.value as Map)['loose'] case {'nodes': final List names}) {
          _looseNodes[part] = [
            for (final name in names) ?(meshNamed[name] ?? _named[name]),
          ];
        }
      }
    }
    if (extras['interiorWear'] case {'nodes': final Map nodes}) {
      for (final w in InteriorWear.values) {
        _wearNodes[w] = [
          for (final name in (nodes[w.name] as List?) ?? const [])
            ?(meshNamed[name] ?? _named[name]),
        ];
      }
      final cards = (extras['interiorWear']['doorCards'] as Map?) ?? const {};
      for (final e in cards.entries) {
        for (final byStage in (e.value as Map).entries) {
          final w = InteriorWear.named(byStage.key as String);
          for (final byDamage in (byStage.value as Map).entries) {
            final n = meshNamed[byDamage.value] ?? _named[byDamage.value];
            if (n == null) continue;
            _cards.add((
              n,
              e.key as String,
              w,
              DamageStage.of(byDamage.key as String),
            ));
          }
        }
      }
      _wear = InteriorWear.named(extras['interiorWear']['stage'] as String?);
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
      if (_named[e['haloNode']] case final halo?) _halos[lit] = halo;
    }
    // What a lamp is hidden behind until it opens (pop-up lids): the
    // part's node, how it opens, and the lamps behind it.
    final opens = <String, Map>{
      for (final n in (json['nodes'] as List).cast<Map<String, Object?>>())
        if (n['extras'] case final Map e when e['opens'] == true)
          n['name'] as String: e,
    };
    if (extras['gameData'] case {'lights': final List lights}) {
      for (final l in lights.cast<Map>()) {
        final id = l['behind'];
        if (id is! String || _covers.containsKey(id)) continue;
        final node = _named[id];
        if (node == null) continue;
        if (opens[id] case {
          'axis': [final num x, final num y, final num z],
          'openAngle': final num angle,
        }) {
          _covers[id] = (
            node,
            node.rotation.clone(),
            Quaternion.axisAngle(
              Vector3(x.toDouble(), y.toDouble(), z.toDouble()),
              angle.toDouble(),
            ),
          );
        }
      }
    }
    final levels = (extras['lampLevels'] as Map?) ?? const {};
    for (final l in LampLevel.values) {
      _levels[l] = (levels[l.name] as num?)?.toDouble() ?? l.shade;
    }
    if (extras['tyres'] case {'sparks': final Map sparks}) {
      this.sparks = sparks;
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

  /// Each lit lamp's halo, by its lit node.
  final _halos = <Node, Node>{};

  /// Whether a lit lamp shows its halo too (EXPORTS.md, Cars: Lamp
  /// halos): off to start, the car as the creator draws it.
  bool get halos => _halosOn;
  bool _halosOn = false;
  set halos(bool on) {
    _halosOn = on;
    lights = _lights;
  }

  /// The parts head lamps are hidden behind (pop-up lids), by id: the
  /// node, how it stands shut, and the turn that opens it.
  final _covers = <String, (Node, Quaternion, Quaternion)>{};

  /// Whether the lamps' lids are up (no lids: false). They follow the
  /// head lamps ([lights]): up whenever those are lit.
  bool get lampLidsUp => _lidsUp;
  bool _lidsUp = false;
  Node? _bay, _glow;

  /// The file's rim sparks (`tyres.sparks`), if it carries them.
  Map? sparks;

  /// The rim sparks of [strength] at a rim's [contact], stood as the
  /// file's `tyres.sparks.place` says ([standRimSparks]); empty when the
  /// file carries no sparks.
  List<RimSparkCard> rimSparks({
    required String strength,
    required Vector3 contact,
    required Vector3 hub,
    required Vector3 thrown,
    required Vector3 camera,
  }) => switch (sparks) {
    final s? => standRimSparks(
      s,
      strength: strength,
      contact: contact,
      hub: hub,
      thrown: thrown,
      camera: camera,
    ),
    null => const [],
  };

  /// What opens to show the engine bay (a part's id, or 'engineCover'
  /// for a body that shows it cut away), if it has one.
  String? bayCover;

  /// The underglow's colour (ARGB).
  int glowColor = 0xFF40F0FF;

  /// The lit looks made so far, by their texture and shade.
  final _looks = <(Object?, int), Surface>{};
  final _haloLooks = <int, Surface>{};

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
      final halo = _halos[lit];
      halo?.visible = _halosOn && lit.visible;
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
      // (As bright as its lamp: dim tails, full brakes.)
      if (halo != null) {
        _walk(halo, (n) {
          if (n.mesh == null) return;
          n.material = _haloLooks[s] ??= Surface(
            color: color,
            lit: false,
            clear: carHaloClear,
            name: carHaloMaterial,
          );
        });
      }
    }
    _glow?.visible = l.glow;
    // (A lit head lamp is never behind a shut lid.)
    final up =
        l.level(const CarLamp(LampKind.head, 1)) != LampLevel.off ||
        l.level(const CarLamp(LampKind.high, 1)) != LampLevel.off;
    _lidsUp = up && _covers.isNotEmpty;
    for (final (node, shut, open) in _covers.values) {
      node.rotation = up ? open * shut : shut.clone();
    }
  }

  /// Whether the engine bay is shown (with its cover open).
  bool get bayShown => _bay?.visible ?? false;
  set bayShown(bool on) => _bay?.visible = on;

  /// Each damage part's nodes at each stage (EXPORTS.md, Cars: Damage).
  final _parts = <String, Map<DamageStage, List<Node>>>{};
  final _stageOf = <Node, (String, DamageStage)>{};
  final _damage = <String, DamageStage>{};

  final _looseNodes = <String, List<Node>>{};

  /// What breaks off [part] when it is wrecked (a wrecked exhaust's
  /// pipes), where it was on the car: never shown by the switches; a
  /// game shows or copies it to drop the piece (empty: nothing does).
  List<Node> looseOf(String part) => _looseNodes[part] ?? const [];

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

  // ---- blood, mud and bullet holes (EXPORTS.md, Cars: Blood; Cars: Mud
  // and bullet holes)

  final Uint8List _glb;
  late final Map<String, Object?> _json;
  late final Map _extras;
  late final int _bin;
  final _meshNamed = <String, Node>{};

  /// Each layer's levels: the texels and the height of each one's picture
  /// (read by [loadLayers]).
  final _layerPages = <String, Map<String, (Uint32List, int)>>{};

  /// The nodes drawing what lies on the car now (each with the node it
  /// is under), and each node that takes it with its corners' places in
  /// the pictures.
  final _overNodes = <(Node, Node)>[];
  late final List<(Node, Float32List)> _overCoords = _readOverCoords();
  final _shown = <String, String>{};
  Surface? _overLook;
  int _turn = 0;

  /// Reads the pictures of the blood, the mud and the bullet holes from
  /// the file (once; needed before [showLayers]).
  Future<void> loadLayers() async {
    if (_layerPages.isNotEmpty) return;
    final images = (_json['images'] as List?) ?? const [];
    final views = (_json['bufferViews'] as List?) ?? const [];
    for (final layer in carLayers) {
      final levels =
          ((_extras[layer.id] as Map?)?['levels'] as Map?) ?? const {};
      final looks = _layerPages[layer.id] = {};
      for (final e in levels.entries) {
        final image = images[(e.value as Map)['image'] as int] as Map;
        final view = views[image['bufferView'] as int] as Map;
        final at = _bin + ((view['byteOffset'] as int?) ?? 0);
        final png = Uint8List.sublistView(
          _glb,
          at,
          at + (view['byteLength'] as int),
        );
        final codec = await ui.instantiateImageCodec(png);
        final img = (await codec.getNextFrame()).image;
        final px = (await img.toByteData())!;
        looks[e.key as String] = (
          Uint32List.fromList([
            for (var i = 0; i < img.width * img.height; i++)
              if (px.getUint32(i * 4) case final c)
                (c & 0xFF) == 0 ? 0 : 0xFF000000 | c >> 8,
          ]),
          img.height,
        );
        img.dispose();
      }
    }
  }

  /// The level of [layer] the file's design shows ('none': none).
  String fileLayer(CarLayer layer) =>
      (_extras[layer.id] as Map?)?['level'] as String? ?? 'none';

  /// The colour of [layer]'s tinted levels in the file (null: it has
  /// none).
  int? fileColour(CarLayer layer) =>
      switch ((_extras[layer.id] as Map?)?['colour']) {
        final String hex => 0xFF000000 | int.parse(hex.substring(1), radix: 16),
        _ => null,
      };

  /// The levels of [layer] in the file.
  List<String> layerLevels(CarLayer layer) => [
    for (final k
        in (((_extras[layer.id] as Map?)?['levels'] as Map?) ?? const {}).keys)
      k as String,
  ];

  /// Which level of each layer is on the car now (none: left out).
  Map<String, String> get layers => Map.unmodifiable(_shown);

  /// The blood the file's design shows, and how much is on it now.
  BloodLevel get fileBlood => BloodLevel.named(fileLayer(bloodLayer));
  BloodLevel get blood => BloodLevel.named(_shown[bloodLayer.id]);

  /// How many nodes draw blood, mud or holes now.
  int get overNodes => _overNodes.length;

  /// Shows [level]'s blood, the other layers as they are.
  Future<void> setBlood(BloodLevel level) =>
      showLayers({..._shown, bloodLayer.id: level.name});

  /// Shows these levels, by layer id ('mud', 'blood', 'bullets'; one left
  /// out or 'none': off), all at once if asked: on every mesh that takes
  /// them, the faces with anything on drawn again just over them, skinned
  /// from the pictures stacked into one by the mesh's second coordinates,
  /// under the mesh's own node (so it moves, opens and hides with it: a
  /// hidden damage stage's is hidden too). [loadLayers] must have run.
  /// [colours]: a layer's own colour by its id (`{'paintSplash':
  /// 0xFF2AD0C8}`), for the levels that take one; else the file's.
  Future<void> showLayers(
    Map<String, String> levels, {
    Map<String, int> colours = const {},
  }) async {
    final turn = ++_turn;
    final pages = [
      for (final l in carLayers)
        if (_layerPages[l.id]?[levels[l.id]] case final page?)
          if (colours[l.id] ?? fileColour(l) case final c?
              when l.levels.any((x) => x.id == levels[l.id] && x.tinted))
            (tintLayer(page.$1, c), page.$2)
          else
            page,
    ];
    final (px, size) = pages.isEmpty ? (null, 1) : stackLayers(pages);
    final image = px == null ? null : await imageFromArgb(px, size * 2, size);
    // (Asked for something else meanwhile.)
    if (turn != _turn) {
      if (image != null) releaseImage(image);
      return;
    }
    for (final (on, n) in _overNodes) {
      on.children.remove(n);
    }
    _overNodes.clear();
    if (_overLook?.texture case final old?) releaseImage(old);
    _overLook = null;
    _shown
      ..clear()
      ..addAll({
        for (final l in carLayers)
          if (_layerPages[l.id]?.containsKey(levels[l.id]) ?? false)
            l.id: levels[l.id]!,
      });
    if (px == null) return;
    final surface = _overLook = Surface(
      texture: image,
      lit: false,
      name: 'car over',
    );
    // (On a window it is seen from both sides.)
    final onGlass = Surface(
      texture: image,
      lit: false,
      doubleSided: true,
      name: 'car over glass',
    );
    for (final (node, uv) in _overCoords) {
      final m = node.mesh!;
      final keep = <int>[];
      for (var t = 0; t + 2 < m.indices.length; t += 3) {
        var x0 = 2 * size, x1 = 0, y0 = size, y1 = 0;
        for (var k = 0; k < 3; k++) {
          final i = m.indices[t + k];
          final x = (uv[i * 2] * 2 * size).floor();
          final y = (uv[i * 2 + 1] * size).floor();
          x0 = math.min(x0, x);
          x1 = math.max(x1, x);
          y0 = math.min(y0, y);
          y1 = math.max(y1, y);
        }
        var any = false;
        for (var y = math.max(0, y0); y <= math.min(size - 1, y1); y++) {
          for (var x = math.max(0, x0); x <= math.min(2 * size - 1, x1); x++) {
            if (px[y * 2 * size + x] != 0) any = true;
          }
        }
        if (any) {
          keep.addAll([m.indices[t], m.indices[t + 1], m.indices[t + 2]]);
        }
      }
      if (keep.isEmpty) continue;
      final over = Node(
        name: '${node.name}$bloodNodeSuffix',
        mesh: Mesh(
          positions: bloodLifted(
            m.positions,
            m.normals,
            m.indices,
            ways: _overWays.$1,
            at: _overWays.$2[node],
          ),
          normals: m.normals,
          uvs: uv,
          indices: Uint32List.fromList(keep),
          colors: m.colors,
        ),
        material: node.name.startsWith('glass.') ? onGlass : surface,
        sortGroup: node.sortGroup,
        sortSlack: node.sortSlack,
      );
      node.add(over);
      _overNodes.add((node, over));
    }
  }

  /// The ways the faces round each place look, over every piece layers
  /// lie on, and where each stands.
  late final (LayerWays, Map<Node, Vector3>) _overWays = () {
    final ways = LayerWays(), at = <Node, Vector3>{};
    // (The hidden ones too: a shown stage may be another by then.)
    void walk(Node n, Matrix4 parent) {
      final world = parent * n.local;
      at[n] = world.getTranslation();
      for (final c in n.children) {
        walk(c, world);
      }
    }

    walk(root, Matrix4.identity());
    for (final (n, _) in _overCoords) {
      ways.add(n.mesh!.positions, n.mesh!.indices, at[n] ??= Vector3.zero());
    }
    return (ways, at);
  }();

  /// Every node whose mesh has second coordinates in the file.
  List<(Node, Float32List)> _readOverCoords() {
    final out = <(Node, Float32List)>[];
    final meshes = (_json['meshes'] as List?) ?? const [];
    final accessors = (_json['accessors'] as List?) ?? const [];
    final views = (_json['bufferViews'] as List?) ?? const [];
    final seen = <Node>{};
    for (final n in (_json['nodes'] as List).cast<Map<String, Object?>>()) {
      final mesh = n['mesh'];
      if (mesh is! int) continue;
      final prims = (meshes[mesh] as Map)['primitives'] as List;
      final a = ((prims.first as Map)['attributes'] as Map)['TEXCOORD_1'];
      if (a is! int) continue;
      // (The loader may hold a node's mesh in a child of its name, or of
      // the mesh's: `door.right.panel` holds the mesh `door.right`.)
      final names = {n['name'], (meshes[mesh] as Map)['name']};
      var node = _meshNamed[n['name']] ?? _named[n['name']];
      while (node != null && node.mesh == null) {
        node = node.children.where((c) => names.contains(c.name)).firstOrNull;
      }
      final m = node?.mesh;
      if (node == null || m == null || !seen.add(node)) continue;
      final acc = accessors[a] as Map;
      final count = acc['count'] as int;
      if (count != m.vertexCount) continue;
      final view = views[acc['bufferView'] as int] as Map;
      final at =
          _bin +
          ((view['byteOffset'] as int?) ?? 0) +
          ((acc['byteOffset'] as int?) ?? 0);
      final bd = ByteData.sublistView(_glb, at, at + count * 4);
      out.add((
        node,
        Float32List.fromList([
          for (var i = 0; i < count * 2; i++)
            bd.getUint16(i * 2, Endian.little) / 65535,
        ]),
      ));
    }
    return out;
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
    if (p.length < 3 ||
        !const {'wheel', 'tyre', 'caliper', 'axle'}.contains(p[0])) {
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
    // (A door card goes with its door's stage.)
    _showCards();
  }

  /// Each interior condition's nodes, and each door card's (its node, its
  /// door, its stage, the door's damage stage it is laid on) (EXPORTS.md,
  /// Cars: Interior condition).
  final _wearNodes = <InteriorWear, List<Node>>{};
  final _cards = <(Node, String, InteriorWear, DamageStage)>[];
  InteriorWear _wear = InteriorWear.likeNew;

  /// Whether the file carries the interior's conditions.
  bool get hasInteriorWear => _wearNodes.isNotEmpty;

  /// The interior's condition now.
  InteriorWear get interiorWear => _wear;

  /// Sets the interior's condition: that stage's nodes shown, the others
  /// hidden; the door cards of that stage shown on each door at its
  /// damage stage now.
  set interiorWear(InteriorWear w) {
    if (_wearNodes.isEmpty) return;
    _wear = w;
    for (final e in _wearNodes.entries) {
      for (final n in e.value) {
        n.visible = e.key == w;
      }
    }
    _showCards();
  }

  /// Has the inside follow the outside: the condition the worst damaged
  /// part's stage gives ([InteriorWear.followingDamage]).
  void followDamage() => interiorWear = InteriorWear.followingDamage({
    for (final e in _damage.entries) e.key: e.value.name,
  });

  void _showCards() {
    for (final (n, door, w, stage) in _cards) {
      n.visible = w == _wear && (_damage[door] ?? DamageStage.good) == stage;
    }
  }
}

void _walk(Node n, void Function(Node) f) {
  f(n);
  for (final c in n.children) {
    _walk(c, f);
  }
}

/// One picture of a rim-spark spray stood at a contact: its flipbook (the
/// effect's sidecar as the car's file holds it: `image`, `frameWidth`,
/// `columns`, `pivot`, `billboardMetres`...), where its pivot goes, the
/// way the frame's +x and up point, and how opaque it is drawn.
class RimSparkCard {
  const RimSparkCard({
    required this.part,
    required this.effect,
    required this.pivot,
    required this.right,
    required this.up,
    required this.opacity,
  });

  /// Which of `place`'s pictures: `flat`, `upright` or `end`.
  final String part;
  final Map effect;
  final Vector3 pivot, right, up;
  final double opacity;

  /// The picture's corners (top left, top right, bottom right, bottom
  /// left): a quad of `billboardMetres` with the frame's pivot on [pivot].
  List<Vector3> get corners {
    final bm = (effect['billboardMetres'] as num).toDouble();
    final piv = (effect['pivot'] as List).cast<num>();
    final tl = pivot - right * (piv[0] * bm) + up * (piv[1] * bm);
    final tr = tl + right * bm;
    return [tl, tr, tr - up * bm, tl - up * bm];
  }
}

/// The sparks of [strength] as a car file's `tyres.sparks` ([sparks])
/// says to stand them (its `place`), at a bare rim's [contact] on the
/// road, its wheel's middle at [hub], thrown along [thrown] (flat, unit:
/// against the way the wheel goes), for a camera at [camera], all in one
/// space with +Y up: the side picture lying on the road, the same picture
/// upright, and the end-on one facing the camera, faded by the angle.
List<RimSparkCard> standRimSparks(
  Map sparks, {
  required String strength,
  required Vector3 contact,
  required Vector3 hub,
  required Vector3 thrown,
  required Vector3 camera,
}) {
  final place = sparks['place'] as Map;
  final up = Vector3(0, 1, 0);
  // out: across the throw line, from the wheel's middle to the contact.
  final across = up.cross(thrown);
  final out = across * ((contact - hub).dot(across) < 0 ? -1.0 : 1.0);
  Map fx(Map part) => (sparks[part['effects']] as Map)[strength] as Map;
  final upright = place['upright'] as Map;
  final flat = place['flat'] as Map;
  // The end-on picture: facing the camera, back along the throw line,
  // faded by a (seen from above, between the throw line and
  // camera-to-contact).
  final end = place['end'] as Map;
  final o = contact + thrown * (end['back'] as num).toDouble();
  final to = (camera - o)..y = 0;
  to.normalize();
  final look = (contact - camera)..y = 0;
  look.normalize();
  final a = look.dot(thrown);
  return [
    RimSparkCard(
      part: 'flat',
      effect: fx(flat),
      pivot: contact + up * (flat['lift'] as num).toDouble(),
      right: -thrown,
      up: out,
      opacity: 1,
    ),
    RimSparkCard(
      part: 'upright',
      effect: fx(upright),
      pivot: contact + out * (upright['out'] as num).toDouble(),
      right: -thrown,
      up: up,
      opacity: 1,
    ),
    RimSparkCard(
      part: 'end',
      effect: fx(end),
      pivot: o,
      right: up.cross(to),
      up: up,
      opacity: a * a,
    ),
  ];
}
