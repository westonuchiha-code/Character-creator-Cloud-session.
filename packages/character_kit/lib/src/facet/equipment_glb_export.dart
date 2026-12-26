part of 'gltf_export.dart';

// Equipment: what a character wears that moves with one joint (a hat,
// glasses, earrings, a bag, bracelets, rings) written as .glb files of
// their own, and the character without them, so a game can take them off
// and put them (or others) back on its attach points: a JRPG's equip
// screen. Clothes that bend with the body stay in the character
// (EXPORTS.md, Equipment).
//
// Each piece's mesh is written in the frame of the attach point it goes
// on (the bind pose: the character facing +Z, its left +X), so a piece
// parented to that node with no transform of its own sits where the
// Creator draws it, and follows every move.

/// The accessory slots whose items come off as equipment: each follows
/// one joint (bags lean on two; they are made rigid on the one they
/// follow most). Neck chains, belts and jewels on locs bend with the
/// body or the hair and stay in the character.
///
/// Armour to come (helmets, shoulder pads, gauntlets) is an
/// [AccessoryPart] whose facets each follow one joint, in a slot listed
/// here: its triangles go on the attach point of the joint they follow
/// ([equipmentNode]: the head's `head_top`, the upper arms' `shoulder_L`
/// / `shoulder_R`, the fore arms' `forearm_L` / `forearm_R`, the hands'
/// `hand_L` / `hand_R`, the chest's `back`, the hips' `waist`).
const equipmentSlots = {
  PartSlot.head,
  PartSlot.face,
  PartSlot.ears,
  PartSlot.back,
  PartSlot.wrists,
  PartSlot.hands,
};

/// Slots whose items are worn on both sides (a pair of earrings, a
/// bracelet on each wrist): each side is a piece on its own attach point.
const _pairedSlots = {PartSlot.ears, PartSlot.wrists, PartSlot.hands};

/// The attach point (of [facetAttachNames]) a piece worn in [slot] goes
/// on when it follows joint [joint] (a [facetJoints] index); [x]: where
/// it is across the body (left is +X), for the ears. Null: none.
String? equipmentNode(PartSlot slot, int joint, double x) =>
    switch (facetJoints[joint]) {
      'head' || 'neck' => switch (slot) {
        PartSlot.face => 'face',
        PartSlot.ears => x >= 0 ? 'ear_L' : 'ear_R',
        _ => 'head_top',
      },
      'chest' || 'spine' => 'back',
      'hips' => 'waist',
      'upperArmL' => 'shoulder_L',
      'upperArmR' => 'shoulder_R',
      'lowerArmL' => 'forearm_L',
      'lowerArmR' => 'forearm_R',
      'handL' => 'hand_L',
      'handR' => 'hand_R',
      _ => null,
    };

/// One worn item as its own .glb.
class EquipmentGlb {
  const EquipmentGlb(this.slot, this.part, this.info);
  final PartSlot slot;
  final AccessoryPart part;
  final FacetGlbInfo info;
  Uint8List get bytes => info.bytes;

  /// The attach points its pieces go on.
  List<String> get attach =>
      ((info.json['extras'] as Map)['attach'] as List).cast<String>();

  /// A file name for it (no folder, no extension): its slot and label.
  String get fileStem => '${slot.name} - ${part.label}';
}

/// A character exported with its equipment apart.
class FacetEquipmentExport {
  const FacetEquipmentExport(this.character, this.items);

  /// The character without the items (and with `hairFree`, if a hat
  /// that presses the hair came off).
  final FacetGlbInfo character;
  final List<EquipmentGlb> items;
}

