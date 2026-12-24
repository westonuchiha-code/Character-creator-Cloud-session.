/// A room as a binary glTF 2.0 file (.glb), as apps/character_creator's
/// EXPORTS.md sets out: metres, +y up, unlit materials with the light
/// baked into COLOR_0, PNG textures. Every wall is whole (a game cuts
/// away the walls whose `inward` faces away from its camera); each
/// object is a node carrying its logic tags and state in its extras, its
/// moving parts (a lid, doors, a drawer) child nodes on their pivots.
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart' show ExportBox, FacetLook, argbToPng;
import 'package:engine3d/engine3d.dart';
import 'package:item_kit/item_kit.dart' show Surf;

import 'build.dart';
import 'catalogue.dart';
import 'design.dart';
import 'road_stunts.dart';
import 'room_items.dart';
import 'skater_art.dart';
import 'skid_grounds.dart';
import 'street_objects.dart' show fencePanelType;
import 'time_of_day.dart';
import 'vault.dart';

const _float = 5126, _ushort = 5123, _uint = 5125;
const _arrayBuffer = 34962, _elementBuffer = 34963;

/// [v] (sRGB, 0-255) as a 16-bit linear value: COLOR_0 is linear, and
/// 8 bits of linear lose the dark colours (a room at dusk) in steps.
int _linear16(double v) {
  final x = v.clamp(0.0, 255.0) / 255;
  return (65535 *
          (x <= 0.04045 ? x / 12.92 : math.pow((x + 0.055) / 1.055, 2.4)))
      .round();
}

/// The materials, in the file's order.
const roomGlbMaterials = [
  'floor',
  'walls',
  'ceiling',
  'shell',
  'objects',
  'glow',
  'glass',
];

/// How dark a light's glow parts are while it is off (the `dim`
/// materials' colour factor: the Creator's dim shade, linear as glTF has
/// it; the old way of drawing an off light, see the `_off` copies).
final roomGlbDim = (linearChannel(dimColour & 0xFF) * 10000).round() / 10000;

/// [d] as a .glb (pure: run it off the UI thread); [look] sets its
/// textures' filter. Every object carries all its looks (those it does
/// not show hidden) and its glow parts both materials: a game switches
/// them as the Room Creator does.
Uint8List exportRoomGlb(RoomDesign d, {FacetLook look = FacetLook.ps1}) =>
    exportRoomModelGlb(
      buildRoomModel(d, look: look, allLooks: true),
      look: look,
    );

/// An outdoor area set to a time of day ([RoomDesign.time]): its other
/// times' files, to go beside its .glb, by their suffixes
/// ([timeOfDaySuffix]: `.dawn.glb`, ...): the same area at each, built
/// alike, its colours baked for that time (empty: no time set).
Map<String, Uint8List> roomTimeOfDayFiles(
  RoomDesign d, {
  FacetLook look = FacetLook.ps1,
}) {
  final now = d.time;
  if (now == null || !d.outdoor) return const {};
  // (This file: its time with its lights as they are; beside it every
  // other time, and a time whose lights are the game's choice both ways.)
  final json = timeOfDayJson(d)!;
  final out = <String, Uint8List>{};
  for (final l in (json['looks']! as List).cast<Map<String, Object?>>()) {
    final t = DayTime.values.byName(l['name']! as String);
    for (final (key, on) in [('file', t.lightsOn), ('fileLightsOff', false)]) {
      final suffix = l[key];
      if (suffix is! String || suffix.isEmpty) continue;
      out[suffix] = exportRoomGlb(
        withTimeOfDay(d, t, lightsOn: on),
        look: look,
      );
    }
  }
  return out;
}

