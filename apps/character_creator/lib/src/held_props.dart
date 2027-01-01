// Props: things a move holds that only the stage draws (the potion bottle
// of `drinkPotion`), exported as .glb files of their own so a game can
// show them when the move does (EXPORTS.md, "Props").
//
// Each prop .glb is written for one character, in the frame of the attach
// point it goes on (`grip_R` for the right hand), as a weapon's is: a
// root named after the prop, its mesh nodes and an empty `grip` node at
// the origin. A game parents the root to the character's attach node and
// scales it by that node's `gearScale`: it then sits where the Creator's
// stage draws it, and follows every move. The clips that show it say so
// in their extras (`props`, with when it is in the hand).
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart'
    show RealisticBody, RealisticDesign, realisticAttachPoints;
import 'package:engine3d/engine3d.dart';
import 'package:room_kit/room_kit.dart' show roomTexture, slimCordPiece;

import 'moves/hand_place.dart' show handsetInHand;
import 'moves/handset_prop.dart';
import 'moves/moves.dart' show moveById;
import 'moves/potion_prop.dart';
import 'stack_export.dart';

/// A held prop the stage draws for some moves.
class HeldPropDef {
  const HeldPropDef({
    required this.id,
    required this.label,
    required this.type,
    required this.attach,
    required this.moves,
    required this.build,
    required this.inHand,
    this.shown,
    this.picture,
    this.handShape = 'fist',
    this.points,
    this.lit = false,
  });

  /// Its id (the file's `prop`, a clip's `props[].prop`).
  final String id;
  final String label;

  /// What sort of thing it is (`bottle`...).
  final String type;

  /// The attach point it goes on: `grip_R` (right hand) or `grip_L`.
  final String attach;

  /// The moves that hold it.
  final Set<String> moves;

  /// Its meshes as the stage builds them.
  final Node Function() build;

  /// When it is in the hand in a move, if not all through it.
  final (double, double)? Function(String moveId)? shown;

  /// The picture (a room texture's id) on its mesh of a name.
  final String? Function(String mesh)? picture;

  /// The shape of the hand round it.
  final String handShape;

  /// Nodes of its own for a game to hang things on or move, in its own
  /// frame at its own size.
  final List<PropPoint>? points;

  /// Whether a game's lights light it (else it is as bright as painted).
  final bool lit;

  /// Where it sits on the hand joint (bind pose) for a character, its
  /// attach point there [grip].
  final ({Vector3 position, Quaternion rotation, double scale}) Function(
    FacetSpec s,
    AttachPoint grip,
  )
  inHand;

  /// `right` or `left`.
  String get hand => attach.endsWith('_L') ? 'left' : 'right';

  /// When it is in the hand during move [moveId] ([tIn], [tOut] seconds
  /// from the clip's start; null: the move does not hold it).
  (double, double)? shownIn(String moveId) {
    if (!moves.contains(moveId)) return null;
    if (shown case final f?) return f(moveId);
    final m = moveById(moveId);
    return m == null ? null : (0, m.duration);
  }
}

/// A node of a prop's file: [name] at [at] of the prop's own frame, empty
/// or with [mesh] in it, [parent] another of them.
typedef PropPoint = ({
  String name,
  String? parent,
  Vector3 at,
  Vector3 scale,
  ({Mesh mesh, int colour})? piece,
  Map<String, Object?> extras,
});

/// The handset's: `handset`, where a phone's own handset node hangs in its
/// place, and in it `cord`, the cord from its foot, no length until a game
/// draws it out to the phone.
List<PropPoint> _handsetPoints() => [
  (
    name: 'handset',
    parent: null,
    at: Vector3.zero(),
    scale: Vector3.all(1),
    piece: null,
    extras: const {'takes': 'handset'},
  ),
  (
    name: 'cord',
    parent: 'handset',
    at: Vector3(0, -0.105, 0.0117),
    scale: Vector3(1, 0.001, 1),
    piece: slimCordPiece(),
    extras: const {
      'to': 'cord',
      'stretch': {
        'axis': [0, 1, 0],
        'length': 1,
      },
    },
  ),
];

