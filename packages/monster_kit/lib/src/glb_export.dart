/// A monster as a binary glTF 2.0 file (.glb), to the export standard
/// (EXPORTS.md): one skinned mesh (each vertex on one joint where the
/// pieces are rigid, as a spider's shell is; up to four on a bat's wing
/// membranes), the skeleton with its moves as
/// named clips baked at 30 fps, attach points as empty nodes, one texture
/// page, the baked light in COLOR_0, unlit; metres, +Y up, facing +Z,
/// standing on y = 0; `kind: 'monster'` and the design in the extras so
/// the file alone loads back into the Creator.
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart'
    show
        ExportBox,
        argbToPng,
        groundShadowLift,
        groundShadowLowLift,
        withGroundShadow;
import 'package:engine3d/engine3d.dart'
    show Matrix4, Quaternion, Vector3, renderLookJson;

import 'design.dart';
import 'dog/fit.dart';
import 'elements.dart' show elementEffectTinted;
import 'model.dart';
import 'registry.dart';

const _float = 5126, _ushort = 5123, _uint = 5125;
const _arrayBuffer = 34962, _elementBuffer = 34963;

/// The sRGB shade written decoded (glTF vertex colours are linear), 16
/// bits a channel (`UNSIGNED_SHORT`, normalized): 8 bits of linear lose
/// dark colours in steps.
final _linear = Uint16List.fromList([
  for (var v = 0; v < 256; v++)
    (65535 *
            (v / 255 <= 0.04045
                ? v / 255 / 12.92
                : math.pow((v / 255 + 0.055) / 1.055, 2.4)))
        .round(),
]);

/// The looks a monster's pictures are made in (`FacetLook` names).
const monsterPictureLookIds = ['ps1', 'clean'];

/// Its pictures and how many pixels square each is: `picture`, its face
/// and upper body; `icon`, small, for a turn-order bar or a list; and
/// `icon32`, that icon made 32 pixels across.
const monsterPictureSizes = {'picture': 256, 'icon': 128, 'icon32': 32};

/// What replaces `.glb` in the name of a monster's picture of [kind] in
/// [look] (`.icon_ps1.png`).
String monsterPictureSuffix(String kind, String look) => '.${kind}_$look.png';

/// The pictures written beside a monster's .glb, as its extras list them
/// (`pictures`; EXPORTS.md, "A monster's pictures").
List<Map<String, Object?>> monsterPictureList() => [
  for (final look in monsterPictureLookIds)
    for (final e in monsterPictureSizes.entries)
      {
        'kind': e.key,
        'look': look,
        'size': e.value,
        'suffix': monsterPictureSuffix(e.key, look),
      },
];

/// The event words of a monster's moves that put a status on whoever they
/// land on (EXPORTS.md, "A monster's book").
const monsterStatuses = ['poison', 'sleep', 'confusion', 'web'];

/// The other event words: a blow, a spell or spray going off, itself made
/// stronger, helpers called, a puff of spores, and coming out of the
/// ground; and a junkyard animal's: a shock wave along the ground, a roar,
/// its own strength built up, a landing (a cat's pounce has it too), parts
/// of it breaking off, and scrap let go of in a throw; and a dog's bark and
/// a cat's meow.
const monsterEffects = [
  'hit', 'cast', 'power', 'call', 'spores', 'emerge', //
  'shock', 'roar', 'buff', 'jump', 'land', 'break', 'throw', //
  'bark', 'meow',
];

