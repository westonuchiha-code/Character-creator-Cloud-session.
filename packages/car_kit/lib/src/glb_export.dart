/// A car as a binary glTF 2.0 file (.glb), as the Car Creator shows it
/// with everything shut and the lights off: one node a piece; each part
/// that opens (doors, bonnet, hatch) its own node at its hinge with its
/// pieces under it; wheels at their hubs. Two texture pages (the body's,
/// the interior's), see-through glass, lenses and clear plastic tinted
/// and blended, the baked light in COLOR_0, unlit. What the creator draws
/// only now and then is in it too, hidden (KHR_node_visibility, and
/// `extras.visible: false`): the engine bay (shown while its cover is
/// open), each lamp's lit look (a `<lamp>.lit` node beside it, on the lit
/// page) and an underglow's light on the ground. The car's game data
/// (seats, drivetrain, engine, mass, lamps, glow, livery) is in the
/// extras, in the file's axes. Opens in Blender, three.js and Godot;
/// engine3d's loader reads it back, and `CarGlbSwitches` switches it as
/// the creator does.
/// (apps/character_creator/EXPORTS.md, "Cars".) The car is built nose
/// +X; the file has it nose +Z, like every export (EXPORTS.md, "Forward").
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart'
    show
        ExportBox,
        FacetLook,
        argbToPalettePng,
        argbToPng,
        turnNoseXToZ,
        turnNoseXToZList,
        withGroundShadow;
import 'package:engine3d/engine3d.dart'
    show Clear, Vector3, linearChannel, renderLookJson;
import 'package:room_kit/room_kit.dart'
    show realisticPage, realisticTexture, roomTextures;

import 'damage/damage.dart';
import 'damage/damage_paint.dart';
import 'design.dart' show CarDesign;
import 'fire_seats.dart';
import 'fit_markers.dart';
import 'racing_seats.dart';
import 'lamp_halo.dart';
import 'lights.dart';
import 'mounts.dart' show ArchMount;
import 'parts/armour.dart' show TyreArmour, WheelArmour, armourGameData;
import 'parts/bed_gear.dart';
import 'parts/shell_cuts.dart';
import 'parts/shell_cuts_build.dart' show isShellCutPiece;
import 'parts/aero.dart' show AeroSpec, showWingOn;
import 'model.dart';
import 'registry.dart' show CarKit;
import 'paint/blood.dart';
import 'parts/interior.dart' show CarSeat, RearCabin, RollCage, rearRow;
import 'parts/interior_wear.dart' show InteriorWear;
import 'parts/kit.dart' show KitSpec, PipeFinish, RearBumper, longTailKeepsShut;
import 'parts/kit_build.dart' show longTailFin, longTailReach;
import 'parts/extras.dart'
    show
        DayLights,
        ExtrasSpec,
        NoseStrip,
        RearBar,
        RoofLoad,
        RoofPoles,
        RoofShow,
        SunVisor,
        hasRoofGear,
        roofLoadKeepsShut;
import 'parts/pipes_build.dart' show pipeMarkers;
import 'parts/theatre.dart';
import 'parts/work_load.dart';
import 'parts/tyre_sparks.dart';
import 'parts/tyres.dart';
import 'parts/weapons.dart';
import 'parts/derby.dart';
import 'parts/weapons_build.dart' show derbyInto, weaponInto, weaponLimits;
import 'parts/wheels.dart';
import 'seating.dart';
import 'wheel_room.dart';

const _float = 5126, _ushort = 5123, _uint = 5125;
const _arrayBuffer = 34962, _elementBuffer = 34963;

/// (As the characters' export: the sRGB shade is written decoded, so a
/// linear-light renderer ends up with the engine's picture. 16 bits a
/// channel, `UNSIGNED_SHORT` normalized: 8 bits of linear lose dark
/// colours in steps.)
final _linear = Uint16List.fromList([
  for (var v = 0; v < 256; v++)
    (65535 *
            (v / 255 <= 0.04045
                ? v / 255 / 12.92
                : math.pow((v / 255 + 0.055) / 1.055, 2.4)))
        .round(),
]);

/// The colour [d] gives [layer]'s tinted levels.
int layerColour(CarDesign d, CarLayer layer) =>
    CarKit.channel(layer.colour!)!.valueIn(d);

String _hex(int c) =>
    '#${(c & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

List<double> _tintFactor(int c) => [
  for (final s in const [16, 8, 0]) _round(linearChannel((c >> s) & 255)),
  1,
];

double _round(double v) => (v * 10000).round() / 10000;

/// [c] for a material's extras: how engine3d draws it see-through.
Map<String, double> _clear(Clear c) => {
  'tint': c.tint,
  'cover': c.cover,
  'edge': c.edge,
  'shine': c.shine,
};
List<double> _v3(Vector3 v) => [
  for (final c in turnNoseXToZ(v.x, v.y, v.z)) _round(c),
];

/// Whether [p] is in the file: what is drawn with everything shut and
/// the lights off.
bool carExports(CarPiece p) => !p.bay && !p.ground;

/// The triangles [m]'s .glb holds: what the creator draws with
/// everything shut and the lights off.
int carExportTriangles(CarModel m) =>
    m.pieces.fold(0, (n, p) => n + (carExports(p) ? p.mesh.triangleCount : 0));

/// The sparks' flipbooks as PNGs, by their pixels (tyre_sparks.dart keeps
/// each one's, never changed).
final _sparkPng = Expando<Uint8List>('a spark flipbook\'s PNG');

/// [page] (premultiplied) as a straight-alpha PNG.
Uint8List _png(Uint32List page, int size) {
  final out = Uint32List(page.length);
  for (var i = 0; i < page.length; i++) {
    final c = page[i], a = c >>> 24;
    if (a == 0) continue;
    if (a == 255) {
      out[i] = c;
      continue;
    }
    int un(int v) => math.min(255, (v * 255 / a).round());
    out[i] =
        (a << 24) |
        (un((c >> 16) & 0xFF) << 16) |
        (un((c >> 8) & 0xFF) << 8) |
        un(c & 0xFF);
  }
  return argbToPng(out, size, size, smallest: true);
}