HeldPropDef _handset(String side) => HeldPropDef(
  id: side == 'L' ? 'phoneHandsetLeft' : 'phoneHandset',
  label: 'Phone handset${side == 'L' ? ' (left hand)' : ''}',
  type: 'handset',
  attach: 'grip_$side',
  moves: side == 'L' ? handsetLeftMoves : handsetMoves,
  build: () => phoneHandset(pictures: false),
  inHand: (_, grip) => handsetInHand(grip),
  shown: handsetShown,
  picture: handsetPicture,
  handShape: 'cup',
  points: _handsetPoints(),
  lit: true,
);

/// Every held prop, in file order.
final heldProps = [
  HeldPropDef(
    id: 'potion',
    label: 'Potion bottle',
    type: 'bottle',
    attach: 'grip_R',
    moves: potionMoves,
    build: potionBottle,
    inHand: (s, _) => potionInHand(s),
  ),
  // The same bottle in the left hand (the battle's item use: the right
  // hand holds the sword).
  HeldPropDef(
    id: 'potionLeft',
    label: 'Potion bottle (left hand)',
    type: 'bottle',
    attach: 'grip_L',
    moves: potionLeftMoves,
    build: potionBottle,
    inHand: (s, _) => potionInHand(s, left: true),
  ),
  // The handset of the slim corded phone (the Room Creator's).
  _handset('R'),
  _handset('L'),
];

double _r(double v) => (v * 10000).round() / 10000;

/// What a clip of move [moveId] shows in the hands (its extras' `props`),
/// or null when nothing.
List<Map<String, Object?>>? clipProps(String moveId) {
  final out = [
    for (final p in heldProps)
      if (p.shownIn(moveId) case (final tIn, final tOut))
        {
          'prop': p.id,
          'attach': p.attach,
          'hand': p.hand,
          'show': [_r(tIn), _r(tOut)],
          if (p.handShape != 'fist') 'handShape': p.handShape,
        },
    ...stackClipProps(moveId, moveById(moveId)?.duration ?? 0),
  ];
  return out.isEmpty ? null : out;
}

/// The props the clips [moveIds] use.
List<HeldPropDef> propsFor(Iterable<String> moveIds) {
  final ids = moveIds.toSet();
  return [
    for (final p in heldProps)
      if (p.moves.any(ids.contains)) p,
  ];
}

/// A prop's file name (no folder, no extension): `prop - <id>`.
String propFileStem(HeldPropDef p) => 'prop - ${p.id}';

/// The file extras that list the props the clips use ([moveIds]).
Map<String, Object?> glbPropSet(Iterable<String> moveIds) {
  final ps = propsFor(moveIds), stack = stackPropSet(moveIds);
  if (ps.isEmpty && stack.isEmpty) return const {};
  return {
    'props': {
      for (final p in ps)
        p.id: {
          'label': p.label,
          'type': p.type,
          'attach': p.attach,
          'fileSuffix': ' - ${propFileStem(p)}.glb',
          'clips': [
            for (final id in p.moves)
              if (moveIds.contains(id)) id,
          ],
        },
      ...stack,
    },
  };
}

/// Prop [p] as a .glb for the character of [s] ([character]: its name,
/// for the extras; [points]: its attach points, a realistic body's own).
Uint8List exportPropGlb(
  HeldPropDef p,
  FacetSpec s, {
  String? character,
  List<AttachPoint>? points,
}) => exportPropGlbInfo(p, s, character: character, points: points).bytes;

