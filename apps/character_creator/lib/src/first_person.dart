// A character's first-person file: its own arms, sleeves and hands, cut
// from its finished .glb (the same meshes, picture, skeleton and hand
// shapes), a camera between its eyes, and the first-person gun moves
// (moves_gun_first.dart) baked for the gun it holds. EXPORTS.md, "First
// person".
import 'dart:convert';
import 'dart:typed_data';

import 'package:character_kit/facet.dart'
    show GunInfo, WeaponCarry, facetBindJoints, gunInfo;
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart' show Vector3;

import 'blood_layer.dart' show bloodyGlb;
import 'moves/moves_everyday.dart' show everydayFirst;
import 'moves/moves_gun.dart' show firstPersonIds, gunReloadIds;
import 'realistic_moves.dart';

/// What the file is called after the character's name.
const firstPersonSuffix = ' - first person.glb';

/// How a game's camera may look through the eye (degrees up and down; its
/// own to change).
const firstPersonFov = 60.0;

/// The realistic character of [job]'s design in first person: its arms and
/// hands with the gun it carries in the right one. Null: no gun there. The
/// pictures are [picture] texels.
Uint8List? realisticFirstPersonJob((Map<String, Object?>, int) job) {
  final d = RealisticDesign.fromJson(job.$1);
  final held = d.rightHand;
  final gun = held == null ? null : gunInfo(held);
  if (gun == null) return null;
  final body = RealisticBody.build(d);
  if (body.ps2 == null) return null;
  final rig = realisticRig(body);
  // (Thrown and put down with the gun away: both hands their own.)
  final empty = realisticRig(
    RealisticBody.build(d.withWeapon(WeaponCarry.rightHand, null)),
  );
  final glb = bloodyGlb(
    exportRealisticBody(
      d,
      picture: job.$2,
      faces: false,
      // (Only its arms: nobody stands in it.)
      shadow: false,
      clips: [
        for (final id in firstPersonIds(gun)) bakeRealisticClip(id, rig),
        for (final e in everydayFirst) bakeRealisticClip(e.id, empty),
      ],
    ).glb,
    worn: d.blood,
  );
  return firstPersonGlb(
    glb,
    eye: facetBindJoints(d.spec)['head']! + realisticEye(d, d.spec),
    clipSet: firstPersonClipSet(gun),
  );
}

/// The first-person clips by what they are for, for [gun].
Map<String, Object?> firstPersonClipSet(GunInfo gun) => {
  'idle': 'fpIdle',
  'aim': 'fpAim',
  'fire': 'fpFire',
  'aimFire': 'fpAimFire',
  if (gun.shot.auto) ...{
    'fireHold': 'fpFireHold',
    'aimFireHold': 'fpAimFireHold',
  },
  'empty': 'fpEmpty',
  // (In the order they are played; `fpReloadShell` once a round.)
  'reload': [
    for (final id in gunReloadIds[gun.reload.kind]!)
      id.replaceFirst('gun', 'fp'),
  ],
  // (With the gun away.)
  'throw': 'fpThrow',
  'place': 'fpPlace',
};

bool _arm(String joint) =>
    joint.contains('upperArm') ||
    joint.contains('lowerArm') ||
    joint.startsWith('hand');

