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
import 'package:item_kit/item_kit.dart'
    show Surf, itemAlpha, itemClearJson, straightPage;

import 'arena_data.dart';
import 'build.dart';
import 'catalogue.dart';
import 'design.dart';
import 'rail_export.dart';
import 'heights.dart';
import 'road_stunts.dart';
import 'room_items.dart';
import 'skater_art.dart';
import 'skid_grounds.dart';
import 'street_objects.dart' show fencePanelType;
import 'street_merge.dart';
import 'time_of_day.dart';
import 'vault.dart';
import 'world_far.dart' show farTrackMaterial;

const _float = 5126, _ushort = 5123, _uint = 5125;
const _arrayBuffer = 34962, _elementBuffer = 34963;

/// A colour for each corner of a mesh (sRGB, as its `colors`) that its
/// baked colours are multiplied by as light, after the light on them is
/// clamped: what a picture would have done there (a world's far versions
/// have no pictures: each corner has its surface's own colour, lit as
/// in the full tile, times its picture's colour from far off).
final glbTints = Expando<Uint32List>();

/// [v] (sRGB, 0-255) as a 16-bit linear value: COLOR_0 is linear, and
/// 8 bits of linear lose the dark colours (a room at dusk) in steps.
int _linear16(double v) {
  final x = v.clamp(0.0, 255.0) / 255;
  return (65535 *
          (x <= 0.04045 ? x / 12.92 : math.pow((x + 0.055) / 1.055, 2.4)))
      .round();
}

/// The most a ground's lit twin is brighter than the ground's own
/// picture (EXPORTS.md, "Light pools"): how far over its daytime
/// brightness a strong light can lift it at night.
const roomLitGain = 2.5;

/// The least room over its own brightness an arena area's ground needs to
/// have a lit twin at all: bright ground (sand, snow, pool paint) shows a
/// light well as it is, and a sheet of it lifted a little beside one that
/// cannot be would show the line between them. (Not the streets:
/// street_merge.dart weighs them as they are lit without this.)
const roomLitRoom = 1.3;

/// How strongly an area's lights must light a corner of the ground, all
/// on at full night (1: as bright as the day's sun makes it), for it to
/// go to its ground's lit twin.
const roomLitReach = 0.8;

/// How many times as bright a ground picture's lit twin is: at most
/// [roomLitGain], less where its own brightest texels leave less room.
double roomLitGainOf(Uint32List px) {
  final tops = [
    for (final c in px)
      math.max(c >> 16 & 0xFF, math.max(c >> 8 & 0xFF, c & 0xFF)),
  ]..sort();
  // (Room over its very brightest texel where that leaves a good
  // deal; else over all but its brightest two hundredth: those few
  // clip, a speck each.)
  final most = 255 / math.max(1, tops.last);
  final top = math.max(1, tops[(tops.length * 0.995).floor()]);
  return (most >= 1.6 ? most : 255 / top).clamp(1.0, roomLitGain);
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
      // (The clean look's streets hold only the corners they need:
      // street_merge.dart. The PS1 look's keep their small squares.)
      look == FacetLook.clean
          ? mergeStreets(buildRoomModel(d, look: look, allLooks: true))
          : buildRoomModel(d, look: look, allLooks: true),
      look: look,
    );

/// The end of the name of the file beside a room's whose windows throw
/// light: the same room, its windows dark.
const windowsDarkSuffix = '.windowsdark.glb';

