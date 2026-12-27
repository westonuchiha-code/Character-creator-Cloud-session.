part of 'gltf_export.dart';

// Weapons and shields on their own, as glTF 2.0 binaries (.glb): a game
// swaps gear by putting one of these in a character's hand or on its
// arm. The mesh is the one the Creator builds (buildWeaponModel), written
// as it is: metres, +Y up, unlit, the baked light in COLOR_0, its page as
// a PNG, filtered as the look says (EXPORTS.md, Textures).
//
// Each file holds the weapon's mesh node and one empty node, both under
// a root named after it:
// - a sword: `grip`, the middle of the fist that holds it (the origin);
//   the blade runs to +Z, its edges up (+Y) and down (-Y).
// - a vape wand: grip too, its body through the fist along +Z (a ray
//   gun's pistol grip; its barrel along +Y); slots in the extras.
// - a paintbrush: grip too, its handle through the fist along +Z, the
//   bristles' tip at +Z; a flat head wide along Y. Also `paint_tip` (the
//   bristles' tip: where it paints from) and, for a staff brush,
//   `grip_second` (the other hand); `brush` in the extras
//   (character_kit's brushInfo: its paint, its stroke, the marks it
//   leaves, paint_marks.dart).
// - a shield: `strap`, where its back lies on the fore arm (the origin);
//   its face looks out along +X, its top is +Y, the fore arm runs down Y
//   behind it.
// That is how each sits in a character's rest pose (the character facing
// +Z): a sword held out in the right fist, a shield on the left fore arm
// facing out. They are sized for Juno's hands; another character carries
// them scaled by its hand width (character_kit's weaponScale).

/// [design]'s name in its .glb (root node, scene and extras `gear`): its
/// label, a word the colourway and the type share said once ("Steel
/// steel pen" is "Steel pen").
String gearName(WeaponDesign design) {
  final words = design.label.split(' ');
  final out = <String>[];
  for (final w in words) {
    if (out.isNotEmpty && out.last.toLowerCase() == w.toLowerCase()) continue;
    out.add(w);
  }
  return out.join(' ');
}

/// What a gear export contains, besides the bytes (for tests).
typedef GearGlbInfo = FacetGlbInfo;

/// A weapon or shield [design] as a .glb (null for a design this kit
/// does not know); [look] sets its page's filter.
Uint8List? exportGearGlb(
  WeaponDesign design, {
  FacetLook look = FacetLook.ps1,
}) => exportGearGlbInfo(design, look: look)?.bytes;