/// Like [exportPropGlb], also giving the JSON.
FacetGlbInfo exportPropGlbInfo(
  HeldPropDef p,
  FacetSpec s, {
  String? character,
  List<AttachPoint>? points,
}) {
  final point = (points ?? facetAttachPoints(s)).firstWhere(
    (a) => a.name == p.attach,
  );
  final g = point.gearScale ?? 1;
  final h = p.inHand(s, point);
  // From the stage's prop frame to the attach node's, scaled by its
  // gearScale: what a game puts there lands where the stage draws it.
  final grip = Matrix4.compose(point.offset, point.rotation, Vector3.all(g));
  final stage = Matrix4.compose(h.position, h.rotation, Vector3.all(h.scale));
  final toFile = Matrix4.inverted(grip).multiplied(stage);
  final turn = point.rotation.inverted() * h.rotation;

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

  int accessor(Map<String, Object?> a) {
    accessors.add(a);
    return accessors.length - 1;
  }

  final nodes = <Map<String, Object?>>[
    {'name': p.label, 'children': <int>[]},
  ];
  final meshes = <Map<String, Object?>>[];
  final materials = <Map<String, Object?>>[];
  var triangles = 0;
  // (The prop's box in the file: EXPORTS.md, Size.)
  final box = ExportBox();
  final images = <Map<String, Object?>>[], pictured = <String, int>{};
  // [m] in the file, its corners moved by [local]: its place there.
  int meshOf(
    String name,
    Mesh m,
    int c,
    Matrix4 local,
    Quaternion rot, {
    bool measured = true,
    String? picture,
  }) {
    final count = m.positions.length ~/ 3;
    final pos = Float32List(count * 3), nor = Float32List(count * 3);
    final lo = [double.infinity, double.infinity, double.infinity];
    final hi = [-double.infinity, -double.infinity, -double.infinity];
    for (var i = 0; i < count; i++) {
      final v = local.transform3(
        Vector3(
          m.positions[i * 3],
          m.positions[i * 3 + 1],
          m.positions[i * 3 + 2],
        ),
      );
      final nv = rot.rotated(
        Vector3(m.normals[i * 3], m.normals[i * 3 + 1], m.normals[i * 3 + 2]),
      )..normalize();
      for (var a = 0; a < 3; a++) {
        pos[i * 3 + a] = v[a];
        nor[i * 3 + a] = nv[a];
        lo[a] = math.min(lo[a], v[a]);
        hi[a] = math.max(hi[a], v[a]);
      }
      if (measured) box.add(pos[i * 3], pos[i * 3 + 1], pos[i * 3 + 2]);
    }
    final idx = Uint16List.fromList(m.indices);
    triangles += idx.length ~/ 3;
    double lin(int sh) {
      final x = ((c >> sh) & 255) / 255;
      return _r(
        x <= 0.04045 ? x / 12.92 : math.pow((x + 0.055) / 1.055, 2.4) * 1.0,
      );
    }

    if (picture != null && !pictured.containsKey(picture)) {
      final t = roomTexture(picture)!;
      pictured[picture] = images.length;
      images.add({
        'name': picture,
        'mimeType': 'image/png',
        'bufferView': view(argbToPng(t.pixels, t.w, t.h)),
      });
    }
    materials.add({
      'name': name,
      'pbrMetallicRoughness': {
        'baseColorFactor': [lin(16), lin(8), lin(0), 1],
        if (picture != null) 'baseColorTexture': {'index': pictured[picture]},
        'metallicFactor': 0,
        'roughnessFactor': 1,
      },
      if (!p.lit) 'extensions': {'KHR_materials_unlit': <String, Object?>{}},
    });
    meshes.add({
      'name': name,
      'primitives': [
        {
          'attributes': {
            'POSITION': accessor({
              'bufferView': view(pos.buffer.asUint8List(), 34962),
              'componentType': 5126,
              'count': count,
              'type': 'VEC3',
              'min': lo,
              'max': hi,
            }),
            'NORMAL': accessor({
              'bufferView': view(nor.buffer.asUint8List(), 34962),
              'componentType': 5126,
              'count': count,
              'type': 'VEC3',
            }),
            if (picture != null)
              'TEXCOORD_0': accessor({
                'bufferView': view(
                  Uint8List.sublistView(Float32List.fromList(m.uvs)),
                  34962,
                ),
                'componentType': 5126,
                'count': count,
                'type': 'VEC2',
              }),
          },
          'indices': accessor({
            'bufferView': view(idx.buffer.asUint8List(), 34963),
            'componentType': 5123,
            'count': idx.length,
            'type': 'SCALAR',
          }),
          'material': materials.length - 1,
        },
      ],
    });
    return meshes.length - 1;
  }

  void part(Node n, Matrix4 local, Quaternion rot) {
    if (n.mesh case final m?) {
      nodes.add({
        'name': n.name,
        'mesh': meshOf(
          n.name,
          m,
          n.material?.color ?? 0xFFFFFFFF,
          local,
          rot,
          picture: p.picture?.call(n.name),
        ),
      });
      (nodes[0]['children'] as List<int>).add(nodes.length - 1);
    }
    for (final k in n.children) {
      part(k, local.multiplied(k.local), rot * k.rotation);
    }
  }

  part(p.build(), toFile, turn);
  final named = <String, int>{};
  for (final o in p.points ?? const <PropPoint>[]) {
    final at = o.parent == null ? toFile.transform3(o.at.clone()) : o.at;
    final scale = o.parent == null ? o.scale * (h.scale / g) : o.scale;
    named[o.name] = nodes.length;
    final up = nodes[o.parent == null ? 0 : named[o.parent]!];
    ((up['children'] ??= <int>[]) as List<int>).add(nodes.length);
    nodes.add({
      'name': o.name,
      'translation': [_r(at.x), _r(at.y), _r(at.z)],
      if (o.parent == null) 'rotation': [turn.x, turn.y, turn.z, turn.w],
      'scale': [scale.x, scale.y, scale.z],
      if (o.piece case final q?)
        'mesh': meshOf(
          o.name,
          q.mesh,
          q.colour,
          Matrix4.identity(),
          Quaternion.identity(),
          measured: false,
        ),
      'extras': o.extras,
    });
  }
  nodes.add({
    'name': 'grip',
    'extras': {'attach': p.attach},
  });
  (nodes[0]['children'] as List<int>).add(nodes.length - 1);

  while (bin.length % 4 != 0) {
    bin.addByte(0);
  }
  final data = bin.takeBytes();
  final json = <String, Object?>{
    'asset': {'version': '2.0', 'generator': 'Character Creator'},
    if (!p.lit) 'extensionsUsed': ['KHR_materials_unlit'],
    'scene': 0,
    'scenes': [
      {
        'name': p.label,
        'nodes': [0],
      },
    ],
    'nodes': nodes,
    'meshes': meshes,
    'materials': materials,
    if (images.isNotEmpty) ...{
      'images': images,
      'textures': [
        for (var i = 0; i < images.length; i++) {'source': i},
      ],
    },
    'accessors': accessors,
    'bufferViews': views,
    'buffers': [
      {'byteLength': data.length},
    ],
    'extras': {
      'kind': 'prop',
      'prop': p.id,
      'name': p.label,
      'type': p.type,
      'attach': p.attach,
      'hand': p.hand,
      'character': ?character,
      'units': 'metres',
      // (In the frame of its attach node, as a sword's grip is.)
      'up': '+Y',
      'forward': '+Z',
      ...box.toJson(),
      'gearScale': _r(g),
      'triangles': triangles,
      'clips': [
        for (final id in p.moves)
          if (p.shownIn(id) case (final tIn, final tOut))
            {
              'clip': id,
              'show': [_r(tIn), _r(tOut)],
            },
      ],
    },
  };
  return FacetGlbInfo(_glb(json, data), json);
}