/// [m]'s page for a game's monster book, all of it worked out from the
/// monster and its moves' own [clips] (their extras, as the file has
/// them): nothing here is written by hand, so it can not disagree with
/// them.
Map<String, Object?> _book(MonsterModel m, Map<String, Object?> clips) {
  final moves = <String, Object?>{};
  final gives = <String, List<String>>{};
  for (final MapEntry(key: id, :value) in clips.entries) {
    final clip = value! as Map<String, Object?>;
    final events = (clip['events'] as List?)?.cast<Map<String, Object?>>();
    if (events == null) continue;
    final does = {for (final e in events) e['event']! as String};
    moves[id] = {
      'label': clip['label'],
      'does': [...does],
      if (does.contains('hit'))
        'hits': events.where((e) => e['event'] == 'hit').length,
      for (final k in const ['range', 'advances'])
        if (clip.containsKey(k)) k: clip[k],
    };
    for (final w in does) {
      if (monsterStatuses.contains(w)) (gives[w] ??= []).add(id);
    }
  }
  return {
    'family': m.design.type,
    'familyLabel': MonsterKit.types[m.design.type]!.label,
    'sizeClass': m.facts['sizeClass'],
    'moves': moves,
    // (Ideas, which a game may ignore: what a monster gives does not
    // work on itself.)
    'suggests': {
      'gives': gives,
      'resists': [...gives.keys],
    },
  };
}

/// [m]'s pictures in the order of their textures: (name, pixels, side).
List<(String, Uint32List, int)> _pages(MonsterModel m) => [
  ('monster', m.page, m.pageSize),
  if (m.glowPage case final px?) ('monster_glow', px, m.glowPageSize),
  if (m.glowMap case final px?) ('monster_glow_map', px, m.pageSize),
];

String _hex(int c) => '#${(c & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

double _r(double v) => (v * 10000).round() / 10000;
List<double> _v3(Vector3 v) => [_r(v.x), _r(v.y), _r(v.z)];