/// Like [exportGearGlb], also giving the JSON.
GearGlbInfo? exportGearGlbInfo(
  WeaponDesign design, {
  FacetLook look = FacetLook.ps1,
}) {
  final model = buildWeaponModel(design);
  if (model == null) return null;
  final b = _Buffers();
  // (A vape wand is held in the fist as a sword is.)
  final sword = model.type.carry == WeaponCarry.rightHand;
  final name = gearName(design);
  final m = model.mesh;
  final n = m.vertexCount;

  // ---- one primitive for the solid triangles, one per see-through run.
  final pos = Float32List.fromList(m.positions);
  final lo = [double.infinity, double.infinity, double.infinity];
  final hi = [-double.infinity, -double.infinity, -double.infinity];
  for (var i = 0; i < n; i++) {
    for (var a = 0; a < 3; a++) {
      final v = pos[i * 3 + a];
      lo[a] = math.min(lo[a], v);
      hi[a] = math.max(hi[a], v);
    }
  }
  final colours = Uint16List(n * 4);
  final cols = m.colors;
  for (var i = 0; i < n; i++) {
    final c = cols == null ? 0xFFFFFFFF : cols[i];
    colours[i * 4] = _linear[(c >> 16) & 0xFF];
    colours[i * 4 + 1] = _linear[(c >> 8) & 0xFF];
    colours[i * 4 + 2] = _linear[c & 0xFF];
    colours[i * 4 + 3] = 0xFFFF;
  }
  final attrs = <String, Object?>{
    'POSITION': b.accessor(
      b.view(pos.buffer.asUint8List(), target: _arrayBuffer),
      _float,
      n,
      'VEC3',
      min: lo,
      max: hi,
    ),
    'NORMAL': b.accessor(
      b.view(
        Float32List.fromList(m.normals).buffer.asUint8List(),
        target: _arrayBuffer,
      ),
      _float,
      n,
      'VEC3',
    ),
    'TEXCOORD_0': b.accessor(
      b.view(
        Float32List.fromList(m.uvs).buffer.asUint8List(),
        target: _arrayBuffer,
      ),
      _float,
      n,
      'VEC2',
    ),
    'COLOR_0': b.accessor(
      b.view(colours.buffer.asUint8List(), target: _arrayBuffer),
      _ushort,
      n,
      'VEC4',
      normalized: true,
    ),
  };
  final big = n > 65535;
  final materials = <Map<String, Object?>>[
    {
      'name': sword ? 'weapon' : 'shield',
      'pbrMetallicRoughness': {
        'baseColorTexture': {'index': 0},
        'metallicFactor': 0,
        'roughnessFactor': 1,
      },
      'doubleSided': true,
      if (_hasTransparency(model.page)) ...{
        'alphaMode': 'MASK',
        'alphaCutoff': 0.5,
      },
      'extensions': {'KHR_materials_unlit': <String, Object?>{}},
    },
  ];
  final primitives = <Map<String, Object?>>[];
  void primitive(int start, int count, int material) {
    if (count <= 0) return;
    final tri = m.indices.sublist(start * 3, (start + count) * 3);
    final bytes = big
        ? Uint32List.fromList(tri).buffer.asUint8List()
        : Uint16List.fromList(tri).buffer.asUint8List();
    primitives.add({
      'attributes': attrs,
      'indices': b.accessor(
        b.view(bytes, target: _elementBuffer),
        big ? _uint : _ushort,
        tri.length,
        'SCALAR',
      ),
      'material': material,
      'mode': 4,
    });
  }

  final clear = model.clear;
  primitive(0, clear.isEmpty ? model.triangleCount : clear.first.$1, 0);
  final clearMaterial = <ClearKind, int>{};
  for (final (start, count, kind) in clear) {
    final mat = clearMaterial[kind] ??= () {
      materials.add({
        'name': 'clear_${kind.name}',
        'pbrMetallicRoughness': {
          'baseColorTexture': {'index': 0},
          'baseColorFactor': [1, 1, 1, kind == ClearKind.glass ? 0.3 : 0.45],
          'metallicFactor': 0,
          'roughnessFactor': kind == ClearKind.glass ? 0.05 : 0.2,
        },
        'doubleSided': true,
        'alphaMode': 'BLEND',
        'extensions': {'KHR_materials_unlit': <String, Object?>{}},
      });
      return materials.length - 1;
    }();
    primitive(start, count, mat);
  }

  final image = b.view(_png(model.page, WeaponModel.pageW, WeaponModel.pageH));
  final holdNode = sword ? 'grip' : 'strap';
  final nearest = look.nearest;
  // A paintbrush: where it paints from, and its second hand's place.
  final brush = brushInfo(design);
  final brushNodes = <Map<String, Object?>>[
    if (brush != null)
      {
        'name': 'paint_tip',
        'translation': [brush.tip.x, brush.tip.y, brush.tip.z],
        'extras': {
          'role': 'paintTip',
          'along': '+Z',
          'width': brush.headWidth,
          'thickness': brush.headThickness,
        },
      },
    if (brush?.secondGrip case final z?)
      {
        'name': 'grip_second',
        'translation': [0, 0, z],
        'extras': {'attach': 'grip_L', 'role': 'secondHand'},
      },
    // A walking stick: where it stands on the floor.
    if (stickInfo(design) case final s?)
      {
        'name': 'stick_tip',
        'translation': [s.tip.x, s.tip.y, s.tip.z],
        'extras': {'role': 'stickTip', 'along': '-Y'},
      },
  ];

  final json = <String, Object?>{
    'asset': {
      'version': '2.0',
      'generator': 'Flutter-apps character_kit (gear glTF export)',
    },
    // (three.js gives the file's own extras back as gltf.userData.)
    'extras': {
      'gear': name,
      'kind': WeaponDesign.kind,
      'type': design.type,
      'weaponKind': model.type.kind.name,
      'carry': model.type.carry.name,
      'look': look.name,
      'units': 'metres',
      'up': '+Y',
      'forward': sword ? '+Z' : '+X',
      'holdNode': holdNode,
      'sizedFor': 'Juno (hand width 0.105 m)',
      'triangles': model.triangleCount,
      'vertices': n,
      'textureSize': WeaponModel.pageW,
      'textureSizes': {
        'gear': [WeaponModel.pageW, WeaponModel.pageH],
      },
      'textureFilter': nearest ? 'nearest' : 'linear',
      'render': renderLookJson(nearest: nearest),
      'vertexColors': 'COLOR_0 = baked light, sRGB shade decoded to linear',
      ...(ExportBox()..addBox([...lo, ...hi])).toJson(),
      'design': design.toJson(),
      // A vape wand's cartridge slots (a game's materia slots).
      if (model.type.kind == WeaponKind.vape) 'slots': vapeSlots(design),
      // A flag: its pole and cloth.
      'flag': ?flagInfo(design),
      // A paintbrush: what it paints with (its tip, stroke and marks).
      if (brush != null) 'brush': brush.toJson(),
    },
    'extensionsUsed': ['KHR_materials_unlit'],
    'scene': 0,
    'scenes': [
      {
        'name': name,
        'nodes': [0],
      },
    ],
    'nodes': [
      {
        'name': name,
        'children': [1, 2, for (var i = 0; i < brushNodes.length; i++) 3 + i],
      },
      {'name': 'mesh_${sword ? 'weapon' : 'shield'}', 'mesh': 0},
      {
        'name': holdNode,
        'extras': {'attach': sword ? 'grip_R' : 'shield_L'},
      },
      ...brushNodes,
    ],
    'meshes': [
      {'name': 'mesh_${sword ? 'weapon' : 'shield'}', 'primitives': primitives},
    ],
    'materials': materials,
    'textures': [
      {'sampler': 0, 'source': 0, 'name': 'gear'},
    ],
    'images': [
      {'name': 'gear', 'mimeType': 'image/png', 'bufferView': image},
    ],
    'samplers': [
      {
        'magFilter': nearest ? 9728 : 9729,
        'minFilter': nearest ? 9728 : 9987,
        'wrapS': 33071,
        'wrapT': 33071,
      },
    ],
    'accessors': b.accessors,
    'bufferViews': b.views,
    'buffers': [
      {'byteLength': b.length},
    ],
  };
  return FacetGlbInfo(_glb(json, b.bytes()), json);
}