/// [m] as a .glb; [look] sets its textures' filter.
Uint8List exportRoomModelGlb(RoomModel m, {FacetLook look = FacetLook.ps1}) {
  final nearest = look.nearest;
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
    String kind, {
    List<double>? min,
    List<double>? max,
    bool normalized = false,
  }) {
    accessors.add({
      'bufferView': view,
      'componentType': type,
      'count': count,
      'type': kind,
      if (normalized) 'normalized': true,
      'min': ?min,
      'max': ?max,
    });
    return accessors.length - 1;
  }

  Uint8List bytesOf(TypedData t) => Uint8List.fromList(
    t.buffer.asUint8List(t.offsetInBytes, t.lengthInBytes),
  );

  // (The light baked in: the Room Creator's own, as its renderer lights
  // a part: ambient plus the sun's colour as much as it faces the sun.)
  final sun = -roomSunDirection.normalized();
  // (Outdoors, the light under its sky: dimmer and cooler at dusk, as the
  // Creator lights it, roomSkyOn.)
  final (ambient, sunColour) = outdoorLight(m.design);
  // (Outdoors at night, the pools of the lights that are on baked in too,
  // as the Creator's renderer lights round each one (engine3d's point
  // lights), as strongly as it is night: none in the day.)
  final night = outdoorNight(m.design);
  final pools = [
    if (night > 0)
      for (final l in m.lights)
        if (l.on) l,
  ];
  double chan(int c, int s) => (c >> s & 0xFF) / 255;
  final nodes = <Map<String, Object?>>[];
  final cameras = <Map<String, Object?>>[];
  final meshes = <Map<String, Object?>>[];
  var triangles = 0, vertices = 0;

  // (The fixed materials, then one per object texture used: 'tex:<id>',
  // a light's 'glow:<id>', and its 'dim:<id>' (or 'dim') for while it is
  // off.)
  final names = [...roomGlbMaterials];
  int materialIndex(String m) {
    // (Clear plastic exports as the windows' glass.)
    final name = m == 'clear' ? 'glass' : m;
    var i = names.indexOf(name);
    if (i < 0 &&
        (name.contains(':') ||
            name == 'backdrop' ||
            name == 'dim' ||
            name == 'puddle')) {
      names.add(name);
      i = names.length - 1;
    }
    return i < 0 ? names.indexOf('objects') : i;
  }

  // [bake]: the light baked in even where the part's own material would
  // not have it (a glow part's dark copy); [material]: the material to
  // use in place of the part's own.
  int? meshOf(
    RoomPart p,
    Quaternion world, {
    bool hidden = false,
    bool bake = false,
    String? material,
    int shade = 0xFFFFFFFF,
    Matrix4? at,
    String? owner,
  }) {
    final mesh = p.mesh;
    if (mesh == null || mesh.indices.isEmpty) return null;
    final n = mesh.vertexCount;
    // (A look not shown: in the file, not in its counts.)
    if (!hidden) {
      triangles += mesh.triangleCount;
      vertices += n;
    }
    final cols = mesh.colors;
    // (An Item Creator item's colours have its light in them already. A
    // glow part's are its colours lit, the same on or off: its 'dim'
    // material darkens it.)
    final baked =
        bake ||
        (p.material != 'backdrop' &&
            p.material != 'puddle' &&
            p.extras['glow'] != true &&
            !_glowish(p.material) &&
            itemMaterialOf(p.material) == null);
    final colours = Uint16List(n * 4);
    for (var i = 0; i < n; i++) {
      final c = cols == null ? 0xFFFFFFFF : cols[i];
      var kr = 1.0, kg = 1.0, kb = 1.0;
      if (baked) {
        final nn = world.rotated(
          Vector3(
            mesh.normals[i * 3],
            mesh.normals[i * 3 + 1],
            mesh.normals[i * 3 + 2],
          ),
        );
        final d = math.max(0.0, nn.dot(sun));
        kr = chan(ambient, 16) + chan(sunColour, 16) * d;
        kg = chan(ambient, 8) + chan(sunColour, 8) * d;
        kb = chan(ambient, 0) + chan(sunColour, 0) * d;
        if (pools.isNotEmpty && at != null) {
          final w = at.transform3(
            Vector3(
              mesh.positions[i * 3],
              mesh.positions[i * 3 + 1],
              mesh.positions[i * 3 + 2],
            ),
          );
          for (final l in pools) {
            // (Not on its own object: it switches with it.)
            if (l.objectId == owner) continue;
            final r = l.tag.range;
            final dx = l.position.x - w.x,
                dy = l.position.y - w.y,
                dz = l.position.z - w.z;
            final d2 = dx * dx + dy * dy + dz * dz;
            if (d2 > 16 * r * r) continue;
            final dist = math.sqrt(d2) + 1e-6;
            final k =
                math.max(0.0, (nn.x * dx + nn.y * dy + nn.z * dz) / dist) *
                RoomView.lightIntensity *
                l.tag.power *
                night /
                (1 + d2 / (r * r) * 4);
            kr += chan(l.tag.colour, 16) * k;
            kg += chan(l.tag.colour, 8) * k;
            kb += chan(l.tag.colour, 0) * k;
          }
        }
      }
      // (A colour [shade] multiplies in before the light is clamped, as
      // the Creator's renderer has it: a dark glow part's dim shade.)
      int ch(int v, double k, int s) => _linear16(v * k * chan(shade, s));
      colours[i * 4] = ch(c >> 16 & 0xFF, kr, 16);
      colours[i * 4 + 1] = ch(c >> 8 & 0xFF, kg, 8);
      colours[i * 4 + 2] = ch(c & 0xFF, kb, 0);
      colours[i * 4 + 3] = 0xFFFF;
    }
    final b = mesh.bounds;
    final big = n > 65535;
    meshes.add({
      'name': bake ? '${p.name}_off' : p.name,
      'primitives': [
        {
          'attributes': {
            'POSITION': accessor(
              view(bytesOf(mesh.positions), target: _arrayBuffer),
              _float,
              n,
              'VEC3',
              min: [for (final v in Float32List.fromList(b.sublist(0, 3))) v],
              max: [for (final v in Float32List.fromList(b.sublist(3, 6))) v],
            ),
            'NORMAL': accessor(
              view(bytesOf(mesh.normals), target: _arrayBuffer),
              _float,
              n,
              'VEC3',
            ),
            'TEXCOORD_0': accessor(
              view(bytesOf(mesh.uvs), target: _arrayBuffer),
              _float,
              n,
              'VEC2',
            ),
            'COLOR_0': accessor(
              view(bytesOf(colours), target: _arrayBuffer),
              _ushort,
              n,
              'VEC4',
              normalized: true,
            ),
          },
          'indices': accessor(
            view(
              big
                  ? bytesOf(mesh.indices)
                  : bytesOf(Uint16List.fromList(mesh.indices)),
              target: _elementBuffer,
            ),
            big ? _uint : _ushort,
            mesh.indices.length,
            'SCALAR',
          ),
          'material': materialIndex(material ?? p.material),
        },
      ],
    });
    return meshes.length - 1;
  }

  // (The whole room's box, everything in it: EXPORTS.md, Size.)
  final box = ExportBox();
  var anyHidden = false;
  // (Each glow node's dark copy, by the glow node's index: its sibling.)
  final darkOf = <int, int>{};
  int add(
    RoomPart p,
    Quaternion parent,
    Matrix4 parentAt,
    bool hiddenIn, [
    String? within,
  ]) {
    final world = parent * p.rotation;
    // (The object it is part of, if any: its `obj_<id>` node.)
    final owner = p.name.startsWith('obj_') ? p.name.substring(4) : within;
    final at = parentAt.multiplied(
      Matrix4.compose(p.position, p.rotation, Vector3.all(1)),
    );
    // A glow part is two nodes: itself, lit (shown in the states it
    // glows in), and `<name>_off`, its dark copy with the Creator's light
    // baked in as every other part has it (shown in the others): the
    // Creator lights a light that is off, and one COLOR_0 cannot be both
    // lit and unlit.
    final switched =
        p.extras['glow'] == true &&
        p.extras['materials'] is Map &&
        p.mesh != null &&
        p.mesh!.indices.isNotEmpty;
    final dark = switched && !p.material.startsWith('glow');
    void bound() {
      final pos = p.mesh!.positions;
      for (var i = 0; i + 2 < pos.length; i += 3) {
        final v = at.transform3(Vector3(pos[i], pos[i + 1], pos[i + 2]));
        box.add(v.x, v.y, v.z);
      }
    }

    // (A look it does not show now: hidden, KHR_node_visibility and
    // `extras.visible: false`; not in the size.)
    final hides = p.extras['visible'] == false || dark;
    final hidden = hiddenIn || hides;
    anyHidden |= hides;
    final materials = switched
        ? (p.extras['materials']! as Map).cast<String, Object?>()
        : null;
    // (A street's two looks, dry and wet: both materials in the file.)
    for (final k in const ['dry', 'wet']) {
      if (p.extras[k] case final String m) materialIndex(m);
    }
    final mesh = meshOf(
      p,
      world,
      hidden: hidden,
      material: materials?['on'] as String?,
      at: at,
      owner: owner,
    );
    if (mesh != null && !hidden) bound();
    final kids = <int>[];
    for (final c in p.children) {
      if (!c.visible || c.stub) continue;
      final i = add(c, world, at, hidden, owner);
      kids.add(i);
      if (darkOf[i] case final d?) kids.add(d);
    }
    // (A glow part: its materials lit and dark, by index.)
    var extras = p.extras;
    // (A ground layer under the rest: the floor, a terrain, streets,
    // tracks. engine3d's loader draws it as the Creator does.)
    if (p.layer != 0) extras = {...extras, 'layer': p.layer};
    if (extras['materials']
        case {'on': final String on, 'off': final String off}
        when extras['glow'] == true) {
      extras = {
        ...extras,
        'materialOn': materialIndex(on),
        'materialOff': materialIndex(off),
      };
    }
    final q = p.rotation;
    // (The battle camera: a glTF camera, looking down the node's -z.)
    int? camera;
    if (p.name == 'battle_camera') {
      cameras.add({
        'name': 'battle_camera',
        'type': 'perspective',
        'perspective': {
          'yfov': (p.extras['fov'] as num? ?? 45) * math.pi / 180,
          'znear': 0.05,
          'zfar': 1000,
        },
      });
      camera = cameras.length - 1;
    }
    nodes.add({
      'name': p.name,
      'mesh': ?mesh,
      'camera': ?camera,
      if (p.position.length2 > 0)
        'translation': [
          round4(p.position.x),
          round4(p.position.y),
          round4(p.position.z),
        ],
      if ((q.w - 1).abs() > 1e-9)
        'rotation': [round4(q.x), round4(q.y), round4(q.z), round4(q.w)],
      if (kids.isNotEmpty) 'children': kids,
      if (extras.isNotEmpty) 'extras': extras,
      if (hides)
        'extensions': {
          'KHR_node_visibility': {'visible': false},
        },
    });
    final index = nodes.length - 1;
    if (materials != null) {
      if (dark) nodes[index]['extras'] = {...extras, 'visible': false};
      // (The dark copy: shown now if the part is dark.)
      final offHides = !dark || p.extras['visible'] == false;
      final offHidden = hiddenIn || offHides;
      anyHidden |= offHides;
      // (Its dim shade and the light both in COLOR_0, multiplied before
      // either is clamped: the plain unlit material, or the texture's.)
      final off = materials['off']! as String;
      final offMesh = meshOf(
        p,
        world,
        hidden: offHidden,
        bake: true,
        material: off.contains(':') ? 'tex:${off.split(':').last}' : 'objects',
        shade: dimColour,
        at: at,
        owner: owner,
      );
      if (!offHidden) bound();
      nodes.add({
        'name': '${p.name}_off',
        'mesh': ?offMesh,
        if (p.position.length2 > 0)
          'translation': [
            round4(p.position.x),
            round4(p.position.y),
            round4(p.position.z),
          ],
        if ((q.w - 1).abs() > 1e-9)
          'rotation': [round4(q.x), round4(q.y), round4(q.z), round4(q.w)],
        'extras': {
          'glowOff': true,
          'glowIn': p.extras['glowIn'],
          if (offHides) 'visible': false,
        },
        if (offHides)
          'extensions': {
            'KHR_node_visibility': {'visible': false},
          },
      });
      darkOf[index] = nodes.length - 1;
    }
    return index;
  }

  final rootIndex = add(
    m.root,
    Quaternion.identity(),
    Matrix4.identity(),
    false,
  );

  final images = <Map<String, Object?>>[];
  // (Each picture's size, by its name: the extras' `textureSizes`.)
  final sizes = <String, List<int>>{};
  for (final key in ['floor', 'walls', 'ceiling']) {
    final (f, px) = m.textures[key]!;
    sizes[key] = [f.size, f.size];
    images.add({
      'name': key,
      'mimeType': 'image/png',
      'bufferView': view(argbToPng(px, f.size, f.size)),
    });
  }
  final texNames = [
    for (final n in names)
      if (n.contains(':') && itemMaterialOf(n) == null) n,
  ];
  // (Each picture once: a texture's 'tex:', 'glow:' and 'dim:' materials
  // share its picture, named 'tex:<id>'; a ground's by its own name.)
  String pictureOf(String n) =>
      m.textures.containsKey(n) ? n : 'tex:${n.split(':').last}';
  final pictures = [
    ...{for (final n in texNames) pictureOf(n)},
  ];
  // (An Item Creator item's page, once for all its materials:
  // `item:<object id>`, after the room's own pictures.)
  final itemImages = [
    ...{
      for (final n in names)
        if (itemMaterialOf(n)?.$1 case final id?) 'item:$id',
    },
  ];
  for (final n in pictures) {
    // (Outdoor ground, 'ground:<finish>': the finish's texture.)
    if (m.textures[n] case (final f, final px)) {
      sizes[n] = [f.size, f.size];
      images.add({
        'name': n,
        'mimeType': 'image/png',
        'bufferView': view(argbToPng(px, f.size, f.size)),
      });
      continue;
    }
    final t = roomTextures[n.split(':').last]!;
    sizes[n] = [t.w, t.h];
    images.add({
      'name': n,
      'mimeType': 'image/png',
      'bufferView': view(argbToPng(t.pixels, t.w, t.h)),
    });
  }
  for (final n in itemImages) {
    final im = m.items[n.substring(5)]!;
    sizes[n] = [im.pageSize, im.pageSize];
    images.add({
      'name': n,
      'mimeType': 'image/png',
      'bufferView': view(argbToPng(straightPage(im), im.pageSize, im.pageSize)),
    });
  }
  Map<String, Object?> material(String name) {
    if (itemMaterialOf(name) case (final id, final how)) {
      final im = m.items[id]!;
      final alpha = itemAlpha(im, how);
      return {
        'name': name,
        'pbrMetallicRoughness': {
          'baseColorTexture': {
            'index': 3 + pictures.length + itemImages.indexOf('item:$id'),
          },
          'baseColorFactor': [1, 1, 1, alpha],
          'metallicFactor': 0,
          'roughnessFactor': 1,
        },
        'extensions': {'KHR_materials_unlit': <String, Object?>{}},
        if (alpha < 1)
          'alphaMode': 'BLEND'
        else if (im.seeThrough) ...{
          'alphaMode': 'MASK',
          'alphaCutoff': 0.5,
        },
        if (how == Surf.smoke) 'doubleSided': true,
      };
    }
    var tex = ['floor', 'walls', 'ceiling'].indexOf(name);
    if (texNames.contains(name)) tex = 3 + pictures.indexOf(pictureOf(name));
    final dim = name == 'dim' || name.startsWith('dim:');
    return {
      'name': name,
      'pbrMetallicRoughness': {
        if (tex >= 0) 'baseColorTexture': {'index': tex},
        if (name == 'glass') 'baseColorFactor': [1, 1, 1, 0.35],
        if (dim) 'baseColorFactor': [roomGlbDim, roomGlbDim, roomGlbDim, 1],
        'metallicFactor': 0,
        'roughnessFactor': 1,
      },
      'extensions': {'KHR_materials_unlit': <String, Object?>{}},
      if (name == 'glass') 'alphaMode': 'BLEND',
      if (name == 'glass' || name == 'backdrop') 'doubleSided': true,
    };
  }

  final d = m.design;
  final json = <String, Object?>{
    'asset': {
      'version': '2.0',
      'generator': 'Flutter-apps room_kit (room glTF export)',
    },
    'extras': {
      'room': d.name,
      'kind': RoomDesign.kind,
      'look': look.name,
      'units': 'metres',
      'up': '+Y',
      'forward': '+Z',
      'width': d.widthM,
      'depth': d.depthM,
      'height': d.height,
      ...box.toJson(),
      'cellSize': RoomDesign.cell,
      'grid': [d.width, d.depth],
      'floor': d.floor,
      'walls': d.walls,
      'ceiling': d.ceiling,
      // (An arched ceiling: the way it runs, how far it rises and the
      // height it springs from on its long walls: vault.dart.)
      if (vaultRise(d) case (final alongX, final rise) when rise > 0)
        'vault': {
          'along': alongX ? 'x' : 'z',
          'rise': rise,
          'springs': d.height - rise,
        },
      'objects': d.objects.length,
      // (Bigger spaces, version 3: the plan by rows, the floor's outline,
      // the runs of wall, outdoors, and the levels with their stairs.)
      'plan': d.planRows,
      'outline': floorOutline(d),
      'wallRuns': [for (final r in d.wallRuns) r.toJson()],
      'outdoor': d.outdoor,
      if (d.outdoor) ...{'fence': d.fence, 'sky': colourHex(d.sky)},
      // (The sky's fade to the horizon and its glow: room_sky.dart.)
      if (d.outdoor && d.skyFade != null) 'skyFade': d.skyFade!.toJson(),
      'levels': [
        {'level': 0, 'height': 0},
        if (d.decks.isNotEmpty) {'level': 1, 'decks': d.decks.length},
      ],
      'decks': [for (final k in d.decks) deckInfo(d, k)],
      // (Outdoor ground, version 4: the patches (the last on top: a
      // cell's height is its patch's plane, else 0) and the paths.)
      if (d.areas.isNotEmpty) 'areas': [for (final a in d.areas) a.toJson()],
      if (d.paths.isNotEmpty) 'paths': [for (final p in d.paths) p.toJson()],
      // (A terrain, version 5: its grid of heights; the heights and
      // paint themselves are in the design's `terrain`.)
      // (The far backdrop round the area: its kind and its node.)
      if (d.outdoor && d.backdrop != AreaBackdrop.none)
        'backdrop': {'kind': d.backdrop.name, 'node': 'area_backdrop'},
      if (d.terrain case final t?)
        'terrain': {
          'grid': [t.nx, t.nz],
          'spacing': [d.widthM / (t.nx - 1), d.depthM / (t.nz - 1)],
          'origin': [-d.widthM / 2, -d.depthM / 2],
          'lowest': t.span.$1,
          'highest': t.span.$2,
          'grounds': [d.floor, ...t.grounds],
          'triangles':
              'each square split from its back left corner '
              '(-x, -z) to its front right',
        },
      // (A battle set-up: its spots, camera and backdrop by node name.)
      if (d.battle case final b?)
        'battle': {
          'party': [for (var i = 0; i < b.party.length; i++) 'battle_party_$i'],
          'enemies': [
            for (var i = 0; i < b.enemies.length; i++) 'battle_enemy_$i',
          ],
          'camera': 'battle_camera',
          if (d.outdoor && b.backdrop != BattleBackdrop.none) ...{
            'backdrop': b.backdrop.name,
            'backdropNode': 'battle_backdrop',
          },
        },
      // (Marked spots: each kind's node names, in order.)
      if (d.marks.isNotEmpty)
        'marks': {
          for (final k in MarkKind.values)
            if (d.marks.any((m) => m.kind == k))
              k.name: [
                for (final (i, n) in markNames(d.marks).indexed)
                  if (d.marks[i].kind == k) 'mark_$n',
              ],
        },
      // (Lakes and rivers: node names, kinds and surface heights.)
      if (waterShapesOf(d).isNotEmpty)
        'waters': [
          for (final w in waterShapesOf(d))
            {
              'node': 'water_${w.water.id}',
              'kind': w.water.kind.name,
              'surface': [for (final l in w.levels) (l * 1000).round() / 1000],
            },
        ],
      'triangles': triangles,
      'vertices': vertices,
      'textureSize': sizes.values.expand((s) => s).fold(0, math.max),
      'textureSizes': sizes,
      'textureFilter': nearest ? 'nearest' : 'linear',
      'render': renderLookJson(nearest: nearest),
      'vertexColors': 'COLOR_0 = baked light, sRGB shade decoded to linear',
      // (At night: the pools of the lights on, baked into COLOR_0 as
      // strongly as it is night; a game lighting them itself does not
      // light them twice.)
      if (pools.isNotEmpty)
        'lightPools': {
          'night': round4(night),
          'lights': [for (final l in pools) 'obj_${l.objectId}'],
        },
      // (After rain, step 10j4: how wet it is, its puddles' count, and
      // each street material's wet twin, all in the file: a game shows
      // the puddles and swaps the materials when it rains.)
      if (m.root.extras['weather'] case final Map w) 'weather': w,
      // (Times of day, step 10j4: every time's sky, fog, light and
      // lights, and the files beside this one; time_of_day.dart.)
      'timeOfDay': ?timeOfDayJson(d),
      // (Race tracks: what a racing game needs of each, tracks.dart.)
      if (trackLinesOf(d).isNotEmpty)
        'tracks': [
          for (final l in trackLinesOf(d))
            if (l.track.pieces.isNotEmpty)
              trackGameData(l, skidSet: roomGroundSkidSet(d, l.track.surface)),
        ],
      // (Roads: lanes, directions, speed classes and ends, for traffic
      // and for joining roads on, road_data.dart.)
      // (Each with the closures and shortcuts on it: road_stunts.dart.)
      if (d.outdoor && streetNetOf(d).streets.isNotEmpty)
        'roads': linkRoads(
          streetGameData(d),
          closureGameData(d),
          shortcutGameData(d, m.root),
        ),
      // (What gives way when run into: each such object's node, how
      // it goes and how hard a hit it takes, catalogue.dart's BreakTag;
      // each fence panel too, its stages and pieces.)
      if ([...breakables(d), ...wallBreakables(m.root), ...closureBreakables(d)]
          case final bs when bs.isNotEmpty)
        'breakables': bs,
      // (Fences that break: each run's panels in order, their posts and
      // neighbours, and the loose pieces' hidden nodes, fences.dart.)
      if (d.outdoor && fenceLayout(d).isNotEmpty)
        'fenceRuns': {
          'runs': fenceGameData(d),
          'pieces': {
            for (final p in m.root.children)
              if (p.name == 'fence_pieces')
                for (final c in p.children) c.name: c.extras,
          },
        },
      // (Wires from pole to pole: their node and which poles each
      // set joins, wire_build.dart.)
      if (d.outdoor && d.wires)
        if (poleWireLinks(d) case final ws when ws.isNotEmpty)
          'poleWires': {
            'node': 'pole_wires',
            'links': [
              for (final ((a, b), _) in ws) ['obj_$a', 'obj_$b'],
            ],
          },
      // (What lines the roads: each run's spans, their lines and how
      // deep and high they stand, linings.dart.)
      if (d.outdoor)
        if (liningGameData(d) case final ls when ls.isNotEmpty) 'linings': ls,
      // (Ramps: where each leaves the ground and its lip, how high and
      // steep, and where a car leaving it lands at a range of speeds,
      // marked where that is on a building or off the area.)
      if (rampGameData(d) case final rs when rs.isNotEmpty) 'ramps': rs,
      // (Closed roads: what stands across each street and where, and the
      // hidden loose chunks they throw, closures.dart.)
      if (closureGameData(d) case final cs when cs.isNotEmpty)
        'closures': {
          'closures': cs,
          'pieces': {
            for (final p in m.root.children)
              if (p.name == 'closure_pieces')
                for (final c in p.children) c.name: c.extras,
          },
        },
      // (Shortcuts off the roads: their line, where they leave and
      // rejoin the roads, and what stands in their way.)
      if (shortcutGameData(d, m.root) case final ss when ss.isNotEmpty)
        'shortcuts': ss,
      // (Skid marks: the set on each ground, the pictures beside the
      // file: skid_grounds.dart.)
      'skidMarks': roomSkidMarks(d, names),
      'design': d.toJson(),
    },
    'extensionsUsed': [
      'KHR_materials_unlit',
      if (anyHidden) 'KHR_node_visibility',
    ],
    'scene': 0,
    'scenes': [
      {
        'name': d.name,
        'nodes': [rootIndex],
      },
    ],
    'nodes': nodes,
    'meshes': meshes,
    if (cameras.isNotEmpty) 'cameras': cameras,
    'materials': [for (final n in names) material(n)],
    'textures': [
      for (var i = 0; i < images.length; i++) {'sampler': 0, 'source': i},
    ],
    'images': images,
    'samplers': [
      {
        'magFilter': nearest ? 9728 : 9729,
        'minFilter': nearest ? 9728 : 9987,
        'wrapS': 10497,
        'wrapT': 10497,
      },
    ],
    'accessors': accessors,
    'bufferViews': views,
    'buffers': [
      {'byteLength': length},
    ],
  };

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
  return out;
}