/// [m] as a .glb (pure: run it with `runInBackground`).
///
/// [colourVariants] (name, the same monster in other colours: the same
/// shape, corner for corner) go in as other colour sets of it
/// (KHR_materials_variants; EXPORTS.md, Colour variants): each its own
/// picture and materials on it, the first variant the file's own.
Uint8List exportMonsterGlb(
  MonsterModel m, {
  List<(String, MonsterModel)> colourVariants = const [],
}) {
  for (final (name, v) in colourVariants) {
    if (!monsterSameShape(m, v)) {
      throw ArgumentError('colour variant $name: not the same shape');
    }
  }
  final data = BytesBuilder(copy: false);
  final views = <Map<String, Object?>>[];
  final accessors = <Map<String, Object?>>[];
  var length = 0;

  int view(Uint8List bytes, {int? target}) {
    final pad = (4 - length % 4) % 4;
    if (pad > 0) {
      data.add(Uint8List(pad));
      length += pad;
    }
    views.add({
      'buffer': 0,
      'byteOffset': length,
      'byteLength': bytes.length,
      'target': ?target,
    });
    data.add(bytes);
    length += bytes.length;
    return views.length - 1;
  }

  int accessor(
    int view,
    int type,
    int count,
    String shape, {
    List<double>? min,
    List<double>? max,
    bool normalized = false,
  }) {
    accessors.add({
      'bufferView': view,
      'componentType': type,
      'count': count,
      'type': shape,
      if (normalized) 'normalized': true,
      'min': ?min,
      'max': ?max,
    });
    return accessors.length - 1;
  }

  Uint8List bytes(TypedData d) => Uint8List.fromList(
    d.buffer.asUint8List(d.offsetInBytes, d.lengthInBytes),
  );

  // Nodes: 0 the monster, then the joints (1..), then attach points, then
  // the skinned mesh's node.
  final jointIndex = <String, int>{};
  for (final (i, j) in m.joints.indexed) {
    jointIndex[j.name] = i + 1;
  }
  final nodes = <Map<String, Object?>>[
    {'name': m.design.name},
  ];
  for (final j in m.joints) {
    final up = j.parent;
    final at = up == null ? j.bind : j.bind - m.joint(up).bind;
    nodes.add({'name': j.name, 'translation': _v3(at), 'children': <int>[]});
  }
  for (final j in m.joints) {
    final up = j.parent;
    if (up != null) {
      (nodes[jointIndex[up]!]['children'] as List<int>).add(
        jointIndex[j.name]!,
      );
    }
  }
  for (final a in m.attach) {
    nodes.add({
      'name': a.name,
      'translation': _v3(a.offset),
      'extras': {'attach': a.name},
    });
    (nodes[jointIndex[a.joint]!]['children'] as List<int>).add(
      nodes.length - 1,
    );
  }
  for (final n in nodes) {
    if ((n['children'] as List?)?.isEmpty ?? false) n.remove('children');
  }

  // The mesh, at rest, every vertex on its piece's joint.
  final pos = <double>[], nor = <double>[], uv = <double>[];
  final joints = <int>[], weighed = <double>[], cols = <int>[];
  final solid = <int>[], clear = <int>[], glowing = <int>[];
  final box = ExportBox();
  for (final p in m.pieces) {
    final at = m.joint(p.joint).bind;
    final j = jointIndex[p.joint]! - 1;
    final base = pos.length ~/ 3;
    final mp = p.mesh.positions;
    final skin = p.skin;
    for (var i = 0; i + 2 < mp.length; i += 3) {
      pos.addAll([mp[i] + at.x, mp[i + 1] + at.y, mp[i + 2] + at.z]);
      box.add(mp[i] + at.x, mp[i + 1] + at.y, mp[i + 2] + at.z);
      if (skin == null) {
        joints.addAll([j, 0, 0, 0]);
        weighed.addAll(const [1, 0, 0, 0]);
      } else {
        final v = i ~/ 3;
        for (var k = 0; k < 4; k++) {
          final w = skin.weight[v * 4 + k];
          joints.add(
            w == 0 ? 0 : jointIndex[skin.joints[skin.index[v * 4 + k]]]! - 1,
          );
          weighed.add(w);
        }
      }
    }
    nor.addAll(p.mesh.normals);
    uv.addAll(p.mesh.uvs);
    final c = p.mesh.colors;
    for (var i = 0; i < p.mesh.vertexCount; i++) {
      cols.add(c == null ? 0xFFFFFFFF : c[i]);
    }
    (p.glow
            ? glowing
            : p.clear
            ? clear
            : solid)
        .addAll([for (final k in p.mesh.indices) k + base]);
  }
  final n = pos.length ~/ 3;
  final lo = [double.infinity, double.infinity, double.infinity];
  final hi = [-double.infinity, -double.infinity, -double.infinity];
  final pos32 = Float32List.fromList(pos);
  for (var i = 0; i < pos32.length; i += 3) {
    for (var a = 0; a < 3; a++) {
      lo[a] = math.min(lo[a], pos32[i + a]);
      hi[a] = math.max(hi[a], pos32[i + a]);
    }
  }
  final colours = Uint16List(n * 4);
  for (var i = 0; i < n; i++) {
    colours[i * 4] = _linear[(cols[i] >> 16) & 0xFF];
    colours[i * 4 + 1] = _linear[(cols[i] >> 8) & 0xFF];
    colours[i * 4 + 2] = _linear[cols[i] & 0xFF];
    colours[i * 4 + 3] = 0xFFFF;
  }
  final jointData = Uint16List.fromList(joints);
  final weights = Float32List.fromList(weighed);
  final attributes = {
    'POSITION': accessor(
      view(bytes(pos32), target: _arrayBuffer),
      _float,
      n,
      'VEC3',
      min: lo,
      max: hi,
    ),
    'NORMAL': accessor(
      view(bytes(Float32List.fromList(nor)), target: _arrayBuffer),
      _float,
      n,
      'VEC3',
    ),
    'TEXCOORD_0': accessor(
      view(bytes(Float32List.fromList(uv)), target: _arrayBuffer),
      _float,
      n,
      'VEC2',
    ),
    'COLOR_0': accessor(
      view(colours.buffer.asUint8List(), target: _arrayBuffer),
      _ushort,
      n,
      'VEC4',
      normalized: true,
    ),
    'JOINTS_0': accessor(
      view(bytes(jointData), target: _arrayBuffer),
      _ushort,
      n,
      'VEC4',
    ),
    'WEIGHTS_0': accessor(
      view(bytes(weights), target: _arrayBuffer),
      _float,
      n,
      'VEC4',
    ),
  };
  final big = n > 65535;
  int indices(List<int> idx) => accessor(
    view(
      big ? bytes(Uint32List.fromList(idx)) : bytes(Uint16List.fromList(idx)),
      target: _elementBuffer,
    ),
    big ? _uint : _ushort,
    idx.length,
    'SCALAR',
  );
  final primitives = [
    if (solid.isNotEmpty)
      {'attributes': attributes, 'indices': indices(solid), 'material': 0},
    if (clear.isNotEmpty)
      {'attributes': attributes, 'indices': indices(clear), 'material': 1},
    if (glowing.isNotEmpty)
      {'attributes': attributes, 'indices': indices(glowing), 'material': 2},
  ];
  final meshNode = nodes.length;
  nodes.add({'name': '${m.design.name}_mesh', 'mesh': 0, 'skin': 0});
  nodes[0]['children'] = [1, meshNode];

  // The skin: binds are the joints' rest places (no turns).
  final ibm = Float32List(m.joints.length * 16);
  for (final (i, j) in m.joints.indexed) {
    final o = i * 16;
    ibm[o] = ibm[o + 5] = ibm[o + 10] = ibm[o + 15] = 1;
    ibm[o + 12] = -j.bind.x;
    ibm[o + 13] = -j.bind.y;
    ibm[o + 14] = -j.bind.z;
  }
  final skin = {
    'name': '${m.design.name}_skin',
    'joints': [for (var i = 0; i < m.joints.length; i++) i + 1],
    'skeleton': 1,
    'inverseBindMatrices': accessor(
      view(bytes(ibm)),
      _float,
      m.joints.length,
      'MAT4',
    ),
  };

  // Clips.
  final rootName = m.joints.first.name;
  final clipData = <String, Object?>{};
  final animations = <Map<String, Object?>>[];
  int? holdInput;
  for (final c in m.clips) {
    final input = accessor(
      view(bytes(c.times)),
      _float,
      c.times.length,
      'SCALAR',
      min: [c.times.first.toDouble()],
      max: [c.times.last.toDouble()],
    );
    final samplers = <Map<String, Object?>>[];
    final channels = <Map<String, Object?>>[];
    for (final j in m.joints) {
      final r = c.rotations[j.name];
      if (r == null) continue;
      samplers.add({
        'input': input,
        'output': accessor(view(bytes(r)), _float, c.times.length, 'VEC4'),
        'interpolation': 'LINEAR',
      });
      channels.add({
        'sampler': samplers.length - 1,
        'target': {'node': jointIndex[j.name], 'path': 'rotation'},
      });
    }
    samplers.add({
      'input': input,
      'output': accessor(
        view(bytes(c.rootPlace)),
        _float,
        c.times.length,
        'VEC3',
      ),
      'interpolation': 'LINEAR',
    });
    channels.add({
      'sampler': samplers.length - 1,
      'target': {'node': jointIndex[rootName], 'path': 'translation'},
    });
    for (final j in m.joints) {
      final at = c.places[j.name];
      if (at == null || j.name == rootName) continue;
      samplers.add({
        'input': input,
        'output': accessor(view(bytes(at)), _float, c.times.length, 'VEC3'),
        'interpolation': 'LINEAR',
      });
      channels.add({
        'sampler': samplers.length - 1,
        'target': {'node': jointIndex[j.name], 'path': 'translation'},
      });
    }
    for (final j in m.joints) {
      final by = c.scales[j.name];
      if (by == null) continue;
      final held = by.length == 3;
      samplers.add({
        // (One key: held all through the move.)
        'input': held
            ? holdInput ??= accessor(
                view(bytes(Float32List(1))),
                _float,
                1,
                'SCALAR',
                min: [0],
                max: [0],
              )
            : input,
        'output': accessor(view(bytes(by)), _float, by.length ~/ 3, 'VEC3'),
        'interpolation': 'LINEAR',
      });
      channels.add({
        'sampler': samplers.length - 1,
        'target': {'node': jointIndex[j.name], 'path': 'scale'},
      });
    }
    final reach = monsterClipReach(m, c);
    final extras = {
      'label': c.label,
      'duration': _r(c.duration),
      'fps': monsterClipFps,
      'loop': c.loop,
      'scene': c.group,
      'group': c.group,
      if (c.rootSpeed != null) 'rootSpeed': _r(c.rootSpeed!),
      if (c.rootOffset != null)
        'rootOffset': [for (final v in c.rootOffset!) _r(v)],
      if (c.events.isNotEmpty)
        'events': [
          for (final (t, what, at) in c.events)
            {'time': t, 'event': what, 'at': at},
        ],
      if (c.effects.isNotEmpty)
        'effects': [
          for (final e in c.effects)
            {
              'effect': e.effect,
              'at': e.at,
              'time': _r(e.time),
              'metres': _r(e.metres),
            },
        ],
      if (reach.range != null) 'range': _r(reach.range!),
      if (reach.advances != null) 'advances': reach.advances,
    };
    clipData[c.id] = extras;
    animations.add({
      'name': c.id,
      'samplers': samplers,
      'channels': channels,
      'extras': extras,
    });
  }

  // Its pictures: its page and, with an element, its flames' and what of
  // its page glows.
  final pages = _pages(m);
  final pageViews = [
    for (final (_, px, size) in pages) view(argbToPng(px, size, size)),
  ];
  final glowMapTexture = m.glowPage == null ? 1 : 2;
  final nearest = m.look.nearest;
  final look = monsterClear(m);
  final json = <String, Object?>{
    'asset': {
      'version': '2.0',
      'generator': 'Flutter-apps monster_kit (monster glTF export)',
    },
    'extras': {
      'monster': m.design.name,
      'kind': 'monster',
      'type': m.design.type,
      'rig': m.facts['rig'],
      'look': m.look.name,
      'units': 'metres',
      'up': '+Y',
      'forward': '+Z',
      'triangles': (solid.length + clear.length + glowing.length) ~/ 3,
      'vertices': n,
      ...box.toJson(),
      'textureSize': m.pageSize,
      'textureSizes': {
        'monster': [m.pageSize, m.pageSize],
        if (m.glowPage != null)
          'monster_glow': [m.glowPageSize, m.glowPageSize],
        if (m.glowMap != null) 'monster_glow_map': [m.pageSize, m.pageSize],
      },
      'textureFilter': nearest ? 'nearest' : 'linear',
      'render': renderLookJson(nearest: nearest),
      'vertexColors': 'COLOR_0 = baked light, sRGB shade decoded to linear',
      'joints': [for (final j in m.joints) j.name],
      'jointParents': {for (final j in m.joints) j.name: j.parent},
      'attachPoints': [for (final a in m.attach) a.name],
      'animationFps': monsterClipFps,
      'clips': clipData,
      'clipSet': {
        'idle': {'battle': 'battleIdle', 'field': 'idle'},
      },
      'game': m.facts,
      if (m.design.type == 'dog' || m.design.type == 'cat')
        'fitMarkers': petFitMarkers(m),
      // The effects that stay on it, whatever move it plays.
      if (m.effects.isNotEmpty)
        'effects': [
          for (final e in m.effects)
            {
              'effect': e.effect,
              'tinted': elementEffectTinted(e.effect, e.colour),
              'colour': _hex(e.colour),
              'at': e.at,
              'metres': _r(e.metres),
              'start': _r(e.start),
              'loop': true,
            },
        ],
      'pictures': monsterPictureList(),
      'book': _book(m, clipData),
      'design': m.design.toJson(),
    },
    'extensionsUsed': [
      'KHR_materials_unlit',
      if (colourVariants.isNotEmpty) 'KHR_materials_variants',
    ],
    'scene': 0,
    'scenes': [
      {
        'name': m.design.name,
        'nodes': [0],
      },
    ],
    'nodes': nodes,
    'meshes': [
      {'name': m.design.name, 'primitives': primitives},
    ],
    'skins': [skin],
    'animations': animations,
    'materials': [
      {
        'name': 'monster',
        'pbrMetallicRoughness': {
          'baseColorTexture': {'index': 0},
          'metallicFactor': 0,
          'roughnessFactor': 1,
        },
        'extensions': {'KHR_materials_unlit': <String, Object?>{}},
        // (Holes in the page, a net veil's gaps: cut out by its alpha.)
        if (m.cutOut) ...{'alphaMode': 'MASK', 'alphaCutoff': 0.5},
        // (What of it glows: unlit, the page shows it already; a game
        // that lights its monsters keeps it bright with this.)
        if (m.glowMap != null) ...{
          'emissiveTexture': {'index': glowMapTexture},
          'emissiveFactor': [1, 1, 1],
        },
      },
      {
        'name': 'monster_clear',
        'pbrMetallicRoughness': {
          'baseColorTexture': {'index': 0},
          // (Cloudy jelly is milkier: what shows through it is cut by as
          // much as on the stage, where its cover is 0.45, not 0.1.)
          'baseColorFactor': [
            1,
            1,
            1,
            // (A fairy's wings have theirs in the picture itself.)
            m.facts['rig'] == 'fairy'
                ? 1
                : m.facts['finish'] == 'cloudy' || cloudyCrystal(m)
                ? 0.66
                : 0.45,
          ],
          'metallicFactor': 0,
          'roughnessFactor': 0.2,
        },
        'extensions': {'KHR_materials_unlit': <String, Object?>{}},
        'alphaMode': 'BLEND',
        'doubleSided': true,
        // (A fairy's lit veins are in her see-through wings.)
        if (m.glowMap != null && m.facts['rig'] == 'fairy') ...{
          'emissiveTexture': {'index': glowMapTexture},
          'emissiveFactor': [1, 1, 1],
        },
        // (How the stage draws it: engine3d's Clear.)
        if (clear.isNotEmpty)
          'extras': {
            'clear': {
              'tint': look.tint,
              'cover': look.cover,
              'edge': look.edge,
              'shine': look.shine,
            },
          },
      },
      // An element's flames: cut out, seen from both sides, their own
      // light.
      if (m.glowPage != null)
        {
          'name': 'monster_glow',
          'pbrMetallicRoughness': {
            'baseColorTexture': {'index': 1},
            'metallicFactor': 0,
            'roughnessFactor': 1,
          },
          'extensions': {'KHR_materials_unlit': <String, Object?>{}},
          'alphaMode': 'MASK',
          'alphaCutoff': 0.5,
          'doubleSided': true,
          'emissiveTexture': {'index': 1},
          'emissiveFactor': [1, 1, 1],
          'extras': {'fogged': false},
        },
    ],
    'textures': [
      for (final (i, (name, _, _)) in pages.indexed)
        {'sampler': 0, 'source': i, 'name': name},
    ],
    'images': [
      for (final (i, (name, _, _)) in pages.indexed)
        {'name': name, 'mimeType': 'image/png', 'bufferView': pageViews[i]},
    ],
    'samplers': [
      {
        'magFilter': nearest ? 9728 : 9729,
        'minFilter': nearest ? 9728 : 9987,
        'wrapS': 33071,
        'wrapT': 33071,
      },
    ],
    'accessors': accessors,
    'bufferViews': views,
    'buffers': [
      {'byteLength': length},
    ],
  };
  if (colourVariants.isNotEmpty) {
    final materials = json['materials']! as List;
    final textures = json['textures']! as List;
    final images = json['images']! as List;
    final own = materials.length;
    final list = <Map<String, Object?>>[
      {'name': m.design.name, 'texture': 0, 'colors': m.design.colors},
    ];
    for (final (k, (name, v)) in colourVariants.indexed) {
      final first = textures.length;
      for (final (page, px, size) in _pages(v)) {
        images.add({
          'name': 'v${k + 1}_$page',
          'mimeType': 'image/png',
          'bufferView': view(argbToPng(px, size, size)),
        });
        textures.add({
          'sampler': 0,
          'source': images.length - 1,
          'name': 'v${k + 1}_$page',
        });
      }
      for (final mat in materials.sublist(0, own)) {
        final copy = Map<String, Object>.from(
          jsonDecode(jsonEncode(mat)) as Map,
        );
        copy['name'] = 'v${k + 1}_${copy['name']}';
        for (final t in [
          (copy['pbrMetallicRoughness']! as Map)['baseColorTexture'] as Map,
          ?copy['emissiveTexture'] as Map?,
        ]) {
          t['index'] = first + (t['index'] as int);
        }
        materials.add(copy);
      }
      list.add({'name': name, 'texture': first, 'colors': v.design.colors});
    }
    for (final p in primitives) {
      final mat = p['material']! as int;
      p['extensions'] = {
        'KHR_materials_variants': {
          'mappings': [
            for (var k = 0; k <= colourVariants.length; k++)
              {
                'material': mat + k * own,
                'variants': [k],
              },
          ],
        },
      };
    }
    json['extensions'] = {
      'KHR_materials_variants': {
        'variants': [
          for (final v in list) {'name': v['name']},
        ],
      },
    };
    (json['extras']! as Map<String, Object?>)['colourVariants'] = list;
    (json['buffers']! as List)[0] = {'byteLength': length};
  }

  final text = utf8.encode(jsonEncode(json));
  final bin = data.toBytes();
  final jsonPad = (4 - text.length % 4) % 4;
  final binPad = (4 - bin.length % 4) % 4;
  final jsonLen = text.length + jsonPad, binLen = bin.length + binPad;
  final total = 12 + 8 + jsonLen + 8 + binLen;
  final out = Uint8List(total);
  final bd = ByteData.sublistView(out);
  bd.setUint32(0, 0x46546C67, Endian.little);
  bd.setUint32(4, 2, Endian.little);
  bd.setUint32(8, total, Endian.little);
  bd.setUint32(12, jsonLen, Endian.little);
  bd.setUint32(16, 0x4E4F534A, Endian.little);
  out.setRange(20, 20 + text.length, text);
  for (var i = 0; i < jsonPad; i++) {
    out[20 + text.length + i] = 0x20;
  }
  final o = 20 + jsonLen;
  bd.setUint32(o, binLen, Endian.little);
  bd.setUint32(o + 4, 0x004E4942, Endian.little);
  out.setRange(o + 8, o + 8 + bin.length, bin);
  // (The shadow it stands in, as its idle stands, hidden: EXPORTS.md,
  // Shadows under what moves.)
  return withGroundShadow(
    out,
    lift: m.bounds.$2.y > 1 ? groundShadowLift : groundShadowLowLift,
    pose: 'idle',
    follow: m.joints.first.name,
  );
}

