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
// - a gun: grip too, its barrel along -Y and leaning to +Z (`aim` in the
//   extras' `gun`), its right side -X. Also `muzzle`, `eject` (where the
//   empty shells come out), `grip_second` (the other hand, on a long gun)
//   and a node with a mesh of its own for each part that moves (`trigger`,
//   `hammer`, `slide`, `bolt`, `pump`, `cylinder`, `magazine`), at the
//   point it moves about; `gun.parts` says how each moves.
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

  // ---- a gun's parts that move: each its own triangles, about its own
  // point (the rest: everything that stays).
  final gun = gunInfo(design);
  final own = <String, List<int>>{
    for (final role in gun?.moves.keys ?? const <String>[]) role: [],
  };
  final stays = <int>[];
  for (var t = 0; t < model.triangleCount; t++) {
    final role = own.isEmpty ? '' : model.pieces[model.trianglePieces[t]].role;
    (own[role] ?? stays).add(t);
  }

  // ---- the vertices, as they are or from a point.
  final lo = [double.infinity, double.infinity, double.infinity];
  final hi = [-double.infinity, -double.infinity, -double.infinity];
  for (var i = 0; i < n; i++) {
    for (var a = 0; a < 3; a++) {
      final v = m.positions[i * 3 + a];
      lo[a] = math.min(lo[a], v);
      hi[a] = math.max(hi[a], v);
    }
  }
  final cols = m.colors;
  // The vertices [use] (all of them in order for a gear of one piece).
  Map<String, Object?> attributes(List<int> use, Vector3 from) {
    final count = use.length, o = [from.x, from.y, from.z];
    final pos = Float32List(count * 3), nor = Float32List(count * 3);
    final uv = Float32List(count * 2), colours = Uint16List(count * 4);
    final low = [double.infinity, double.infinity, double.infinity];
    final high = [-double.infinity, -double.infinity, -double.infinity];
    for (final (i, v) in use.indexed) {
      for (var a = 0; a < 3; a++) {
        pos[i * 3 + a] = m.positions[v * 3 + a] - o[a];
        nor[i * 3 + a] = m.normals[v * 3 + a];
        low[a] = math.min(low[a], pos[i * 3 + a]);
        high[a] = math.max(high[a], pos[i * 3 + a]);
      }
      uv[i * 2] = m.uvs[v * 2];
      uv[i * 2 + 1] = m.uvs[v * 2 + 1];
      final c = cols == null ? 0xFFFFFFFF : cols[v];
      colours[i * 4] = _linear[(c >> 16) & 0xFF];
      colours[i * 4 + 1] = _linear[(c >> 8) & 0xFF];
      colours[i * 4 + 2] = _linear[c & 0xFF];
      colours[i * 4 + 3] = 0xFFFF;
    }
    int put(TypedData d, int type, String shape, {bool normal = false}) =>
        b.accessor(
          b.view(d.buffer.asUint8List(), target: _arrayBuffer),
          type,
          count,
          shape,
          normalized: normal,
        );
    return {
      'POSITION': b.accessor(
        b.view(pos.buffer.asUint8List(), target: _arrayBuffer),
        _float,
        count,
        'VEC3',
        min: low,
        max: high,
      ),
      'NORMAL': put(nor, _float, 'VEC3'),
      'TEXCOORD_0': put(uv, _float, 'VEC2'),
      'COLOR_0': put(colours, _ushort, 'VEC4', normal: true),
    };
  }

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
  final clear = model.clear;
  final clearMaterial = <ClearKind, int>{};
  int materialOf(int t) {
    for (final (start, count, kind) in clear) {
      if (t < start || t >= start + count) continue;
      return clearMaterial[kind] ??= () {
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
    }
    return 0;
  }

  // The mesh of the triangles [of] (in their order: one primitive a run
  // of one material), from the point [from].
  List<Map<String, Object?>> primitivesOf(List<int> of, Vector3 from) {
    final List<int> use;
    if (own.isEmpty) {
      use = [for (var i = 0; i < n; i++) i];
    } else {
      use = {
        for (final t in of)
          for (var k = 0; k < 3; k++) m.indices[t * 3 + k],
      }.toList()..sort();
    }
    final at = {for (final (i, v) in use.indexed) v: i};
    final attrs = attributes(use, from);
    final runs = <(int, List<int>)>[];
    for (final t in of) {
      final mat = materialOf(t);
      if (runs.isEmpty || runs.last.$1 != mat) runs.add((mat, []));
      for (var k = 0; k < 3; k++) {
        runs.last.$2.add(at[m.indices[t * 3 + k]]!);
      }
    }
    return [
      for (final (mat, tri) in runs)
        {
          'attributes': attrs,
          'indices': b.accessor(
            b.view(
              big
                  ? Uint32List.fromList(tri).buffer.asUint8List()
                  : Uint16List.fromList(tri).buffer.asUint8List(),
              target: _elementBuffer,
            ),
            big ? _uint : _ushort,
            tri.length,
            'SCALAR',
          ),
          'material': mat,
          'mode': 4,
        },
    ];
  }

  final primitives = primitivesOf(stays, Vector3.zero());
  final moving = [
    for (final e in own.entries)
      if (e.value.isNotEmpty)
        (e.key, primitivesOf(e.value, gun!.pivots[e.key]!)),
  ];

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
    // A gun: where its shots leave it, where its empty shells come out,
    // its other hand's place, and the parts that move.
    if (gun != null) ...[
      for (final (name, at, extras) in [
        (
          'muzzle',
          gun.muzzle,
          {
            'role': 'muzzle',
            'along': [_r5(gun.aim.x), _r5(gun.aim.y), _r5(gun.aim.z)],
          },
        ),
        if (gun.shot.casing != null)
          (
            'eject',
            gun.eject,
            {
              'role': 'eject',
              'along': [-1, 0, 0],
            },
          ),
        if (gun.second case final s?)
          ('grip_second', s, {'attach': 'grip_L', 'role': 'secondHand'}),
      ])
        {
          'name': name,
          'translation': [at.x, at.y, at.z],
          'extras': extras,
        },
      for (final (i, (role, _)) in moving.indexed)
        {
          'name': role,
          'mesh': 1 + i,
          'translation': [
            gun.pivots[role]!.x,
            gun.pivots[role]!.y,
            gun.pivots[role]!.z,
          ],
          'extras': {'role': 'movingPart', ...gun.moves[role]!.toJson()},
        },
    ],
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
      // A gun: which way it shoots, its parts that move, the effects of
      // the library that suit it (a game picks) and the hand that holds it.
      if (gun != null)
        'gun': {
          'aim': [_r5(gun.aim.x), _r5(gun.aim.y), _r5(gun.aim.z)],
          'hand': handFor(WeaponKind.gun).name,
          'secondHand': gun.second != null,
          // (Which bodies it is made for; never a lock: EXPORTS.md, Fit
          // markers.)
          'bodies': gunBodies,
          'parts': {
            for (final (role, _) in moving) role: gun.moves[role]!.toJson(),
          },
          'effects': gun.effects,
          'shot': gun.shot.toJson(),
          'reload': gun.reload.toJson(),
        },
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
      for (final (role, p) in moving) {'name': 'mesh_$role', 'primitives': p},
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

double _r5(double v) => (v * 1e5).round() / 1e5;