/// The JSON chunk of a .glb (tests, tools).
Map<String, Object?> glbJson(Uint8List glb) {
  final bd = ByteData.sublistView(glb);
  final len = bd.getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(glb.sublist(20, 20 + len)))
      as Map<String, Object?>;
}

/// Whether material [m] is a glow part's: lit up (`glow`, `glow:<id>`)
/// or dark (`dim`, `dim:<id>`).
bool _glowish(String m) =>
    m == 'glow' || m == 'dim' || m.startsWith('glow:') || m.startsWith('dim:');

/// The objects of [d] that give way when run into ([BreakTag]): each
/// one's node (`obj_<id>`), type, kind (`knocks`, `smashes`,
/// `explodes`), the speed of hit it takes and an explosion's reach.
/// The building walls that break under [root] (building_breaks.dart):
/// each section's node, building and break data.
List<Map<String, Object?>> wallBreakables(RoomPart root) {
  final out = <Map<String, Object?>>[];
  void walk(RoomPart p, String? building) {
    final b = p.extras['building'] is Map
        ? (p.extras['building']! as Map)['id'] as String?
        : building;
    if (p.extras['breaks'] case final Map<String, Object?> br
        when p.extras['breakWall'] != null) {
      out.add({
        'node': p.name,
        'object': 'buildingWall',
        'building': ?b,
        ...br,
      });
      return;
    }
    for (final c in p.children) {
      walk(c, b);
    }
  }

  walk(root, null);
  return out;
}

List<Map<String, Object?>> breakables(RoomDesign d) => [
  for (final o in d.objects)
    if (roomObjectType(o.type)?.tags.breaks case final b?)
      {'node': 'obj_${o.id}', 'object': o.type, ...b.toJson()},
  if (d.outdoor)
    for (final run in fenceLayout(d))
      for (final p in run.panels)
        if (fencePanelType(
              p.object,
              p.length,
              left: p.left,
              right: p.right,
            ).tags.breaks
            case final b?)
          {
            'node': 'obj_${p.id}',
            'object': p.object,
            'fence': run.fence.id,
            ...b.toJson(),
          },
];