/// How a move with cues reaches its foe, worked out from its own baked
/// keys (null where it says nothing): `range`, metres along the ground
/// from where the monster stands to where its furthest `hit` lands (that
/// cue's attach point at that moment); `advances`, whether the move itself
/// carries the root forward (a lunge) or it stays where it stands. A loop,
/// or a move without cues, has neither.
({double? range, bool? advances}) monsterClipReach(
  MonsterModel m,
  MonsterClip c,
) {
  if (c.loop || c.events.isEmpty) return (range: null, advances: null);
  Vector3 at3(Float32List v, int i) =>
      Vector3(v[i * 3], v[i * 3 + 1], v[i * 3 + 2]);
  double? range;
  for (final (time, what, where) in c.events) {
    if (what != 'hit') continue;
    var i = 0;
    while (i + 1 < c.times.length &&
        (c.times[i + 1] - time).abs() <= (c.times[i] - time).abs()) {
      i++;
    }
    final a = m.attach.firstWhere((a) => a.name == where);
    var p = a.offset.clone();
    for (String? name = a.joint; name != null;) {
      final j = m.joint(name);
      final up = j.parent;
      final r = c.rotations[name];
      final moved = up == null ? c.rootPlace : c.places[name];
      p = Matrix4.compose(
        moved != null ? at3(moved, i) : j.bind - m.joint(up!).bind,
        r == null
            ? Quaternion.identity()
            : Quaternion(r[i * 4], r[i * 4 + 1], r[i * 4 + 2], r[i * 4 + 3]),
        Vector3.all(1),
      ).transformed3(p);
      name = up;
    }
    range = math.max(range ?? 0, math.sqrt(p.x * p.x + p.z * p.z));
  }
  // (A shift of its weight is not an advance: a tenth of how far its
  // front is from its middle.)
  var ahead = 0.0;
  for (var i = 0; i < c.times.length; i++) {
    ahead = math.max(ahead, c.rootPlace[i * 3 + 2] - c.rootPlace[2]);
  }
  return (range: range, advances: ahead > 0.1 * m.bounds.$2.z);
}