Uint8List _glb(Map<String, Object?> json, Uint8List data) {
  final j = utf8.encode(jsonEncode(json)).toList();
  while (j.length % 4 != 0) {
    j.add(0x20);
  }
  final total = 12 + 8 + j.length + 8 + data.length;
  final out = ByteData(total);
  out
    ..setUint32(0, 0x46546C67, Endian.little)
    ..setUint32(4, 2, Endian.little)
    ..setUint32(8, total, Endian.little)
    ..setUint32(12, j.length, Endian.little)
    ..setUint32(16, 0x4E4F534A, Endian.little);
  final bytes = out.buffer.asUint8List();
  bytes.setAll(20, j);
  final b = 20 + j.length;
  out
    ..setUint32(b, data.length, Endian.little)
    ..setUint32(b + 4, 0x004E4942, Endian.little);
  bytes.setAll(b + 8, data);
  return bytes;
}

/// The props for [moveIds] as `(file name suffix, bytes)` beside a
/// character [name]d so: ` - prop - potion.glb`.
List<(String, Uint8List)> propFiles(
  FacetSpec s,
  Iterable<String> moveIds, {
  String? name,
  List<AttachPoint>? points,
}) => [
  for (final p in propsFor(moveIds))
    (
      ' - ${propFileStem(p)}.glb',
      exportPropGlb(p, s, character: name, points: points),
    ),
  // (The monitor the stack moves carry two of.)
  if (moveIds.any(stackMoves.contains))
    (stackFileSuffix, exportStackMonitorGlb(s.hipsY, character: name)),
];

/// [propFiles] for a realistic character [d].
List<(String, Uint8List)> realisticPropFiles(
  RealisticDesign d,
  Iterable<String> moveIds,
) => propFiles(
  d.spec,
  moveIds,
  name: d.name,
  points: realisticAttachPoints(
    d.spec,
    d.sex,
    d.face.outline,
    RealisticBody.build(d).ps2,
  ),
);