/// Writes [model] as [exportFacetGlbInfo] does, but with what it wears
/// in [slots] (of [equipmentSlots]) taken off and written as .glb files
/// of their own ([exportEquipmentGlb]). [design] (the character's design
/// JSON) goes into every file, so each item can be rebuilt. [more]: what
/// else the character's file carries, worked out on the character as
/// written (what it wears taken off): clips, hair variants and extras
/// (car_kit's car seats). [stand]: how its joints are turned when no clip
/// plays ([exportFacetGlbInfo]).
FacetEquipmentExport exportFacetWithEquipment(
  FacetModel model, {
  List<FacetClip> clips = const [],
  Map<String, Object?> extras = const {},
  Map<String, Object?>? design,
  Set<PartSlot> slots = equipmentSlots,
  ({
    List<FacetClip> clips,
    Map<String, Float32List> hairVariants,
    Map<String, Object?> extras,
  })
  Function(FacetModel bare)?
  more,
  FaceSets faceSets = FaceSets.standard,
  Map<String, Quaternion> stand = const {},
}) {
  final items = <EquipmentGlb>[];
  for (final a in FacetParts.accessoriesOf(model.spec)) {
    if (!slots.contains(a.slot)) continue;
    final info = exportEquipmentGlbInfo(model, a.slot, design: design);
    if (info != null) items.add(EquipmentGlb(a.slot, a, info));
  }
  final taken = {for (final i in items) i.slot};
  final bare = model.without(taken);
  final also = more?.call(bare);
  final character = exportFacetGlbInfo(
    bare,
    clips: [...clips, ...?also?.clips],
    design: design,
    hairVariants: also?.hairVariants ?? const {},
    faceSets: faceSets,
    stand: stand,
    extras: {
      ...extras,
      ...?also?.extras,
      'equipment': {
        'removed': [
          for (final i in items)
            {
              'slot': i.slot.name,
              'part': i.part.id,
              'label': i.part.label,
              'attach': i.attach,
            },
        ],
        if (bare.parts.containsKey('hairFree')) 'hairFree': 'mesh_hairFree',
      },
    },
  );
  return FacetEquipmentExport(character, items);
}

/// What [model] wears in [slot] as a .glb of its own (null: nothing worn
/// there, or nothing of it follows a joint with an attach point).
Uint8List? exportEquipmentGlb(
  FacetModel model,
  PartSlot slot, {
  Map<String, Object?>? design,
}) => exportEquipmentGlbInfo(model, slot, design: design)?.bytes;