/// The design inside a monster .glb (null if it holds none).
Map<String, Object?>? monsterGlbDesign(Uint8List glb) {
  if (glb.length < 20) return null;
  final bd = ByteData.sublistView(glb);
  if (bd.getUint32(0, Endian.little) != 0x46546C67) return null;
  final len = bd.getUint32(12, Endian.little);
  final j = jsonDecode(utf8.decode(glb.sublist(20, 20 + len)));
  final extras = j is Map ? j['extras'] : null;
  final d = extras is Map ? extras['design'] : null;
  return d is Map ? d.cast<String, Object?>() : null;
}

/// Whether [a] and [b] are the same shape, corner for corner (pieces,
/// corners, texture places, baked light, triangles, see-through or not):
/// a colour variant must be ([exportMonsterGlb]).
bool monsterSameShape(MonsterModel a, MonsterModel b) {
  if (a.pageSize != b.pageSize ||
      a.glowPageSize != b.glowPageSize ||
      (a.glowMap == null) != (b.glowMap == null) ||
      a.pieces.length != b.pieces.length) {
    return false;
  }
  bool same<T>(List<T>? x, List<T>? y) {
    if (x == null || y == null) return x == y;
    if (x.length != y.length) return false;
    for (var i = 0; i < x.length; i++) {
      if (x[i] != y[i]) return false;
    }
    return true;
  }

  for (var i = 0; i < a.pieces.length; i++) {
    final p = a.pieces[i], q = b.pieces[i];
    if (p.name != q.name ||
        p.clear != q.clear ||
        p.glow != q.glow ||
        p.joint != q.joint) {
      return false;
    }
    if (!same(p.mesh.positions, q.mesh.positions) ||
        !same(p.mesh.uvs, q.mesh.uvs) ||
        !same(p.mesh.indices, q.mesh.indices) ||
        !same(p.mesh.colors, q.mesh.colors)) {
      return false;
    }
  }
  return true;
}

/// [d] in each of its type's colourways (their colours only: a colourway
/// that also changes parts, clear legs, changes the shape), by the
/// colourway's label, leaving out one that is [d]'s own colours.
List<(String, MonsterDesign)> monsterColourwayVariants(MonsterDesign d) {
  final t = MonsterKit.of(d.type);
  if (t == null) return const [];
  final out = <(String, MonsterDesign)>[];
  for (final c in t.colorways) {
    final v = d.copyWith(colors: {...d.colors, ...c.colors});
    if (_sameColours(v.colors, d.colors)) continue;
    out.add((c.label, v));
  }
  return out;
}

bool _sameColours(Map<String, int> a, Map<String, int> b) =>
    a.length == b.length && a.entries.every((e) => b[e.key] == e.value);
