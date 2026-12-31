// Energy attack files for game engines: `<name>.glb` (the piece's nodes,
// meshes, four materials, the shared texture page and its animations)
// and `<name>.energy.json` (what the game drives and how big things
// are). Format notes: apps/character_creator/EXPORTS.md, "Energy
// attacks".
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'energy.dart';
import 'energy_attacks.dart';
import 'png.dart';

double _linear(int c) {
  final v = c / 255;
  return v <= 0.04045
      ? v / 12.92
      : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
}

List<double> _rgb(int c) => [
  _linear((c >> 16) & 255),
  _linear((c >> 8) & 255),
  _linear(c & 255),
];

/// The material names, by slot.
const energyMaterialNames = {
  EnergySlot.core: 'energy_core',
  EnergySlot.glow: 'energy_glow',
  EnergySlot.aura: 'energy_aura',
  EnergySlot.spark: 'energy_spark',
};

class _Bin {
  final bytes = BytesBuilder();
  final views = <Map<String, Object?>>[];
  final accessors = <Map<String, Object?>>[];

  int view(Uint8List data, {int? target}) {
    while (bytes.length % 4 != 0) {
      bytes.addByte(0);
    }
    views.add({
      'buffer': 0,
      'byteOffset': bytes.length,
      'byteLength': data.length,
      'target': ?target,
    });
    bytes.add(data);
    return views.length - 1;
  }

  int floats(List<double> v, String type, {bool bounds = false, int? target}) {
    final n = const {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}[type]!;
    final data = Float32List.fromList(v);
    List<double>? lo, hi;
    if (bounds) {
      lo = List.filled(n, double.infinity);
      hi = List.filled(n, double.negativeInfinity);
      for (var i = 0; i < data.length; i++) {
        lo[i % n] = math.min(lo[i % n], data[i]);
        hi[i % n] = math.max(hi[i % n], data[i]);
      }
    }
    accessors.add({
      'bufferView': view(data.buffer.asUint8List(), target: target),
      'componentType': 5126,
      'count': data.length ~/ n,
      'type': type,
      'min': ?lo,
      'max': ?hi,
    });
    return accessors.length - 1;
  }

  int indices(Uint16List v) {
    accessors.add({
      'bufferView': view(v.buffer.asUint8List(), target: 34963),
      'componentType': 5123,
      'count': v.length,
      'type': 'SCALAR',
    });
    return accessors.length - 1;
  }
}

/// [piece] as a .glb, in [colours] (default: the piece's own colourway).
Uint8List energyGlb(EnergyPiece piece, {EnergyColours? colours}) {
  final c = colours ?? energyColourways[piece.colours]!;
  final b = _Bin();
  final slots = EnergySlot.values;
  final materials = [
    for (final s in slots)
      {
        'name': energyMaterialNames[s],
        'pbrMetallicRoughness': {
          'baseColorFactor': [..._rgb(c.of(s)), 1.0],
          if (s != EnergySlot.core) 'baseColorTexture': {'index': 0},
          'metallicFactor': 0.0,
          'roughnessFactor': 1.0,
        },
        'extensions': {'KHR_materials_unlit': <String, Object?>{}},
        if (s != EnergySlot.core) ...{
          'alphaMode': 'BLEND',
          'doubleSided': true,
        },
        'extras': {
          'slot': s.name,
          'colour': s == EnergySlot.spark ? 'core' : s.name,
          'blend': s == EnergySlot.core ? 'opaque' : 'additive',
          'light': 'glow',
          // (engine3d: a glowing clear surface)
          if (s != EnergySlot.core)
            'clear': {
              'glow': true,
              'tint': 0,
              'cover': 1,
              'edge': 0,
              'shine': 0,
            },
        },
      },
  ];
  // Meshes (one shared by several nodes is written once).
  final meshes = <Map<String, Object?>>[];
  final meshOf = <(EnergyMesh, EnergySlot), int>{};
  int mesh(EnergyNode n) => meshOf[(n.mesh!, n.slot)] ??= () {
    final m = n.mesh!;
    meshes.add({
      'name': n.name,
      'primitives': [
        {
          'attributes': {
            'POSITION': b.floats(
              m.positions,
              'VEC3',
              bounds: true,
              target: 34962,
            ),
            'NORMAL': b.floats(m.normals, 'VEC3', target: 34962),
            'TEXCOORD_0': b.floats(m.uvs, 'VEC2', target: 34962),
            // (brightness: linear, and the same in alpha, so a plain
            // alpha blend fades it too)
            'COLOR_0': b.floats(
              [
                for (final k in m.shade)
                  ...() {
                    final l = _linear((k.clamp(0.0, 1.0) * 255).round());
                    return [l, l, l, k.clamp(0.0, 1.0).toDouble()];
                  }(),
              ],
              'VEC4',
              target: 34962,
            ),
          },
          'indices': b.indices(m.indices),
          'material': slots.indexOf(n.slot),
        },
      ],
    });
    return meshes.length - 1;
  }();

  final index = {for (final (i, n) in piece.nodes.indexed) n.name: i};
  final nodes = <Map<String, Object?>>[
    for (final n in piece.nodes)
      {
        'name': n.name,
        'translation': n.at,
        'rotation': n.turn,
        'scale': n.size,
        if (n.mesh != null) 'mesh': mesh(n),
        if (piece.nodes.any((e) => e.parent == n.name))
          'children': [
            for (final e in piece.nodes)
              if (e.parent == n.name) index[e.name],
          ],
        if (n.billboard) 'extras': {'billboard': true},
      },
  ];
  final animations = <Map<String, Object?>>[];
  for (final a in piece.anims) {
    final samplers = <Map<String, Object?>>[];
    final channels = <Map<String, Object?>>[];
    for (final t in a.tracks) {
      if (!index.containsKey(t.node)) {
        throw StateError('${piece.name} ${a.name}: no node ${t.node}');
      }
      samplers.add({
        'input': b.floats(t.times, 'SCALAR', bounds: true),
        'output': b.floats([
          for (final v in t.values) ...v,
        ], t.path == 'rotation' ? 'VEC4' : 'VEC3'),
        'interpolation': t.step ? 'STEP' : 'LINEAR',
      });
      channels.add({
        'sampler': samplers.length - 1,
        'target': {'node': index[t.node], 'path': t.path},
      });
    }
    animations.add({
      'name': a.name,
      'samplers': samplers,
      'channels': channels,
      'extras': {'loop': a.loop, 'duration': a.seconds},
    });
  }
  final png = encodePng(energyPage());
  final image = b.view(png);
  final json = {
    'asset': {'version': '2.0', 'generator': 'vfx_kit energy'},
    'extensionsUsed': ['KHR_materials_unlit'],
    'scene': 0,
    'scenes': [
      {
        'nodes': [
          for (final (i, n) in piece.nodes.indexed)
            if (n.parent == null) i,
        ],
      },
    ],
    'nodes': nodes,
    'meshes': meshes,
    'materials': materials,
    'textures': [
      {'sampler': 0, 'source': 0},
    ],
    'samplers': [
      // (hard texels, no repeat)
      {'magFilter': 9728, 'minFilter': 9728, 'wrapS': 33071, 'wrapT': 33071},
    ],
    'images': [
      {'name': 'energy_page', 'mimeType': 'image/png', 'bufferView': image},
    ],
    'animations': animations,
    'accessors': b.accessors,
    'bufferViews': b.views,
    'extras': energySidecar(piece, colours: c),
  };
  while (b.bytes.length % 4 != 0) {
    b.bytes.addByte(0);
  }
  final bin = b.bytes.toBytes();
  (json as Map<String, Object?>)['buffers'] = [
    {'byteLength': bin.length},
  ];
  final text = utf8.encode(jsonEncode(json)).toList();
  while (text.length % 4 != 0) {
    text.add(0x20);
  }
  final out = BytesBuilder();
  void u32(int v) => out.add(
    (ByteData(4)..setUint32(0, v, Endian.little)).buffer.asUint8List(),
  );
  u32(0x46546C67);
  u32(2);
  u32(12 + 8 + text.length + 8 + bin.length);
  u32(text.length);
  u32(0x4E4F534A);
  out.add(text);
  u32(bin.length);
  u32(0x004E4942);
  out.add(bin);
  return out.toBytes();
}

