// A realistic body as a .glb a game loads: the whole figure on the
// skeleton every character has (the same 17 joints by name, so every
// move plays), its skin cut into the bare body's zones (each its own
// mesh, for a game to hide under what it puts on), its underwear as
// pieces of their own, the attach points, and any baked moves.
//
// The skin is bound with the arms held out in an A: the file's joints
// rest in that pose (the arms' joints turned [realisticBindArm] degrees
// out), and a move's rotations mean what they mean on every character
// (none: the arms straight down).
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart' show Vector3;

import '../attach_points.dart';
import '../body.dart' show facetBindJoints;
import '../gltf_export.dart' show FacetClip;
import '../mesh.dart' show facetJoints;
import '../spec.dart';
import 'body_figure.dart';
import 'body_paint.dart';
import 'body_shape.dart';
import 'body_spec.dart';
import 'head_glb.dart' show RBin, rPng;

const _parents = {
  'spine': 'hips', 'chest': 'spine', 'neck': 'chest', 'head': 'neck', //
  'upperArmL': 'chest', 'lowerArmL': 'upperArmL', 'handL': 'lowerArmL',
  'upperArmR': 'chest', 'lowerArmR': 'upperArmR', 'handR': 'lowerArmR',
  'upperLegL': 'hips', 'lowerLegL': 'upperLegL', 'footL': 'lowerLegL',
  'upperLegR': 'hips', 'lowerLegR': 'upperLegR', 'footR': 'lowerLegR',
};

/// The parent of each joint of the skeleton (the hips have none).
Map<String, String> get realisticJointParents => _parents;

/// How a joint stands when the skin is bound: where it is, and how far
/// it is turned about the axis out of the chest (radians: the arms'
/// joints, held out in an A; every other joint none).
class RealisticBindJoint {
  const RealisticBindJoint(this.at, this.turn);
  final Vector3 at;
  final double turn;

  /// The matrix that takes a bound corner into this joint's own space
  /// (a glTF inverse bind matrix, column by column).
  List<double> get inverse {
    final c = math.cos(turn), s = math.sin(turn);
    // (The turn undone, then the joint's place taken away.)
    final x = -(c * at.x + s * at.y), y = -(-s * at.x + c * at.y);
    return [c, -s, 0, 0, s, c, 0, 0, 0, 0, 1, 0, x, y, -at.z, 1];
  }
}

/// The turn of the left upper arm's joint in the bind pose (the right's
/// is the other way), radians about +Z.
const realisticBindTurn = realisticBindArm * math.pi / 180;

/// [s]'s joints as the skin is bound to them: the skeleton's own places
/// ([facetBindJoints]), the arms swung out from the shoulders.
Map<String, RealisticBindJoint> realisticBind(FacetSpec s) {
  final at = facetBindJoints(s);
  final out = <String, RealisticBindJoint>{};
  for (final j in facetJoints) {
    final side = j.endsWith('L') ? 1.0 : -1.0;
    if (!j.contains('Arm') && !j.startsWith('hand')) {
      out[j] = RealisticBindJoint(at[j]!, 0);
      continue;
    }
    final a = side * realisticBindTurn;
    final from = at['upperArm${j.substring(j.length - 1)}']!;
    final d = at[j]! - from;
    out[j] = RealisticBindJoint(
      Vector3(
        from.x + d.x * math.cos(a) - d.y * math.sin(a),
        from.y + d.x * math.sin(a) + d.y * math.cos(a),
        from.z + d.z,
      ),
      a,
    );
  }
  return out;
}

/// Where a realistic body's attach points are: the same names on the
/// same joints as every character's ([facetAttachNames]), set on this
/// body's own head.
List<AttachPoint> realisticAttachPoints(FacetSpec s, RealisticSex sex) {
  final at = facetBindJoints(s);
  final form = RForm(sex.figure);
  final head = at['head']!;
  // A place on the head as modelled, on this body's head.
  Vector3 onHead(V3 p, [double out = 0]) {
    final k = s.head.height / form.f.headH;
    return Vector3(
          (p.$1 + out * p.$1.sign) * k,
          s.chinY + (p.$2 - form.f.chinY) * k,
          p.$3 * k,
        ) -
        head;
  }

  final lobe = form.headPoint(90, 0.3).$1;
  final own = {
    'head_top': onHead((0, form.f.height, form.f.headZ)),
    'face': onHead(form.headPoint(0, 0.5).$1),
    'ear_L': onHead((lobe.$1, lobe.$2, form.f.headZ - 0.012), 0.004),
    'ear_R': onHead((-lobe.$1, lobe.$2, form.f.headZ - 0.012), 0.004),
  };
  return [
    for (final a in facetAttachPoints(s))
      own[a.name] == null
          ? a
          : AttachPoint(
              a.name,
              a.joint,
              own[a.name]!,
              a.rotation,
              gearScale: a.gearScale,
            ),
  ];
}