/// [m] as a .glb, its pages filtered as [look] draws them (pure: run it
/// with `runInBackground`). [damage]: every damage stage of every part
/// in the file, the design's shown and the rest hidden, to be switched
/// (EXPORTS.md, Cars: Damage) and every level of blood (Cars: Blood);
/// without it, only the design's stages and its own level of blood, as
/// the creator draws them, and nothing to switch. [realistic]: as a room
/// in the realistic look shows it ([instantiateCar]).
Uint8List exportCarGlb(
  CarModel m, {
  FacetLook look = FacetLook.ps1,
  bool damage = true,
  bool realistic = false,
}) {
  m.keepPictures();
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

  Uint8List bytesOf(TypedData d) => Uint8List.fromList(
    d.buffer.asUint8List(d.offsetInBytes, d.lengthInBytes),
  );

  // ---- textures and materials: the pages as the creator draws them.
  final nearest = look.nearest && !realistic;
  final images = <Map<String, Object?>>[];
  final textures = <Map<String, Object?>>[];
  final materials = <Map<String, Object?>>[];
  final unlit = {'KHR_materials_unlit': <String, Object?>{}};

  // (Each page's size, by its name: the extras' `textureSizes`.)
  final sizes = <String, List<int>>{};
  int textured(String name, Uint32List own, int size) {
    final page = realistic ? realisticPage(own) : own;
    sizes[name] = [size, size];
    images.add({
      'name': name,
      'mimeType': 'image/png',
      'bufferView': view(_png(page, size)),
    });
    textures.add({'sampler': 0, 'source': images.length - 1, 'name': name});
    // (Clear texels are holes, as on screen.)
    final cutout = page.any((c) => c >>> 24 < 255);
    materials.add({
      'name': name,
      'pbrMetallicRoughness': {
        'baseColorTexture': {'index': textures.length - 1},
        'metallicFactor': 0,
        'roughnessFactor': 1,
      },
      if (cutout) ...{'alphaMode': 'MASK', 'alphaCutoff': 0.5},
      'extensions': unlit,
    });
    return materials.length - 1;
  }

  // (Glass, lenses and clear plastic: their tint, blended, untextured.)
  final clear = <String, int>{};
  int see(String kind, int tint) => clear['$kind:$tint'] ??= () {
    double ch(int s) => linearChannel((tint >> s) & 255);
    materials.add({
      'name': kind,
      'pbrMetallicRoughness': {
        'baseColorFactor': [
          _round(ch(16)),
          _round(ch(8)),
          _round(ch(0)),
          kind == 'plastic' ? 0.45 : 0.3,
        ],
        'metallicFactor': 0,
        'roughnessFactor': kind == 'plastic' ? 0.2 : 0.05,
      },
      'doubleSided': true,
      'alphaMode': 'BLEND',
      'extensions': unlit,
      // (How the creator draws it see-through: engine3d's Clear.)
      'extras': {
        'clear': _clear(switch (kind) {
          'plastic' => Clear.plastic,
          'lens' => carLens,
          'film' => carFilm,
          _ => carGlass,
        }),
      },
    });
    return materials.length - 1;
  }();

  // (Everything with triangles: what is drawn shut, then the engine bay
  // and the glow's light on the ground, hidden.)
  // (Then every damage stage of every part the design does not show,
  // hidden: EXPORTS.md, Cars: Damage.)
  final stages = _DamageExport(m, every: damage);
  // (And every tyre state of every wheel the design does not show,
  // hidden: EXPORTS.md, Cars: Tyres.)
  final tyreStates = _TyreExport(m, every: damage);
  // (And every stage of the interior's condition, the stages the design
  // does not show hidden: EXPORTS.md, Cars: Interior condition.)
  final wear = _WearExport(m, stages, every: damage);
  final shown = [
    for (final p in [
      for (final p in m.pieces)
        if (!wear.active || p.wear == 0) p,
      ...wear.pieces,
      ...stages.hidden,
      ...tyreStates.hidden,
    ])
      if (p.mesh.vertexCount > 0 && p.mesh.indices.isNotEmpty) p,
  ];
  // (The blood: where every piece's corners are in its pictures, and
  // every level's picture over everything the file holds, every
  // damage stage and tyre state with it: EXPORTS.md, Cars: Blood.)
  final bloodSource = m.bloodSource ?? BloodSource(m.undamaged);
  // (A piece of the cabin, the engine bay or a picture
  // never takes any: it carries no second coordinates.)
  // (Without the damage stages the file holds only what the design
  // shows: its own level of blood, or none of it.)
  final layersKept = {
    for (final layer in carLayers)
      layer: [
        for (final (i, l) in layer.levels.indexed)
          if (damage || l.id == m.layers[layer.id]) i,
      ],
  };
  final anyLayer = layersKept.values.any((l) => l.isNotEmpty);
  bool bloodCoords(CarPiece p) => anyLayer && takesLayers(p);
  // (Each damage stage's page, by stage.)
  final stageMats = <int, int>{};
  // (Each interior condition's page, by stage.)
  final wearMats = <int, int>{};
  int? bodyMat, cabinMat, pictureMat;
  // (A Room Creator object's pieces: its own material, the room's
  // texture by its id ('room:<id>'), or its colours alone.)
  final roomMats = <String, int>{};
  int roomMaterial(String name) => roomMats[name] ??= () {
    final at = name.indexOf(':');
    final id = name.substring(at + 1);
    final t = at < 0
        ? null
        : (realistic ? realisticTexture('rp_$id') : roomTextures[id]);
    int? tex;
    var cutout = false;
    if (t != null) {
      final picture = 'room:${t.id}';
      final have = images.indexWhere((i) => i['name'] == picture);
      if (have < 0) {
        sizes[picture] = [t.w, t.h];
        images.add({
          'name': picture,
          'mimeType': 'image/png',
          'bufferView': view(argbToPng(t.pixels, t.w, t.h, smallest: true)),
        });
        textures.add({
          'sampler': 0,
          'source': images.length - 1,
          'name': picture,
        });
        tex = textures.length - 1;
      } else {
        tex = textures.indexWhere((x) => x['source'] == have);
      }
      cutout = t.pixels.any((c) => c >>> 24 < 255);
    }
    materials.add({
      'name': 'room $name',
      'pbrMetallicRoughness': {
        'baseColorTexture': ?(tex == null ? null : {'index': tex}),
        'metallicFactor': 0,
        'roughnessFactor': 1,
      },
      if (cutout) ...{'alphaMode': 'MASK', 'alphaCutoff': 0.5},
      'extensions': unlit,
      'extras': {'room': name},
    });
    return materials.length - 1;
  }();

  int materialOf(CarPiece p) {
    if (p.room case final r?) return roomMaterial(r);
    if (p.wear > 0) {
      return wearMats[p.wear] ??= textured(
        'cabin ${InteriorWear.values[p.wear].name}',
        wear.page(p.wear),
        m.cabinPageSize,
      );
    }
    if (p.stage > 0 &&
        !p.glass &&
        !p.plastic &&
        !p.cabin &&
        !p.engine &&
        !p.picture &&
        m.page != null) {
      final s = p.stage;
      return stageMats[s] ??= textured(
        'car ${DamageStage.values[s].name}',
        stages.page(s),
        m.pageSize,
      );
    }
    if (p.plastic) return see('plastic', p.tint ?? carLensTint);
    if (p.glass) {
      return p.tint == null
          ? see('glass', m.glassTint)
          : see(p.tint == carLensTint ? 'lens' : 'film', p.tint!);
    }
    if (p.picture && m.bayPicture != null) {
      return pictureMat ??= textured('bay', m.bayPicture!, m.bayPictureSize);
    }
    if ((p.cabin || p.engine) && m.cabinPage != null) {
      return cabinMat ??= textured('cabin', m.cabinPage!, m.cabinPageSize);
    }
    if (m.page != null) {
      return bodyMat ??= textured('car', m.page!, m.pageSize);
    }
    // (A grey box without a page: its colours alone.)
    return bodyMat ??= () {
      materials.add({
        'name': 'car',
        'pbrMetallicRoughness': {'metallicFactor': 0, 'roughnessFactor': 1},
        'extensions': unlit,
      });
      return materials.length - 1;
    }();
  }

  // (A lamp lit: the lit page, its colour the glow's for the glow lamps;
  // a game dims it by `lampLevels`, as the creator does.)
  final litMats = <(bool, bool), int>{};
  int litMaterial(CarPiece p) {
    final cabin = p.cabin || p.engine;
    final kind = p.lamp!.kind;
    final glow = kind == LampKind.glow || kind == LampKind.dashGlow;
    final page = cabin ? m.litCabinPage : m.litPage;
    final name = '${cabin ? 'cabin' : 'car'} lit';
    final plain = litMats[(cabin, false)] ??= page == null
        ? () {
            materials.add({
              'name': name,
              'pbrMetallicRoughness': {
                'metallicFactor': 0,
                'roughnessFactor': 1,
              },
              'extensions': unlit,
            });
            return materials.length - 1;
          }()
        : textured(name, page, cabin ? m.cabinPageSize : m.pageSize);
    if (!glow) return plain;
    return litMats[(cabin, true)] ??= () {
      double ch(int s) => linearChannel((m.glowColor >> s) & 255);
      final base = materials[plain];
      materials.add({
        ...base,
        'name': '$name glow',
        'pbrMetallicRoughness': {
          ...(base['pbrMetallicRoughness'] as Map).cast<String, Object?>(),
          'baseColorFactor': [_round(ch(16)), _round(ch(8)), _round(ch(0)), 1],
        },
      });
      return materials.length - 1;
    }();
  }

  // (The glow's light on the ground: its colour, fading out by the page's
  // alpha: a white picture of the page's alpha, blended.)
  int? groundMat;
  int glowGround() => groundMat ??= () {
    int? tex;
    if (m.page case final page?) {
      final white = Uint32List(page.length);
      for (var i = 0; i < page.length; i++) {
        final a = page[i] >>> 24;
        white[i] = a << 24 | a << 16 | a << 8 | a;
      }
      sizes['glow'] = [m.pageSize, m.pageSize];
      images.add({
        'name': 'glow',
        'mimeType': 'image/png',
        'bufferView': view(_png(white, m.pageSize)),
      });
      textures.add({'sampler': 0, 'source': images.length - 1, 'name': 'glow'});
      tex = textures.length - 1;
    }
    double ch(int s) => linearChannel((m.glowColor >> s) & 255);
    materials.add({
      'name': 'glow',
      'pbrMetallicRoughness': {
        'baseColorTexture': ?(tex == null ? null : {'index': tex}),
        'baseColorFactor': [
          _round(ch(16)),
          _round(ch(8)),
          _round(ch(0)),
          tex == null ? 0.5 : 1,
        ],
        'metallicFactor': 0,
        'roughnessFactor': 1,
      },
      'doubleSided': true,
      'alphaMode': 'BLEND',
      'extensions': unlit,
      'extras': {'clear': _clear(carGlowLight)},
    });
    return materials.length - 1;
  }();

  // ---- nodes: the parts that open, then a node a piece.
  final nodes = <Map<String, Object?>>[];
  final rootChildren = <int>[];
  final moverNode = <String, (int, CarMover)>{};
  // (A part on another, a window on its door: after it, under it.)
  for (final mv in [
    ...m.movers.where((mv) => mv.on == null),
    ...m.movers.where((mv) => mv.on != null),
  ]) {
    final on = moverNode[mv.on];
    final window = m.windows.where((w) => w.id == mv.id).firstOrNull;
    nodes.add({
      'name': mv.id,
      'translation': _v3(on == null ? mv.pivot : mv.pivot - on.$2.pivot),
      'children': <int>[],
      // How it opens: about 'axis' through the node by 'openAngle'
      // (radians), or slid by 'slide' (metres) when fully open; a part
      // on another ('on'), in that part's space, may do both.
      'extras': {
        // (A weapon's joint: a game turns it, 'extras.weapons'.)
        if (mv.joint case final j?) 'joint': j else 'opens': true,
        if (mv.slide case final s?) 'slide': _v3(s),
        if (mv.slide == null || (mv.on != null && mv.angle != 0)) ...{
          'axis': _v3(mv.axis),
          if (mv.joint == null) 'openAngle': _round(mv.angle),
        },
        'on': ?mv.on,
        // (Opened by the same amount as that part: a pop-up top's
        // canvas with its lid.)
        'opensWith': ?mv.opensWith,
        // (A window: up from its door's belt; what of it is under that
        // is inside the door. How much of the pane goes down.)
        if (mv.sill case final up?) 'sill': _v3(up),
        if (window != null) ...{
          'window': true,
          'paneHeight': _round(window.height),
          'drop': _round(window.drop),
          'full': window.full,
        },
      },
    });
    moverNode[mv.id] = (nodes.length - 1, mv);
    if (on == null) {
      rootChildren.add(nodes.length - 1);
    } else {
      (nodes[on.$1]['children'] as List<int>).add(nodes.length - 1);
    }
  }

  // (Hidden until switched on: the engine bay's pieces, the glow's light
  // on the ground, each under its own node.)
  const hidden = {
    'extensions': {
      'KHR_node_visibility': {'visible': false},
    },
  };
  int? bayNode, glowNode;
  int group(String name, Map<String, Object?> extras) {
    nodes.add({
      'name': name,
      'children': <int>[],
      ...hidden,
      'extras': {...extras, 'visible': false},
    });
    rootChildren.add(nodes.length - 1);
    return nodes.length - 1;
  }

  final wheelDriven = switch (m.engineData['drivetrain']) {
    {'driven': final String d} => d,
    _ => 'front',
  };
  final tyre = TyreKind.of(m.design.parts[WheelSlots.tyre]);
  final meshes = <Map<String, Object?>>[];
  // (Each mesh's positions in the file's axes: for the fire seats.)
  final meshPositions = <int, Float32List>{};
  final box = ExportBox();
  var triangles = 0, vertices = 0, bayTriangles = 0, glowTriangles = 0;
  var damageTriangles = 0, tyreTriangles = 0, wearTriangles = 0;
  // (Each lamp with its lit twin, and what puts a node beside it.)
  final litLamps = <(CarPiece, void Function(int))>[];
  for (final p in shown) {
    final mesh = realistic ? realisticCarMesh(p) : p.mesh;
    final n = mesh.vertexCount;
    // (A damage stage or a tyre state the design does not show: hidden.)
    final tyreHidden = tyreStates.isHidden(p);
    final wearHidden = wear.isHidden(p);
    final stageHidden = stages.isHidden(p) || tyreHidden || wearHidden;
    final shut = carExports(p) && !stageHidden;
    if (shut) {
      triangles += mesh.triangleCount;
      vertices += n;
    } else if (tyreHidden) {
      tyreTriangles += mesh.triangleCount;
    } else if (wearHidden) {
      wearTriangles += mesh.triangleCount;
    } else if (stageHidden) {
      damageTriangles += mesh.triangleCount;
    } else if (p.bay) {
      bayTriangles += mesh.triangleCount;
    } else {
      glowTriangles += mesh.triangleCount;
    }
    // Turned to the file's axes (nose +Z).
    final positions = turnNoseXToZList(mesh.positions);
    final normals = turnNoseXToZList(mesh.normals);
    final lo = [double.infinity, double.infinity, double.infinity];
    final hi = [-double.infinity, -double.infinity, -double.infinity];
    for (var i = 0; i + 2 < positions.length; i += 3) {
      for (var a = 0; a < 3; a++) {
        lo[a] = math.min(lo[a], positions[i + a]);
        hi[a] = math.max(hi[a], positions[i + a]);
      }
    }
    final at = turnNoseXToZ(p.position.x, p.position.y, p.position.z);
    if (shut) box.addPositions(positions, Vector3(at[0], at[1], at[2]));
    final colours = Uint16List(n * 4);
    final cols = mesh.colors;
    for (var i = 0; i < n; i++) {
      final c = cols == null ? 0xFFFFFFFF : cols[i];
      colours[i * 4] = _linear[(c >> 16) & 0xFF];
      colours[i * 4 + 1] = _linear[(c >> 8) & 0xFF];
      colours[i * 4 + 2] = _linear[c & 0xFF];
      colours[i * 4 + 3] = 0xFFFF;
    }
    final big = n > 65535;
    final indices = big
        ? bytesOf(mesh.indices)
        : bytesOf(Uint16List.fromList(mesh.indices));
    meshes.add({
      'name': p.name,
      'primitives': [
        {
          'attributes': {
            'POSITION': accessor(
              view(bytesOf(positions), target: _arrayBuffer),
              _float,
              n,
              'VEC3',
              min: lo,
              max: hi,
            ),
            'NORMAL': accessor(
              view(bytesOf(normals), target: _arrayBuffer),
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
            // (Where its corners are in the blood pictures: 16 bits each
            // way, 0..1.)
            if (bloodCoords(p))
              'TEXCOORD_1': accessor(
                view(
                  bytesOf(
                    Uint16List.fromList([
                      for (final v in bloodSource.uvs(p))
                        (v.clamp(0.0, 1.0) * 65535).round(),
                    ]),
                  ),
                  target: _arrayBuffer,
                ),
                _ushort,
                n,
                'VEC2',
                normalized: true,
              ),
          },
          'indices': accessor(
            view(indices, target: _elementBuffer),
            big ? _uint : _ushort,
            mesh.indices.length,
            'SCALAR',
          ),
          'material': p.ground ? glowGround() : materialOf(p),
        },
      ],
    });
    meshPositions[meshes.length - 1] = positions;
    final parent = moverNode[p.mover];
    final lamp = carExports(p) ? p.lamp : null;
    final b = mesh.bounds;
    nodes.add({
      'name': _nodeName(m, p),
      'mesh': meshes.length - 1,
      'translation': _v3(
        parent == null ? p.position : p.position - parent.$2.pivot,
      ),
      if (p.wheel)
        // (It rolls about its axle: the model's Z, the file's X; its
        // radius, the tyre's; whether the engine drives it; its tyre and
        // tread, skid_kit's id, matched to the skid marks.)
        'extras': {
          'wheel': true,
          'axis': 'X',
          'steer': p.kingpin != null,
          'radius': _round(tyreStates.radius(p) ?? (b[4] - b[1]) / 2),
          'width': _round(tyreStates.width(p) ?? b[5] - b[2]),
          'drive': wheelDriven == 'all' || p.name.split('.')[1] == wheelDriven,
          'tyre': tyre.name,
          'tread': tyre.tread.id,
        }
      else if (p.kingpin != null)
        'extras': {'steer': true}
      else if (p.name.startsWith('axle.'))
        // (It stays with its wheel, up and down; it does not steer.)
        'extras': {'axleOf': p.name.substring(5)}
      else if (lamp != null)
        'extras': {
          'lamp': lamp.kind.name,
          'side': lamp.side,
          'litNode': '${p.name}.lit',
        },
    });
    final self = nodes.length - 1;
    void under(int i) {
      if (parent != null) {
        (nodes[parent.$1]['children'] as List<int>).add(i);
      } else if (p.bay) {
        (nodes[bayNode ??= group('engineBay', {
                  'bay': true,
                  'shownWhenOpen': m.bayAccess,
                })]['children']
                as List<int>)
            .add(i);
      } else if (p.ground) {
        (nodes[glowNode ??= group('underglow', {'underglow': true})]['children']
                as List<int>)
            .add(i);
      } else {
        rootChildren.add(i);
      }
    }

    under(self);
    // (A wheel's piece: its wheel and tyre state; a flat tyre's carcass
    // does not roll; a state not shown, hidden.)
    if (tyrePieceOf(p.name) case (final wheel, final state)) {
      nodes[self]['extras'] = {
        ...?(nodes[self]['extras'] as Map<String, Object?>?),
        'tyreWheel': wheel,
        'tyreState': state.name,
        if (!p.wheel) 'rolls': false,
        if (tyreHidden) 'visible': false,
      };
      if (tyreHidden) nodes[self].addAll(hidden);
    }
    // (A piece of a part that takes damage: its part and stage; a stage
    // not shown, hidden.)
    if (stages.of(p) case (final part, final stage)) {
      nodes[self]['extras'] = {
        ...?(nodes[self]['extras'] as Map<String, Object?>?),
        'damagePart': part,
        'damageStage': DamageStage.values[stage].name,
        if (stageHidden) 'visible': false,
      };
      if (stageHidden) nodes[self].addAll(hidden);
    }
    // (What broke off a wrecked part: hidden, for a game to drop.)
    if (stages.looseOf(p) case final part?) {
      nodes[self]['extras'] = {
        ...?(nodes[self]['extras'] as Map<String, Object?>?),
        'looseOf': part,
        ..._DamageExport.looseBody(p),
        'visible': false,
      };
      nodes[self].addAll(hidden);
    }
    // (A piece of the interior at a condition: its stage, what it is a
    // version of; a door card's door and the door's damage stage it is
    // laid on; a stage not shown, hidden.)
    if (wear.of(p) case (final stage, final extras)) {
      nodes[self]['extras'] = {
        ...?(nodes[self]['extras'] as Map<String, Object?>?),
        'wearStage': InteriorWear.values[stage].name,
        ...extras,
        if (wearHidden) 'visible': false,
      };
      if (wearHidden) nodes[self].addAll(hidden);
    }
    // (Inside the body until a part opens: it says which.)
    if (m.shownWith[p.base ?? p.name] case final id?) {
      nodes[self]['extras'] = {
        ...?(nodes[self]['extras'] as Map<String, Object?>?),
        'showsWith': id,
      };
    }
    // (A bay piece on a part that opens: hidden itself.)
    if (parent != null && (p.bay || p.ground)) {
      nodes[self].addAll({
        ...hidden,
        'extras': {'visible': false, 'bay': p.bay, 'underglow': p.ground},
      });
    }
    // The lamp lit: the same triangles on the lit page, beside it, hidden.
    if (lamp != null) {
      final prim = (meshes.last['primitives'] as List).first as Map;
      meshes.add({
        'name': '${p.name}.lit',
        'primitives': [
          {...prim, 'material': litMaterial(p)},
        ],
      });
      litLamps.add((p, under));
      meshPositions[meshes.length - 1] = positions;
      nodes.add({
        'name': '${p.name}.lit',
        'mesh': meshes.length - 1,
        'translation': nodes[self]['translation'],
        ...hidden,
        'extras': {'litOf': p.name, 'lamp': lamp.kind.name, 'visible': false},
      });
      under(nodes.length - 1);
    }
  }
  // ---- each lamp's halo, beside its lit twin, hidden (EXPORTS.md, Cars:
  // Lamp halos).
  final haloBody = HaloBody(m, [
    for (final p in m.pieces)
      if (carExports(p)) p,
  ]);
  final haloOf = <String, Map<String, Object?>>{};
  final colourOf = {
    for (final l in m.lightsData.reversed)
      l['node'] as String: l['color'] as int,
  };
  int? haloMat;
  var haloTriangles = 0;
  // (Lamps alike have the same colours, normals and triangles about their
  // own middles: each such list is in the file once.)
  final haloLists = <String, int>{};
  int once(
    TypedData list,
    int type,
    int count,
    String shape, {
    int target = _arrayBuffer,
    bool normalized = false,
  }) {
    final bytes = bytesOf(list);
    return haloLists.putIfAbsent(
      '$type $shape $target ${base64.encode(bytes)}',
      () => accessor(
        view(bytes, target: target),
        type,
        count,
        shape,
        normalized: normalized,
      ),
    );
  }

  for (final (p, lit) in litLamps) {
    final colour = colourOf[p.base ?? p.name] ?? colourOf[p.name];
    final halo = colour == null ? null : haloBody.of(p, colour);
    if (halo == null) continue;
    haloMat ??= () {
      materials.add({
        'name': carHaloMaterial,
        'pbrMetallicRoughness': {'metallicFactor': 0, 'roughnessFactor': 1},
        'alphaMode': 'BLEND',
        'extensions': unlit,
        'extras': {
          'clear': {..._clear(carHaloClear), 'glow': true},
          'blend': 'add',
        },
      });
      return materials.length - 1;
    }();
    haloTriangles += halo.mesh.triangleCount;
    final name = '${p.name}.halo';
    final parent = moverNode[p.mover];
    final positions = turnNoseXToZList(halo.mesh.positions);
    final n = halo.mesh.vertexCount;
    final lo = [double.infinity, double.infinity, double.infinity];
    final hi = [-double.infinity, -double.infinity, -double.infinity];
    for (var i = 0; i < positions.length; i++) {
      lo[i % 3] = math.min(lo[i % 3], positions[i]);
      hi[i % 3] = math.max(hi[i % 3], positions[i]);
    }
    final cols = halo.mesh.colors!;
    meshes.add({
      'name': name,
      'primitives': [
        {
          'attributes': {
            'POSITION': accessor(
              view(bytesOf(positions), target: _arrayBuffer),
              _float,
              n,
              'VEC3',
              min: lo,
              max: hi,
            ),
            'NORMAL': once(
              turnNoseXToZList(halo.mesh.normals),
              _float,
              n,
              'VEC3',
            ),
            'COLOR_0': once(
              Uint16List.fromList([
                for (final c in cols) ...[
                  _linear[(c >> 16) & 0xFF],
                  _linear[(c >> 8) & 0xFF],
                  _linear[c & 0xFF],
                  0xFFFF,
                ],
              ]),
              _ushort,
              n,
              'VEC4',
              normalized: true,
            ),
          },
          'indices': once(
            Uint16List.fromList(halo.mesh.indices),
            _ushort,
            halo.mesh.indices.length,
            'SCALAR',
            target: _elementBuffer,
          ),
          'material': haloMat,
        },
      ],
    });
    final extras = {
      'halo': true,
      'of': p.name,
      'lamp': p.lamp!.kind.name,
      // (Where it is as the lamp shines: a pop-up lamp's, up.)
      'centre': _v3(halo.shines),
      'radius': _round(halo.radius),
      'width': _round(halo.width),
      'colour': _hex(colour!),
      'visible': false,
    };
    nodes.add({
      'name': name,
      'mesh': meshes.length - 1,
      'translation': _v3(
        parent == null ? halo.centre : halo.centre - parent.$2.pivot,
      ),
      ...hidden,
      'extras': extras,
    });
    lit(nodes.length - 1);
    haloOf[p.name] = extras;
  }
  for (final n in nodes) {
    final e = n['extras'];
    if (e is! Map || e['litNode'] == null || !haloOf.containsKey(n['name'])) {
      continue;
    }
    n['extras'] = {
      ...e.cast<String, Object?>(),
      'haloNode': '${n['name']}.halo',
    };
  }
  // ---- the rim-scrape sparks' flipbooks (EXPORTS.md, Cars: Tyres).
  if (tyreStates.sparks) {
    for (final fx in rimSparkEffectsOrdered) {
      final (px, w, h) = sparkSheet(fx);
      final name = sparkImageName(fx.name);
      sizes[name] = [w, h];
      images.add({
        'name': name,
        'mimeType': 'image/png',
        // (The same picture in every car's file: packed once.)
        'bufferView': view(
          _sparkPng[px] ??= argbToPng(px, w, h, smallest: true),
        ),
      });
      textures.add({'sampler': 0, 'source': images.length - 1, 'name': name});
    }
  }
  // ---- the mud's, the blood's and the bullet holes' pictures, a level
  // each, and a material that lays each over a part by its second
  // coordinates (EXPORTS.md, Cars: Blood; Cars: Mud, snow and bullet holes).
  final layerLevels = <CarLayer, Map<String, Object?>>{};
  for (final MapEntry(key: layer, value: kept) in layersKept.entries) {
    final levels = layerLevels[layer] = <String, Object?>{};
    if (kept.isEmpty) continue;
    final side = layer.texels;
    final pages = bloodSource.pages([
      for (final p in shown)
        if (bloodCoords(p)) p,
    ], layer);
    for (final at in kept) {
      final level = layer.levels[at];
      final name = '${layer.id} ${level.id}';
      sizes[name] = [side * 2, side];
      images.add({
        'name': name,
        'mimeType': 'image/png',
        'bufferView': view(
          // (A few flat colours: a palette's byte a texel.)
          argbToPalettePng(pages[at], side * 2, side) ??
              argbToPng(pages[at], side * 2, side, smallest: true),
        ),
      });
      textures.add({'sampler': 0, 'source': images.length - 1, 'name': name});
      materials.add({
        'name': name,
        'pbrMetallicRoughness': {
          'baseColorTexture': {'index': textures.length - 1, 'texCoord': 1},
          // (Whites and greys, in the design's colour.)
          if (level.tinted)
            'baseColorFactor': _tintFactor(layerColour(m.design, layer)),
          'metallicFactor': 0,
          'roughnessFactor': 1,
        },
        'alphaMode': 'MASK',
        'alphaCutoff': 0.5,
        'extensions': unlit,
      });
      levels[level.id] = {
        'label': level.label,
        'note': level.note,
        if (level.tinted) 'tinted': true,
        'image': images.length - 1,
        'texture': textures.length - 1,
        'material': materials.length - 1,
      };
    }
  }
  // ---- seats: an empty node at each one's hips spot, as built (EXPORTS.md,
  // Cars: Seats).
  for (final seat in m.seats) {
    nodes.add({
      'name': 'seat_${seat.id}',
      'translation': _v3(seat.hip),
      'extras': {...seatJson(m, seat), ...wear.seatJson(seat)},
    });
    rootChildren.add(nodes.length - 1);
  }
  // (A part that opens with nothing of it shown: no children key.)
  for (final (i, _) in moverNode.values) {
    if ((nodes[i]['children'] as List).isEmpty) nodes[i].remove('children');
  }

  final json = <String, Object?>{
    'asset': {
      'version': '2.0',
      'generator': 'Flutter-apps car_kit (car glTF export)',
    },
    'extras': {
      'car': m.design.name,
      'kind': 'car',
      'body': m.body.id,
      'look': look.name,
      if (realistic) 'style': 'realistic',
      'units': 'metres',
      'up': '+Y',
      'forward': '+Z',
      'triangles': triangles,
      'vertices': vertices,
      // What the file's triangles really reach (EXPORTS.md, Size).
      ...box.toJson(),
      // (The biggest picture's side: the body page's, or the rim sparks'
      // widest flipbook when the file carries them.)
      'textureSize': sizes.values.expand((s) => s).fold(m.pageSize, math.max),
      'textureSizes': sizes,
      // Blood (EXPORTS.md, Cars: Blood): the level the design shows
      // (`none`, or one of `levels`), each level's picture, and how it
      // is laid: over any mesh that has `TEXCOORD_1`, by those
      // coordinates, a texel solid blood or clear.
      // Mud and bullet holes the same way (Cars: Mud, snow and bullet holes).
      for (final MapEntry(key: layer, value: levels) in layerLevels.entries)
        layer.id: {
          'level': m.layers[layer.id] ?? 'none',
          'levels': levels,
          // (False in a file made without the damage stages: it holds
          // only the design's own level, if any.)
          'switchable': damage,
          'texCoord': 1,
          'size': [layer.texels * 2, layer.texels],
          'inside': layer.inside,
          // (What its `tinted` levels are multiplied by: any colour.)
          if (layer.colour != null)
            'colour': _hex(layerColour(m.design, layer)),
          'filter': 'nearest',
          'blend': 'cutout (alpha 0 or 1), drawn over the part',
          'clearUv': [bloodClearUv, bloodClearUv],
          // (Drawn over the layers of a lower number.)
          'order': carLayers.indexOf(layer),
        },
      'textureFilter': nearest ? 'nearest' : 'linear',
      'render': renderLookJson(nearest: nearest),
      'vertexColors': 'COLOR_0 = baked light, sRGB shade decoded to linear',
      // (The lighting look it was shown in: EXPORTS.md, Lighting.)
      if (m.design.lighting != null) 'lighting': m.design.lighting,
      'design': m.design.toJson(),
      'seats': [for (final seat in m.seats) 'seat_${seat.id}'],
      'cabin': cabinJson(m),
      // Which character sizes work in each seat (EXPORTS.md, Fit markers).
      'fitMarkers': {racingProfile: carFitMarkers(m)},
      // What a game needs to know (EXPORTS.md, Cars: Game data).
      'gameData': _withHalos(carGameDataFile(m, damage: damage), haloOf),
      // Shown only now and then (EXPORTS.md, Cars: Switching).
      if (bayNode != null)
        'bay': {
          'node': 'engineBay',
          'shownWhenOpen': m.bayAccess,
          'triangles': bayTriangles,
        },
      if (glowNode != null)
        'underglow': {
          'node': 'underglow',
          'color': m.glowColor,
          'triangles': glowTriangles,
        },
      'lampLevels': {for (final l in LampLevel.values) l.name: l.shade},
      if (haloTriangles > 0)
        'halos': {
          'material': carHaloMaterial,
          'count': haloOf.length,
          'triangles': haloTriangles,
        },
      // Every stage of every part, each switched on its own (EXPORTS.md,
      // Cars: Damage).
      if (stages.parts.isNotEmpty) 'damage': stages.toJson(damageTriangles),
      // Every stage of the interior's condition (EXPORTS.md, Cars:
      // Interior condition).
      if (wear.active) 'interiorWear': wear.toJson(wearTriangles),
      // Every tyre state of every wheel (EXPORTS.md, Cars: Tyres).
      'tyres': tyreStates.toJson(tyreTriangles),
      // A show truck's add-ons: which nodes they are and what does not
      // work well with them (EXPORTS.md, Cars: Show truck add-ons).
      if (!TheatreSpec.of(m.design).isEmpty)
        'showParts': {
          'artPanel': ArtPanel.of(m.design).name,
          'topper': SignTopper.of(m.design).name,
          'decor': Decor.of(m.design).name,
          if (SignTopper.of(m.design) != SignTopper.none)
            'sign': m.design.texts[SignTopper.text] ?? 'SHOW TONIGHT',
          'nodes': [
            for (final p in m.pieces)
              if (p.name.startsWith('art.') ||
                  p.name.startsWith('sign.') ||
                  p.name.startsWith('decor.'))
                p.name,
          ],
          'markers': theatreMarkers(m.design, m.mounts),
        },
      // A working truck's fittings: the guard frame's node and what it
      // does not go well with (EXPORTS.md, Cars: Work truck parts). (The
      // ladder rack is the roof rack's; the paper load is the back's
      // fill: `back`.)
      if (CabGuard.of(m.design) != CabGuard.none)
        'workParts': {
          'cabGuard': CabGuard.of(m.design).name,
          'nodes': [
            for (final p in m.pieces)
              if (p.name == 'guard.cab') p.name,
          ],
          'markers': cabGuardMarkers(
            m.design,
            m.mounts,
            rearSeats:
                rearRow(m.mounts.cabin).isNotEmpty &&
                RearCabin.of(m.design) != RearCabin.cargoFloor,
          ),
        },
      // A show exhaust: its node, how the pipes are finished and what
      // they do not go well with (EXPORTS.md, Cars: Show exhausts).
      if (KitSpec.of(m.design).exhaust.custom &&
          m.pieces.any((p) => (p.base ?? p.name) == 'exhaust'))
        'showExhaust': {
          'id': KitSpec.of(m.design).exhaust.name,
          'finish': PipeFinish.of(m.design).name,
          // (At a damage stage: that stage's node.)
          'node': m.pieces
              .firstWhere((p) => (p.base ?? p.name) == 'exhaust')
              .name,
          'markers': pipeMarkers(KitSpec.of(m.design), m.mounts),
        },
      // What hangs on the nose: each part's nodes, how far a chin
      // reaches ahead of the bumper, the damage part they go with
      // (EXPORTS.md, Cars: Nose parts).
      'noseParts': ?_noseParts(m),
      // The long tail: its nodes, how far back it reaches, the doors it
      // keeps shut (EXPORTS.md, Cars: Long tail).
      'tailParts': ?_tailParts(m),
      // A show wing: its nodes, how far it stands over the tail, what
      // it stands on and lifts with (EXPORTS.md, Cars: Show wings).
      'showWing': ?_showWing(m),
      // What is laid on the sides: mud flaps, a strip, ribs; each its
      // nodes (EXPORTS.md, Cars: Side parts).
      'sideParts': ?_sideParts(m),
      'roofParts': ?_roofParts(m),
      // Derby parts: the stacks' mouths, the board, what the chains hold
      // shut (EXPORTS.md, Cars: Derby parts).
      if (!DerbySpec.of(m.design).isEmpty)
        'derby': derbyGameData(
          m.design,
          m.derby,
          nodes: [
            for (final p in m.pieces)
              if (isDerby(p.name)) p.name,
          ],
          at: _v3,
          pivot: (id) => m.movers.firstWhere((v) => v.id == id).pivot,
          into: (stem) => derbyInto(m, stem),
        ),
      // The weapons on it: each one's joints, pivots, how far it turns
      // and tilts clear of the car, its muzzles, where its cases come out
      // and its rockets (EXPORTS.md, Cars: Weapons).
      if (m.weapons.isNotEmpty)
        'weapons': weaponsGameData(
          m.weapons,
          WeaponFinish.of(m.design),
          at: _v3,
          limits: (w) => weaponLimits(m, w),
          into: (w) => weaponInto(m, w),
        ),
      'lampParts': ?_lampParts(m),
      'armour': ?armourGameData(m),
      // What stands on the bed, or a car's boot or roof's back: which,
      // where, its nodes, the work box's sides that open (EXPORTS.md,
      // Cars: Bed parts).
      'bedParts': ?bedTopGameData(
        BedTop.of(m.design),
        m.mounts,
        nodes: [
          for (final p in m.pieces)
            if (p.stage == 0 && isBedGear(p.name)) p.name,
        ],
        ridesOn: _bedRidesOn(m),
      ),
      // What cuts into the shell: the top, its nodes, what it refuses
      // (EXPORTS.md, Cars: Shell cuts).
      'shellParts': ?shellGameData(
        ShellSpec.of(m.design),
        body: m.design.body,
        doorNodes: [
          for (final p in m.pieces)
            if (p.stage == 0 && (p.mover?.contains('.twin.') ?? false)) p.name,
        ],
        bubbleNodes: [
          if (Bubbles.of(m.design) != Bubbles.none)
            for (final p in m.pieces)
              if (p.stage == 0 &&
                  p.glass &&
                  switch (bubblePlaceOf(m.design.body)) {
                    BubblePlace.quarter => p.name.startsWith('glass.quarter.'),
                    BubblePlace.back => p.name == 'glass.back',
                    BubblePlace.panel => p.name.startsWith('bubble.'),
                  })
                p.name,
        ],
        bubblePanels: [
          for (final p in m.pieces)
            if (p.stage == 0 && p.name.startsWith('bubble.panel.')) p.name,
        ],
        nodes: [
          for (final p in m.pieces)
            if (p.stage == 0 && isShellCutPiece(p.name)) p.name,
        ],
        opens: [
          for (final mv in m.movers)
            if (isShellCutPiece(mv.id)) mv.id,
        ],
      ),
    },
    'extensionsUsed': [
      'KHR_materials_unlit',
      if (nodes.any((n) => n.containsKey('extensions'))) 'KHR_node_visibility',
    ],
    'scene': 0,
    'scenes': [
      {
        'name': m.design.name,
        'nodes': [nodes.length],
      },
    ],
    'nodes': [
      ...nodes,
      {'name': m.design.name, 'children': rootChildren},
    ],
    'meshes': meshes,
    'materials': materials,
    if (textures.isNotEmpty) ...{
      'textures': textures,
      'images': images,
      'samplers': [
        {
          'magFilter': nearest ? 9728 : 9729,
          'minFilter': nearest ? 9728 : 9987,
          'wrapS': 33071,
          'wrapT': 33071,
        },
      ],
    },
    'accessors': accessors,
    'bufferViews': views,
    'buffers': [
      {'byteLength': length},
    ],
  };

  // Where fires sit (EXPORTS.md, Cars: Fire seats), read from the file's
  // own nodes and extras as written.
  final all = (json['nodes'] as List).cast<Map<String, Object?>>();
  final tree = FireSeatTree(
    [for (final n in all) n['name'] as String],
    [for (final n in all) (n['translation'] as List?)?.cast<double>()],
    [for (final n in all) meshPositions[n['mesh']]],
    [
      for (final n in all) [...?(n['children'] as List?)?.cast<int>()],
    ],
    [all.length - 1],
  );
  final extras = json['extras'] as Map<String, Object?>;
  extras['fire'] = carFireSeats(tree, extras);
  // Where the wreck and racing effects sit, and the pieces that come off
  // in a wreck (EXPORTS.md, Cars: Racing seats), read the same way.
  extras['racing'] = carRacingSeats(tree, extras);

  final text = utf8.encode(jsonEncode(json));
  final bin = data.toBytes();
  final jsonPad = (4 - text.length % 4) % 4;
  final binPad = (4 - bin.length % 4) % 4;
  final jsonLen = text.length + jsonPad, binLen = bin.length + binPad;
  final total = 12 + 8 + jsonLen + 8 + binLen;
  final out = Uint8List(total);
  final bd = ByteData.sublistView(out);
  bd.setUint32(0, 0x46546C67, Endian.little); // 'glTF'
  bd.setUint32(4, 2, Endian.little);
  bd.setUint32(8, total, Endian.little);
  bd.setUint32(12, jsonLen, Endian.little);
  bd.setUint32(16, 0x4E4F534A, Endian.little); // 'JSON'
  out.setRange(20, 20 + text.length, text);
  for (var i = 0; i < jsonPad; i++) {
    out[20 + text.length + i] = 0x20;
  }
  final o = 20 + jsonLen;
  bd.setUint32(o, binLen, Endian.little);
  bd.setUint32(o + 4, 0x004E4942, Endian.little); // 'BIN\0'
  out.setRange(o + 8, o + 8 + bin.length, bin);
  // (The shadow it stands in, hidden: EXPORTS.md, Shadows under what
  // moves. A mirror's arm and an aerial leave none.)
  return withGroundShadow(out, open: carShadowOpen);
}

/// What is narrower than this, seen from above, is left out of a car's
/// shadow (metres).
const carShadowOpen = 0.2;

/// [seat] of [m] for its node's extras in the .glb (EXPORTS.md, Cars:
/// Seats): in the file's axes (nose +Z, on the wheels).
Map<String, Object?> seatJson(CarModel m, CarSeat seat) => {
  // (What goes there, as every seat node says.)
  'attach': 'seat',
  'seat': seat.id,
  'driver': seat.driver,
  'row': seat.row,
  'halfWidth': _round(seat.half),
  'cushionY': _round(seat.cushionY),
  'recline': _round(seat.recline),
  'maxRecline': _round(seat.maxRecline),
  'maxDrop': _round(seat.maxDrop),
  // (Along the rails: the driver's seat only.)
  'slideForward': seat.driver ? slideForward : 0,
  'slideBack': !seat.driver
      ? 0
      : m.interior.cage == RollCage.none
      ? slideBack
      : slideBackCage,
  'cushion': ?seat.cushion,
  'back': ?seat.back,
  if (seat.back != null) ...{
    // (The backrest turns about this through its node, by the recline
    // set less the recline as built.)
    'reclineAxis': [-1, 0, 0],
  },
  'tallestFits': _round(seat.tallest),
  if (seat.driver) 'shortestDrives': _round(seat.shortest),
};

/// The room over the seats, for seating people (EXPORTS.md, Cars:
/// Seats): in the file's axes (nose +Z, on the wheels).
Map<String, Object?> cabinJson(CarModel m) {
  final c = m.mounts.cabin, lift = m.lift;
  final from = math.min(c.rearX, c.backFoot?.$1 ?? c.rearX) - 0.1;
  final to = c.headerX;
  final lining = <List<double>>[];
  for (var x = from; x < to + 0.01; x += 0.02) {
    lining.add([_round(x), _round(c.headroomAt(x) + lift)]);
  }
  final back = <List<double>>[];
  for (var y = c.floorY; y < c.headroomY + 0.01; y += 0.02) {
    back.add([_round(y + lift), _round(backAt(c, y))]);
  }
  return {
    'floorY': _round(c.floorY + lift),
    // (An open top: the roof's height and lining are where it would be;
    // nothing is over a head.)
    if (c.roofless) 'roofless': true,
    'roofY': _round(c.headroomY + lift),
    // [z, y]: the roof lining's underside along the car.
    'lining': lining,
    // [y, z]: the back glass (and under it the end of the floor): how far
    // back a head or hair may reach at each height.
    'backGlass': back,
    // The sides at head height: x from -this to this.
    'sideHalfWidth': _round(
      math.min(c.halfWidth, math.min(c.doorHalfWidth, c.roofHalfWidth)),
    ),
    'headClearance': headClearance,
    'hairClearance': hairClearance,
  };
}

/// [m]'s game data (`CarModel.gameData`) in the file's axes (nose +Z,
/// right side -x; EXPORTS.md, Cars: Game data): the seats' hip spots,
/// the engine bay's box, the centre of mass, each lamp's place and way.
/// Each lamp names its node and its lit node; each seat its node.
/// [damage]: the file holds every damage stage (each lamp names its part,
/// its node the good one); without it, each lamp names the node of its
/// part's stage in the design, and a wrecked lamp, dark, no lit node.
Map<String, Object?> carGameDataFile(CarModel m, {bool damage = true}) {
  List<double> at(Object? v) {
    final l = (v as List).cast<num>();
    return _v3(Vector3(l[0].toDouble(), l[1].toDouble(), l[2].toDouble()));
  }

  final g = m.gameData;
  final engine = {...(g['engine'] as Map).cast<String, Object?>()};
  if (engine['bay'] case final Map bay) {
    final lo = at(bay['min']), hi = at(bay['max']);
    engine['bay'] = {
      'min': [for (var k = 0; k < 3; k++) math.min(lo[k], hi[k])],
      'max': [for (var k = 0; k < 3; k++) math.max(lo[k], hi[k])],
    };
  }
  final mass = {...(g['mass'] as Map).cast<String, Object?>()};
  mass['centre'] = at(mass['centre']);
  final back = {...(g['back'] as Map? ?? const {}).cast<String, Object?>()};
  Map<String, Object?> turned(Map box) {
    final lo = at(box['min']), hi = at(box['max']);
    return {
      'min': [for (var k = 0; k < 3; k++) math.min(lo[k], hi[k])],
      'max': [for (var k = 0; k < 3; k++) math.max(lo[k], hi[k])],
    };
  }

  if (back['box'] case final Map box) back['box'] = turned(box);
  // (A shop box: the room inside, its hatch's opening.)
  if (back['inside'] case final Map box) back['inside'] = turned(box);
  if (back['hatch'] case final Map h when h['opening'] is Map) {
    back['hatch'] = {...h, 'opening': turned(h['opening'] as Map)};
  }
  final partOf = m.page == null
      ? const <String, String>{}
      : <String, String>{
          for (final p in m.undamaged) p.name: ?damagePartOf(p, m.body.id),
        };
  return {
    ...g,
    'axes': 'file: +Z forward, +Y up, right side -x, metres',
    'seats': [
      for (final s in m.seats)
        {...s.toJson(), 'hip': _v3(s.hip), 'node': 'seat_${s.id}'},
    ],
    'engine': engine,
    'mass': mass,
    'back': back,
    'windows': [
      for (final w in (g['windows'] as List).cast<Map<String, Object?>>())
        {
          ...w,
          'node': w['id'],
          'opening': {
            ...(w['opening'] as Map).cast<String, Object?>(),
            'corners': [
              for (final c in (w['opening'] as Map)['corners'] as List) at(c),
            ],
            'out': at((w['opening'] as Map)['out']),
          },
        },
    ],
    'wipers': ?_wipers(g['wipers'], at),
    'lights': [
      for (final l in m.lightsData)
        if (damage)
          {
            ...l,
            'position': at(l['position']),
            'direction': at(l['direction']),
            ..._beams(l, at),
            'litNode': '${l['node']}.lit',
            // (The part whose damage breaks it: at a stage, its node is
            // `<node>.<stage>`; wrecked, it is dark.)
            'damagePart': ?partOf[l['node']],
          }
        else
          {
            ...l,
            'position': at(l['position']),
            'direction': at(l['direction']),
            // (A wrecked lamp is dark: it throws nothing.)
            ..._beams(
              l,
              at,
              dark:
                  _lampAtStage(m, l['node'] as String, partOf)['litNode'] ==
                  null,
            ),
            ..._lampAtStage(m, l['node'] as String, partOf),
          },
    ],
  };
}

/// [data] with each light's halo node by its lamp's ([halos]: the lamps
/// that have one).
Map<String, Object?> _withHalos(Map<String, Object?> data, Map halos) => {
  ...data,
  'lights': [
    for (final l in (data['lights'] as List).cast<Map<String, Object?>>())
      {
        ...l,
        if (l['litNode'] != null && halos.containsKey(l['node']))
          'haloNode': '${l['node']}.halo',
      },
  ],
};

/// The wipers' data [w] in the file's space ([at]; null: none).
Map<String, Object?>? _wipers(Object? w, Object? Function(Object?) at) {
  if (w is! Map) return null;
  Map<String, Object?> turned(Map m, List<String> keys) => {
    ...m.cast<String, Object?>(),
    for (final k in keys) k: at(m[k]),
  };
  final glass = w['glass'] as Map;
  return {
    ...w.cast<String, Object?>(),
    'glass': {
      ...turned(glass, const ['out']),
      'corners': [for (final c in glass['corners'] as List) at(c)],
    },
    'blades': [
      for (final b in w['blades'] as List)
        turned(b as Map, const ['hinge', 'parked']),
    ],
    'washers': [
      for (final j in w['washers'] as List)
        turned(j as Map, const ['position', 'lands', 'direction']),
    ],
  };
}

/// Lamp [l]'s beams in the file's space ([at]); [dark]: none.
Map<String, Object?> _beams(
  Map<String, Object?> l,
  Object? Function(Object?) at, {
  bool dark = false,
}) => {
  for (final k in ['beam', 'highBeam'])
    if (l[k] case final Map<String, Object?> b)
      k: dark ? null : {...b, 'direction': at(b['direction'])},
};

/// The node and lit node of the lamp piece [node] as [m]'s design shows
/// it: at its part's stage (`<node>.<stage>`; wrecked: dark, no lit node).
Map<String, Object?> _lampAtStage(
  CarModel m,
  String node,
  Map<String, String> partOf,
) {
  final part = partOf[node];
  final stage = part == null ? DamageStage.good : damageOf(m.design, part);
  if (stage == DamageStage.good) return {'node': node, 'litNode': '$node.lit'};
  final shown = '$node.${stage.name}';
  return {
    'node': shown,
    if (stage != DamageStage.wrecked) 'litNode': '$shown.lit',
  };
}

/// Piece [p]'s node in the file: its own name, or `<name>.panel` when a
/// part that opens has that name (the panel of `door.right` stands under
/// the node `door.right` at its hinge), so no two nodes share one.
String _nodeName(CarModel m, CarPiece p) =>
    m.movers.any((mv) => mv.id == p.name) ? '${p.name}.panel' : p.name;

/// What the .glb carries of [m]'s damage (EXPORTS.md, Cars: Damage):
/// every stage of every part, the stages the design does not show hidden;
/// each stage's page.
class _DamageExport {
  _DamageExport(this.m, {required bool every}) {
    // (A grey box takes no damage; without [every], the design's stages
    // are drawn as they are and nothing else goes in.)
    if (m.page == null || !every) return;
    for (final e in source.groups.entries) {
      final part = e.key;
      final now = damageOf(m.design, part).index;
      final names = <String, List<String>>{};
      for (var s = 0; s < DamageStage.values.length; s++) {
        final pieces = source.stagePieces(part, s);
        final list = names[DamageStage.values[s].name] = <String>[];
        for (final p in pieces) {
          if (p.mesh.vertexCount == 0 || p.mesh.indices.isEmpty) continue;
          list.add(_nodeName(m, p));
          _of[p.name] = (part, s);
          if (s != now) {
            hidden.add(p);
            _hidden.add(p);
          }
        }
      }
      // What breaks off it when wrecked (an exhaust's pipes): hidden
      // always, where it was on the car, for a game to drop.
      final wrecked = DamageStage.wrecked.index;
      final loose = [
        for (final p in source.plan(part, wrecked).loosePieces(e.value))
          if (p.mesh.vertexCount > 0 && p.mesh.indices.isNotEmpty) p,
      ];
      for (final p in loose) {
        _loose[p.name] = part;
        hidden.add(p);
        _hidden.add(p);
      }
      parts[part] = {
        'label': DamagePart.of(part)!.label,
        'kind': DamagePart.of(part)!.kind.name,
        'stage': DamageStage.values[now].name,
        'nodes': names,
        if (loose.isNotEmpty)
          'loose': {
            'stage': DamageStage.wrecked.name,
            'nodes': [for (final p in loose) p.name],
            'brokeAt': [
              for (final v in source.plan(part, wrecked).breakPoints) _v3(v),
            ],
            // Each as an object to fling off: where its middle is on
            // the car (its node's place), its box and a rough weight.
            'pieces': [
              for (final p in loose)
                {'node': p.name, 'at': _v3(p.position), ...looseBody(p)},
            ],
          },
      };
    }
  }

  final CarModel m;
  late final source = DamageSource(
    m.undamaged,
    m.body.id,
    wheels: [
      for (final p in buildWheels(
        WheelSpec.of(m.design, m.body),
        m.mounts.arches,
      ))
        if (p.wheel) p,
    ],
  );

  /// The pieces of the stages not shown.
  final hidden = <CarPiece>[];
  final _hidden = Set<CarPiece>.identity();
  final _of = <String, (String, int)>{};
  final _loose = <String, String>{};
  final parts = <String, Object?>{};
  final _pages = <int, Uint32List>{};

  bool isHidden(CarPiece p) => _hidden.contains(p);

  /// [p]'s part and stage, if it is a piece of a part that takes damage.
  (String, int)? of(CarPiece p) => _of[p.name];

  /// A loose piece's box (the file's axes, metres) and a rough weight
  /// (kg: its skin as 1.5 mm steel).
  static Map<String, Object?> looseBody(CarPiece p) {
    final b = p.mesh.bounds;
    final m = p.mesh;
    var area = 0.0;
    Vector3 v(int i) => Vector3(
      m.positions[i * 3],
      m.positions[i * 3 + 1],
      m.positions[i * 3 + 2],
    );
    for (var t = 0; t + 2 < m.indices.length; t += 3) {
      final a = v(m.indices[t]);
      area +=
          (v(m.indices[t + 1]) - a).cross(v(m.indices[t + 2]) - a).length / 2;
    }
    final size = turnNoseXToZ(b[3] - b[0], b[4] - b[1], b[5] - b[2]);
    return {
      'size': [for (final c in size) _round(c.abs())],
      'massKg': _round(area * 0.0015 * 7850),
    };
  }

  /// The part [p] broke off, if it is a loose piece.
  String? looseOf(CarPiece p) => _loose[p.name];

  /// Stage [s]'s page.
  Uint32List page(int s) =>
      m.damagePages[s] ?? (_pages[s] ??= damagePage(m.page!, source, s));

  Map<String, Object?> toJson(int triangles) => {
    'stages': [for (final s in DamageStage.values) s.name],
    'labels': {for (final s in DamageStage.values) s.name: s.label},
    'parts': parts,
    'pages': {
      for (final s in DamageStage.values.skip(1)) s.name: 'car ${s.name}',
    },
    'triangles': triangles,
  };
}

/// What the .glb carries of [m]'s interior condition (EXPORTS.md, Cars:
/// Interior condition): every stage of every piece that wears, named
/// `<piece>.wear.<stage>` (like new: the pieces' own names), and every
/// door card at every stage on its door at every damage stage, the ones
/// the design does not show hidden; each stage's page.
class _WearExport {
  _WearExport(this.m, _DamageExport damage, {required bool every}) {
    final src = m.wearSource;
    if (src == null || !every) return;
    active = true;
    final now = m.wearStage;
    for (final w in InteriorWear.values) {
      final s = w.index;
      final list = src.stagePieces(
        s,
        name: s == 0 ? null : (n) => '$n.wear.${w.name}',
      );
      nodes[w.name] = [for (final p in list) p.name];
      for (final p in list) {
        _of[p] = (s, {if (p.base != null) 'wearOf': p.base});
        // (Like new and shown: the design's own pieces, already in.)
        if (s == 0 && now == 0) continue;
        pieces.add(p);
        if (s != now) _hidden.add(p);
      }
    }
    // The door cards: on each door at each of its damage stages.
    final doors = <String>{
      for (final p in m.undamaged)
        if (p.mover case final d? when d.startsWith('door.') && !p.cabin) d,
    };
    for (final door in doors) {
      final shownAt = damageOf(m.design, door).index;
      final cards = <String, Object?>{};
      // (The door at each of its stages, built once.)
      final ofDoor = {
        for (final d in DamageStage.values)
          if (d == DamageStage.good || m.page != null)
            d: d == DamageStage.good
                ? [
                    for (final p in m.undamaged)
                      if (p.mover == door && !p.cabin) p,
                  ]
                : damage.source.stagePieces(door, d.index),
      };
      for (final w in InteriorWear.values.skip(1)) {
        final byDamage = <String, String>{};
        for (final MapEntry(key: d, value: onDoor) in ofDoor.entries) {
          for (final p in src.doorCards(
            onDoor,
            w.index,
            name: (door, _) =>
                '$door.card.${w.name}'
                '${d == DamageStage.good ? '' : '.${d.name}'}',
          )) {
            byDamage[d.name] = p.name;
            _of[p] = (w.index, {'doorCardOf': door, 'onDamage': d.name});
            pieces.add(p);
            if (w.index != now || d.index != shownAt) _hidden.add(p);
          }
        }
        cards[w.name] = byDamage;
      }
      doorCards[door] = cards;
    }
  }

  final CarModel m;
  bool active = false;

  /// The pieces it adds (the design's stage shown, the rest hidden).
  final pieces = <CarPiece>[];
  final _hidden = Set<CarPiece>.identity();
  final _of = Map<CarPiece, (int, Map<String, Object?>)>.identity();
  final nodes = <String, List<String>>{};
  final doorCards = <String, Object?>{};

  bool isHidden(CarPiece p) => _hidden.contains(p);

  /// [p]'s stage and what its node says of it, if it is the interior's.
  (int, Map<String, Object?>)? of(CarPiece p) => _of[p];

  /// Stage [s]'s page.
  Uint32List page(int s) => s == m.wearStage && m.wearPage != null
      ? m.wearPage!
      : m.wearSource!.page(s);

  /// What [seat]'s node says of the stages: every version of its cushion
  /// and its back (a game setting the seat moves them all).
  Map<String, Object?> seatJson(CarSeat seat) {
    if (!active) return const {};
    List<String> all(String? n) => [
      if (n != null)
        for (final list in nodes.values)
          for (final name in list)
            if (name == n || name.startsWith('$n.wear.')) name,
    ];
    return {
      'wearNodes': {
        if (seat.cushion != null) 'cushion': all(seat.cushion),
        if (seat.back != null) 'back': all(seat.back),
      },
    };
  }

  Map<String, Object?> toJson(int triangles) => {
    'stages': [for (final w in InteriorWear.values) w.name],
    'labels': {for (final w in InteriorWear.values) w.name: w.label},
    'stage': InteriorWear.values[m.wearStage].name,
    'nodes': nodes,
    'doorCards': doorCards,
    'pages': {
      for (final w in InteriorWear.values.skip(1)) w.name: 'cabin ${w.name}',
    },
    // (A game that has the inside follow the outside: the worst damaged
    // part's stage gives the inside's.)
    'followDamage': {
      for (final d in DamageStage.values)
        d.name: InteriorWear.values[d.index].name,
    },
    'broken': m.wearSource!.brokenJson(),
    'triangles': triangles,
  };
}

/// What the .glb carries of [m]'s tyres (EXPORTS.md, Cars: Tyres): with
/// [every], every state of every wheel, the states the design does not
/// show hidden, and the sparks' flipbooks; each wheel's drops, hub, rim
/// contacts and marks.
class _TyreExport {
  _TyreExport(this.m, {required this.every}) {
    for (final a in m.mounts.arches) {
      final id = wheelIdOf(a);
      final now = tyreOf(m.design, id);
      final names = <String, List<String>>{};
      for (final s in TyreState.values) {
        if (s != now && !every) continue;
        final pieces = s == now
            ? [
                for (final p in m.pieces)
                  if (tyrePieceOf(p.name) == (id, s)) p,
              ]
            : wheelStatePieces(w, a, s);
        names[s.name] = [for (final p in pieces) p.name];
        if (s != now) {
          hidden.addAll(pieces);
          _hidden.addAll(pieces);
        }
      }
      _reach[id] = w.reach;
      _drops[id] = drops;
      double rolling(TyreState s) => w.reach - drops[s]!;
      final drop = drops[now]!;
      // (Measured on the tyre whole, whatever state it is in now.)
      final whole = [
        for (final p
            in now == TyreState.good && identical(plain, w)
                ? m.pieces.where((p) => tyrePieceOf(p.name) == (id, now))
                : wheelStatePieces(plain, a, TyreState.good))
          if (p.wheel) p,
      ];
      final room = wheelRoom(whole, m.pieces);
      wheels[id] = {
        'label': tyreWheelLabel(id),
        'state': now.name,
        'nodes': names,
        // (The piece that rolls at each state; a flat's carcass does not.)
        'rolling': {
          for (final s in names.keys) s: wheelPieceName(id, TyreState.of(s)),
        },
        'drop': {for (final e in drops.entries) e.key.name: _round(e.value)},
        'radius': {
          for (final e in drops.entries) e.key.name: _round(rolling(e.key)),
        },
        'hub': _v3(_hubOf(a)),
        // (The tyre's own, whatever spikes or covers stand out of it.)
        'width': _round(plain.width),
        // Where the bare rim meets the road, its corner sunk (outer
        // flange, inner flange): the sparks' and the gouges' place.
        'rimContacts': [for (final c in rimContacts(w, a)) _v3(c)],
        'steers': a.steers,
        // (What the design's state lets that corner down by.)
        'dropNow': _round(drop),
        // How far the tyre (whole, the car standing) can rise before it
        // meets the body (its arch's liner left out), and before it meets
        // the body or the interior parts: a game's suspension travel is
        // its own, clamped to these if it likes.
        'room': _round(room.outer),
        'roomInside': _round(room.inside),
      };
    }
  }

  final CarModel m;
  final bool every;
  late final WheelSpec w = WheelSpec.of(m.design, m.body);

  /// The same without studs, spikes or covers: what its size and its room are
  /// measured on.
  late final WheelSpec plain =
      w.armour == TyreArmour.none && w.cover == WheelArmour.none
      ? w
      : WheelSpec.of(
          m.design
              .withPart(TyreArmour.slot, 'none')
              .withPart(WheelArmour.slot, 'none'),
          m.body,
        );
  late final Map<TyreState, double> drops = tyreDrops(w);
  final wheels = <String, Object?>{};
  final _reach = <String, double>{};
  final _drops = <String, Map<TyreState, double>>{};

  /// The pieces of the states not shown.
  final hidden = <CarPiece>[];
  final _hidden = Set<CarPiece>.identity();

  bool isHidden(CarPiece p) => _hidden.contains(p);

  /// Whether the file carries the sparks' flipbooks: with every state,
  /// or a bare rim shown.
  bool get sparks =>
      every || m.design.tyres.values.contains(TyreState.rim.name);

  /// The hub's height off the road at [s] (its rolling radius).
  double rolling(TyreState s) => w.reach - drops[s]!;

  /// A studded or spiked wheel's width without them (null: any other
  /// piece's is its own).
  double? width(CarPiece p) {
    final t = tyrePieceOf(p.name);
    if (t == null || !p.wheel || identical(plain, w)) return null;
    final a = m.mounts.arches.firstWhere((a) => wheelIdOf(a) == t.$1);
    final b = wheelStatePieces(plain, a, t.$2).first.mesh.bounds;
    return b[5] - b[2];
  }

  /// A wheel's rolling radius at its state (null: not a wheel's piece).
  double? radius(CarPiece p) {
    final t = tyrePieceOf(p.name);
    if (t == null || !p.wheel) return null;
    return (_reach[t.$1] ?? w.reach) - (_drops[t.$1] ?? drops)[t.$2]!;
  }

  Vector3 _hubOf(ArchMount a) => m.pieces
      .firstWhere((p) => p.wheel && tyrePieceOf(p.name)?.$1 == wheelIdOf(a))
      .position;

  Map<String, Object?> toJson(int triangles) => {
    'states': [for (final s in TyreState.values) s.name],
    'labels': {for (final s in TyreState.values) s.name: s.label},
    'wheels': wheels,
    'triangles': triangles,
    // The skid marks each state leaves (skid_kit's mark types, in the
    // ground's set, drawn from the tyre's tread: EXPORTS.md, Skid marks).
    'tread': w.tyre.tread.id,
    'marks': tyreMarks,
    if (sparks)
      'sparks': {
        'from': 'rimContacts',
        'thrown':
            'back along the road from the contact, against the way '
            'the wheel goes, a little up; they fall',
        // Each strength from the side...
        'effects': {
          for (final e in rimSparkEffects.entries)
            e.key: sparkSidecar(sparkSide(e.value)),
        },
        // ...and the same spray end on (a camera behind or ahead).
        'endEffects': {
          for (final e in rimSparkEffects.entries)
            e.key: sparkSidecar(sparkEnd(e.value)),
        },
        // How to stand the two at a contact, whatever side the camera
        // is on.
        'place': sparkPlacement(_round(rolling(TyreState.rim))),
      },
  };
}

/// [m]'s nose parts for the file's extras (null: none fitted or shown).
Map<String, Object?>? _noseParts(CarModel m) {
  final e = ExtrasSpec.of(m.design);
  List<String> nodes(List<String> starts) => [
    for (final p in m.pieces)
      if (starts.any(
        (s) => (p.base ?? p.name) == s || (p.base ?? p.name).startsWith('$s.'),
      ))
        p.name,
  ];
  final chin = nodes(const ['chin']),
      canards = nodes(const ['canard']),
      cooler = nodes(const ['cooler.oil']),
      show = nodes(const ['cooler.show']),
      spare = nodes(const ['spare.nose']);
  if (chin.isEmpty &&
      canards.isEmpty &&
      cooler.isEmpty &&
      show.isEmpty &&
      spare.isEmpty) {
    return null;
  }
  return {
    if (chin.isNotEmpty)
      'chin': {'id': e.chin.name, 'reach': e.chin.reach, 'nodes': chin},
    if (canards.isNotEmpty) 'canards': {'id': e.canards.name, 'nodes': canards},
    if (cooler.isNotEmpty)
      'oilCooler': {'id': e.oilCooler.name, 'nodes': cooler},
    // (A front-mount intercooler on a body whose engine is not in front:
    // a show core out on the nose, its hoses looping.)
    if (show.isNotEmpty)
      'showIntercooler': {
        'id': 'front',
        'inGrille': e.grilleCore,
        'nodes': show,
      },
    if (spare.isNotEmpty) 'noseSpare': {'id': e.noseSpare.name, 'nodes': spare},
    'damagePart': 'bumper.front',
  };
}

/// [m]'s show wing for the file's extras (null: none).
Map<String, Object?>? _showWing(CarModel m) {
  final wing = AeroSpec.of(m.design).wing;
  final pieces = [
    for (final p in m.pieces)
      if ((p.base ?? p.name).startsWith('rearWing.show')) p,
  ];
  if (!wing.show || pieces.isEmpty) return null;
  return {
    'id': wing.name,
    'rise': wing.rise,
    'nodes': [for (final p in pieces) p.name],
    'on': showWingOn(m.mounts),
    'liftsWith': pieces.first.mover,
    'damagePart': 'boot',
  };
}

/// The long tail (EXPORTS.md, Cars: Long tail; null: not fitted).
Map<String, Object?>? _tailParts(CarModel m) {
  if (KitSpec.of(m.design).bumperR != RearBumper.longTail) return null;
  final nodes = [
    for (final p in m.pieces)
      if (p.stage == 0 && p.name.startsWith('bumper.rear.longTail')) p.name,
  ];
  if (nodes.isEmpty) return null;
  return {
    'longTail': {
      'nodes': nodes,
      'reach': longTailReach,
      'fin': longTailFin,
      'keepsShut': longTailKeepsShut(m.mounts, [
        for (final p in m.pieces) p.mover,
      ]),
      'damagePart': 'bumper.rear',
    },
  };
}

/// The show lamps (EXPORTS.md, Cars: Show lamps).
Map<String, Object?>? _lampParts(CarModel m) {
  final e = ExtrasSpec.of(m.design);
  if (!e.lampShow) return null;
  final body = m.design.parts['body'] ?? '';
  Map<String, Object?> entry(
    String id,
    List<String> starts,
    bool lamp, {
    String lampSwitch = 'beam',
  }) {
    final own = [
      for (final p in m.pieces)
        if (p.stage == 0 && starts.any((s) => p.name.startsWith(s))) p,
    ];
    return {
      'id': id,
      'nodes': [for (final p in own) p.name],
      if (lamp) 'lampSwitch': lampSwitch,
      // (Each length with the panel it lies on: the bumper's part, or
      // the lid's that it opens with.)
      'damageParts': {for (final p in own) p.name: damagePartOf(p, body)},
    };
  }

  return {
    if (e.dayLights != DayLights.none)
      'dayLights': entry(e.dayLights.name, const [
        'lamp.day.',
        'light.day.',
      ], true),
    if (e.noseStrip == NoseStrip.redLamps)
      'noseStrip': entry(
        e.noseStrip.name,
        const [
          'lamp.beacon.right.front',
          'lamp.beacon.left.front',
          'light.beacon.right.front',
          'light.beacon.left.front',
        ],
        true,
        lampSwitch: 'beacon',
      )
    else if (e.noseStrip != NoseStrip.none)
      'noseStrip': entry(e.noseStrip.name, const [
        'lamp.strip',
        'light.strip',
      ], true),
    if (e.rearBar != RearBar.none)
      'rearBar': entry(e.rearBar.name, const [
        'lamp.bar',
        'light.bar',
        'louvre.tail',
      ], e.rearBar == RearBar.lightBar),
  };
}

/// [m]'s side parts for the file's extras (null: none fitted).
/// What stands on the roof for show (EXPORTS.md, Cars: Roof parts).
Map<String, Object?>? _roofParts(CarModel m) {
  final e = ExtrasSpec.of(m.design);
  if (!hasRoofGear(m.design)) return null;
  List<String> nodes(List<String> starts) => [
    for (final p in m.pieces)
      if (p.stage == 0 && starts.any((s) => p.name.startsWith(s))) p.name,
  ];
  return {
    if (e.roofShow != RoofShow.none)
      'roofShow': {
        'id': e.roofShow.name,
        'nodes': nodes(const [
          'roof.fins',
          'roof.cage',
          'roof.crown',
          'roof.ball',
          'roof.horn',
        ]),
      },
    if (e.roofPoles != RoofPoles.none)
      'roofPoles': {
        'id': e.roofPoles.name,
        'nodes': nodes(const ['roof.poles']),
      },
    if (e.roofLoad != RoofLoad.none)
      'roofLoad': {
        'id': e.roofLoad.name,
        'nodes': nodes(const ['roof.load']),
        // (Doors that open up over the roof: shut under a load.)
        'keepsShut': roofLoadKeepsShut(e.roofLoad, m.mounts),
      },
    if (e.sunVisor != SunVisor.none)
      'sunVisor': {
        'id': e.sunVisor.name,
        'nodes': nodes(const ['visor.', 'light.sign.visor']),
        if (e.sunVisor == SunVisor.litSign) ...{
          'words': m.design.texts[SignTopper.text] ?? 'SHOW TONIGHT',
          'lamp': 'light.sign.visor',
          'lampSwitch': 'sign',
        },
      },
    'damagePart': 'roofGear',
  };
}

/// The part the bed parts ride on (a lid; null: the body).
String? _bedRidesOn(CarModel m) {
  for (final p in m.pieces) {
    if (!isBedGear(p.name) || p.mover == null) continue;
    if (p.mover!.startsWith('bedTop.')) continue;
    return p.mover;
  }
  return null;
}

Map<String, Object?>? _sideParts(CarModel m) {
  final e = ExtrasSpec.of(m.design);
  List<String> nodes(String start) => [
    for (final p in m.pieces)
      if ((p.base ?? p.name).startsWith('$start.')) p.name,
  ];
  final flaps = nodes('flap'), strip = nodes('moulding'), ribs = nodes('ribs');
  if (flaps.isEmpty && strip.isEmpty && ribs.isEmpty) return null;
  return {
    if (flaps.isNotEmpty) 'mudFlaps': {'id': e.mudFlaps.name, 'nodes': flaps},
    if (strip.isNotEmpty)
      'sideMoulding': {'id': e.sideMoulding.name, 'nodes': strip},
    if (ribs.isNotEmpty) 'sidePanels': {'id': e.sidePanels.name, 'nodes': ribs},
  };
}
