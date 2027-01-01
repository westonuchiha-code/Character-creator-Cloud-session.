// The two monitors of the stack moves in the exported files (EXPORTS.md,
// "Carrying a stack"): where each is, key by key, on the character's own
// `stack_low` and `stack_high` nodes; what a clip says about them; and the
// monitor itself, a prop .glb with its pictures.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart' show ExportBox, argbToPng;
import 'package:engine3d/engine3d.dart';
import 'package:room_kit/room_kit.dart'
    show
        RoomPart,
        objectPart,
        roomAmbient,
        roomObjectType,
        roomSunColour,
        roomSunDirection,
        roomTexture;

import 'moves/moves_everyday.dart' show everydayStack;
import 'moves/rig.dart' show Character;
import 'moves/stack_prop.dart'
    show stackObject, stackScale, stackShell, stackStraight, stackUnderside;
import 'moves/stack_track.dart';

/// The moves that carry the two monitors.
final stackMoves = {
  for (final e in everydayStack)
    if (e.stack != null) e.id,
};

/// The monitor's prop id, and its file's suffix beside a character's.
const stackPropId = 'monitor';
const stackFileSuffix = ' - prop - $stackPropId.glb';

double _r(double v) => (v * 10000).round() / 10000;
List<double> _r3(Vector3 v) => [_r(v.x), _r(v.y), _r(v.z)];

/// Where the two are in the hips' own space, sampled key by key as a clip
/// is baked.
class StackKeys {
  StackKeys(this.track, this.rig, int n)
    : turns = {for (final s in stackNodes) s: Float32List(n * 4)},
      places = {for (final s in stackNodes) s: Float32List(n * 3)};

  /// The keys of [clip] on [rig]; null for a clip without the two.
  static StackKeys? of(AnimationClip clip, Character rig, int n) {
    final track = stackTracks[clip];
    return track == null ? null : StackKeys(track, rig, n);
  }

  final StackTrack track;
  final Character rig;
  final Map<String, Float32List> turns, places;

  /// Key [k], [t] seconds in, the rig posed as it is then.
  void sample(int k, double t) {
    final w = stackWorlds(rig.root);
    final toHips = Matrix4.inverted(w['hips']!);
    final pair = track.at(t, w);
    for (final (name, p) in [
      (stackNodes[0], pair.low),
      (stackNodes[1], pair.high),
    ]) {
      final own = toHips.multiplied(
        Matrix4.compose(p.at, p.turn, Vector3.all(1)),
      );
      final at = own.getTranslation();
      final q = Quaternion.fromRotation(own.getRotation())..normalize();
      final list = turns[name]!;
      final o = k * 4;
      final flip =
          k > 0 &&
          list[o - 4] * q.x +
                  list[o - 3] * q.y +
                  list[o - 2] * q.z +
                  list[o - 1] * q.w <
              0;
      final s = flip ? -1.0 : 1.0;
      list.setAll(o, [q.x * s, q.y * s, q.z * s, q.w * s]);
      places[name]!.setAll(k * 3, [at.x, at.y, at.z]);
    }
  }

  /// The clip's extras `stack`.
  Map<String, Object?> get extras {
    final free = track.play.release;
    final short = track.short;
    final level = short > 0.03 ? 'red' : (short > 0.01 ? 'yellow' : 'green');
    return {
      'prop': stackPropId,
      'object': stackObject,
      'nodes': stackNodes,
      // (The Room Creator's own monitor put there: this many times as big.)
      'objectScale': _r(stackScale * track.k),
      'size': [
        _r(stackWide * track.k),
        _r(stackTall * track.k),
        _r(stackDeep * track.k),
      ],
      if (free != null) 'release': _release(free),
      'fit': {
        'marker': level,
        'clearOfBody': short <= 0.01,
        if (level != 'green')
          'conflicts': [
            {
              'code': 'stackInBody',
              'level': level,
              'part': 'stack',
              'into': 'body',
              'mm': (short * 1000).round(),
              'says':
                  'the arms are too short for the body: the stack is held up '
                  'to ${(short * 1000).round()} mm into it',
            },
          ],
        'blocks': false,
      },
    };
  }

  /// When the two leave the arms, and how each goes from there, for a game
  /// that lets go of its own: its place, way and speed (the clip's start
  /// axes, metres from the root, metres and radians a second), and when it
  /// is on the floor and still in the clip.
  Map<String, Object?> _release(double free) {
    final from = track.let!;
    Map<String, Object?> of(StackPlace p, StackThrow f) {
      const dt = 0.02;
      final mid = Vector3(0, stackTall / 2, 0) * track.k;
      Vector3 middle(StackPlace p) => p.at + stackTurned(p.turn, mid);
      final a = stackFalls(p, f, track.k, 1e-6);
      final b = stackFalls(p, f, track.k, dt);
      final d = (b.turn * a.turn.inverted())..normalize();
      final s = d.w < 0 ? -1.0 : 1.0;
      final v = Vector3(d.x, d.y, d.z) * s;
      final angle = 2 * math.atan2(v.length, d.w * s);
      return {
        'at': _r3(p.at),
        'rotation': [_r(p.turn.x), _r(p.turn.y), _r(p.turn.z), _r(p.turn.w)],
        'velocity': _r3((middle(b) - middle(a)) / dt),
        'angularVelocity': _r3(
          v.length < 1e-9 ? Vector3.zero() : v.normalized() * (angle / dt),
        ),
        'lands': _r(free + f.lands),
        'still': _r(free + f.still),
      };
    }

    return {
      'at': free,
      stackNodes[0]: of(from.low, track.play.low!),
      stackNodes[1]: of(from.high, track.play.high!),
    };
  }
}