/// What a realistic body's export holds.
class RealisticBodyExport {
  RealisticBodyExport(this.glb, this.json, this.body);

  /// The file.
  final Uint8List glb;

  /// Its JSON.
  final Map<String, Object?> json;

  /// What was written.
  final RealisticBody body;
}

/// [design]'s body, exported, with [clips] as its animations (baked for
/// this very body: the app's `bakeRealisticClip`). [paintedLight]: the
/// light is the painted one only, as the era did it, and the materials
/// take none of the game's. [pictures]: its pictures, if already painted
/// (for this body and stubble); [picture]: their size otherwise (1024;
/// 512 for a console of the time).
RealisticBodyExport exportRealisticBody(
  RealisticDesign design, {
  List<FacetClip> clips = const [],
  bool paintedLight = true,
  int picture = 1024,
  int fine = 2,
  RealisticPictures? pictures,
}) {
  final body = RealisticBody.build(design);
  final s = body.spec;
  final pics =
      pictures != null &&
          pictures.sex == design.sex &&
          pictures.stubble == design.stubble
      ? pictures
      : RealisticPictures.paint(
          design.sex,
          size: picture,
          fine: fine,
          stubble: design.stubble,
        );
  final bind = realisticBind(s);
  final bin = RBin();
  final images = [
    {
      'name': 'skin',
      'mimeType': 'image/png',
      'bufferView': bin.image(rPng(pics.skin, pics.size, pics.size)),
    },
    if (body.worn.isNotEmpty)
      {
        'name': 'under',
        'mimeType': 'image/png',
        'bufferView': bin.image(rPng(pics.under, pics.size, pics.size)),
      },
  ];
  Map<String, Object?> material(String name, int texture, {bool cut = false}) =>
      {
        'name': name,
        'pbrMetallicRoughness': {
          'baseColorFactor': [1, 1, 1, 1],
          'baseColorTexture': {'index': texture},
          'metallicFactor': 0,
          'roughnessFactor': 1,
        },
        if (cut) ...{'alphaMode': 'MASK', 'alphaCutoff': 0.5},
        if (paintedLight)
          'extensions': {'KHR_materials_unlit': <String, Object?>{}},
      };
  final materials = [
    material('skin', 0),
    if (body.worn.isNotEmpty) material('under', 1, cut: true),
  ];

  // ---- the skeleton: node 0 the figure, then the 17 joints in the
  // skeleton's order.
  final at = facetBindJoints(s);
  final nodes = <Map<String, Object?>>[
    {
      'name': design.name,
      'children': <int>[1 + facetJoints.indexOf('hips')],
    },
  ];
  final nodeOf = <String, int>{};
  List<double> v3(Vector3 v) => [v.x, v.y, v.z];
  for (final j in facetJoints) {
    final up = _parents[j];
    nodeOf[j] = nodes.length;
    final turn = up != null && bind[j]!.turn != bind[up]!.turn
        ? bind[j]!.turn - bind[up]!.turn
        : 0.0;
    nodes.add({
      'name': j,
      'translation': v3(up == null ? at[j]! : at[j]! - at[up]!),
      // (The bind pose: the arms out in an A.)
      if (turn != 0) 'rotation': [0, 0, math.sin(turn / 2), math.cos(turn / 2)],
    });
  }
  for (final j in facetJoints) {
    final up = _parents[j];
    if (up == null) continue;
    ((nodes[nodeOf[up]!]['children'] ??= <int>[]) as List<int>).add(nodeOf[j]!);
  }
  final inverse = bin.floats(
    [for (final j in facetJoints) ...bind[j]!.inverse],
    'MAT4',
    target: null,
  );

  // ---- the pieces
  final meshes = <Map<String, Object?>>[];
  final triangles = <String, int>{};
  var vertices = 0;
  var lo = Vector3(1e9, 1e9, 1e9), hi = Vector3(-1e9, -1e9, -1e9);
  for (final p in body.parts) {
    if (p.triangles == 0) continue;
    for (var i = 0; i < p.count; i++) {
      final v = Vector3(p.pos[i * 3], p.pos[i * 3 + 1], p.pos[i * 3 + 2]);
      lo = Vector3(
        math.min(lo.x, v.x),
        math.min(lo.y, v.y),
        math.min(lo.z, v.z),
      );
      hi = Vector3(
        math.max(hi.x, v.x),
        math.max(hi.y, v.y),
        math.max(hi.z, v.z),
      );
    }
    final worn = p.page == RPage.under;
    meshes.add({
      'name': p.name,
      'primitives': [
        {
          'attributes': {
            'POSITION': bin.floats(p.pos, 'VEC3', bounds: true),
            'NORMAL': bin.floats(p.nor, 'VEC3'),
            'TEXCOORD_0': bin.floats(p.uv, 'VEC2'),
            'JOINTS_0': bin.shorts(p.joints, 'VEC4', target: 34962),
            'WEIGHTS_0': bin.floats(p.weights, 'VEC4'),
          },
          'indices': bin.shorts(p.idx, 'SCALAR', target: 34963),
          'material': worn ? 1 : 0,
        },
      ],
    });
    final wear = worn
        ? body.worn.firstWhere((w) => 'wear_${w.id}' == p.name)
        : null;
    nodes.add({
      'name': p.name,
      'mesh': meshes.length - 1,
      'skin': 0,
      'extras': {
        if (p.zone != null) 'zone': p.zone,
        if (wear != null) ...{
          'wear': wear.id,
          'slot': wear.slot,
          'label': wear.label,
          'covers': wear.zones,
          // (Drawn after the skin it lies on, where triangles are
          // sorted and not depth-tested.)
          'depthBias': 0.02,
        },
      },
    });
    (nodes[0]['children']! as List<int>).add(nodes.length - 1);
    triangles[p.name] = p.triangles;
    vertices += p.count;
  }

  // ---- attach points: empty nodes on the joints.
  final animated = {...nodeOf};
  for (final a in realisticAttachPoints(s, design.sex)) {
    animated[a.name] = nodes.length;
    final q = a.rotation;
    nodes.add({
      'name': a.name,
      'translation': v3(a.offset),
      if (q.w < 1 - 1e-9) 'rotation': [q.x, q.y, q.z, q.w],
      'extras': {'attach': a.name, 'gearScale': ?a.gearScale},
    });
    ((nodes[nodeOf[a.joint]!]['children'] ??= <int>[]) as List<int>).add(
      nodes.length - 1,
    );
  }

  // ---- the moves
  final animations = <Map<String, Object?>>[];
  for (final c in clips) {
    final input = bin.floats(c.times, 'SCALAR', bounds: true, target: null);
    final samplers = <Map<String, Object?>>[];
    final channels = <Map<String, Object?>>[];
    void channel(int node, String path, List<double> v, String type) {
      samplers.add({
        'input': input,
        'output': bin.floats(v, type, target: null),
        'interpolation': 'LINEAR',
      });
      channels.add({
        'sampler': samplers.length - 1,
        'target': {'node': node, 'path': path},
      });
    }

    channel(nodeOf['hips']!, 'translation', c.hips, 'VEC3');
    for (final j in facetJoints) {
      channel(nodeOf[j]!, 'rotation', c.rotations[j]!, 'VEC4');
    }
    for (final e in c.scales.entries) {
      channel(nodeOf[e.key]!, 'scale', e.value, 'VEC3');
    }
    for (final e in c.attachRotations.entries) {
      final n = animated[e.key];
      if (n != null) channel(n, 'rotation', e.value, 'VEC4');
    }
    animations.add({
      'name': c.name,
      'samplers': samplers,
      'channels': channels,
      'extras': c.extras,
    });
  }

  double r(double v) => (v * 10000).round() / 10000;
  final json = <String, Object?>{
    'asset': {'version': '2.0', 'generator': 'character_kit realistic body'},
    if (paintedLight) 'extensionsUsed': ['KHR_materials_unlit'],
    'scene': 0,
    'scenes': [
      {
        'name': design.name,
        'nodes': [0],
      },
    ],
    'nodes': nodes,
    'meshes': meshes,
    'skins': [
      {
        'name': design.name,
        'joints': [for (final j in facetJoints) nodeOf[j]!],
        'skeleton': nodeOf['hips']!,
        'inverseBindMatrices': inverse,
      },
    ],
    'materials': materials,
    'textures': [
      for (var i = 0; i < images.length; i++)
        {'source': i, 'sampler': 0, 'name': images[i]['name']},
    ],
    'samplers': [
      {'magFilter': 9729, 'minFilter': 9987, 'wrapS': 33071, 'wrapT': 33071},
    ],
    'images': images,
    if (animations.isNotEmpty) 'animations': animations,
    'accessors': bin.accessors,
    'bufferViews': bin.views,
    'extras': {
      'character': design.name,
      'kind': 'character',
      'style': 'realistic',
      'model': RealisticDesign.model,
      'body': design.sex.name,
      'units': 'metres',
      'up': '+Y',
      'forward': '+Z',
      'height': r(hi.y - lo.y),
      'min': [r(lo.x), r(lo.y), r(lo.z)],
      'max': [r(hi.x), r(hi.y), r(hi.z)],
      'hipsY': r(s.hipsY),
      'triangles': triangles.values.fold(0, (a, b) => a + b),
      'vertices': vertices,
      'pieces': triangles,
      'joints': facetJoints,
      // How the skin is bound: the arms held out from straight down by
      // this many degrees (the joints rest so; a move's rotations are
      // from straight down, as on every character).
      'bindPose': {'arms': 'A', 'degrees': realisticBindArm},
      // The skin's zones (each the mesh `body_<zone>`): a game hides the
      // ones a garment covers.
      'bodyZones': body.zones,
      // What it wears: each a mesh of its own (`wear_<id>`), on the
      // `under` picture, to hide or swap.
      'wear': [
        for (final w in body.worn)
          {
            'id': w.id,
            'node': 'wear_${w.id}',
            'slot': w.slot,
            'label': w.label,
            'covers': w.zones,
          },
      ],
      'attachPoints': facetAttachNames,
      'textureSize': pics.size,
      'paintedLight': paintedLight,
      'animationFps': 30,
      if (clips.isNotEmpty) 'clips': {for (final c in clips) c.name: c.extras},
      'design': design.toJson(),
    },
  };
  while (bin.bytes.length % 4 != 0) {
    bin.bytes.addByte(0);
  }
  final data = bin.bytes.toBytes();
  json['buffers'] = [
    {'byteLength': data.length},
  ];
  final text = utf8.encode(jsonEncode(json)).toList();
  while (text.length % 4 != 0) {
    text.add(0x20);
  }
  final total = 12 + 8 + text.length + 8 + data.length;
  final out = BytesBuilder();
  void u32(int v) => out.add(
    (ByteData(4)..setUint32(0, v, Endian.little)).buffer.asUint8List(),
  );
  u32(0x46546C67);
  u32(2);
  u32(total);
  u32(text.length);
  u32(0x4E4F534A);
  out.add(text);
  u32(data.length);
  u32(0x004E4942);
  out.add(data);
  return RealisticBodyExport(out.toBytes(), json, body);
}

/// The design a realistic body's .glb was made from (its extras), or
/// null if [glb] is not one.
RealisticDesign? realisticGlbDesign(Uint8List glb) {
  final d = ByteData.sublistView(glb);
  if (glb.length < 20 || d.getUint32(0, Endian.little) != 0x46546C67) {
    return null;
  }
  final len = d.getUint32(12, Endian.little);
  final j = jsonDecode(utf8.decode(glb.sublist(20, 20 + len)));
  final extras = j is Map ? j['extras'] : null;
  final design = extras is Map ? extras['design'] : null;
  if (!RealisticDesign.isRealistic(design)) return null;
  return RealisticDesign.fromJson((design as Map).cast<String, Object?>());
}