/// [glb] with only what is on its arms, and the camera `eye` at [eye] (from
/// its root), looking the way it faces.
Uint8List firstPersonGlb(
  Uint8List glb, {
  required Vector3 eye,
  required Map<String, Object?> clipSet,
}) {
  final head = ByteData.sublistView(glb);
  final jsonLength = head.getUint32(12, Endian.little);
  final j = (jsonDecode(utf8.decode(glb.sublist(20, 20 + jsonLength))) as Map)
      .cast<String, Object?>();
  final binLength = head.getUint32(20 + jsonLength, Endian.little);
  final data = glb.sublist(28 + jsonLength, 28 + jsonLength + binLength);
  List<Map<String, Object?>> list(String k) => [
    for (final e in (j[k] as List?) ?? const [])
      (e as Map).cast<String, Object?>(),
  ];
  final nodes = list('nodes'), meshes = list('meshes'), skins = list('skins');
  final accessors = list('accessors'), views = list('bufferViews');
  final out = _Bin();

  /// The bytes of each of [accessor]'s entries.
  (Uint8List, int) entries(int accessor) {
    final a = accessors[accessor], v = views[a['bufferView']! as int];
    final each =
        const {
          5120: 1,
          5121: 1,
          5122: 2,
          5123: 2,
          5125: 4,
          5126: 4,
        }[a['componentType']]! *
        const {
          'SCALAR': 1,
          'VEC2': 2,
          'VEC3': 3,
          'VEC4': 4,
          'MAT4': 16,
        }[a['type']]!;
    final step = (v['byteStride'] as int?) ?? each;
    final from =
        ((v['byteOffset'] as int?) ?? 0) + ((a['byteOffset'] as int?) ?? 0);
    final n = a['count']! as int;
    final b = Uint8List(n * each);
    for (var i = 0; i < n; i++) {
      b.setRange(i * each, (i + 1) * each, data, from + i * step);
    }
    return (b, each);
  }

  double number(ByteData d, int type, int at) => switch (type) {
    5121 => d.getUint8(at).toDouble(),
    5123 => d.getUint16(at * 2, Endian.little).toDouble(),
    5125 => d.getUint32(at * 4, Endian.little).toDouble(),
    _ => d.getFloat32(at * 4, Endian.little),
  };
  List<double> numbers(int accessor) {
    final (b, _) = entries(accessor);
    final type = accessors[accessor]['componentType']! as int;
    final size = const {5121: 1, 5123: 2}[type] ?? 4;
    final d = ByteData.sublistView(b);
    return [for (var i = 0; i < b.length ~/ size; i++) number(d, type, i)];
  }

  // Whole accessors carried over as they are.
  final carried = <int, int>{};
  int carry(int a) => carried[a] ??= out.add(accessors[a], entries(a).$1);

  // ---- the meshes: the triangles on the arms, and their corners only
  final skinOf = <int, int>{
    for (final n in nodes)
      if (n['mesh'] case final int m)
        if (n['skin'] case final int s) m: s,
  };
  final keptMesh = <int, int>{}, newMeshes = <Map<String, Object?>>[];
  final usedMaterials = <int>{};
  var triangles = 0;
  for (final (i, m) in meshes.indexed) {
    final skin = skinOf[i];
    if (skin == null) continue;
    final arms = [
      for (final joint in skins[skin]['joints']! as List)
        _arm(nodes[joint as int]['name'] as String? ?? ''),
    ];
    // (A hidden hand's own joints: at the wrist.)
    final hand = (m['name'] as String? ?? '').startsWith('mesh_hand_');
    final pieces = <Map<String, Object?>>[];
    for (final p in (m['primitives']! as List).cast<Map>()) {
      final at = (p['attributes']! as Map).cast<String, Object?>();
      final jo = numbers(at['JOINTS_0']! as int);
      final we = numbers(at['WEIGHTS_0']! as int);
      final index = numbers(p['indices']! as int);
      bool on(int v) {
        if (hand) return true;
        var sum = 0.0, all = 0.0;
        for (var k = v * 4; k < v * 4 + 4; k++) {
          all += we[k];
          if (arms[jo[k].toInt()]) sum += we[k];
        }
        return sum >= all * 0.5;
      }

      final now = <int, int>{}, idx = <int>[];
      for (var t = 0; t + 2 < index.length; t += 3) {
        final corner = [for (var k = 0; k < 3; k++) index[t + k].toInt()];
        if (!corner.every(on)) continue;
        for (final v in corner) {
          idx.add(now.putIfAbsent(v, () => now.length));
        }
      }
      if (idx.isEmpty) continue;
      final attributes = <String, Object?>{};
      for (final e in at.entries) {
        final (b, each) = entries(e.value! as int);
        final cut = Uint8List(now.length * each);
        for (final v in now.entries) {
          cut.setRange(v.value * each, (v.value + 1) * each, b, v.key * each);
        }
        final like = {...accessors[e.value! as int], 'count': now.length};
        if (e.key == 'POSITION') {
          final f = Float32List.sublistView(cut);
          double most(int c, bool high) {
            var x = f[c];
            for (var k = c; k < f.length; k += 3) {
              if (high ? f[k] > x : f[k] < x) x = f[k];
            }
            return x;
          }

          like['min'] = [for (var c = 0; c < 3; c++) most(c, false)];
          like['max'] = [for (var c = 0; c < 3; c++) most(c, true)];
        }
        attributes[e.key] = out.add(like, cut, target: 34962);
      }
      if (p['material'] case final int mat) usedMaterials.add(mat);
      pieces.add({
        ...p.cast<String, Object?>(),
        'attributes': attributes,
        'indices': out.add(
          {'componentType': 5123, 'type': 'SCALAR', 'count': idx.length},
          Uint8List.sublistView(Uint16List.fromList(idx)),
          target: 34963,
        ),
      });
      if (!hand) triangles += idx.length ~/ 3;
    }
    if (pieces.isEmpty) continue;
    keptMesh[i] = newMeshes.length;
    newMeshes.add({...m, 'primitives': pieces});
  }

  // ---- the nodes, without the pieces that went
  final nodeAt = <int, int>{};
  for (final (i, n) in nodes.indexed) {
    if (n['mesh'] is int && !keptMesh.containsKey(n['mesh'])) continue;
    nodeAt[i] = nodeAt.length;
  }
  final newNodes = <Map<String, Object?>>[
    for (final i in nodeAt.keys)
      {
        ...nodes[i],
        if (nodes[i]['mesh'] case final int m) 'mesh': keptMesh[m],
        if (nodes[i]['children'] case final List c)
          'children': [
            for (final k in c)
              if (nodeAt[k] case final int at) at,
          ],
      },
  ];
  for (final n in newNodes) {
    if ((n['children'] as List?)?.isEmpty ?? false) n.remove('children');
  }
  (newNodes[0]['children']! as List).add(newNodes.length);
  newNodes.add({
    'name': 'eye',
    'translation': [eye.x, eye.y, eye.z],
    // (A glTF camera looks along its -Z; the figure faces +Z.)
    'rotation': [0, 1, 0, 0],
    'camera': 0,
    'extras': {'eye': true},
  });

  // ---- the materials with their pictures
  final materials = list('materials'), textures = list('textures');
  final images = list('images');
  final materialAt = <int, int>{}, textureAt = <int, int>{};
  final newTextures = <Map<String, Object?>>[];
  final newImages = <Map<String, Object?>>[], imageAt = <int, int>{};
  int texture(int t) => textureAt[t] ??= () {
    final src = textures[t]['source']! as int;
    final image = imageAt[src] ??= () {
      final v = views[images[src]['bufferView']! as int];
      final from = (v['byteOffset'] as int?) ?? 0;
      newImages.add({
        ...images[src],
        'bufferView': out.view(
          data.sublist(from, from + (v['byteLength']! as int)),
        ),
      });
      return newImages.length - 1;
    }();
    newTextures.add({...textures[t], 'source': image});
    return newTextures.length - 1;
  }();
  Object? remapped(Object? o) => switch (o) {
    Map() => {
      for (final e in o.entries)
        e.key as String:
            (e.key as String).endsWith('Texture') &&
                (e.value as Map?)?['index'] is int
            ? {
                ...(e.value as Map).cast<String, Object?>(),
                'index': texture((e.value as Map)['index'] as int),
              }
            : e.key == 'extras'
            ? e.value
            : remapped(e.value),
    },
    _ => o,
  };
  final newMaterials = <Object?>[];
  for (final (i, m) in materials.indexed) {
    if (!usedMaterials.contains(i)) continue;
    materialAt[i] = newMaterials.length;
    newMaterials.add(remapped(m));
  }
  for (final m in newMeshes) {
    for (final p in (m['primitives']! as List).cast<Map>()) {
      if (p['material'] case final int mat) p['material'] = materialAt[mat];
    }
  }

  final was = (j['extras']! as Map).cast<String, Object?>();
  final json = <String, Object?>{
    'asset': j['asset'],
    'extensionsUsed': ?j['extensionsUsed'],
    'scene': 0,
    'scenes': j['scenes'],
    'nodes': newNodes,
    'cameras': [
      {
        'name': 'eye',
        'type': 'perspective',
        'perspective': {
          'yfov': firstPersonFov * 3.141592653589793 / 180,
          'znear': 0.02,
          'zfar': 500,
        },
      },
    ],
    'meshes': newMeshes,
    'skins': [
      for (final s in skins)
        {
          ...s,
          'joints': [for (final n in s['joints']! as List) nodeAt[n]],
          if (s['skeleton'] case final int n) 'skeleton': nodeAt[n],
          'inverseBindMatrices': carry(s['inverseBindMatrices']! as int),
        },
    ],
    'materials': newMaterials,
    'textures': newTextures,
    'samplers': j['samplers'],
    'images': newImages,
    'animations': [
      for (final a in list('animations'))
        {
          ...a,
          'channels': [
            for (final c in (a['channels']! as List).cast<Map>())
              {
                ...c.cast<String, Object?>(),
                'target': {
                  ...(c['target'] as Map).cast<String, Object?>(),
                  'node': nodeAt[(c['target'] as Map)['node']],
                },
              },
          ],
          'samplers': [
            for (final s in (a['samplers']! as List).cast<Map>())
              {
                ...s.cast<String, Object?>(),
                'input': carry(s['input'] as int),
                'output': carry(s['output'] as int),
              },
          ],
        },
    ],
    'accessors': out.accessors,
    'bufferViews': out.views,
    'extras': {
      'character': was['character'],
      'kind': 'firstPerson',
      'style': was['style'],
      'handStyle': was['handStyle'],
      'hands': was['hands'],
      'carried': ?was['carried'],
      'joints': was['joints'],
      'legBends': was['legBends'],
      'bindPose': was['bindPose'],
      for (final k in const [
        'units',
        'up',
        'forward',
        'animationFps',
        'paintedLight',
        'textureSize', //
      ])
        k: was[k],
      'triangles': triangles,
      // Where the view is from, and the cone it is posed for.
      'eye': {
        'node': 'eye',
        'at': [for (final v in eye.storage) (v * 10000).round() / 10000],
        'fovDegrees': firstPersonFov,
        'near': 0.02,
      },
      'clipSet': {'firstPerson': clipSet},
      'clips': was['clips'],
      'design': was['design'],
    },
  };
  return out.file(json);
}

class _Bin {
  final bytes = BytesBuilder();
  final views = <Map<String, Object?>>[], accessors = <Map<String, Object?>>[];

  int view(Uint8List b, {int? target}) {
    while (bytes.length % 4 != 0) {
      bytes.addByte(0);
    }
    views.add({
      'buffer': 0,
      'byteOffset': bytes.length,
      'byteLength': b.length,
      'target': ?target,
    });
    bytes.add(b);
    return views.length - 1;
  }

  int add(Map<String, Object?> like, Uint8List b, {int? target}) {
    accessors.add(
      {...like, 'bufferView': view(b, target: target)}..remove('byteOffset'),
    );
    return accessors.length - 1;
  }

  Uint8List file(Map<String, Object?> json) {
    while (bytes.length % 4 != 0) {
      bytes.addByte(0);
    }
    final data = bytes.toBytes();
    json['buffers'] = [
      {'byteLength': data.length},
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
    u32(28 + text.length + data.length);
    u32(text.length);
    u32(0x4E4F534A);
    out.add(text);
    u32(data.length);
    u32(0x004E4942);
    out.add(data);
    return out.toBytes();
  }
}