/// An outdoor area set to a time of day ([RoomDesign.time]): its other
/// times' files, to go beside its .glb, by their suffixes
/// ([timeOfDaySuffix]: `.dawn.glb`, ...): the same area at each, built
/// alike, its colours baked for that time (empty: no time set).
Map<String, Uint8List> roomTimeOfDayFiles(
  RoomDesign d, {
  FacetLook look = FacetLook.ps1,
}) {
  // (Indoors: the room with its windows dark, if any throws light.)
  if (!d.outdoor && d.openings.any((o) => o.shines)) {
    return {windowsDarkSuffix: exportRoomGlb(withWindowsDark(d), look: look)};
  }
  final now = d.time;
  if (now == null || !d.hasSky) return const {};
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

/// What makes a .glb one file of a world cut in tiles (WORLD_FORMAT.md;
/// world_export.dart writes them): a tile, or the world's backdrop or
/// sky.
class GlbTile {
  const GlbTile({
    required this.at,
    required this.picture,
    required this.extras,
    this.spread = 0,
  });

  /// Where the file's (0, 0, 0) is in the world: its lights are the
  /// world's, where the world has them.
  final Vector3 at;

  /// A picture of the file ([name], its pixels, its width and height):
  /// kept outside the file, and the `uri` its image has in place of a
  /// buffer view.
  final String Function(String name, Uint32List pixels, int w, int h) picture;

  /// The file's `extras`, from what the file itself counts (`size` and
  /// `bounds` in the world's metres, `triangles`, `vertices`, the
  /// pictures' sizes, the filter, `lightPools`): in place of an area's,
  /// whose lists are the whole area's.
  final Map<String, Object?> Function(Map<String, Object?> counted) extras;

  /// How far round each corner of level ground its lamps' light is the
  /// mean of, metres each way (0: the light at the corner itself): a far
  /// block's corners are farther apart than a lamp's pool is wide, and
  /// would each have all of one or none.
  final double spread;
}

/// What a file says of [d]'s open sea (null: none): its level, its
/// sides, its nodes past the area's edge (those under [root]), how far it
/// is drawn from the area's middle, and the fog a view needs to show its
/// horizon.
Map<String, Object?>? seaGameData(RoomDesign d, RoomPart root) {
  final s = seaOf(d);
  if (s == null) return null;
  final (near, far) = roomFogRange(d);
  return {
    'id': s.water.id,
    'node': 'water_${s.water.id}',
    'level': round4(s.levels.first),
    'sides': [for (final w in s.water.sides.keys) w.name],
    'nodes': [
      for (final p in root.children)
        if (p.name.startsWith('area_sea')) p.name,
    ],
    'far': [for (final f in s.water.far) f.name],
    'radius': round4(areaSeaRadius(d)),
    'fog': {'near': round4(near), 'far': round4(far)},
  };
}

/// What a file says of [d]'s paving that lies bent over a hill
/// ([hillyPatches]; null: none). A world's tile: only those with a point
/// [inTile] says it holds (of the terrain's grid), their middles in its
/// own metres (its middle at [at]).
List<Map<String, Object?>>? bentOverHillsData(
  RoomDesign d, {
  bool Function(int i, int j)? inTile,
  Vector3? at,
}) {
  final hilly = hillyPatches(d);
  if (hilly.isEmpty) return null;
  final notes = hillyPatchNotes(d), nx = d.terrain!.nx;
  final out = [
    for (final (k, p) in hilly.indexed)
      if (inTile == null || p.points.any((q) => inTile(q % nx, q ~/ nx)))
        {
          'ground': p.ground,
          'middle': [
            round4(p.middle(d).$1 - (at?.x ?? 0)),
            round4(p.middle(d).$2 - (at?.z ?? 0)),
          ],
          'points': p.points.length,
          'offFlat': round4(p.strays),
          'note': notes[k],
        },
  ];
  return out.isEmpty ? null : out;
}

/// [m] as a .glb; [look] sets its textures' filter. [shareLists] false:
/// every mesh's lists written out again, equal or not (what the tests
/// hold the shared file against). [tile]: as one file of a world cut in
/// tiles: its pictures outside it, its extras the tile's, and every
/// mesh's `COLOR_0` a list of its own (another time's file replaces
/// them one by one).
Uint8List exportRoomModelGlb(
  RoomModel m, {
  FacetLook look = FacetLook.ps1,
  bool shareLists = true,
  GlbTile? tile,
}) {
  // (The realistic look's photo textures are always blended.)
  final nearest = look.nearest && !m.design.realistic;
  final data = BytesBuilder(copy: false);
  final views = <Map<String, Object?>>[];
  final accessors = <Map<String, Object?>>[];
  var length = 0;

  // (The lists written so far, by their use, length and hash, and the
  // accessor of each: a list equal byte for byte to one written for the
  // same use is that one again. Every tyre of a stack builds its own
  // equal lists; the file holds them once.)
  final written = <(String, int, int), List<(int, Uint8List)>>{};
  final accessorOf = <int, int>{};

  // [use]: what the list is (`POSITION`, `indices16`...); only lists of
  // one use are shared. Null: never shared.
  int view(Uint8List bytes, {int? target, String? use}) {
    if (use != null && shareLists) {
      var hash = 0;
      for (final b in bytes) {
        hash = (hash * 31 + b) & 0xFFFFFFFFFFFF;
      }
      final alike = written[(use, bytes.length, hash)] ??= [];
      for (final (i, had) in alike) {
        var k = 0;
        while (k < bytes.length && had[k] == bytes[k]) {
          k++;
        }
        if (k == bytes.length) return i;
      }
      alike.add((views.length, bytes));
    }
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
    // (One accessor a view, as glTF asks of a view with no stride. A
    // view given out again is of the same use and length, so its
    // accessor says the same.)
    if (accessorOf[view] case final had?) return had;
    accessorOf[view] = accessors.length;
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
  // (The lights whose pools can lift the ground past its own picture,
  // lit twins below: every light, on or off, of an area that has a
  // night: one whose pools are baked in now, or one with a time of day,
  // whose other times' files must have this one's meshes.)
  final strong = [
    if (m.design.hasSky && (pools.isNotEmpty || m.design.time != null))
      ...m.lights,
  ];
  // (Indoors, the soft light round each window that throws some
  // (window_build.dart), always baked: the room's own light.)
  final windows = [
    for (final l in m.lights)
      if (l.on && l.direction != null) l,
  ];
  double chan(int c, int s) => (c >> s & 0xFF) / 255;
  final nodes = <Map<String, Object?>>[];
  final cameras = <Map<String, Object?>>[];
  final meshes = <Map<String, Object?>>[];
  var triangles = 0, vertices = 0;

  // (The fixed materials, then one per object texture used: 'tex:<id>',
  // a light's 'glow:<id>', and its 'dim:<id>' (or 'dim') for while it is
  // off.)
  // (The accessor each list of a mesh is in, by the list itself.)
  final sharedLists = Map<Object, int>.identity();
  final names = [...roomGlbMaterials];
  // (The materials something of the file has.)
  final asked = <int>{};
  int materialIndex(String m) {
    // (Clear plastic exports as the windows' glass.)
    final name = m == 'clear' ? 'glass' : m;
    var i = names.indexOf(name);
    if (i < 0 &&
        (name.contains(':') ||
            name == 'backdrop' ||
            name == 'dim' ||
            name == trackClearMaterial ||
            name == farTrackMaterial ||
            name == haloMaterial ||
            name == wetShineMaterial ||
            name == skyMaterial ||
            name == skyGlowMaterial ||
            name == 'puddle')) {
      names.add(name);
      i = names.length - 1;
    }
    if (i < 0) i = names.indexOf('objects');
    asked.add(i);
    return i;
  }

  // A ground material's lit twin (`<material>~lit`; the floor's:
  // `ground:<finish>~lit`): its picture [roomLitGain] times as bright
  // (less where its own brightest texels leave less room), and that
  // gain. Null: a material with no picture.
  final lits = <String, (int, Uint32List, double)>{};
  final partLits = <String, (int, Uint32List, double)>{};
  final litOf = Map<RoomPart, (int, String, double)>.identity();
  (String, double)? litTwin(String material) {
    final name = material == 'floor'
        ? 'ground:${m.design.floor}~lit'
        : '$material~lit';
    if (lits[name] case (_, _, final g)) return (name, g);
    final t = m.textures[material];
    if (t == null) return null;
    final (f, px) = t;
    final gain = roomLitGainOf(px);
    int up(int v) => math.min(255, (v * gain).round());
    lits[name] = (
      f.size,
      Uint32List.fromList([
        for (final c in px)
          (c & 0xFF000000) |
              up(c >> 16 & 0xFF) << 16 |
              up(c >> 8 & 0xFF) << 8 |
              up(c & 0xFF),
      ]),
      gain,
    );
    return (name, gain);
  }

  // The twin [name] of a terrain's own picture, only the part of it that
  // the triangles [lit] of [mesh] show: such a picture never repeats and
  // covers a whole block of land, a lamp's pool a few metres of it.
  // Returns the twin's name and where each corner is on it. (Null: a
  // picture that repeats, or a pool as wide as the block: all of it.)
  final cut = <String>{};
  (String, Float32List)? litPart(String name, Mesh mesh, List<int> lit) {
    if (!name.startsWith('terrain:')) return null;
    final (size, px, gain) = lits[name]!;
    var u0 = 1.0, v0 = 1.0, u1 = 0.0, v1 = 0.0;
    for (final i in lit) {
      final u = mesh.uvs[i * 2], v = mesh.uvs[i * 2 + 1];
      u0 = math.min(u0, u);
      v0 = math.min(v0, v);
      u1 = math.max(u1, u);
      v1 = math.max(v1, v);
    }
    if (u0 < 0 || v0 < 0 || u1 > 1 || v1 > 1) return null;
    // (Some of what is round it too, and whole steps of 64 texels, for
    // its smaller copies.)
    const step = 64, round = 32;
    int from(double v) =>
        math.max(0, ((v * size - round) / step).floor() * step);
    int to(double v) => ((v * size + round) / step).ceil() * step;
    final side = math.max(to(u1) - from(u0), to(v1) - from(v0));
    if (side >= size) return null;
    final x = math.min(from(u0), size - side);
    final y = math.min(from(v0), size - side);
    final part = Uint32List(side * side);
    for (var r = 0; r < side; r++) {
      part.setRange(r * side, (r + 1) * side, px, (y + r) * size + x);
    }
    // (One to a block's part of the land; were there more, each its own.)
    var own = name;
    for (var k = 2; !cut.add(own); k++) {
      own = '$name$k';
    }
    partLits[own] = (side, part, gain);
    final uv = Float32List(mesh.uvs.length);
    for (final i in lit) {
      uv[i * 2] = (mesh.uvs[i * 2] * size - x) / side;
      uv[i * 2 + 1] = (mesh.uvs[i * 2 + 1] * size - y) / side;
    }
    return (own, uv);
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
    // (As the part's node turns it: a [Quaternion]'s own `rotated` goes the
    // other way round.)
    final turn = Matrix4.compose(
      Vector3.zero(),
      world,
      Vector3.all(1),
    ).getRotation();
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
        (!isBackdropMaterial(p.material) &&
            p.material != 'puddle' &&
            !p.material.startsWith(castMaterial) &&
            p.material != haloMaterial &&
            p.material != wetShineMaterial &&
            p.material != shadowMaterial &&
            p.material != skyMaterial &&
            p.material != skyGlowMaterial &&
            p.material != farTrackMaterial &&
            p.extras['glow'] != true &&
            !_glowish(p.material) &&
            !ownLit(p.material) &&
            itemMaterialOf(p.material) == null);
    final colours = Uint16List(n * 4);
    final tints = glbTints[mesh];
    // (Ground under a strong light at night: what the light makes of
    // each corner before it is clamped, for its lit twin below.)
    final twin = baked && strong.isNotEmpty && at != null && p.layer < 0
        ? litTwin(material ?? p.material)
        : null;
    final raw = twin == null ? null : Float64List(n * 3);
    // (An arena's floodlights over its open ground: [roomLitRoom].)
    final arenaGround =
        m.design.arenas.isNotEmpty && p.extras['street'] == null;
    // (How strongly the area's lights would light each corner at full
    // night, all of them on: which corners go to the twin. The same at
    // every time of day and with the lights off, so every time's file
    // has the same meshes, corner for corner, and a game can blend
    // their colours.)
    final reach = twin == null || at == null ? null : Float64List(n);
    if (reach != null) {
      for (var i = 0; i < n; i++) {
        final nn = turn.transformed(
          Vector3(
            mesh.normals[i * 3],
            mesh.normals[i * 3 + 1],
            mesh.normals[i * 3 + 2],
          ),
        );
        final w = at!.transform3(
          Vector3(
            mesh.positions[i * 3],
            mesh.positions[i * 3 + 1],
            mesh.positions[i * 3 + 2],
          ),
        );
        var sum = 0.0;
        for (final l in strong) {
          if (l.objectId == owner) continue;
          final r = l.tag.range;
          final dx = l.position.x - w.x,
              dy = l.position.y - w.y,
              dz = l.position.z - w.z;
          final d2 = dx * dx + dy * dy + dz * dz;
          if (d2 > 16 * r * r) continue;
          final dist = math.sqrt(d2) + 1e-6;
          sum +=
              math.max(0.0, (nn.x * dx + nn.y * dy + nn.z * dz) / dist) *
              RoomView.lightIntensity *
              l.tag.power *
              l.tag.beamAt(dy / dist) /
              (1 + d2 / (r * r) * 4);
        }
        reach[i] = sum;
      }
    }
    for (var i = 0; i < n; i++) {
      final c = cols == null ? 0xFFFFFFFF : cols[i];
      var kr = 1.0, kg = 1.0, kb = 1.0;
      List<int>? around;
      if (baked) {
        final nn = turn.transformed(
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
        // (The day's light alone lifts ground to its own picture and no
        // further, as [ch] has it: a lit twin's too, whose picture could
        // show more, or a paler patch would lie round every lamp by day.
        // Only the lamps go past it.)
        if (raw != null) {
          double most(double k, int s) =>
              math.min(k, 1 / math.max(1e-6, chan(c, s) * chan(shade, s)));
          kr = most(kr, 16);
          kg = most(kg, 8);
          kb = most(kb, 0);
        }
        // (Ground whose corners are far apart: the light round each.)
        final wide = tile?.spread ?? 0;
        if (pools.isNotEmpty && at != null && wide > 0 && nn.y > 0.7) {
          final w = at.transform3(
            Vector3(
              mesh.positions[i * 3],
              mesh.positions[i * 3 + 1],
              mesh.positions[i * 3 + 2],
            ),
          );
          final near = [
            for (final l in pools)
              if (l.objectId != owner &&
                  (l.position.x - w.x).abs() < 4 * l.tag.range + wide &&
                  (l.position.z - w.z).abs() < 4 * l.tag.range + wide)
                l,
          ];
          final sum = [0.0, 0.0, 0.0];
          const side = 8;
          for (var s = 0; s < side * side; s++) {
            final ox = ((s % side + 0.5) / side * 2 - 1) * wide;
            final oz = ((s ~/ side + 0.5) / side * 2 - 1) * wide;
            final light = [kr, kg, kb];
            for (final l in near) {
              final r = l.tag.range;
              final dx = l.position.x - w.x - ox;
              final dy = l.position.y - w.y + (nn.x * ox + nn.z * oz) / nn.y;
              final dz = l.position.z - w.z - oz;
              final d2 = dx * dx + dy * dy + dz * dz;
              if (d2 > 16 * r * r) continue;
              final dist = math.sqrt(d2) + 1e-6;
              final k =
                  math.max(0.0, (nn.x * dx + nn.y * dy + nn.z * dz) / dist) *
                  RoomView.lightIntensity *
                  l.tag.power *
                  l.tag.beamAt(dy / dist) *
                  night /
                  (1 + d2 / (r * r) * 4);
              for (var j = 0; j < 3; j++) {
                light[j] += chan(l.tag.colour, 16 - j * 8) * k;
              }
            }
            for (var j = 0; j < 3; j++) {
              sum[j] += _linear16((c >> (16 - j * 8) & 0xFF) * light[j]);
            }
          }
          around = [for (final v in sum) (v / side / side).round()];
        } else if (pools.isNotEmpty && at != null) {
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
                l.tag.beamAt(dy / dist) *
                night /
                (1 + d2 / (r * r) * 4);
            kr += chan(l.tag.colour, 16) * k;
            kg += chan(l.tag.colour, 8) * k;
            kb += chan(l.tag.colour, 0) * k;
          }
        }
        if (windows.isNotEmpty && at != null) {
          final w = at.transform3(
            Vector3(
              mesh.positions[i * 3],
              mesh.positions[i * 3 + 1],
              mesh.positions[i * 3 + 2],
            ),
          );
          for (final l in windows) {
            final v = l.position - w;
            final dist = v.length + 1e-6, r = l.tag.range;
            final k =
                math.max(0.0, nn.dot(v) / dist) *
                RoomView.lightIntensity *
                l.tag.power *
                lightCone(l, -v.x / dist, -v.y / dist, -v.z / dist) /
                (1 + dist * dist / (r * r) * 4);
            kr += chan(l.tag.colour, 16) * k;
            kg += chan(l.tag.colour, 8) * k;
            kb += chan(l.tag.colour, 0) * k;
          }
        }
      }
      // (A colour [shade] multiplies in before the light is clamped, as
      // the Creator's renderer has it: a dark glow part's dim shade.)
      int ch(int v, double k, int s) => _linear16(v * k * chan(shade, s));
      if (raw != null) {
        // (The sky's own light has stopped at the picture's full
        // brightness above: only what a lamp adds goes past it. On an
        // arena's ground a corner its lamps don't reach stays there too,
        // as on the plain triangles beside these, so the two meet without
        // a line.)
        double lift(int v, double k, int s) {
          final full = v * k * chan(shade, s);
          return arenaGround && reach![i] <= roomLitReach
              ? math.min(255, full)
              : full;
        }

        raw[i * 3] = lift(c >> 16 & 0xFF, kr, 16);
        raw[i * 3 + 1] = lift(c >> 8 & 0xFF, kg, 8);
        raw[i * 3 + 2] = lift(c & 0xFF, kb, 0);
      }
      colours[i * 4] = ch(c >> 16 & 0xFF, kr, 16);
      colours[i * 4 + 1] = ch(c >> 8 & 0xFF, kg, 8);
      colours[i * 4 + 2] = ch(c & 0xFF, kb, 0);
      if (around != null) colours.setAll(i * 4, around);
      colours[i * 4 + 3] = 0xFFFF;
      if (tints != null) {
        final t = tints[i];
        for (final (k, s) in const [(0, 16), (1, 8), (2, 0)]) {
          colours[i * 4 + k] =
              (colours[i * 4 + k] * linearChannel(t >> s & 0xFF)).round();
        }
      }
    }
    final b = mesh.bounds;
    final big = n > 65535;
    // (Two meshes of the very same lists, as a street and its wet film:
    // the file holds each list once.)
    final position = sharedLists[mesh.positions] ??= accessor(
      view(bytesOf(mesh.positions), target: _arrayBuffer, use: 'POSITION'),
      _float,
      n,
      'VEC3',
      min: [for (final v in Float32List.fromList(b.sublist(0, 3))) v],
      max: [for (final v in Float32List.fromList(b.sublist(3, 6))) v],
    );
    final normal = sharedLists[mesh.normals] ??= accessor(
      view(bytesOf(mesh.normals), target: _arrayBuffer, use: 'NORMAL'),
      _float,
      n,
      'VEC3',
    );
    final uv = sharedLists[mesh.uvs] ??= accessor(
      view(bytesOf(mesh.uvs), target: _arrayBuffer, use: 'TEXCOORD_0'),
      _float,
      n,
      'VEC2',
    );
    Map<String, Object?> primitive(
      Uint16List cols,
      List<int> ix,
      int mat, [
      Float32List? own,
    ]) => {
      'attributes': {
        'POSITION': position,
        'NORMAL': normal,
        'TEXCOORD_0': own == null
            ? uv
            : accessor(
                view(bytesOf(own), target: _arrayBuffer, use: 'TEXCOORD_0'),
                _float,
                n,
                'VEC2',
              ),
        'COLOR_0': accessor(
          view(
            bytesOf(cols),
            target: _arrayBuffer,
            use: tile == null ? 'COLOR_0' : null,
          ),
          _ushort,
          n,
          'VEC4',
          normalized: true,
        ),
      },
      'indices': sharedLists[ix] ??= accessor(
        view(
          big
              ? bytesOf(Uint32List.fromList(ix))
              : bytesOf(Uint16List.fromList(ix)),
          target: _elementBuffer,
          use: big ? 'indices32' : 'indices16',
        ),
        big ? _uint : _ushort,
        ix.length,
        'SCALAR',
      ),
      'material': mat,
    };
    // The triangles a light lifts past what the ground's own picture can
    // show (COLOR_0 only darkens a picture: a pool on dark asphalt would
    // stop at the asphalt's daytime grey, and not read as light): they
    // go to a mesh of their own in the material's lit twin, the same
    // picture [gain] times as bright, its colours that much lower, so
    // the two meet without a seam and the pool has room to shine.
    var rest = mesh.indices as List<int>;
    if (twin != null && raw != null) {
      var (name, gain) = twin;
      bool over(int v) => reach![v] > roomLitReach;
      final lit = <int>[], plain = <int>[];
      final ix = mesh.indices;
      for (var t = 0; t + 2 < ix.length; t += 3) {
        (over(ix[t]) || over(ix[t + 1]) || over(ix[t + 2]) ? lit : plain)
            .addAll([ix[t], ix[t + 1], ix[t + 2]]);
      }
      if (lit.isNotEmpty && gain > (arenaGround ? roomLitRoom : 1.02)) {
        final cols = Uint16List(n * 4);
        for (var i = 0; i < n; i++) {
          for (var k = 0; k < 3; k++) {
            cols[i * 4 + k] = _linear16(raw[i * 3 + k] / gain);
          }
          cols[i * 4 + 3] = 0xFFFF;
        }
        final part = litPart(name, mesh, lit);
        if (part != null) name = part.$1;
        meshes.add({
          'name': '${p.name}_lit',
          'primitives': [primitive(cols, lit, materialIndex(name), part?.$2)],
        });
        litOf[p] = (meshes.length - 1, name, gain);
        rest = plain;
        if (rest.isEmpty) return null;
      }
    }
    meshes.add({
      'name': bake ? '${p.name}_off' : p.name,
      'primitives': [
        primitive(colours, rest, materialIndex(material ?? p.material)),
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
    // (A halo under its glow part hides with that part, not by itself.)
    final withGlow = p.extras['withGlow'] == true;
    final hides = (p.extras['visible'] == false && !withGlow) || dark;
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
    // (The sky is no part of the place's size.)
    final sky = p.material == skyMaterial || p.material == skyGlowMaterial;
    if (!hidden && !sky && (mesh != null || litOf.containsKey(p))) bound();
    final kids = <int>[];
    // (Its triangles under a strong light: a node of their own under
    // it, `<name>_lit`, in the lit twin of its material, and of each of
    // a street's two looks.)
    if (litOf[p] case (final lm, final name, final gain)) {
      nodes.add({
        'name': '${p.name}_lit',
        'mesh': lm,
        'extras': {
          'litOf': p.name,
          'gain': round4(gain),
          'material': name,
          if (p.layer != 0) 'layer': p.layer,
          for (final k in const ['dry', 'wet'])
            if (p.extras[k] case final String look)
              if (litTwin(look) case (final twin, _)) k: twin,
          if (hidden) 'visible': false,
        },
        if (hidden)
          'extensions': {
            'KHR_node_visibility': {'visible': false},
          },
      });
      for (final k in const ['dry', 'wet']) {
        if (p.extras[k] case final String look) {
          if (litTwin(look) case (final twin, _)) materialIndex(twin);
        }
      }
      kids.add(nodes.length - 1);
    }
    for (final c in p.children) {
      if (!c.visible || c.stub) continue;
      final i = add(c, world, at, hidden, owner);
      kids.add(i);
      if (darkOf[i] case final d?) kids.add(d);
    }
    // (A glow part: its materials lit and dark, by index.)
    var extras = p.extras;
    if (withGlow) extras = {...extras}..remove('visible');
    // (A ground layer under the rest: the floor, a terrain, streets,
    // tracks. engine3d's loader draws it as the Creator does.)
    if (p.layer != 0) extras = {...extras, 'layer': p.layer};
    // (A far backdrop: its rows drawn far to near where they overlap, as
    // the Creator draws them. engine3d's loader reads it: Node.sortGroup.)
    if (isBackdropMaterial(p.material)) {
      extras = {...extras, 'sortGroup': roomBackdropSortGroup};
    }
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
    // (The battle cameras: glTF cameras, looking down the node's -z.)
    int? camera;
    if (p.name == 'battle_camera' || p.name == 'battle_camera_close') {
      cameras.add({
        'name': p.name,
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
    tile == null ? Matrix4.identity() : Matrix4.translation(tile.at),
    false,
  );

  final images = <Map<String, Object?>>[];
  // (A picture of the file: in its buffer, or outside it for a tile.)
  Map<String, Object?> image(String name, Uint32List px, int w, int h) => {
    'name': name,
    'mimeType': 'image/png',
    if (tile == null)
      'bufferView': view(argbToPng(px, w, h))
    else
      'uri': tile.picture(name, px, w, h),
  };
  // (Each picture's size, by its name: the extras' `textureSizes`.)
  final sizes = <String, List<int>>{};
  // (The ground just past an area's edge is the floor's picture.)
  const pastEdge = 'backdrop:ground';
  // (One file of a world has only those something in it uses.)
  final own = [
    for (final key in const ['floor', 'walls', 'ceiling'])
      if (tile == null ||
          asked.contains(names.indexOf(key)) ||
          key == 'floor' && names.contains(pastEdge))
        key,
  ];
  for (final key in own) {
    final (f, px) = m.textures[key]!;
    sizes[key] = [f.size, f.size];
    images.add(image(key, px, f.size, f.size));
  }
  final texNames = [
    for (final n in names)
      if (n.contains(':') && itemMaterialOf(n) == null && n != pastEdge) n,
  ];
  // (Each picture once: a texture's 'tex:', 'glow:' and 'dim:' materials
  // share its picture, named 'tex:<id>'; a ground's by its own name.)
  String pictureOf(String n) =>
      m.textures.containsKey(n) ||
          lits.containsKey(n) ||
          partLits.containsKey(n)
      ? n
      : 'tex:${n.split(':').last}';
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
    // (A ground's lit twin: its picture, brighter.)
    if (partLits[n] ?? lits[n] case (final size, final px, _)) {
      sizes[n] = [size, size];
      images.add(image(n, px, size, size));
      continue;
    }
    // (Outdoor ground, 'ground:<finish>': the finish's texture.)
    if (m.textures[n] case (final f, final px)) {
      sizes[n] = [f.size, f.size];
      images.add(image(n, px, f.size, f.size));
      continue;
    }
    final t = roomTexture(n.split(':').last)!;
    sizes[n] = [t.w, t.h];
    images.add(image(n, t.pixels, t.w, t.h));
  }
  for (final n in itemImages) {
    final im = m.items[n.substring(5)]!;
    sizes[n] = [im.pageSize, im.pageSize];
    images.add(image(n, straightPage(im), im.pageSize, im.pageSize));
  }
  Map<String, Object?> material(String name) {
    if (itemMaterialOf(name) case (final id, final how)) {
      final im = m.items[id]!;
      final alpha = itemAlpha(im, how);
      return {
        'name': name,
        'pbrMetallicRoughness': {
          'baseColorTexture': {
            'index':
                own.length + pictures.length + itemImages.indexOf('item:$id'),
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
        if (itemClearJson(im, how) case final look?) 'extras': {'clear': look},
      };
    }
    var tex = own.indexOf(name);
    if (name == pastEdge) tex = 0;
    if (texNames.contains(name)) {
      tex = own.length + pictures.indexOf(pictureOf(name));
    }
    final dim = name == 'dim' || name.startsWith('dim:');
    return {
      'name': name,
      'pbrMetallicRoughness': {
        if (tex >= 0) 'baseColorTexture': {'index': tex},
        if (name == 'glass') 'baseColorFactor': [1, 1, 1, 0.35],
        if (name == trackClearMaterial)
          'baseColorFactor': [1, 1, 1, trackClearAlpha],
        if (dim) 'baseColorFactor': [roomGlbDim, roomGlbDim, roomGlbDim, 1],
        'metallicFactor': 0,
        'roughnessFactor': 1,
      },
      'extensions': {'KHR_materials_unlit': <String, Object?>{}},
      if (name == 'glass' ||
          name == trackClearMaterial ||
          name == haloMaterial ||
          name == wetShineMaterial ||
          name == skyGlowMaterial ||
          name.startsWith(castMaterial) ||
          name == shadowMaterial)
        'alphaMode': 'BLEND',
      // (A mural: cut out where its wall shows.)
      if (name.startsWith('tex:mural_') ||
          name.startsWith('tex:rp_mural_')) ...{
        'alphaMode': 'MASK',
        'alphaCutoff': 0.5,
      },
      // (A race track's see-through deck, as engine3d draws it.)
      if (name == trackClearMaterial)
        'extras': {
          'clear': {
            'tint': trackClear.tint,
            'cover': trackClear.cover,
            'edge': trackClear.edge,
            'shine': trackClear.shine,
          },
        },
      // (A shadow: what is under it multiplied by its picture, as
      // engine3d's clear surfaces filter; white changes nothing.)
      if (name == shadowMaterial)
        'extras': {
          'clear': {
            'tint': shadowClear.tint,
            'cover': shadowClear.cover,
            'edge': shadowClear.edge,
            'shine': shadowClear.shine,
          },
          'blend': 'multiply',
        },
      if (name == 'glass' ||
          name == trackClearMaterial ||
          name == 'backdrop' ||
          name == haloMaterial ||
          name.startsWith(castMaterial) ||
          name == skyMaterial ||
          name == skyGlowMaterial)
        'doubleSided': true,
      // (A light's halo: its colours (COLOR_0) added to what is behind
      // it, as engine3d's glowing clear surfaces are; black adds
      // nothing.)
      // (The sky's clouds: its colours as they are, no fog on them.)
      // (The far backdrop too: its haze is in its colours.)
      if (name == skyMaterial || isBackdropMaterial(name))
        'extras': {'fogged': false},
      if (name == haloMaterial ||
          name.startsWith(castMaterial) ||
          name == wetShineMaterial ||
          name == skyGlowMaterial)
        'extras': {
          'clear': {
            for (final c in [
              name.startsWith(castMaterial)
                  ? castClear
                  : name == haloMaterial
                  ? haloClear
                  : name == skyGlowMaterial
                  ? skyGlowClear
                  : wetShineClear,
            ]) ...{
              'tint': c.tint,
              'cover': c.cover,
              'edge': c.edge,
              'shine': c.shine,
              'glow': true,
              if (c.ground) 'ground': true,
            },
          },
          'blend': 'add',
          if (name == skyGlowMaterial) 'fogged': false,
        },
    };
  }

  final d = m.design;
  // (A tile's: what the file itself counts, and the rest the tile's own.)
  Map<String, Object?> tileExtras() => tile!.extras({
    ...box.toJson(),
    'triangles': triangles,
    'vertices': vertices,
    'textureSize': sizes.values.expand((s) => s).fold<int>(0, math.max),
    'textureSizes': sizes,
    'textureFilter': nearest ? 'nearest' : 'linear',
    'render': renderLookJson(nearest: nearest),
    'vertexColors': 'COLOR_0 = baked light, sRGB shade decoded to linear',
    if (pools.isNotEmpty)
      'lightPools': {
        'night': round4(night),
        'lights': [for (final l in pools) 'obj_${l.objectId}'],
      },
  });
  final json = <String, Object?>{
    'asset': {
      'version': '2.0',
      'generator': 'Flutter-apps room_kit (room glTF export)',
    },
    'extras': tile != null
        ? tileExtras()
        : {
            'room': d.name,
            'kind': RoomDesign.kind,
            'look': look.name,
            if (m.design.realistic) 'style': m.design.style.name,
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
            // (The wall that differs, the lower band and the mouldings.)
            if (!d.trim.plain) 'wallTrim': d.trim.toJson(),
            // (The lamps' brightness and reach, already in each lamp's own
            // `light`, and the room's own light, already baked in.)
            if (d.lamps != RoomLamps.standard) ...{
              'lamps': d.lamps.toJson(),
              if (!d.outdoor) 'light': ?m.root.extras['light'],
            },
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
            // (A walled yard: no ceiling, whole walls this thick, a sky.)
            if (d.openSky) ...{
              'openSky': true,
              'sky': colourHex(d.sky),
              'wallThickness': roomWallDepth(d),
            },
            // (The sky's fade to the horizon and its glow: room_sky.dart.)
            if (d.hasSky && d.skyFade != null) 'skyFade': d.skyFade!.toJson(),
            'levels': [
              {'level': 0, 'height': 0},
              if (d.decks.isNotEmpty) {'level': 1, 'decks': d.decks.length},
            ],
            'decks': [for (final k in d.decks) deckInfo(d, k)],
            // (Pits, and where a room with heights is solid and walked:
            // heights.dart.)
            if (hasHeights(d)) ...{
              'pits': [for (final p in d.pits) pitInfo(d, p)],
              'walk': roomWalkSurfaces(d),
              'solids': roomSolids(d),
            },
            // (Outdoor ground, version 4: the patches (the last on top: a
            // cell's height is its patch's plane, else 0) and the paths.)
            if (d.areas.isNotEmpty)
              'areas': [for (final a in d.areas) a.toJson()],
            if (d.paths.isNotEmpty)
              'paths': [for (final p in d.paths) p.toJson()],
            // (A terrain, version 5: its grid of heights; the heights and
            // paint themselves are in the design's `terrain`.)
            // (The far backdrop round the area: its kind and its node.)
            if (d.outdoor && d.backdrop != AreaBackdrop.none)
              'backdrop': {'kind': d.backdrop.name, 'node': 'area_backdrop'},
            // (The open sea past its edge.)
            'sea': ?seaGameData(d, m.root),
            // (What is in the sky: its node (a game keeps it round its camera
            // and draws it first), its parts, and each time of day's look of
            // them: the clouds' colours, the stars' strength, where the sun
            // and the moon stand and their colours.)
            if (d.hasSky) ...{
              // (The light it is baked with, as on its root node, and what a
              // game puts on the things it adds.)
              'light': ?m.root.extras['light'],
              'skyThings': {
                'node': skyNode,
                'radius': round4(skyRadius(d)),
                'parts': ['sky_stars', 'sky_sun', 'sky_moon', 'sky_clouds'],
                'now': SkyLook.of(d).toJson(),
                'times': {
                  for (final t in DayTime.values)
                    t.name: SkyLook.at(t).toJson(),
                },
              },
            },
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
                // (Paving painted over land too hilly to lay it flat.)
                'bentOverHills': ?bentOverHillsData(d),
              },
            // (A battle set-up: its spots, camera and backdrop by node name.)
            if (d.battle case final b?)
              'battle': {
                'party': [
                  for (var i = 0; i < b.party.length; i++) 'battle_party_$i',
                ],
                'enemies': [
                  for (var i = 0; i < b.enemies.length; i++) 'battle_enemy_$i',
                ],
                // (Where vehicles stand parked, when the set-up has any.)
                if (b.vehicles.isNotEmpty)
                  'vehicles': [
                    for (var i = 0; i < b.vehicles.length; i++)
                      'battle_vehicle_$i',
                  ],
                'camera': 'battle_camera',
                if (b.closeCamera != null) 'closeCamera': 'battle_camera_close',
                if (b.huge != null) 'huge': 'battle_huge',
                if (b.vehicles.isNotEmpty)
                  'vehicles': [
                    for (var i = 0; i < b.vehicles.length; i++)
                      'battle_vehicle_$i',
                  ],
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
                    'surface': [
                      for (final l in w.levels) (l * 1000).round() / 1000,
                    ],
                  },
              ],
            'triangles': triangles,
            'vertices': vertices,
            'textureSize': sizes.values.expand((s) => s).fold(0, math.max),
            'textureSizes': sizes,
            'textureFilter': nearest ? 'nearest' : 'linear',
            'render': renderLookJson(nearest: nearest),
            'vertexColors':
                'COLOR_0 = baked light, sRGB shade decoded to linear',
            // (The windows that throw light: their casts, switched by a
            // game, their colours and the soft light baked round each;
            // the same room with them dark is a file beside it.)
            if (windowLightData(m) case final ws when ws.isNotEmpty)
              'windowLights': {'windows': ws, 'darkFile': windowsDarkSuffix},
            // (At night: the pools of the lights on, baked into COLOR_0 as
            // strongly as it is night; a game lighting them itself does not
            // light them twice.)
            if (pools.isNotEmpty)
              'lightPools': {
                'night': round4(night),
                'lights': {for (final l in pools) l.node}.toList(),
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
                    trackGameData(
                      l,
                      skidSet: roomGroundSkidSet(d, l.track.surface),
                    ),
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
            if ([
                  ...breakables(d),
                  ...wallBreakables(m.root),
                  ...closureBreakables(d),
                  ...arenaBreakables(d),
                ]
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
            // (Guardrails and bridges' parapets that break: each run's
            // sections, and the pieces' hidden nodes, rail_export.dart.)
            if (railGameData(d, m.root.children) case final rails?)
              'railRuns': {...rails, 'pieces': railPieceList(m.root)},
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
              if (liningGameData(d) case final ls when ls.isNotEmpty)
                'linings': ls,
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
            // (Arenas: each one's edge, walls, gates, start and respawn
            // places, and the hidden loose chunks its walls throw,
            // arena_data.dart.)
            if (arenaGameData(d) case final all when all.isNotEmpty)
              'arenas': {
                'arenas': all,
                'pieces': {
                  for (final p in m.root.children)
                    if (p.name == 'arena_pieces')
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
            // (The lighting look it was shown in: EXPORTS.md, Lighting.)
            if (d.lighting != null) 'lighting': d.lighting,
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
    if (roomObjectType(o.type) case final t?)
      if (breaksJson(t, o) case final b?)
        {'node': 'obj_${o.id}', 'object': o.type, ...b},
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