/// A clip's `props` for the two monitors of move [id] ([duration] long).
List<Map<String, Object?>> stackClipProps(String id, double duration) => [
  if (stackMoves.contains(id))
    for (final node in stackNodes)
      {
        'prop': stackPropId,
        'attach': node,
        'hand': 'both',
        'show': [0.0, _r(duration)],
      },
];

/// The file's list of what its clips hold, for the monitor.
Map<String, Object?> stackPropSet(Iterable<String> moveIds) {
  final clips = [
    for (final id in moveIds)
      if (stackMoves.contains(id)) id,
  ];
  if (clips.isEmpty) return const {};
  return {
    stackPropId: {
      'label': 'Old monitor',
      'type': 'monitor',
      'attach': stackNodes,
      'fileSuffix': stackFileSuffix,
      'clips': clips,
    },
  };
}

/// The monitor as a .glb, at the size a figure with its hips [hipsY] up
/// carries it: the Room Creator's own model with its pictures, standing on
/// y = 0, its screen to +z. One file for both: a game puts one on each node.
Uint8List exportStackMonitorGlb(double hipsY, {String? character}) {
  final scale = stackScale * hipsY / 0.865;
  final bin = BytesBuilder();
  final views = <Map<String, Object?>>[];
  final accessors = <Map<String, Object?>>[];
  int view(Uint8List bytes, [int? target]) {
    while (bin.length % 4 != 0) {
      bin.addByte(0);
    }
    views.add({
      'buffer': 0,
      'byteOffset': bin.length,
      'byteLength': bytes.length,
      'target': ?target,
    });
    bin.add(bytes);
    return views.length - 1;
  }

  int list(
    TypedData data,
    int type,
    int count,
    String kind, {
    Map<String, Object?> more = const {},
  }) {
    accessors.add({
      'bufferView': view(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        type == 5123 && kind == 'SCALAR' ? 34963 : 34962,
      ),
      'componentType': type,
      'count': count,
      'type': kind,
      ...more,
    });
    return accessors.length - 1;
  }

  final sun = -roomSunDirection.normalized();
  double chan(int c, int s) => (c >> s & 255) / 255;
  final box = ExportBox();
  final nodes = <Map<String, Object?>>[
    {'name': 'Old monitor', 'children': <int>[]},
  ];
  final meshes = <Map<String, Object?>>[];
  final materials = <Map<String, Object?>>[];
  final images = <Map<String, Object?>>[];
  final sizes = <String, List<int>>{};
  var triangles = 0;
  void part(RoomPart p, Matrix4 above) {
    final here = above.multiplied(
      Matrix4.compose(p.position, p.rotation, Vector3.all(1)),
    );
    final mesh = p.mesh;
    if (mesh != null) {
      final n = mesh.vertexCount;
      final pos = Float32List(n * 3), nor = Float32List(n * 3);
      final light = Uint16List(n * 4);
      final lo = [for (var i = 0; i < 3; i++) double.infinity];
      final hi = [for (var i = 0; i < 3; i++) -double.infinity];
      for (var v = 0; v < n; v++) {
        final at =
            here.transformed3(
              Vector3(
                mesh.positions[v * 3],
                mesh.positions[v * 3 + 1],
                mesh.positions[v * 3 + 2],
              ),
            ) *
            scale;
        final way = here.rotated3(
          Vector3(
            mesh.normals[v * 3],
            mesh.normals[v * 3 + 1],
            mesh.normals[v * 3 + 2],
          ),
        )..normalize();
        pos.setAll(v * 3, [at.x, at.y, at.z]);
        nor.setAll(v * 3, [way.x, way.y, way.z]);
        for (var a = 0; a < 3; a++) {
          lo[a] = math.min(lo[a], pos[v * 3 + a]);
          hi[a] = math.max(hi[a], pos[v * 3 + a]);
        }
        box.add(pos[v * 3], pos[v * 3 + 1], pos[v * 3 + 2]);
        // (Lit as a room's things are: the room's ambient and its sun.)
        final lit = p.material.startsWith('glow')
            ? null
            : math.max(0.0, way.dot(sun));
        final c = mesh.colors?[v] ?? 0xFFFFFFFF;
        for (final (i, s) in const [(0, 16), (1, 8), (2, 0)]) {
          final by = lit == null
              ? 1.0
              : math.min(
                  1.0,
                  chan(roomAmbient, s) + chan(roomSunColour, s) * lit,
                );
          light[v * 4 + i] =
              (linearChannel(((c >> s & 255) * by).round()) * 0xFFFF).round();
        }
        light[v * 4 + 3] = 0xFFFF;
      }
      triangles += mesh.indices.length ~/ 3;
      final id = p.material.contains(':') ? p.material.split(':').last : null;
      final picture = id == null ? null : roomTexture(id);
      if (picture != null) {
        sizes['tex:$id'] = [picture.w, picture.h];
        images.add({
          'name': 'tex:$id',
          'mimeType': 'image/png',
          'bufferView': view(argbToPng(picture.pixels, picture.w, picture.h)),
        });
      }
      materials.add({
        'name': p.material,
        'pbrMetallicRoughness': {
          if (picture != null) 'baseColorTexture': {'index': images.length - 1},
          'metallicFactor': 0,
          'roughnessFactor': 1,
        },
        'extensions': {'KHR_materials_unlit': <String, Object?>{}},
      });
      final idx = Uint16List.fromList(mesh.indices);
      meshes.add({
        'name': p.name,
        'primitives': [
          {
            'attributes': {
              'POSITION': list(
                pos,
                5126,
                n,
                'VEC3',
                more: {
                  'min': [for (final v in lo) v],
                  'max': [for (final v in hi) v],
                },
              ),
              'NORMAL': list(nor, 5126, n, 'VEC3'),
              'TEXCOORD_0': list(
                Float32List.fromList(mesh.uvs),
                5126,
                n,
                'VEC2',
              ),
              'COLOR_0': list(
                light,
                5123,
                n,
                'VEC4',
                more: const {'normalized': true},
              ),
            },
            'indices': list(idx, 5123, idx.length, 'SCALAR'),
            'material': materials.length - 1,
          },
        ],
      });
      nodes.add({
        'name': p.name.replaceFirst('x_body', 'monitor'),
        'mesh': meshes.length - 1,
      });
      (nodes[0]['children']! as List<int>).add(nodes.length - 1);
    }
    for (final c in p.children) {
      part(c, here);
    }
  }

  part(
    objectPart(roomObjectType(stackObject)!, state: const {'on': true}),
    Matrix4.compose(Vector3.zero(), stackStraight, Vector3.all(1)),
  );
  part(
    RoomPart('x_body_underside', mesh: stackUnderside, material: stackShell),
    Matrix4.identity(),
  );
  while (bin.length % 4 != 0) {
    bin.addByte(0);
  }
  final data = bin.takeBytes();
  final json = utf8
      .encode(
        jsonEncode({
          'asset': {'version': '2.0', 'generator': 'Character Creator'},
          'extensionsUsed': ['KHR_materials_unlit'],
          'scene': 0,
          'scenes': [
            {
              'name': 'Old monitor',
              'nodes': [0],
            },
          ],
          'nodes': nodes,
          'meshes': meshes,
          'materials': materials,
          'textures': [
            for (var i = 0; i < images.length; i++) {'source': i, 'sampler': 0},
          ],
          'images': images,
          'samplers': [
            {
              'magFilter': 9728,
              'minFilter': 9728,
              'wrapS': 10497,
              'wrapT': 10497,
            },
          ],
          'accessors': accessors,
          'bufferViews': views,
          'buffers': [
            {'byteLength': data.length},
          ],
          'extras': {
            'kind': 'prop',
            'prop': stackPropId,
            'name': 'Old monitor',
            'type': 'monitor',
            'object': stackObject,
            'attach': stackNodes,
            'hand': 'both',
            'character': ?character,
            'units': 'metres',
            'up': '+Y',
            'forward': '+Z',
            ...box.toJson(),
            'triangles': triangles,
            'textureSizes': sizes,
            'textureFilter': 'nearest',
            'clips': [
              for (final e in everydayStack)
                if (e.stack != null)
                  {
                    'clip': e.id,
                    'show': [0.0, e.duration],
                  },
            ],
          },
        }),
      )
      .toList();
  while (json.length % 4 != 0) {
    json.add(0x20);
  }
  final out = ByteData(28 + json.length + data.length)
    ..setUint32(0, 0x46546C67, Endian.little)
    ..setUint32(4, 2, Endian.little)
    ..setUint32(8, 28 + json.length + data.length, Endian.little)
    ..setUint32(12, json.length, Endian.little)
    ..setUint32(16, 0x4E4F534A, Endian.little)
    ..setUint32(20 + json.length, data.length, Endian.little)
    ..setUint32(24 + json.length, 0x004E4942, Endian.little);
  return out.buffer.asUint8List()
    ..setAll(20, json)
    ..setAll(28 + json.length, data);
}