/// What a game needs to know of [piece] (also the .glb's `extras`).
Map<String, Object?> energySidecar(
  EnergyPiece piece, {
  EnergyColours? colours,
}) {
  final c = colours ?? energyColourways[piece.colours]!;
  return {
    'format': 'energy-piece/1',
    'name': piece.name,
    'kind': piece.kind,
    'glb': '${piece.name}.glb',
    'axes': 'metres, +y up, +z the way the attack travels',
    'triangles': piece.triangles,
    'colours': c.toJson(),
    'colourway': piece.colours,
    'materials': {
      for (final s in EnergySlot.values)
        energyMaterialNames[s]!: {
          'colour': s == EnergySlot.spark ? 'core' : s.name,
          'blend': s == EnergySlot.core ? 'opaque' : 'additive',
          'light': 'glow',
        },
    },
    'recolour':
        'set each material\'s base colour to the colour its '
        '`colour` names (core, glow or aura); the texture is white',
    'billboards': [
      for (final n in piece.nodes)
        if (n.billboard) n.name,
    ],
    'stepsPerSecond': energyStepsPerSecond,
    'animations': {
      for (final a in piece.anims)
        a.name: {'seconds': a.seconds, 'loop': a.loop},
    },
    ...piece.data,
  };
}

/// Writes `<name>.glb` and `<name>.energy.json` for [piece] into [dir].
File exportEnergyPiece(
  EnergyPiece piece,
  String dir, {
  EnergyColours? colours,
}) {
  Directory(dir).createSync(recursive: true);
  File('$dir/${piece.name}.energy.json').writeAsStringSync(
    const JsonEncoder.withIndent('  ')
        .convert(energySidecar(piece, colours: colours)),
  );
  return File('$dir/${piece.name}.glb')
    ..writeAsBytesSync(energyGlb(piece, colours: colours));
}

/// Every energy file by name: each piece's `<name>.glb` and
/// `<name>.energy.json`, the texture page on its own (`energy_page.png`),
/// the colourways (`energy_colourways.json`) and the attack table
/// (`energy_attacks.json`). What [exportEnergy] writes, for a caller
/// that writes files its own way.
Map<String, Uint8List> energyFiles() {
  const enc = JsonEncoder.withIndent('  ');
  return {
    for (final p in energyPieces()) ...{
      '${p.name}.energy.json': utf8.encode(enc.convert(energySidecar(p))),
      '${p.name}.glb': energyGlb(p),
    },
    'energy_page.png': encodePng(energyPage()),
    'energy_attacks.json': utf8.encode(enc.convert(energyAttacksJson())),
    'energy_colourways.json': utf8.encode(
      enc.convert({
        'format': 'energy-colourways/1',
        'colourways': {
          for (final e in energyColourways.entries) e.key: e.value.toJson(),
        },
      }),
    ),
  };
}

/// Every piece, the texture page on its own (`energy_page.png`), the
/// colourways and the attack table (`energy_attacks.json`).
void exportEnergy(String dir) {
  Directory(dir).createSync(recursive: true);
  for (final e in energyFiles().entries) {
    File('$dir/${e.key}').writeAsBytesSync(e.value);
  }
}