/// Like [exportEquipmentGlb], also giving the JSON.
FacetGlbInfo? exportEquipmentGlbInfo(
  FacetModel model,
  PartSlot slot, {
  Map<String, Object?>? design,
}) {
  final s = model.spec;
  final a = FacetParts.accessoryOf(s, slot);
  if (a == null) return null;
  final pageSize = (a.gear ? Tex.gearPage : Tex.page).toDouble();

  // ---- the item alone, built as the character builds it.
  final own = FacetBuilder(pageSize);
  final clearOwn = <String, FacetBuilder>{};
  HairFit.collect(
    () => buildHairAndAccessories(
      FacetBuilder(Tex.page.toDouble()),
      slot == PartSlot.head ? own : FacetBuilder(Tex.page.toDouble()),
      own,
      s,
      gear: own,
      clear: clearOwn,
      only: (x) => x.slot == slot,
    ),
  );
  final sources = <(FacetMesh, bool)>[
    if (own.triangleCount > 0) (own.build(), false),
    for (final b in clearOwn.values)
      if (b.triangleCount > 0) (b.build(), true),
  ];
  // Its moving parts: each a node of its own at its pivot, under the
  // piece of the attach point its joint goes on (mover_export.dart).
  final points = {for (final p in facetAttachPoints(s)) p.name: p};
  final at = model.bindJoints;
  final movers = <(_MoverOut, String)>[];
  for (final o in _moversOf(model)) {
    if (o.slot != slot.name || o.mesh.mesh.triangleCount == 0) continue;
    final node = equipmentNode(slot, o.mover.joint, o.mover.pivot.x);
    if (node != null) movers.add((o, node));
  }
  if (sources.isEmpty && movers.isEmpty) return null;

  // ---- which attach point each triangle goes on: per side for a pair,
  // else one for the whole item (the joint it follows most; the spine's
  // share counts half to the chest, half to the hips).
  final followed = <int>{};
  final total = List.filled(facetJoints.length, 0.0);
  for (final (fm, _) in sources) {
    for (var i = 0; i < fm.weights.length; i++) {
      final w = fm.weights[i];
      if (w <= 1e-6) continue;
      final j = fm.joints[i] < facetJoints.length ? fm.joints[i] : FJ.hips;
      followed.add(j);
      total[j] += w;
    }
  }
  int? whole;
  if (!_pairedSlots.contains(slot)) {
    final t = [...total];
    t[FJ.chest] += t[FJ.spine] / 2;
    t[FJ.hips] += t[FJ.spine] / 2;
    t[FJ.spine] = 0;
    var best = 0;
    for (var j = 1; j < t.length; j++) {
      if (t[j] > t[best]) best = j;
    }
    whole = best;
  }

  // Per attach point: solid and see-through triangle corners.
  final pieces = <String, List<_Corners>>{};
  for (final (fm, see) in sources) {
    final m = fm.mesh;
    final idx = m.indices;
    for (var t = 0; t < m.triangleCount; t++) {
      final c = [idx[t * 3], idx[t * 3 + 1], idx[t * 3 + 2]];
      int joint;
      if (whole != null) {
        joint = whole;
      } else {
        final w = List.filled(facetJoints.length, 0.0);
        for (final v in c) {
          for (var k = 0; k < 4; k++) {
            final j = fm.joints[v * 4 + k];
            w[j < facetJoints.length ? j : FJ.hips] += fm.weights[v * 4 + k];
          }
        }
        joint = 0;
        for (var j = 1; j < w.length; j++) {
          if (w[j] > w[joint]) joint = j;
        }
      }
      var x = 0.0;
      for (final v in c) {
        x += m.positions[v * 3] / 3;
      }
      final node = equipmentNode(slot, joint, x);
      if (node == null) continue;
      final p = points[node]!;
      final origin = at[p.joint]! + p.offset;
      final into = (pieces[node] ??= [_Corners(), _Corners()])[see ? 1 : 0];
      for (final v in c) {
        into.add(m, v, origin);
      }
    }
  }
  for (final (_, node) in movers) {
    pieces[node] ??= [_Corners(), _Corners()];
  }
  if (pieces.isEmpty) return null;
  // (A moving part's place in its piece's frame.)
  Vector3 originOf(String node) {
    final p = points[node]!;
    return at[p.joint]! + p.offset;
  }

  // ---- its texture: the part of its page it uses (whole texels, so
  // nearest filtering reads the same pixels).
  final gearPage = a.gear && model.gearPage != null;
  final page = gearPage ? model.gearPage! : model.bodyPage;
  final size = gearPage ? model.gearSize : model.pageSize;
  var u0 = double.infinity, v0 = double.infinity;
  var u1 = -double.infinity, v1 = -double.infinity;
  final tint = clearTint(s.clear[slot.name]);
  // (What is see-through shows its picture through the tint where the
  // stage shows it: jewellery, a glass hat; lenses are plain.)
  final clearPage = tint != null && facetClearPage(s, slot.name) != null;
  for (final uv in [
    for (final [solid, see] in pieces.values) ...[
      solid.uv,
      if (clearPage) see.uv,
    ],
    // (A see-through slot's moving parts are see-through.)
    if (tint == null || clearPage)
      for (final (o, _) in movers) o.mesh.mesh.uvs,
  ]) {
    for (var i = 0; i < uv.length; i += 2) {
      u0 = math.min(u0, uv[i]);
      u1 = math.max(u1, uv[i]);
      v0 = math.min(v0, uv[i + 1]);
      v1 = math.max(v1, uv[i + 1]);
    }
  }
  final hasSolid = u0.isFinite;
  final x0 = hasSolid ? (u0 * size).floor().clamp(0, size - 1) : 0;
  final y0 = hasSolid ? (v0 * size).floor().clamp(0, size - 1) : 0;
  final x1 = hasSolid ? (u1 * size).ceil().clamp(x0 + 1, size) : 1;
  final y1 = hasSolid ? (v1 * size).ceil().clamp(y0 + 1, size) : 1;
  final cw = x1 - x0, ch = y1 - y0;
  final crop = Uint32List(cw * ch);
  for (var y = 0; y < ch; y++) {
    for (var x = 0; x < cw; x++) {
      crop[y * cw + x] = page[(y0 + y) * size + x0 + x];
    }
  }

  final b = _Buffers();
  final name = a.label;
  final materials = <Map<String, Object?>>[
    {
      'name': 'equipment',
      'pbrMetallicRoughness': {
        'baseColorTexture': {'index': 0},
        'metallicFactor': 0,
        'roughnessFactor': 1,
      },
      'doubleSided': true,
      if (_hasTransparency(crop)) ...{'alphaMode': 'MASK', 'alphaCutoff': 0.5},
      'extensions': {'KHR_materials_unlit': <String, Object?>{}},
    },
  ];
  if (tint != null) {
    double c(int sh) => linearChannel((tint.color >> sh) & 255);
    materials.add({
      'name': 'clear_${slot.name}',
      'pbrMetallicRoughness': {
        if (clearPage) 'baseColorTexture': {'index': 0},
        'baseColorFactor': [
          c(16),
          c(8),
          c(0),
          tint.kind == ClearKind.glass ? 0.3 : 0.45,
        ],
        'metallicFactor': 0,
        'roughnessFactor': tint.kind == ClearKind.glass ? 0.05 : 0.2,
      },
      'doubleSided': true,
      'alphaMode': 'BLEND',
      'extensions': {'KHR_materials_unlit': <String, Object?>{}},
      'extras': {
        'clear': _clearJson(
          facetClearLook(slot.name, tint),
          tint,
          clearPage ? 'equipment' : null,
        ),
      },
    });
  }

  final nodes = <Map<String, Object?>>[
    {'name': name, 'children': <int>[]},
  ];
  final meshes = <Map<String, Object?>>[];
  var vertices = 0, triangles = 0;
  final lo = [double.infinity, double.infinity, double.infinity];
  final hi = [-double.infinity, -double.infinity, -double.infinity];
  final attach = [
    for (final n in facetAttachNames)
      if (pieces.containsKey(n)) n,
  ];
  for (final node in attach) {
    final primitives = <Map<String, Object?>>[];
    for (final (k, c) in pieces[node]!.indexed) {
      if (c.count == 0) continue;
      final see = k == 1;
      final n = c.count;
      vertices += n;
      triangles += n ~/ 3;
      final pos = Float32List.fromList(c.pos);
      final plo = [double.infinity, double.infinity, double.infinity];
      final phi = [-double.infinity, -double.infinity, -double.infinity];
      for (var i = 0; i < n; i++) {
        for (var a = 0; a < 3; a++) {
          plo[a] = math.min(plo[a], pos[i * 3 + a]);
          phi[a] = math.max(phi[a], pos[i * 3 + a]);
        }
      }
      for (var a = 0; a < 3; a++) {
        lo[a] = math.min(lo[a], plo[a]);
        hi[a] = math.max(hi[a], phi[a]);
      }
      final colours = Uint16List(n * 4);
      for (var i = 0; i < n; i++) {
        final col = c.colour[i];
        colours[i * 4] = _linear[(col >> 16) & 0xFF];
        colours[i * 4 + 1] = _linear[(col >> 8) & 0xFF];
        colours[i * 4 + 2] = _linear[col & 0xFF];
        colours[i * 4 + 3] = 0xFFFF;
      }
      final uv = Float32List(n * 2);
      for (var i = 0; i < n; i++) {
        uv[i * 2] = (c.uv[i * 2] * size - x0) / cw;
        uv[i * 2 + 1] = (c.uv[i * 2 + 1] * size - y0) / ch;
      }
      final big = n > 65535;
      final ind = big
          ? Uint32List.fromList([for (var i = 0; i < n; i++) i]).buffer
                .asUint8List()
          : Uint16List.fromList([for (var i = 0; i < n; i++) i]).buffer
                .asUint8List();
      primitives.add({
        'attributes': {
          'POSITION': b.accessor(
            b.view(pos.buffer.asUint8List(), target: _arrayBuffer),
            _float,
            n,
            'VEC3',
            min: plo,
            max: phi,
          ),
          'NORMAL': b.accessor(
            b.view(
              Float32List.fromList(c.normal).buffer.asUint8List(),
              target: _arrayBuffer,
            ),
            _float,
            n,
            'VEC3',
          ),
          if (!see || clearPage)
            'TEXCOORD_0': b.accessor(
              b.view(uv.buffer.asUint8List(), target: _arrayBuffer),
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
        },
        'indices': b.accessor(
          b.view(ind, target: _elementBuffer),
          big ? _uint : _ushort,
          n,
          'SCALAR',
        ),
        // (See-through triangles without a tint of their own: solid.)
        'material': see && tint != null ? 1 : 0,
        'mode': 4,
      });
    }
    if (primitives.isNotEmpty) {
      meshes.add({'name': 'mesh_$node', 'primitives': primitives});
    }
    nodes.add({
      'name': 'piece_$node',
      if (primitives.isNotEmpty) 'mesh': meshes.length - 1,
      'extras': {'attach': node},
    });
    (nodes[0]['children'] as List<int>).add(nodes.length - 1);
  }
  // ---- its moving parts: under their pieces, at their pivots, their
  // facets in their own frame (a propeller turns about its node).
  final moverNode = <String, int>{};
  for (final (o, node) in movers) {
    final m = o.mesh.mesh;
    final n = m.vertexCount;
    vertices += n;
    triangles += m.triangleCount;
    final pos = Float32List(n * 3);
    final plo = [double.infinity, double.infinity, double.infinity];
    final phi = [-double.infinity, -double.infinity, -double.infinity];
    final origin = originOf(node);
    for (var i = 0; i < n; i++) {
      for (var a = 0; a < 3; a++) {
        final v = m.positions[i * 3 + a];
        pos[i * 3 + a] = v - o.mover.pivot[a];
        plo[a] = math.min(plo[a], pos[i * 3 + a]);
        phi[a] = math.max(phi[a], pos[i * 3 + a]);
        // (The bounds: in the attach node's frame, as the pieces.)
        lo[a] = math.min(lo[a], v - origin[a]);
        hi[a] = math.max(hi[a], v - origin[a]);
      }
    }
    final colours = Uint16List(n * 4);
    for (var i = 0; i < n; i++) {
      final col = m.colors![i];
      colours[i * 4] = _linear[(col >> 16) & 0xFF];
      colours[i * 4 + 1] = _linear[(col >> 8) & 0xFF];
      colours[i * 4 + 2] = _linear[col & 0xFF];
      colours[i * 4 + 3] = 0xFFFF;
    }
    final see = tint != null;
    final uv = Float32List(n * 2);
    for (var i = 0; i < n; i++) {
      uv[i * 2] = (m.uvs[i * 2] * size - x0) / cw;
      uv[i * 2 + 1] = (m.uvs[i * 2 + 1] * size - y0) / ch;
    }
    final big = n > 65535;
    final ind = big
        ? Uint32List.fromList(m.indices).buffer.asUint8List()
        : Uint16List.fromList(m.indices).buffer.asUint8List();
    meshes.add({
      'name': 'mesh_${o.node}',
      'primitives': [
        {
          'attributes': {
            'POSITION': b.accessor(
              b.view(pos.buffer.asUint8List(), target: _arrayBuffer),
              _float,
              n,
              'VEC3',
              min: plo,
              max: phi,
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
            if (!see || clearPage)
              'TEXCOORD_0': b.accessor(
                b.view(uv.buffer.asUint8List(), target: _arrayBuffer),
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
          },
          'indices': b.accessor(
            b.view(ind, target: _elementBuffer),
            big ? _uint : _ushort,
            m.indices.length,
            'SCALAR',
          ),
          'material': see ? 1 : 0,
          'mode': 4,
        },
      ],
    });
    final t = o.mover.pivot - origin;
    nodes.add({
      'name': o.node,
      'mesh': meshes.length - 1,
      'translation': _f32([t.x, t.y, t.z]),
      'extras': _moverExtras(o),
    });
    moverNode[o.node] = nodes.length - 1;
    final piece = nodes.indexWhere((x) => x['name'] == 'piece_$node');
    ((nodes[piece]['children'] ??= <int>[]) as List<int>).add(nodes.length - 1);
  }
  // One looping animation per spinning or bobbing part, `mover_<name>`:
  // one turn (or bob) at its own rate, for a game to play on the item
  // while it is worn.
  final animations = <Map<String, Object?>>[];
  for (final (o, node) in movers) {
    if (!o.keyed) continue;
    final samplers = <Map<String, Object?>>[];
    final channels = <Map<String, Object?>>[];
    _keyMovers(
      [o],
      moverNode,
      (m) => m.pivot - originOf(node),
      1 / o.mover.rate,
      true,
      (nd, path, times, v, w, type) {
        samplers.add({
          'input': b.accessor(
            b.view(times.buffer.asUint8List()),
            _float,
            times.length,
            'SCALAR',
            min: [times.first.toDouble()],
            max: [times.last.toDouble()],
          ),
          'output': b.accessor(
            b.view(v.buffer.asUint8List()),
            _float,
            v.length ~/ w,
            type,
          ),
          'interpolation': 'LINEAR',
        });
        channels.add({
          'sampler': samplers.length - 1,
          'target': {'node': nd, 'path': path},
        });
      },
    );
    animations.add({
      'name': o.node,
      'samplers': samplers,
      'channels': channels,
      'extras': {'loop': true, 'mover': o.node},
    });
  }

  final worn = slot == PartSlot.head ? a : null;
  final line = worn?.hatLine;
  final joints = [for (final j in followed) facetJoints[j]]..sort();
  final onto = {for (final n in attach) facetAttachJoint[n]!};
  final image = b.view(_png(crop, cw, ch));
  final json = <String, Object?>{
    'asset': {
      'version': '2.0',
      'generator': 'Flutter-apps character_kit (equipment glTF export)',
    },
    // (three.js gives the file's own extras back as gltf.userData.)
    'extras': {
      'equipment': name,
      'kind': 'equipment',
      'look': model.look.name,
      'slot': slot.name,
      'part': a.id,
      'attach': attach,
      'units': 'metres',
      'up': '+Y',
      'forward': '+Z',
      'frame': 'each piece in the frame of its attach node, bind pose',
      'sizedFor': s.name,
      // How the Creator fitted the hair to it: `pressedUnderHat` (the
      // hair above its edge pressed down inside it: `hatLine`, in head
      // heights above the chin), `pressedUnder` (a band: what would come
      // through it tucked under), or `asIs`.
      if (slot == PartSlot.head)
        'hair': line != null
            ? 'pressedUnderHat'
            : a.pressHair != null
            ? 'pressedUnder'
            : 'asIs',
      if (line != null)
        'hatLine': {
          'y': _round(line.y),
          'tilt': _round(line.tilt),
          'pad': _round(line.pad),
        },
      // Leaned on more joints than it is put on: made rigid on them.
      if (!onto.containsAll(joints)) 'rigidFrom': joints,
      if (movers.isNotEmpty) ...{
        'movers': _moversFileExtras([
          for (final (o, _) in movers) o,
        ], equipment: true),
        if (movers.any((m) => !m.$1.keyed))
          'swayChains': [
            for (final (o, _) in movers)
              if (!o.keyed) _moverChain(o),
          ],
        if (animations.isNotEmpty)
          'clips': {
            for (final a in animations) a['name']! as String: a['extras'],
          },
      },
      'clear': ?(tint == null ? null : s.clear[slot.name]),
      'triangles': triangles,
      'vertices': vertices,
      'textureSize': math.max(cw, ch),
      'textureSizes': {
        'equipment': [cw, ch],
      },
      'textureFilter': model.look.nearest ? 'nearest' : 'linear',
      'vertexColors': 'COLOR_0 = baked light, sRGB shade decoded to linear',
      ...(ExportBox()..addBox([...lo, ...hi])).toJson(),
      // Enough to build it again: the character it was made on, with
      // this worn in [slot].
      'design': {
        'slot': slot.name,
        'part': a.id,
        'clear': ?s.clear[slot.name],
        'character': ?design,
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
    'nodes': nodes,
    'meshes': meshes,
    'materials': materials,
    'textures': [
      {'sampler': 0, 'source': 0, 'name': 'equipment'},
    ],
    'images': [
      {'name': 'equipment', 'mimeType': 'image/png', 'bufferView': image},
    ],
    'samplers': [
      {
        'magFilter': model.look.nearest ? 9728 : 9729,
        'minFilter': model.look.nearest ? 9728 : 9729,
        'wrapS': 33071,
        'wrapT': 33071,
      },
    ],
    if (animations.isNotEmpty) 'animations': animations,
    'accessors': b.accessors,
    'bufferViews': b.views,
    'buffers': [
      {'byteLength': b.length},
    ],
  };
  return FacetGlbInfo(_glb(json, b.bytes()), json);
}

/// Triangle corners on their way into a piece: in its attach node's
/// frame.
class _Corners {
  final pos = <double>[], normal = <double>[], uv = <double>[];
  final colour = <int>[];
  int get count => colour.length;

  void add(Mesh m, int v, Vector3 origin) {
    pos
      ..add(m.positions[v * 3] - origin.x)
      ..add(m.positions[v * 3 + 1] - origin.y)
      ..add(m.positions[v * 3 + 2] - origin.z);
    normal.addAll(m.normals.sublist(v * 3, v * 3 + 3));
    uv.addAll(m.uvs.sublist(v * 2, v * 2 + 2));
    colour.add(m.colors?[v] ?? 0xFFFFFFFF);
  }
}
