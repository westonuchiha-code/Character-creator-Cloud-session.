/// A [RoomDesign] built: plain data first ([buildRoomModel]: meshes and
/// texture pixels, which can cross isolates and go into a .glb), then a
/// scene ([instantiateRoom]: engine3d nodes, textures, lights).
///
/// engine3d has no depth buffer (it sorts triangles), so the floor is
/// drawn first (layer -2), rugs next (-1), and the walls on the camera's
/// side are cut away to a low stub ([RoomView.cutaway]) so they never
/// hide the room or sort wrongly over it.
library;

import 'low_detail.dart';

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart' show FacetLook, fewColours;
import 'package:engine3d/engine3d.dart';
import 'package:item_kit/item_kit.dart' show ItemModel;
import 'package:landscape/landscape.dart' show mixColor, noise;

import 'arena_data.dart';
import 'break_pieces.dart';
import 'catalogue.dart';
import 'colourways.dart';
import 'design.dart';
import 'finishes.dart';
import 'wet_ground.dart';
import 'ground_edges.dart';
import 'ground_variety.dart';
import 'night_art.dart';
import 'window_looks.dart';
import 'pack_art.dart' show to15;
import 'shadow_art.dart';
import 'mesh_tags.dart';
import 'near_grid.dart';
import 'nature_photos.dart'
    show
        buildingFinish,
        copingFinish,
        foamFinish,
        panelledFinish,
        streetPaint,
        waterFinish;
import 'platform_fit.dart';
import 'platform_motion.dart';
import 'puddles.dart';
import 'region.dart';
import 'rail_export.dart' show railGameData;
import 'realistic_look.dart';
import 'realistic_pictures.dart' show softLight;
import 'round_normals.dart';
import 'road_lead.dart' show joinRuns;
import 'room_cars.dart';
import 'room_items.dart';
import 'rules.dart';
import 'shop_signs.dart';
import 'skater_art.dart';
import 'skater_objects.dart' show cutoutMesh;
import 'street_objects.dart'
    show
        fencePanelType,
        hoardingPanelType,
        liningSpanType,
        LiningPoint,
        poleWirePoints,
        poleWiresType,
        hillFaceType,
        hillTopRough;
import 'solids.dart';
import 'snow_ground.dart'
    show frostedWall, iceFinish, slushRoadFinish, slushedPaint, snowyGround;
import 'vault.dart';
import 'world_far.dart' show pictureMean;
import 'walk_platforms.dart';
import 'windows.dart';

part 'area_backdrop_build.dart';
part 'arena_build.dart';
part 'bank_build.dart';
part 'battle_build.dart';
part 'break_build.dart';
part 'building_breaks.dart';
part 'building_build.dart';
part 'closure_build.dart';
part 'edge_build.dart';
part 'fence_build.dart';
part 'ground_build.dart';
part 'deck_build.dart';
part 'halo_build.dart';
part 'shadow_build.dart';
part 'wet_shine_build.dart';
part 'wall_trim_build.dart';
part 'window_build.dart';
part 'landform_build.dart';
part 'lining_build.dart';
part 'openings.dart';
part 'pit_build.dart';
part 'puddle_build.dart';
part 'sea_build.dart';
part 'realistic_build.dart';
part 'rail_build.dart';
part 'rough_build.dart';
part 'snow_build.dart';
part 'street_build.dart';
part 'track_build.dart';
part 'sky_track_build.dart';
part 'wire_build.dart';
part 'terrain_build.dart';
part 'tunnel_build.dart';
part 'viaduct_build.dart';
part 'hill_build.dart';
part 'mural_build.dart';
part 'sky_build.dart';

/// The engine's sort groups a room draws in ([Node.sortGroup]): where
/// its walls, doors, windows and objects overlap on screen the nearer is
/// drawn over the farther, at every angle (sorting by triangle middles
/// alone showed a TV's back through its screen as a triangle, a cabinet's
/// front through its door). Rugs (layer -1) sort among themselves; the
/// floor (layer -2) is drawn first and needs none. A far backdrop
/// (layer -3) sorts in a group of its own: its rows stand one behind
/// another round the area with windows and lights on them, over a skirt
/// of ground, and sorted by their triangles' middles a far row's big
/// faces came out over a near row's, the ground through the hills and a
/// window behind its own wall.
const roomSortGroup = 2, roomCoverSortGroup = 3, roomBackdropSortGroup = 4;

/// Gaps between a room's layers that still decide the order (see
/// [Node.sortSlack]): every layer of an object stands at least 2 mm off
/// the one under it (docs/MODEL_RULES.md).
const roomSortSlack = 0.0005;

/// [p]'s sort group by its layer.
int roomSortGroupOf(int layer) => layer >= 0
    ? roomSortGroup
    : layer == -1
    ? roomCoverSortGroup
    : layer == -3
    ? roomBackdropSortGroup
    : 0;

/// A light's shade while it is off: its colours this much darker.
const dimColour = 0xFF8C8C8C;

/// The Room Creator's light (its scene's ambient, sun colour and the way
/// the sun shines), also baked into a room .glb's `COLOR_0`.
const roomAmbient = 0xFF6A6C74, roomSunColour = 0xFFE8E2D6;
final roomSunDirection = Vector3(-0.3, -1, -0.5);

/// How far a door swings open (radians).
const doorOpenAngle = 1.4;

/// How far door [o] of [d] can swing open (radians, up to
/// [doorOpenAngle]) before its leaf would pass through a wall, or an
/// object, standing in its sweep. A leaf that is clear all the way round
/// swings the whole [doorOpenAngle].
double doorSwingLimit(RoomDesign d, RoomOpening o) {
  if (!o.hinged) return doorOpenAngle;
  final own = d.runOf(o);
  if (own == null) return doorOpenAngle;
  const c = RoomDesign.cell;
  final t = roomWallDepth(d);
  final hw = d.widthM / 2, hd = d.depthM / 2;
  final f = _wallFrame(d, own);
  final inset = o.style == null ? 0.0 : openingInset;
  final a = f.u(o.at), b = f.u(o.at + o.width);
  final u0 = math.min(a, b) + inset, u1 = math.max(a, b) - inset;
  final dir = o.hingeLeft ? 1.0 : -1.0, sgn = o.swingIn ? 1.0 : -1.0;
  final hinge = o.hingeLeft ? u0 : u1, len = u1 - u0;
  final cs = math.cos(f.turn), sn = math.sin(f.turn);
  // Wall space (u along the wall, w out into the room) to the floor plan.
  (double, double) world(double u, double w) =>
      (f.at.x + u * cs + w * sn, f.at.z - u * sn + w * cs);
  // What can stand in the way: other runs of wall, objects on the floor
  // (rectangles: x0, z0, x1, z1, in metres).
  final blockers = <(double, double, double, double)>[];
  for (final r in d.wallRuns) {
    if (identical(r, own) || r.name == own.name) continue;
    final g = _wallFrame(d, r);
    final (x0, z0) = (g.at.x, g.at.z);
    final gc = math.cos(g.turn), gs = math.sin(g.turn);
    final p = <(double, double)>[
      for (final (u, w) in [(-wallThickness, 0.0), (g.len + wallThickness, -t)])
        (x0 + u * gc + w * gs, z0 - u * gs + w * gc),
    ];
    blockers.add((
      math.min(p[0].$1, p[1].$1),
      math.min(p[0].$2, p[1].$2),
      math.max(p[0].$1, p[1].$1),
      math.max(p[0].$2, p[1].$2),
    ));
  }
  for (final ob in d.objects) {
    final ty = roomObjectType(ob.type);
    if (ty == null || ty.cover || ob.on != null || ob.level != o.level)
      continue;
    final (w, dd) = ty.footprint(ob.turn);
    blockers.add((
      ob.x * c - hw,
      ob.z * c - hd,
      (ob.x + w) * c - hw,
      (ob.z + dd) * c - hd,
    ));
  }
  if (blockers.isEmpty) return doorOpenAngle;
  const half = 0.03, step = 0.02, tol = 0.005;
  bool clear(double ang) {
    // The leaf: a rectangle along its own axis from the hinge.
    final ux = dir * math.cos(ang), uw = sgn * math.sin(ang);
    final pts = <(double, double)>[
      for (final (s, h) in [
        (0.0, -half),
        (len, -half),
        (len, half),
        (0.0, half),
      ])
        world(hinge + s * ux - h * uw, -wallThickness / 2 + s * uw + h * ux),
    ];
    for (final (bx0, bz0, bx1, bz1) in blockers) {
      if (_overlapsBox(pts, bx0 + tol, bz0 + tol, bx1 - tol, bz1 - tol)) {
        return false;
      }
    }
    return true;
  }

  var ang = 0.0;
  while (ang < doorOpenAngle) {
    final next = math.min(doorOpenAngle, ang + step);
    if (!clear(next)) break;
    ang = next;
  }
  return ang >= doorOpenAngle ? doorOpenAngle : math.max(0.0, ang - step);
}

// Whether the convex quad [q] and the box overlap (separating axes).
bool _overlapsBox(
  List<(double, double)> q,
  double x0,
  double z0,
  double x1,
  double z1,
) {
  if (x1 <= x0 || z1 <= z0) return false;
  final box = [(x0, z0), (x1, z0), (x1, z1), (x0, z1)];
  final axes = <(double, double)>[(1, 0), (0, 1)];
  for (var i = 0; i < 4; i++) {
    final j = (i + 1) % 4;
    axes.add((-(q[j].$2 - q[i].$2), q[j].$1 - q[i].$1));
  }
  for (final (ax, az) in axes) {
    double lo(List<(double, double)> p) =>
        p.map((e) => e.$1 * ax + e.$2 * az).reduce(math.min);
    double hi(List<(double, double)> p) =>
        p.map((e) => e.$1 * ax + e.$2 * az).reduce(math.max);
    if (hi(q) <= lo(box) || hi(box) <= lo(q)) return false;
  }
  return true;
}

/// Wall thickness, and the stub a cut-away wall leaves.
const wallThickness = 0.12, stubHeight = 0.12;

/// How thick a yard's walls are ([RoomDesign.openSky]): their tops are
/// seen, and stood on.
const yardWallThickness = 0.48;

/// How thick [d]'s walls are (metres, out from their inside faces): a
/// yard's [yardWallThickness], or as thick as there is room for between
/// two walls back to back; any other room's [wallThickness]. (A doorway
/// right at an inner corner would open into the next wall's thickness:
/// there they stay thin.)
double roomWallDepth(RoomDesign d) {
  if (!d.openSky || d.outdoor) return wallThickness;
  var most = yardWallThickness;
  for (final r in d.wallRuns) {
    final (nx, nz) = r.side.inward;
    for (var a = r.from; a < r.to; a++) {
      final (x, z) = r.insideCell(a);
      // (One cell out is not floor; the next one is: a wall between.)
      if (d.isFloor(x - 2 * nx.round(), z - 2 * nz.round())) {
        most = math.min(most, RoomDesign.cell / 2 - 0.01);
      }
    }
    if (r.convexStart(d)) continue;
    final f = _wallFrame(d, r);
    for (final o in d.openings) {
      if (o.wall != r.side || d.runOf(o) != r) continue;
      if (math.min(f.u(o.at), f.u(o.at + o.width)) < most) {
        return wallThickness;
      }
    }
  }
  return most;
}

/// A piece of a built room: a node with maybe a mesh, drawn with one of
/// the room's materials ([material]: 'floor', 'walls', 'ceiling' (the
/// finish textures), 'shell' (wall edges), 'objects', 'glow' (unlit),
/// 'glass'), placed in its parent, with glTF [extras].
class RoomPart {
  RoomPart(
    this.name, {
    this.mesh,
    this.material = 'objects',
    Vector3? position,
    Quaternion? rotation,
    List<RoomPart>? children,
    Map<String, Object?>? extras,
    this.layer = 0,
    this.visible = true,
    this.wall,
    this.run,
    this.stub = false,
  }) : position = position ?? Vector3.zero(),
       rotation = rotation ?? Quaternion.identity(),
       children = children ?? [],
       extras = extras ?? {};
  final String name;
  final Mesh? mesh;
  final String material;
  final Vector3 position;
  final Quaternion rotation;
  final List<RoomPart> children;
  final Map<String, Object?> extras;
  final int layer;
  bool visible;

  /// The wall it is (null: not a wall), and whether it is the wall's
  /// cut-away stub.
  final RoomWall? wall;
  final bool stub;

  /// The run of wall it is (a shaped room has more than one a side).
  final WallRun? run;

  /// This part and every one under it.
  Iterable<RoomPart> get all sync* {
    yield this;
    for (final c in children) {
      yield* c.all;
    }
  }
}

/// A light that is on: where it is (room space), and its tag.
class RoomLight {
  const RoomLight(
    this.objectId,
    this.position,
    this.tag, {
    this.on = true,
    this.direction,
    this.inner = 0,
    this.outer = 0,
    String? node,
  }) : _node = node;

  /// The object it is of (a window's light: the window).
  final String objectId;
  final Vector3 position;
  final LightTag tag;

  /// Whether it is on (a light that is off is kept, dark, so it can be
  /// switched on: [RoomView.setLight]).
  final bool on;

  /// A window's soft light: the way it shines, whole within [inner]
  /// degrees of it, gone at [outer] (null: a lamp, all round).
  final Vector3? direction;
  final double inner, outer;

  /// The node that shows it (its object's; a viaduct's lamps': theirs).
  String get node => _node ?? 'obj_$objectId';
  final String? _node;
}

/// A built room: its parts, its finishes' pixels (by material), the
/// lights that are on, and its Item Creator items built (by object id:
/// their pages and how they are drawn).
class RoomModel {
  RoomModel(
    this.design,
    this.root,
    this.textures,
    this.lights, {
    this.items = const {},
    this.region,
  });
  final RoomDesign design;

  /// What of the area it is of (null: all).
  final RoomRegion? region;

  final RoomPart root;
  final Map<String, (RoomFinish, Uint32List)> textures;
  final List<RoomLight> lights;
  final Map<String, ItemModel> items;

  /// Object [id]'s node (`obj_<id>`; its extras are those of its node in
  /// the .glb), or null.
  RoomPart? objectPart(String id) {
    RoomPart? find(RoomPart p) {
      if (p.name == 'obj_$id') return p;
      for (final c in p.children) {
        if (find(c) case final f?) return f;
      }
      return null;
    }

    return find(root);
  }
}

/// Whether the wall [w] is between a camera looking along [forward] and
/// the room (its inside faces away from the camera).
bool wallFacesCamera(RoomWall w, Vector3 forward) {
  final (nx, nz) = w.inward;
  final len = math.sqrt(forward.x * forward.x + forward.z * forward.z);
  if (len < 1e-6) return false;
  return (nx * forward.x + nz * forward.z) / len > 0.25;
}

/// Builds [d] ([cutaway]: the camera's forward; the walls on its side are
/// stubs and the ceiling is left off. Null: every wall whole). Its Item
/// Creator items are built in [look] (their pages' size). [region]: only
/// what of a big outdoor area (over 100 m a side; a smaller one is
/// always built whole) lies in that rectangle, taken out to the next
/// whole [RoomRegion.step] ([RoomRegion.on]): every triangle of the
/// whole model that reaches into it is in, the same in every corner and in
/// the same order, in a part of the same name; a long part (a path, a
/// track, a building) may run on past it. The sky, the backdrop and a
/// battle's spots are always in, the land's cut edge only at the area's
/// own. [allLooks]:
/// every object with more than one look carries all of them, each look's
/// own parts under a node `<id>_look_<n>` (the ones it does not show
/// hidden: [RoomView.setLook] switches them), as its .glb has them.
RoomModel buildRoomModel(
  RoomDesign d, {
  Vector3? cutaway,
  FacetLook look = FacetLook.ps1,
  bool allLooks = false,
  RoomRegion? region,
}) {
  d = withRoadLand(d);
  final m = _builtModel(
    d,
    cutaway: cutaway,
    look: look,
    allLooks: allLooks,
    only: region == null || !d.limits.big ? null : region.on(d),
  );
  // (The realistic look: the very same room, its materials and shade
  // changed: realistic_build.dart.)
  return d.realistic ? _realisticModel(m) : m;
}

/// What stands round area [d] and over it (its far backdrop, its sky) as
/// a model with nothing of the area itself, and a ground's colour from far
/// off by its finish's name, as [d]'s style and snow have it.
(RoomModel, int Function(String finish)) areaSurroundings(RoomDesign d) {
  RoomModel styled(RoomModel m) => d.realistic ? _realisticModel(m) : m;
  // (The open sea past its edge, and its own ground carried on past it.)
  final floor = _groundOr(d, d.floor);
  final pictures = <String, (RoomFinish, Uint32List)>{
    'floor': (floor, floor.pixels()),
  };
  final round = styled(
    RoomModel(
      d,
      RoomPart(
        d.name,
        children: [
          if (d.outdoor && hasGround(d)) ..._seaParts(d, pictures),
          if (d.outdoor && d.backdrop != AreaBackdrop.none)
            _areaBackdrop(d, floor, pictures),
          if (d.hasSky) _skyPart(d),
        ],
      ),
      pictures,
      const [],
    ),
  );
  final seen = <String, int>{};
  int colour(String id) => seen[id] ??= () {
    final m = groundMaterial(d, id), f = _groundOr(d, id);
    final t = <String, (RoomFinish, Uint32List)>{m: (f, f.pixels())};
    if (d.snowy) _snowTextures(d, t);
    // (On a part of its own, as the style finishes what is used.)
    final model = styled(RoomModel(d, RoomPart(d.name), t, const []));
    return pictureMean((model.textures[m] ?? t[m]!).$2);
  }();
  return (round, colour);
}

RoomModel _builtModel(
  RoomDesign d, {
  Vector3? cutaway,
  FacetLook look = FacetLook.ps1,
  bool allLooks = false,
  RoomRegion? only,
}) {
  // (An object with states but none set starts in its first, as the
  // Creator places it: a design written by hand or by a game.)
  d = withStartStates(d);
  final floor = _groundOr(d, d.floor);
  final walls = roomFinish(d.walls, FinishUse.walls);
  final ceiling = roomFinish(d.ceiling, FinishUse.ceiling);
  final h = d.height;
  final g = meshGrain(d);
  final (ambient, sun) = outdoorLight(d);
  final root = RoomPart(
    d.name,
    extras: {
      'room': d.name,
      // (Under a sky: its light, dimmer and cooler at dusk; indoors: a
      // room's own that is not the plain daylight.)
      if (d.hasSky || d.lamps.daylight != 1)
        'light': {
          'ambient': colourHex(ambient),
          'sun': colourHex(sun),
          'sunDirection': [
            for (final v in [
              roomSunDirection.x,
              roomSunDirection.y,
              roomSunDirection.z,
            ])
              round4(v),
          ],
          // (What a game puts on the things it adds.)
          'onThings': thingLightJson(d),
        },
    },
  );

  // The floor and the ceiling, over the floor's cells (in rectangles).
  final rects = floorRects(d);
  final groundTextures = <String, (RoomFinish, Uint32List)>{};
  // (Outdoors, streets and buildings stand on the ground too.)
  final onGround =
      d.outdoor &&
      (d.streets.isNotEmpty || d.buildings.isNotEmpty || d.tracks.isNotEmpty);
  if (d.pits.isNotEmpty && !d.outdoor) {
    // (With holes in it, and the pits under them: pit_build.dart.)
    root.children.addAll(_pitFloor(d, floor, walls, g, groundTextures));
  } else if (d.areas.isEmpty &&
      d.paths.isEmpty &&
      d.terrain == null &&
      !onGround) {
    final fb = MeshBuilder();
    for (final (x0, z0, x1, z1) in rects) {
      _face(
        fb,
        [x0, 0, z1],
        [x1 - x0, 0, 0],
        [0, 0, -(z1 - z0)],
        ((x1 - x0) / (0.5 * g)).ceil(),
        ((z1 - z0) / (0.5 * g)).ceil(),
        floor.metres,
        u0: x0,
        v0: -z1,
      );
    }
    root.children.add(
      RoomPart('floor', mesh: fb.build(), material: 'floor', layer: -2),
    );
  } else {
    // (Outdoor ground: patches, steps and paths, ground_build.dart.)
    root.children.addAll(_ground(d, g, groundTextures, only));
  }
  // (A crumbled ruin and a yard are open to the sky: no ceiling.)
  if (!d.hasSky && !d.crumbled) {
    final cb = MeshBuilder();
    for (final (x0, z0, x1, z1) in rects) {
      _face(
        cb,
        [x0, h, z0],
        [x1 - x0, 0, 0],
        [0, 0, z1 - z0],
        ((x1 - x0) / g).ceil(),
        ((z1 - z0) / g).ceil(),
        ceiling.metres,
        u0: x0,
        v0: z0,
      );
    }
    root.children.add(
      RoomPart(
        'ceiling',
        // (Rough rock: hanging down in lumps, rough_build.dart.)
        // (Vaulted: an arch along the room, rough_build.dart.)
        mesh: d.rough
            ? _roughCeiling(d, h, ceiling.metres)
            : vaultRise(d).$2 > 0
            ? _vaultedCeiling(d, h, ceiling.metres, vaultRise(d).$2)
            : cb.build(),
        material: 'ceiling',
        visible: cutaway == null,
      ),
    );
  }

  // The walls (outdoors: the fence), each with its stub.
  final fullWalls = <String, RoomPart>{};
  final hw = d.widthM / 2, hd = d.depthM / 2;
  for (final run in d.wallRuns) {
    if (only != null &&
        !(run.side.alongX
            ? only
                  .grown(4)
                  .touches(
                    run.from * RoomDesign.cell - hw,
                    run.line * RoomDesign.cell - hd,
                    run.to * RoomDesign.cell - hw,
                    run.line * RoomDesign.cell - hd,
                  )
            : only
                  .grown(4)
                  .touches(
                    run.line * RoomDesign.cell - hw,
                    run.from * RoomDesign.cell - hd,
                    run.line * RoomDesign.cell - hw,
                    run.to * RoomDesign.cell - hd,
                  ))) {
      continue;
    }
    final cut = cutaway != null && wallFacesCamera(run.side, cutaway);
    final (full, stub) = _wall(d, run, wallFinishOf(d, run.side));
    full.visible = !cut;
    stub.visible = cut;
    fullWalls[run.name] = full;
    root.children
      ..add(full)
      ..add(stub);
  }

  // The decks with their stairs and ramps.
  for (final k in d.decks) {
    root.children.add(_deck(d, k, floor));
  }

  final lights = <RoomLight>[];
  // (The light windows throw in: window_build.dart.)
  if (!d.outdoor) {
    for (final o in d.openings) {
      final thrown = _windowLight(d, o, (run, m) => _onWallFace(d, run, m));
      if (thrown == null) continue;
      for (final (part, run) in thrown.$1) {
        (fullWalls[run?.name] ?? root).children.add(part);
      }
      lights.add(thrown.$2);
    }
  }

  // The objects.
  final items = <String, ItemModel>{};
  final doors = {
    for (final o in d.openings)
      if (o.kind == OpeningKind.door) o.id,
  };
  for (final o in d.objects) {
    final t = roomObjectType(o.type);
    if (t == null) continue;
    final (x, y, z, a) = objectPlacement(d, o);
    final rot = Quaternion.axisAngle(Vector3(0, 1, 0), a);
    void light(LightTag l) => lights.add(
      RoomLight(
        o.id,
        // (As its node turns it.)
        Matrix4.compose(
          Vector3(x, y, z),
          rot,
          Vector3.all(1),
        ).transformed3(Vector3(l.x, l.y, l.z)),
        l.inRoom(d.lamps),
        on: o.flag('on'),
      ),
    );
    // (Off away from what is built: only the light it may throw there.)
    if (only != null &&
        !only.holds(x, z, regionRound + math.max(t.w, t.d) * RoomDesign.cell)) {
      if (t.tags.light case final l? when only.holds(x, z, 4 * l.range + 8)) {
        light(l);
      }
      continue;
    }
    // (An Item Creator item: built from the design it carries.)
    final item = isItemType(o.type) ? roomItemModel(o.item, look: look) : null;
    if (isItemType(o.type) && item == null) continue;
    if (item != null) items[o.id] = item;
    final part =
        (item != null
              ? roomItemPart(
                  o,
                  t,
                  item,
                  shade: d.outdoor || d.lamps.daylight == 1
                      ? null
                      : colourFromHex(thingLightJson(d)['multiply']),
                )
              : _object(t, o, doors: doors, allLooks: allLooks))
          ..position.setValues(x, y, z)
          ..rotation.setFrom(rot);
    // (Its lamp as it is in this room, for a game that lights it.)
    if (t.tags.light case final l? when d.lamps != RoomLamps.standard) {
      if (part.extras['logic'] case final Map logic) {
        part.extras['logic'] = {
          ...logic.cast<String, Object?>(),
          'light': l.inRoom(d.lamps).toJson(),
        };
      }
    }
    if (o.platform != null) _setPlatform(d, o, part);
    final wall = t.mount == RoomMount.wall
        ? fullWalls[wallRunOfObject(d, o)?.name]
        : null;
    if (wall != null) {
      // (A wall thing hangs in its wall's node: it goes with the wall
      // when the wall is cut away toward the camera.)
      // (Its transform in the wall's space: the wall's inverse times its
      // own, as the scene composes them.)
      final local =
          Matrix4.inverted(
            Matrix4.compose(wall.position, wall.rotation, Vector3.all(1)),
          ) *
          Matrix4.compose(part.position, rot, Vector3.all(1));
      part.position.setFrom(local.getTranslation());
      part.rotation.setFrom(Quaternion.fromRotation(local.getRotation()));
      wall.children.add(part);
    } else if (t.cover &&
        t.mount == RoomMount.floor &&
        o.level == 0 &&
        o.on == null &&
        hasGround(d)) {
      root.children.add(_drape(d, part, y));
    } else {
      root.children.add(part);
      // (Outdoors, standing on the ground: the shadow it stands in.)
      if (d.outdoor &&
          wall == null &&
          t.mount == RoomMount.floor &&
          !t.cover &&
          o.level == 0 &&
          o.on == null &&
          hasGround(d)) {
        if (_objectShadow(d, o.id, o.type, part) case final s?) {
          part.children.add(s);
        }
      }
    }
    final l = t.tags.light;
    if (l != null) {
      // (Under a sky: the halo round its lamp, shown while it is on.)
      // (Under its glow part where it has one, so in the file it shows
      // and hides with the glow, as a game switches a light already.)
      if (d.hasSky) {
        RoomPart? glow;
        // (Or under one that shows in some states only: a torch's flame.)
        for (final c in [
          ...part.children,
          for (final c in part.children)
            if (c.extras['shownIn'] != null) ...c.children,
        ]) {
          if (c.extras['glow'] == true &&
              c.position.length2 == 0 &&
              (c.rotation.w - 1).abs() < 1e-9) {
            glow = c;
            break;
          }
        }
        (glow ?? part).children.add(
          _haloPart(
            o.id,
            l,
            o.flag('on'),
            [
              for (final v in t.tags.states)
                if (PlacedObject.glows(v)) v,
            ],
            outdoorNight(d),
            withGlow: glow != null,
          ),
        );
      }
      light(l);
    }
  }

  // (Fences that break: a panel at a time along their runs, and the
  // loose pieces they throw, hidden.)
  if (d.outdoor && d.fenceRuns.isNotEmpty) {
    root.children.addAll(_fenceParts(d, only));
  }

  // (Closed roads: what stands across each, and its loose chunks,
  // hidden.)
  if (d.outdoor && d.closures.isNotEmpty) {
    root.children.addAll(_closureParts(d, only));
  }

  // (What smashes: the pieces it comes apart into, hidden.)
  if (_breakParts(d) case final p?) root.children.add(p);
  // (Arenas: their ring walls and gates, and their loose chunks, hidden.)
  if (d.outdoor && d.arenas.isNotEmpty) {
    root.children.addAll(_arenaParts(d, only));
  }

  // (What a broken guardrail or parapet leaves: pieces, hidden.)
  if (d.outdoor && (d.streets.isNotEmpty || d.tracks.isNotEmpty)) {
    if (_railPieces(d) case final p?) root.children.add(p);
  }

  // (What lines the roads at any angle: walls of cedars, rock faces.)
  if (d.outdoor && d.linings.isNotEmpty) {
    root.children.addAll(_liningParts(d, only));
  }

  // (Wires from pole to pole.)
  if (d.outdoor && d.wires) {
    if (_wirePart(d, only) case final w?) root.children.add(w);
  }

  // (The battle set-up: its spots, camera and backdrop.)
  if (d.battle case final b?) root.children.addAll(_battleParts(d, b));
  // (The area's own far backdrop: hills, a skyline, a harbour.)
  if (d.outdoor && d.backdrop != AreaBackdrop.none) {
    root.children.add(_areaBackdrop(d, floor, groundTextures));
  }
  // (What is in its sky: clouds, the sun, the moon, stars.)
  if (d.hasSky) root.children.add(_skyPart(d));
  if (d.marks.isNotEmpty) root.children.addAll(_markParts(d));

  // (The dark band along each building's foot: shadow_build.dart.)
  if (d.outdoor && hasGround(d)) {
    for (final b in d.buildings) {
      if (!_buildingNearRegion(d, b, only)) continue;
      if (_buildingShadow(d, b) case final s?) root.children.add(s);
    }
  }

  // (Its viaducts' lamps.)
  if (d.outdoor && d.streets.any((s) => s.viaduct != null)) {
    lights.addAll(_viaductLights(d, only));
  }

  // (Puddles after rain: on the streets and arenas' floors, tinted by the
  // lights near them;
  // shown when wet, puddle_build.dart.)
  if (d.outdoor && (d.streets.isNotEmpty || d.arenas.isNotEmpty)) {
    final puddles = _puddleParts(d, root, lights, only);
    root.children.addAll(puddles);
    // (The shine of the wet streets and puddles: wet_shine_build.dart.)
    final shine = _wetShineParts(d, root, lights);
    final wet = <String, String>{};
    void looks(RoomPart p) {
      if (p.extras case {'dry': final String a, 'wet': final String b}) {
        wet[a] = b;
      }
      p.children.forEach(looks);
    }

    root.children.forEach(looks);
    root.extras['weather'] = {
      'wet': d.rainy ? round4(d.wet) : 0,
      'puddles': [for (final p in puddles) p.name],
      'shine': shine,
      'wetMaterials': wet,
    };
  }

  // (Snow: settled on everything that faces up, icicles under the eaves,
  // the walls frosted and the road paint under slush: snow_build.dart.)
  if (d.snowy) {
    root.extras['snow'] = round4(d.snow);
    _snowCover(d, root);
    _snowTextures(d, groundTextures);
  }

  if (only != null) _onlyIn(root, only);

  return RoomModel(
    d,
    root,
    {
      'floor': (floor, floor.pixels()),
      'walls': (walls, walls.pixels()),
      'ceiling': (ceiling, ceiling.pixels()),
      ...groundTextures,
      // (Ledges' own sides: [RoomDeck.finish].)
      for (final k in d.decks)
        if (k.finish case final f? when k.solid)
          ledgeMaterial(f): (
            roomFinish(f, FinishUse.walls),
            roomFinish(f, FinishUse.walls).pixels(),
          ),
      // (The walls' second finishes: [WallTrim].)
      if (!d.outdoor)
        for (final f in d.trim.finishes)
          ledgeMaterial(f): (
            roomFinish(f, FinishUse.walls),
            roomFinish(f, FinishUse.walls).pixels(),
          ),
    },
    lights,
    items: items,
    region: only,
  );
}

/// Puts platform [o]'s parts where they are as its room starts, and
/// what a game needs to move it in [part]'s extras (`motion`).
void _setPlatform(RoomDesign d, PlacedObject o, RoomPart part) {
  final m = platformMotionIn(d, o)!;
  final now = platformAt(m, PlatformState(m), 0, false);
  for (final p in part.children) {
    if (p.name == '${o.id}_platform') {
      final (x, y, z) = now.offset;
      p.position.add(Vector3(x, y, z));
      if (now.turn != 0) {
        p.rotation.setFrom(Quaternion.axisAngle(Vector3(0, 1, 0), now.turn));
      }
    } else if (p.name.startsWith('${o.id}_chain')) {
      p.rotation.setFrom(Quaternion.axisAngle(Vector3(0, 0, 1), now.chain));
    }
  }
  part.extras['motion'] = platformExtras(d, o, (id) => 'obj_$id');
}

/// How far (metres) round a region ([RoomRegion]) what stands there is
/// built with it: as far as anything a street throws the light of back
/// is from it (wet_shine_build.dart), and as anything reaches out of its
/// place, snow and all. What does not reach the region is left out of
/// the model again ([_onlyIn]).
const regionRound = 32.0;

/// Leaves out of [root] every part that is nowhere in [only]. (Parts
/// with no shape, spots and marks, stay, as what is hidden for a game to
/// copy does; so do the sky and what is far round the area.)
void _onlyIn(RoomPart root, RoomRegion only) {
  root.children.removeWhere((p) {
    if (p.layer < 0 ||
        isBackdropMaterial(p.material) ||
        p.extras['visible'] == false && p.position.length2 == 0) {
      return false;
    }
    var any = false, touches = false;
    void walk(RoomPart q, Matrix4 parent) {
      if (touches) return;
      if (isBackdropMaterial(q.material) ||
          q.material == skyMaterial ||
          q.material == skyGlowMaterial) {
        touches = true;
        return;
      }
      final at = parent.multiplied(
        Matrix4.compose(q.position, q.rotation, Vector3.all(1)),
      );
      if (q.mesh case final m? when m.vertexCount > 0) {
        any = true;
        final w = _worldPositions(m, at);
        var x0 = double.infinity, z0 = double.infinity;
        var x1 = -double.infinity, z1 = -double.infinity;
        for (var i = 0; i < w.length; i += 3) {
          x0 = math.min(x0, w[i]);
          x1 = math.max(x1, w[i]);
          z0 = math.min(z0, w[i + 2]);
          z1 = math.max(z1, w[i + 2]);
        }
        if (only.touches(x0, z0, x1, z1)) touches = true;
      }
      for (final c in q.children) {
        walk(c, at);
      }
    }

    walk(p, Matrix4.identity());
    return any && !touches;
  });
}

/// A ledge's lip: a box [x0]..[x1], [y0]..[y1], [z0]..[z1] in [m]'s
/// finish (its four sides and top; it stands on the ledge).
void _lipBox(
  MeshBuilder m,
  double x0,
  double x1,
  double y0,
  double y1,
  double z0,
  double z1,
  double metres,
) {
  int n(double a) => (a.abs() / 0.5).ceil();
  final hh = y1 - y0;
  _face(m, [x1, y0, z0], [x0 - x1, 0, 0], [0, hh, 0], n(x1 - x0), 1, metres);
  _face(m, [x0, y0, z1], [x1 - x0, 0, 0], [0, hh, 0], n(x1 - x0), 1, metres);
  _face(m, [x0, y0, z0], [0, 0, z1 - z0], [0, hh, 0], n(z1 - z0), 1, metres);
  _face(m, [x1, y0, z1], [0, 0, z0 - z1], [0, hh, 0], n(z1 - z0), 1, metres);
  _face(
    m,
    [x0, y1, z1],
    [x1 - x0, 0, 0],
    [0, 0, -(z1 - z0)],
    n(x1 - x0),
    n(z1 - z0),
    metres,
  );
}

/// The material (and picture) of a ledge's sides in finish [id].
String ledgeMaterial(String id) => 'ledge:$id';

/// Colours of a deck's slab, columns and parapet (its floor's colour
/// darker, a concrete grey), its stairs' treads and risers.
const deckShellColour = 0xFF8C8A86, deckRailColour = 0xFFC8D0DA;

/// A deck's dressed stone (its column, arch and rail styles) unless it
/// has a colour of its own.
const deckTrimColour = 0xFFE4D6BE;

/// Floor finish [id] of [d]: outdoors as ground that hides its repeat
/// (ground_variety.dart), under its snow if it has any ([side]: a bank's
/// or a step's face, only dusted: snow_ground.dart), indoors as it is.
RoomFinish _groundOr(RoomDesign d, String id, {bool side = false}) => !d.outdoor
    ? roomFinish(id, FinishUse.floor)
    : d.snowy
    ? snowyGround(id, d.snow, side: side)
    : groundFinish(id);

/// A deck: its top in the floor's finish, its slab's sides and
/// underside, columns under its free corners and along its open edges,
/// a parapet round its open edges (not along a wall, not where stairs
/// come up), and its stairs and ramps. Extras carry what a game walks
/// on: the deck's cells and height, each flight's steps and landings.
RoomPart _deck(RoomDesign d, RoomDeck k, RoomFinish floor) {
  const c = RoomDesign.cell;
  final hw = d.widthM / 2, hd = d.depthM / 2, h = k.height;
  final g = meshGrain(d);
  final x0 = k.x * c - hw, z0 = k.z * c - hd;
  final x1 = (k.x + k.width) * c - hw, z1 = (k.z + k.depth) * c - hd;
  final y0 = h - RoomDeck.slab;

  // The top, in the floor's finish.
  final top = MeshBuilder();
  _face(
    top,
    [x0, h, z1],
    [x1 - x0, 0, 0],
    [0, 0, -(z1 - z0)],
    ((x1 - x0) / (0.5 * g)).ceil(),
    ((z1 - z0) / (0.5 * g)).ceil(),
    floor.metres,
    u0: x0,
    v0: -z1,
  );

  // Which cells along each edge are open (floor beyond, no stairs).
  final stairSpan = <RoomWall, Set<int>>{
    for (final w in RoomWall.values) w: {},
  };
  for (final s in k.stairs) {
    for (var a = s.at; a < s.at + s.width; a++) {
      stairSpan[s.side]!.add(a);
    }
  }
  bool beyond(RoomWall side, int a) {
    final l = k.edgeLine(side);
    return switch (side) {
      RoomWall.back => d.isFloor(a, l - 1),
      RoomWall.front => d.isFloor(a, l),
      RoomWall.left => d.isFloor(l - 1, a),
      RoomWall.right => d.isFloor(l, a),
    };
  }

  // (Where a like deck at the same height lies against it the two are
  // one: no parapet between them, and no side where the other's body is
  // as deep.)
  RoomDeck? beside(RoomWall side, int a) {
    final l = k.edgeLine(side);
    final o = switch (side) {
      RoomWall.back => d.deckAt(a, l - 1),
      RoomWall.front => d.deckAt(a, l),
      RoomWall.left => d.deckAt(l - 1, a),
      RoomWall.right => d.deckAt(l, a),
    };
    return o != null && (o.height - h).abs() < 1e-6 ? o : null;
  }

  // The slab's underside and its sides where they show. (A solid
  // ledge: no underside; its sides go down to the floor in the walls'
  // finish.)
  final shell = MeshBuilder(), rock = MeshBuilder();
  // (A ledge with sides of its own finish: [RoomDeck.finish].)
  final sides = roomFinish(k.finish ?? d.walls, FinishUse.walls);
  final wallMetres = sides.metres;
  if (!k.solid) {
    _face(
      shell,
      [x0, y0, z0],
      [x1 - x0, 0, 0],
      [0, 0, z1 - z0],
      ((x1 - x0) / g).ceil(),
      ((z1 - z0) / g).ceil(),
      1,
    );
  }
  final sideB = k.solid ? rock : shell;
  final sideY = k.solid ? 0.0 : y0, sideH = k.solid ? h : RoomDeck.slab;
  final sideM = k.solid ? wallMetres : 1.0;
  final rough = k.solid && d.rough && !d.outdoor;
  final sideN = k.solid ? math.max(1, (h / (rough ? 0.5 : g)).ceil()) : 1;
  // (Spans of [a0, a1) cells along each edge with [keep] true.)
  List<(int, int)> spans(RoomWall side, bool Function(int a) keep) {
    final (a0, a1) = k.edgeSpan(side);
    final out = <(int, int)>[];
    int? s;
    for (var a = a0; a <= a1; a++) {
      final on = a < a1 && keep(a);
      if (on && s == null) s = a;
      if (!on && s != null) {
        out.add((s, a));
        s = null;
      }
    }
    return out;
  }

  for (final side in RoomWall.values) {
    final l = k.edgeLine(side) * c;
    for (final (a, b) in spans(side, (a) {
      if (!beyond(side, a) || stairSpan[side]!.contains(a)) return false;
      final o = beside(side, a);
      return o == null || (k.solid && !o.solid);
    })) {
      final ua = a * c - (side.alongX ? hw : hd);
      final ub = b * c - (side.alongX ? hw : hd);
      final n = ((ub - ua) / (rough ? 0.5 : g)).ceil();
      switch (side) {
        case RoomWall.back:
          _face(
            sideB,
            [ub, sideY, l - hd],
            [ua - ub, 0, 0],
            [0, sideH, 0],
            n,
            sideN,
            sideM,
          );
        case RoomWall.front:
          _face(
            sideB,
            [ua, sideY, l - hd],
            [ub - ua, 0, 0],
            [0, sideH, 0],
            n,
            sideN,
            sideM,
          );
        case RoomWall.left:
          _face(
            sideB,
            [l - hw, sideY, ua],
            [0, 0, ub - ua],
            [0, sideH, 0],
            n,
            sideN,
            sideM,
          );
        case RoomWall.right:
          _face(
            sideB,
            [l - hw, sideY, ub],
            [0, 0, ua - ub],
            [0, sideH, 0],
            n,
            sideN,
            sideM,
          );
      }
    }
  }

  // Columns, parapets and stairs: blocks, carved where they meet the
  // slab (which hides what goes into it but is not drawn with them).
  final kit = ShapeKit();
  const pc = deckColumn;
  final trim = _Trim();
  final dressed = k.columns != null || k.arches != null;
  if (dressed) {
    _deckColumns(
      trim,
      d,
      k,
      (side, a) => beyond(side, a) && !stairSpan[side]!.contains(a),
    );
  }
  for (final (cx, cz)
      in dressed ? const <(int, int)>[] : deckColumnCells(d, k)) {
    final (mx, mz) = d.cellCentre(cx, cz);
    kit.box(pc, y0, pc, deckShellColour, mx, y0 / 2, mz);
  }
  const pt = RoomDeck.parapetThickness;
  final ph = k.parapetHeight;
  // (A solid ledge's parapet: a lip of its rock, a shade darker.)
  final rail = k.solid ? shade(sides.colour, 0.82) : deckRailColour;
  if (k.rail == 'banister' || k.rail == 'iron') {
    // (Where a parapet would be: not where a like deck goes on, nor where
    // a higher one's stairs come down.)
    _deckRail(trim, d, k, [
      for (final side in RoomWall.values)
        for (final (a, b) in spans(side, (a) => parapetAt(d, k, side, a)))
          (side, a, b),
    ]);
  }
  for (final side in RoomWall.values) {
    if (k.rail != null) break;
    final l = k.edgeLine(side) * c;
    for (final (a, b) in spans(side, (a) => parapetAt(d, k, side, a))) {
      // (On over an inner corner it makes with a like deck's.)
      final (more0, more1) = parapetCorners(d, k, side, a, b);
      final ua = a * c - (side.alongX ? hw : hd) - (more0 ? pt : 0);
      final ub = b * c - (side.alongX ? hw : hd) + (more1 ? pt : 0);
      // (Rough rock: the lip in uneven stones, rough_build.dart.)
      if (ph <= 0) continue;
      if (rough) {
        _roughParapet(kit, side, ua, ub, l, hw, hd, h, rail, ph);
        continue;
      }
      // (A solid ledge's lip: in its sides' own finish, with them,
      // its ends stopping short of the lip across a corner.)
      if (k.solid) {
        final (a0, a1) = k.edgeSpan(side);
        bool lipAt(RoomWall across, int cell) =>
            k.edgeSpan(across).$1 <= cell &&
            cell < k.edgeSpan(across).$2 &&
            parapetAt(d, k, across, cell);
        final lo = side.alongX
            ? false
            : a == a0 &&
                  lipAt(
                    RoomWall.back,
                    side == RoomWall.left ? k.x : k.x + k.width - 1,
                  );
        final hi = side.alongX
            ? false
            : b == a1 &&
                  lipAt(
                    RoomWall.front,
                    side == RoomWall.left ? k.x : k.x + k.width - 1,
                  );
        final pa = ua + (lo ? pt : 0), pb = ub - (hi ? pt : 0);
        final e = l - (side.alongX ? hd : hw);
        final (o0, o1) = switch (side) {
          RoomWall.back || RoomWall.left => (e, e + pt),
          RoomWall.front || RoomWall.right => (e - pt, e),
        };
        if (side.alongX) {
          _lipBox(rock, pa, pb, h, h + ph, o0, o1, sideM);
        } else {
          _lipBox(rock, o0, o1, h, h + ph, pa, pb, sideM);
        }
        continue;
      }
      final mid = (ua + ub) / 2, len = ub - ua;
      // (Its outer face on the deck's edge.)
      switch (side) {
        case RoomWall.back:
          kit.box(len, ph, pt, rail, mid, h + ph / 2, l - hd + pt / 2);
        case RoomWall.front:
          kit.box(len, ph, pt, rail, mid, h + ph / 2, l - hd - pt / 2);
        case RoomWall.left:
          kit.box(pt, ph, len, rail, l - hw + pt / 2, h + ph / 2, mid);
        case RoomWall.right:
          kit.box(pt, ph, len, rail, l - hw - pt / 2, h + ph / 2, mid);
      }
    }
  }
  for (final s in k.stairs) {
    _stairs(d, k, s, kit);
  }
  // (A solid ledge hides what goes into it all the way down.)
  final bodyH = k.solid ? h : RoomDeck.slab;
  final slabBox = ShapePart(
    'body',
    boxMesh(x1 - x0, bodyH, z1 - z0),
    deckShellColour,
    Matrix4.translation(Vector3((x0 + x1) / 2, h - bodyH / 2, (z0 + z1) / 2)),
    half: Vector3((x1 - x0) / 2, bodyH / 2, (z1 - z0) / 2),
  );
  final children = [
    RoomPart('deck_${k.id}_top', mesh: top.build(), material: 'floor'),
    if (!k.solid)
      RoomPart(
        'deck_${k.id}_slab',
        mesh: _coloured(shell.build(), deckShellColour),
        material: 'shell',
      )
    else
      RoomPart(
        'deck_${k.id}_rock',
        // (Rough rock: its face in lumps, rough_build.dart.)
        mesh: d.rough && !d.outdoor
            ? _roughLedgeSides(rock.build(), d, k)
            : rock.build(),
        material: k.finish == null ? 'walls' : ledgeMaterial(k.finish!),
      ),
    if (kit.parts.isNotEmpty)
      RoomPart(
        'deck_${k.id}_build',
        mesh: _merge(kit.parts, all: kit.parts, cull: [...kit.parts, slabBox]),
      ),
    ...trim.parts('deck_${k.id}_trim'),
  ];
  return RoomPart('deck_${k.id}', children: children, extras: deckInfo(d, k));
}

/// How wide a deck's columns are (metres).
const deckColumn = 0.3;

/// Whether deck [k]'s edge on [side] has its parapet at cell [a] along
/// it: floor beyond it, no stairs of its own there, none coming down on
/// it there from a higher deck, and no like deck at the same height
/// against it.
bool parapetAt(RoomDesign d, RoomDeck k, RoomWall side, int a) {
  final l = k.edgeLine(side);
  final ((ox, oz), (ix, iz)) = switch (side) {
    RoomWall.back => ((a, l - 1), (a, l)),
    RoomWall.front => ((a, l), (a, l - 1)),
    RoomWall.left => ((l - 1, a), (l, a)),
    RoomWall.right => ((l, a), (l - 1, a)),
  };
  if (!d.isFloor(ox, oz)) return false;
  if (k.stairs.any((s) => s.side == side && a >= s.at && a < s.at + s.width)) {
    return false;
  }
  final o = d.deckAt(ox, oz);
  if (o == null) return true;
  if ((o.height - k.height).abs() < 1e-6) return false;
  return !o.stairs.any((s) => s.base > 0 && s.cells(o).contains((ix, iz)));
}

/// Whether deck [k]'s parapet along [side] from cell [a] to [b] runs on by
/// its thickness past each end: where it meets a like deck's parapet round
/// an inner corner, the two only touch at a line, and the square behind
/// that line is one of theirs to fill (the one along X's).
(bool, bool) parapetCorners(
  RoomDesign d,
  RoomDeck k,
  RoomWall side,
  int a,
  int b,
) {
  if (!side.alongX) return (false, false);
  final l = k.edgeLine(side);
  // (The row of cells beyond the edge, and the row on the deck.)
  final (out, on) = side == RoomWall.back ? (l - 1, l) : (l, l - 1);
  bool like(RoomDeck? o) => o != null && (o.height - k.height).abs() < 1e-6;
  bool corner(int x, RoomWall across) {
    final o = d.deckAt(x, out);
    return like(o) && like(d.deckAt(x, on)) && parapetAt(d, o!, across, out);
  }

  return (corner(a - 1, RoomWall.right), corner(b, RoomWall.left));
}

/// What a game needs to walk deck [k]: its id, level, cells (x, z,
/// width, depth), height, its top's corners (room space), the slab's
/// thickness, the parapet's height, the columns' cells, and each flight
/// of stairs or ramp ([_stairs]).
Map<String, Object?> deckInfo(RoomDesign d, RoomDeck k) {
  const c = RoomDesign.cell;
  final hw = d.widthM / 2, hd = d.depthM / 2, h = k.height;
  final x0 = k.x * c - hw, z0 = k.z * c - hd;
  final x1 = (k.x + k.width) * c - hw, z1 = (k.z + k.depth) * c - hd;
  return {
    'deck': k.id,
    'level': 1,
    'cells': [k.x, k.z, k.width, k.depth],
    'height': round4(h),
    'top': [
      [round4(x0), round4(h), round4(z0)],
      [round4(x1), round4(h), round4(z1)],
    ],
    'slab': RoomDeck.slab,
    if (k.solid) 'solid': true,
    'parapet': k.parapetHeight,
    'columnStyle': ?k.columns,
    'arches': ?k.arches,
    'rail': ?k.rail,
    'columns': [
      for (final (x, z) in deckColumnCells(d, k)) [x, z],
    ],
    'stairs': [for (final s in k.stairs) _stairs(d, k, s, null)],
  };
}

/// The floor's outline as closed loops of grid points turned to metres
/// ([x, z], room space), each going round the way the walls do (back +x,
/// right +z, front -x, left -z).
List<List<List<double>>> floorOutline(RoomDesign d) {
  const c = RoomDesign.cell;
  final hw = d.widthM / 2, hd = d.depthM / 2;
  ((int, int), (int, int)) ends(WallRun r) => switch (r.side) {
    RoomWall.back => ((r.from, r.line), (r.to, r.line)),
    RoomWall.right => ((r.line, r.from), (r.line, r.to)),
    RoomWall.front => ((r.to, r.line), (r.from, r.line)),
    RoomWall.left => ((r.line, r.to), (r.line, r.from)),
  };
  final runs = computeWallRuns(d);
  final byStart = {for (final r in runs) ends(r).$1: r};
  final used = <WallRun>{};
  final loops = <List<List<double>>>[];
  for (final r0 in runs) {
    if (used.contains(r0)) continue;
    final loop = <List<double>>[];
    var r = r0;
    while (used.add(r)) {
      final (x, z) = ends(r).$1;
      loop.add([round4(x * c - hw), round4(z * c - hd)]);
      final next = byStart[ends(r).$2];
      if (next == null) break;
      r = next;
    }
    loops.add(loop);
  }
  return loops;
}

/// Stairs or a ramp [s] from deck [k] down to the floor (or to the lower
/// deck its foot is on, [RoomStair.base]): blocks in [kit]
/// (room space; null: none), and what a game needs to walk it: its id,
/// kind, the edge it leaves from, its floor cells, width, length and
/// height (metres), its steps (count, rise, run) or a ramp's slope, the
/// way down, and where its middle meets the floor (`bottom`) and the
/// deck (`top`).
Map<String, Object?> _stairs(
  RoomDesign d,
  RoomDeck k,
  RoomStair s,
  ShapeKit? kit,
) {
  const c = RoomDesign.cell;
  final hw = d.widthM / 2, hd = d.depthM / 2, h = s.riseOf(k);
  final foot = s.base;
  final n = s.steps(h), len = s.length(h) * c, w = s.width * c;
  final l = k.edgeLine(s.side) * c - (s.side.alongX ? hd : hw);
  final mid = (s.at + s.width / 2) * c - (s.side.alongX ? hw : hd);
  // (Out from the deck: the direction down the flight.)
  final (ox, oz) = switch (s.side) {
    RoomWall.back => (0.0, -1.0),
    RoomWall.front => (0.0, 1.0),
    RoomWall.left => (-1.0, 0.0),
    RoomWall.right => (1.0, 0.0),
  };
  // (A point [out] metres down the flight from the deck's edge.)
  // ([y] metres over its foot.)
  Vector3 at(double out, double y) => s.side.alongX
      ? Vector3(mid, foot + y, l + oz * out)
      : Vector3(l + ox * out, foot + y, mid);
  // (A solid ledge's steps are cut from it: the floor's colour.)
  final stone = k.solid
      ? roomFinish(d.floor, FinishUse.floor).colour
      : deckShellColour;
  final tread = shade(stone, 1.12), riser = shade(stone, 0.9);
  if (kit == null) {
    // (Its numbers only.)
  } else if (s.ramp) {
    // A wedge: the slope, its two sides and its high end, cut in strips.
    final b = MeshBuilder();
    final strips = math.max(1, (len / 0.5).ceil());
    final across = s.side.alongX ? Vector3(1, 0, 0) : Vector3(0, 0, 1);
    final down = Vector3(ox, 0, oz);
    // (Each quad wound to face [want].)
    void quad(Vector3 a, Vector3 bb, Vector3 cc, Vector3 dd, Vector3 want) {
      var n = (bb - a).cross(dd - a);
      if (n.dot(want) < 0) {
        final t = bb;
        bb = dd;
        dd = t;
        n = -n;
      }
      n.normalize();
      final i = b.vertex(a.x, a.y, a.z, n.x, n.y, n.z, 0, 0);
      b.vertex(bb.x, bb.y, bb.z, n.x, n.y, n.z, 0, 0);
      b.vertex(cc.x, cc.y, cc.z, n.x, n.y, n.z, 0, 0);
      b.vertex(dd.x, dd.y, dd.z, n.x, n.y, n.z, 0, 0);
      b.triangle(i, i + 1, i + 2);
      b.triangle(i, i + 2, i + 3);
    }

    final half = across * (w / 2);
    for (var i = 0; i < strips; i++) {
      final a0 = len * i / strips, a1 = len * (i + 1) / strips;
      final p0 = at(a0, h * (1 - a0 / len)), p1 = at(a1, h * (1 - a1 / len));
      quad(p0 - half, p0 + half, p1 + half, p1 - half, Vector3(0, 1, 0));
      for (final o in [half, -half]) {
        quad(at(a0, 0) + o, at(a1, 0) + o, p1 + o, p0 + o, o);
      }
    }
    // (Its high end, under the deck's edge, facing the deck.)
    quad(
      at(0, 0) - half,
      at(0, 0) + half,
      at(0, h) + half,
      at(0, h) - half,
      -down,
    );
    kit.mesh(b.build(), tread);
  } else {
    // Solid steps, the top one by the deck: each a block from the floor.
    final rise = s.rise(h), run = s.run(h);
    for (var j = 0; j < n; j++) {
      final top = h - j * rise;
      if (k.solid) {
        // (Cut from a ledge: worn, each step in three stones dipped a
        // little where feet went, a shade apart.)
        for (var q = 0; q < 3; q++) {
          final hash = ((j * 7 + q * 13 + s.at * 5) * 2654435761) & 0xFFFF;
          final wear = (q == 1 ? 0.03 : 0.012) * (0.4 + 0.6 * hash / 0xFFFF);
          final shift = (q - 1) * w / 3;
          final p = at((j + 0.5) * run, (top - wear) / 2);
          final colour = shade(
            j.isEven ? tread : riser,
            0.94 + 0.1 * ((hash >> 3) & 0xFF) / 0xFF,
          );
          // (Each a centimetre into the next: no seam to see through.)
          final along = w / 3 + (q == 1 ? 0.02 : 0.01);
          final off = q == 0 ? 0.005 : (q == 2 ? -0.005 : 0.0);
          kit.box(
            s.side.alongX ? along : run,
            top - wear,
            s.side.alongX ? run : along,
            colour,
            p.x + (s.side.alongX ? shift + off : 0),
            p.y,
            p.z + (s.side.alongX ? 0 : shift + off),
          );
        }
        continue;
      }
      final p = at((j + 0.5) * run, top / 2);
      kit.box(
        s.side.alongX ? w : run,
        top,
        s.side.alongX ? run : w,
        j.isEven ? tread : riser,
        p.x,
        p.y,
        p.z,
      );
    }
  }
  List<double> pt(Vector3 v) => [round4(v.x), round4(v.y), round4(v.z)];
  return {
    'id': s.id,
    'kind': s.ramp ? 'ramp' : 'stairs',
    'side': s.side.name,
    'cells': [
      for (final (x, z) in s.cells(k)) [x, z],
    ],
    'width': round4(w),
    'length': round4(len),
    'height': round4(h),
    if (!s.ramp) ...{
      'steps': n,
      'stepRise': round4(s.rise(h)),
      'stepRun': round4(s.run(h)),
    },
    if (s.ramp) 'slope': round4(h / len),
    if (s.base > 0) ...{
      'base': round4(s.base),
      'onto': ?_deckUnder(d, k, s)?.id,
    },
    // (Down the flight, along the floor.)
    'down': [ox, 0, oz],
    // (Where its middle meets the floor and the deck: a game walks
    // between them.)
    'bottom': pt(at(len, 0)),
    'top': pt(at(0, h)),
  };
}

/// The deck flight [s] from [k] comes down on (null: the floor).
RoomDeck? _deckUnder(RoomDesign d, RoomDeck k, RoomStair s) {
  if (s.base <= 0) return null;
  final (x, z) = s.cells(k).first;
  return d.deckAt(x, z);
}

/// Where each seat of the room is (room space) and which way a sitter
/// faces (radians about +y, 0 is +z).
List<(String objectId, Vector3 at, double facing)> roomSeats(RoomDesign d) => [
  for (final o in d.objects)
    if (roomObjectType(o.type) case final t?)
      for (final s in t.tags.seats)
        () {
          final (x, y, z, a) = objectPlacement(d, o);
          final at =
              Vector3(x, y, z) +
              Quaternion.axisAngle(
                Vector3(0, 1, 0),
                a,
              ).rotated(Vector3(s.x, s.y, s.z));
          return (o.id, at, s.facing + a);
        }(),
];

/// A flat grid face: [nu]×[nv] cells from [origin] along [du] and [dv],
/// its texture coordinates in metres over [metres] (starting at [u0],
/// [v0]), facing du × dv.
void _face(
  MeshBuilder b,
  List<double> origin,
  List<double> du,
  List<double> dv,
  int nu,
  int nv,
  double metres, {
  double u0 = 0,
  double v0 = 0,
  List<double>? cuts,
  List<double>? rows,
}) {
  // ([cuts]: where its columns fall along [du], 0 to 1, instead of
  // evenly; [rows]: its rows up [dv].)
  if (cuts != null) nu = cuts.length - 1;
  if (rows != null) nv = rows.length - 1;
  nu = math.max(1, nu);
  nv = math.max(1, nv);
  final lu = math.sqrt(du[0] * du[0] + du[1] * du[1] + du[2] * du[2]);
  final lv = math.sqrt(dv[0] * dv[0] + dv[1] * dv[1] + dv[2] * dv[2]);
  final nx = du[1] * dv[2] - du[2] * dv[1],
      ny = du[2] * dv[0] - du[0] * dv[2],
      nz = du[0] * dv[1] - du[1] * dv[0];
  final len = math.max(1e-9, math.sqrt(nx * nx + ny * ny + nz * nz));
  int? base;
  for (var j = 0; j <= nv; j++) {
    for (var i = 0; i <= nu; i++) {
      final a = cuts?[i] ?? i / nu, c = rows?[j] ?? j / nv;
      final v = b.vertex(
        origin[0] + du[0] * a + dv[0] * c,
        origin[1] + du[1] * a + dv[1] * c,
        origin[2] + du[2] * a + dv[2] * c,
        nx / len,
        ny / len,
        nz / len,
        (u0 + a * lu) / metres,
        1 - (v0 + c * lv) / metres,
      );
      base ??= v;
    }
  }
  for (var j = 0; j < nv; j++) {
    for (var i = 0; i < nu; i++) {
      final v0i = base! + j * (nu + 1) + i,
          v1 = v0i + 1,
          v2 = v0i + nu + 1,
          v3 = v2 + 1;
      b.triangle(v0i, v1, v2);
      b.triangle(v1, v3, v2);
    }
  }
}

/// Where a run of wall goes: its start (the inside face's, at the run's
/// first corner), its turn, its length, and how a cell along its axis
/// (x for back and front, z for the sides) maps to its u.
({Vector3 at, double turn, double len, double Function(int) u}) _wallFrame(
  RoomDesign d,
  WallRun r,
) {
  const c = RoomDesign.cell;
  final hw = d.widthM / 2, hd = d.depthM / 2, l = r.line * c;
  final len = r.length * c;
  return switch (r.side) {
    RoomWall.back => (
      at: Vector3(r.from * c - hw, 0, l - hd),
      turn: 0,
      len: len,
      u: (a) => (a - r.from) * c,
    ),
    RoomWall.right => (
      at: Vector3(l - hw, 0, r.from * c - hd),
      turn: -math.pi / 2,
      len: len,
      u: (a) => (a - r.from) * c,
    ),
    RoomWall.front => (
      at: Vector3(r.to * c - hw, 0, l - hd),
      turn: math.pi,
      len: len,
      u: (a) => (r.to - a) * c,
    ),
    RoomWall.left => (
      at: Vector3(l - hw, 0, r.to * c - hd),
      turn: math.pi / 2,
      len: len,
      u: (a) => (r.to - a) * c,
    ),
  };
}

/// Where a room's fog starts and where it hides everything (metres):
/// far enough that a hall seen whole from the camera's distance is
/// clear (60 and 90 for a room up to 12 m, more for bigger spaces).
(double, double) roomFogRange(RoomDesign d) {
  final span = math.max(d.widthM, d.depthM);
  // (By the sea: its water clear to where the far sea takes over, seen to
  // its horizon.)
  final sea = areaSeaRadius(d);
  if (sea > 0) {
    return (math.min(math.max(span * 3.5, sea * 0.55), sea), sea * 1.3);
  }
  return (math.max(60.0, span * 3.5), math.max(90.0, span * 5.0));
}

/// Where the fog starts and hides everything while walking round [d]:
/// on a big terrain it closes in as it did in the old games' open
/// places (the far ground fades into the sky rather than ending), else
/// as [roomFogRange].
(double, double) roomWalkFogRange(RoomDesign d) {
  final span = math.max(d.widthM, d.depthM);
  if (d.terrain == null || span <= 40 || seaOf(d) != null) {
    return roomFogRange(d);
  }
  return (24.0, 60.0);
}

/// How much coarser than half a metre a room's big faces are cut (1 up
/// to a 12 m room, 2 up to 24 m, 4 up to 48 m; beyond, about a twelfth
/// of the span: a 100 m park's ground is about 12 faces across): a hall
/// or a park keeps its triangle count near a room's.
double meshGrain(RoomDesign d) {
  final span = math.max(d.widthM, d.depthM);
  return span <= 12
      ? 1
      : span <= 24
      ? 2
      : span <= 48
      ? 4
      : (span / 6).ceilToDouble();
}

/// The floor's cells as rectangles (metres: x0, z0, x1, z1): runs along
/// x, joined down z while they match.
List<(double, double, double, double)> floorRects(RoomDesign d) {
  const c = RoomDesign.cell;
  final hw = d.widthM / 2, hd = d.depthM / 2;
  if (d.rectangular) {
    return [(0 * c - hw, 0 * c - hd, d.width * c - hw, d.depth * c - hd)];
  }
  List<(int, int)> runs(int z) {
    final out = <(int, int)>[];
    int? s;
    for (var x = 0; x <= d.width; x++) {
      final f = x < d.width && d.isFloor(x, z);
      if (f && s == null) s = x;
      if (!f && s != null) {
        out.add((s, x));
        s = null;
      }
    }
    return out;
  }

  final out = <(double, double, double, double)>[];
  var open = <(int, int), int>{};
  for (var z = 0; z <= d.depth; z++) {
    final now = z < d.depth ? runs(z).toSet() : <(int, int)>{};
    final next = <(int, int), int>{};
    for (final e in open.entries) {
      if (now.contains(e.key)) {
        next[e.key] = e.value;
      } else {
        out.add((
          e.key.$1 * c - hw,
          e.value * c - hd,
          e.key.$2 * c - hw,
          z * c - hd,
        ));
      }
    }
    for (final r in now) {
      next.putIfAbsent(r, () => z);
    }
    open = next;
  }
  return out;
}

/// A run of wall (its inside in the finish, its edges in a darker
/// shade) with its doors and windows, and its stub for the cut-away
/// view. Its body runs from its start corner to its end: at a corner
/// that turns out it reaches on over the corner's square (closing it);
/// at an inner corner it stops short of the square, which the run
/// before it fills. Its inside face always spans the whole run.
/// Outdoors it is a fence [RoomDesign.fence] high and its doors are
/// gateways (gaps).
(RoomPart, RoomPart) _wall(RoomDesign d, WallRun run, RoomFinish finish) {
  final f = _wallFrame(d, run);
  final wall = run.side;
  final h = d.wallHeight;
  // (A fence on uneven ground follows it: cut a metre at most along.)
  final drape = d.outdoor && hasGround(d);
  final g = drape ? math.min(meshGrain(d), 1.0) : meshGrain(d);
  // (A yard's walls: thick, and in their finish all round, since their
  // tops and outsides are seen.)
  final yard = d.openSky && !d.outdoor;
  final t = roomWallDepth(d);
  final sm = yard ? finish.metres : 1.0;
  // (Its pieces cut at the same places, so they share every corner and
  // no speck shows between them: a yard's, and a room's with openings or
  // a band that older rooms do not have.)
  final tight =
      yard ||
      !d.outdoor &&
          !d.rough &&
          !d.crumbled &&
          (d.trim.band != null ||
              d.openings.any((o) => o.level == 1 || o.styleInfo?.tall != null));
  final convex = run.convexStart(d);
  final openings = [
    for (final o in d.openings)
      if (o.wall == wall && d.runOf(o) == run)
        () {
          final a = f.u(o.at), b = f.u(o.at + o.width);
          // (A styled one's hole keeps in from its cells: its trim stands
          // in that band.)
          final inset = openingInsetOf(o);
          return (o, math.min(a, b) + inset, math.max(a, b) - inset);
        }(),
  ]..sort((x, y) => x.$2.compareTo(y.$2));

  // Columns along the wall: (u0, u1, the opening in it or null).
  // (Doors and windows over one another, off a deck and under it, are one
  // column, by its first: [stacked].)
  List<(double, double, RoomOpening?)> columns(
    List<(RoomOpening, double, double)> openings,
    double from,
    double to, {
    Map<RoomOpening, List<(RoomOpening, double, double)>>? stacks,
  }) {
    final cols = <(double, double, RoomOpening?)>[];
    var u = from;
    for (final (o, a, b) in openings) {
      if (a < u - 1e-6 && cols.isNotEmpty && cols.last.$3 != null) {
        final (p, _, first) = cols.removeLast();
        (stacks![first!] ??= [
          openings.firstWhere((x) => x.$1 == first),
        ]).add((o, a, b));
        u = math.max(u, b);
        cols.add((p, u, first));
        continue;
      }
      if (a > u + 1e-6) cols.add((u, a, null));
      cols.add((a, b, o));
      u = b;
    }
    if (to > u + 1e-6) cols.add((u, to, null));
    return cols;
  }

  final stacked = <RoomOpening, List<(RoomOpening, double, double)>>{};
  final start = convex ? -t : t, end = f.len;
  final cols = columns(openings, start, end, stacks: stacked);

  final inner = MeshBuilder(), shell = MeshBuilder();
  final edge = shade(finish.colour, 0.82);
  // (A crumbled ruin: every face of the run with a column at each half
  // metre along it, so their broken tops are one line, rough_build.dart.)
  List<double>? knots(double from, double to) {
    if ((!d.crumbled && !tight) || d.outdoor) return null;
    final out = <double>[0];
    final span = to - from;
    if (span.abs() < 1e-9) return null;
    final lo = math.min(from, to), hi = math.max(from, to);
    // (A yard's inside, top and outside, seen against the sky: cut at the
    // same places along, so their edges share every corner.)
    if (!d.crumbled) {
      final step = 0.5 * g;
      final ks = <double>[
        for (var k = (lo / step).floor(); k * step < hi; k++)
          if (k * step > lo + 1e-3 && k * step < hi - 1e-3) k * step,
      ];
      return [
        0,
        for (final k in span > 0 ? ks : ks.reversed) (k - from) / span,
        1,
      ];
    }
    // (Just either side of each half metre: the step between stones.)
    final ks = <double>[
      for (var k = (lo / 0.5).floor(); k * 0.5 < hi + 0.03; k++)
        for (final e in const [-0.03, 0.03])
          if (k * 0.5 + e > lo + 1e-6 && k * 0.5 + e < hi - 1e-6) k * 0.5 + e,
    ];
    for (final k in span > 0 ? ks : ks.reversed) {
      out.add((k - from) / span);
    }
    out.add(1);
    return out;
  }

  // (Every piece of a wall round its openings is cut at the whole wall's
  // heights: shaded by its corners, a strip over a window is as light as
  // the wall beside it. A [tight] one: those of all its openings among
  // them too: where two pieces meet they share every corner, and no speck
  // of sky shows.)
  final own = (d.rough || d.crumbled) && !d.outdoor && !tight;
  final rowCount = math.max(1, (h / (0.5 * g)).ceil());
  final levels = own
      ? const <double>[]
      : !tight
      ? [for (var k = 0; k <= rowCount; k++) k * h / rowCount]
      : ({
          0.0,
          // (The same rows as a wall with no openings.)
          for (var k = 1; k < rowCount; k++) k * h / rowCount,
          for (final r in d.wallRuns)
            for (final o in d.openings)
              if (o.wall == r.side && d.runOf(o) == r)
                ...() {
                  final (a, b) = _spanOver(
                    d,
                    r,
                    o,
                    0,
                    o.width * RoomDesign.cell - 2 * openingInset,
                  );
                  return [a, b, d.floorOf(o)];
                }(),
          if (d.trim.band != null) d.trim.bandHeight,
        }.toList()..sort());
  // (But no sliver of a row under 2 cm.)
  final least = tight ? 1e-3 : 0.02;
  List<double>? rowsOf(double y0, double y1) => own
      ? null
      : [
          0,
          for (final y in levels)
            if (y > y0 + least && y < y1 - least) (y - y0) / (y1 - y0),
          1,
        ];

  void rect(
    double u0,
    double u1,
    double y0,
    double y1, {
    required bool left,
    required bool right,
    required bool top,
    required bool bottom,
    bool stubbed = false,
    bool? first,
    List<(double, double)>? leftHoles,
    List<(double, double)>? rightHoles,
  }) {
    final l = u1 - u0, hh = y1 - y0;
    // (The inside face from the run's very start: 0, past a stopped-short
    // body at an inner corner, short of a reached-over one.)
    final iu0 = yard
        ? (first ?? u0 == cols.first.$1 ? 0.0 : u0)
        : u0 < t + 1e-6 && u0 > -t - 1e-6 && u0 != 0
        ? 0.0
        : u0;
    final il = u1 - iu0;
    _face(
      inner,
      [iu0, y0, 0],
      [il, 0, 0],
      [0, hh, 0],
      // (Rough rock: half-metre facets whatever the room's size.)
      (il / ((d.rough || d.crumbled) && !d.outdoor ? 0.5 : 0.5 * g)).ceil(),
      (hh / ((d.rough || d.crumbled) && !d.outdoor ? 0.5 : 0.5 * g)).ceil(),
      finish.metres,
      u0: iu0,
      v0: y0,
      cuts: knots(iu0, u1),
      rows: rowsOf(y0, y1),
    );
    _face(
      shell,
      [u1, y0, -t],
      [-l, 0, 0],
      [0, hh, 0],
      (l / g).ceil(),
      (hh / g).ceil(),
      sm,
      u0: yard ? -u1 : 0,
      v0: yard ? y0 : 0,
      cuts: knots(u1, u0),
      rows: rowsOf(y0, y1),
    );
    if (top) {
      _face(
        shell,
        [u0, y1, 0],
        [l, 0, 0],
        [0, 0, -t],
        (l / 1).ceil(),
        1,
        sm,
        u0: yard ? u0 : 0,
        cuts: knots(u0, u1),
      );
    }
    if (bottom) {
      _face(shell, [u0, y0, -t], [l, 0, 0], [0, 0, t], (l / 1).ceil(), 1, sm);
    }
    if (right) {
      for (final (a, b) in rightHoles ?? [(y0, y1)]) {
        _face(
          shell,
          [u1, a, 0],
          [0, 0, -t],
          [0, b - a, 0],
          1,
          (hh / 1).ceil(),
          sm,
          v0: yard ? a : 0,
          rows: rowsOf(a, b),
        );
      }
    }
    if (left) {
      for (final (a, b) in leftHoles ?? [(y0, y1)]) {
        _face(
          shell,
          [u0, a, -t],
          [0, 0, t],
          [0, b - a, 0],
          1,
          (hh / 1).ceil(),
          sm,
          v0: yard ? a : 0,
          rows: rowsOf(a, b),
        );
      }
    }
  }

  // (A yard's walls go a little into the ground: no sky shows along
  // their foot.)
  final foot = yard ? -0.06 : 0.0;
  // (Beside an opening a wall is closed only as high as the hole's
  // straight side: past it that side would be buried in the wall, its
  // edge a thin line up the lit wall. An arch closes itself from its
  // spring up, a round hole all round. A fence's gateway: all its height.)
  // ([u]: that side; [low], [high]: how far up the wall it is built.
  // Openings over one another: each that reaches it.)
  List<(double, double)>? holesOf(
    (double, double, RoomOpening?) c,
    double u,
    double low,
    double high,
  ) {
    final o = c.$3;
    if (o == null || d.outdoor) return null;
    (double, double) side(RoomOpening o, double a, double b) {
      final (y0, y1) = _spanOver(d, run, o, a, b);
      if ((o.styleInfo?.tall ?? TallShape.rect) == TallShape.round ||
          o.style == 'round') {
        return (y0, y0);
      }
      // (A shaped one's straight sides go up to the middle of its head.)
      return (y0, _holeShape(o, a, b - a, y0, y1)?.$2.$2 ?? y1);
    }

    return [
      for (final (o, a, b) in stacked[o] ?? [(o, c.$1, c.$2)])
        if ((a - u).abs() < 1e-6 || (b - u).abs() < 1e-6)
          if (side(o, a, b) case final (double, double) s
              when s.$1 < high && s.$2 > low && s.$2 > s.$1 + 1e-6)
            s,
    ];
  }

  final doors = <RoomPart>[];
  // The columns [cols] of the wall from [low] up to [h].
  // ([first]: from the run's very start.)
  void build(
    List<(double, double, RoomOpening?)> cols,
    double low,
    double h, {
    bool whole = true,
    bool first = true,
  }) {
    for (final (i, (u0, u1, o)) in cols.indexed) {
      final prevOpen = i > 0 && cols[i - 1].$3 != null;
      final nextOpen = i < cols.length - 1 && cols[i + 1].$3 != null;
      if (o == null) {
        rect(
          u0,
          u1,
          low,
          h,
          // (Ends: only a reached-over start shows; the other ends lie
          // against the next run.)
          left: (i == 0 && convex && whole) || prevOpen,
          right: nextOpen,
          top: true,
          bottom: false,
          first: i == 0 && first,
          leftHoles: prevOpen ? holesOf(cols[i - 1], u0, low, h) : null,
          rightHoles: nextOpen ? holesOf(cols[i + 1], u1, low, h) : null,
        );
        continue;
      }
      // (A gateway in a fence: a gap.)
      if (d.outdoor) continue;
      if (whole && stacked[o] != null) {
        // (One over another: the wall under the upper ones' floor, with
        // the lower ones in it, and the wall over it.)
        final all = stacked[o]!;
        final cut = all
            .where((x) => x.$1.level == 1)
            .map((x) => d.floorOf(x.$1))
            .reduce(math.min);
        for (final level in const [0, 1]) {
          build(
            columns(
              [
                for (final x in all)
                  if (x.$1.level == level) x,
              ],
              u0,
              u1,
            ),
            level == 0 ? low : cut,
            level == 0 ? cut : h,
            whole: false,
            first: i == 0 && first,
          );
        }
        continue;
      }
      final up = d.floorOf(o);
      final (y0, y1) = _spanOver(d, run, o, u0, u1);
      final shape = _holeShape(o, u0, u1 - u0, y0, y1);
      // (A yard has the sky behind it: over an arch the wall laps a hair
      // down past the pieces round it, so no line of sky shows there.)
      final lap = yard && shape != null ? 0.002 : 0.0;
      if (y0 > math.max(low, 0)) {
        rect(
          u0,
          u1,
          low,
          y0,
          left: false,
          right: false,
          // (Under a round hole the wall goes on up round it.)
          top:
              shape == null ||
              o.style == 'arch' ||
              (o.styleInfo?.tall ?? TallShape.round) != TallShape.round,
          bottom: false,
          first: i == 0 && first,
        );
      }
      if (y1 < h) {
        rect(
          u0,
          u1,
          y1 - lap,
          h,
          left: false,
          right: false,
          top: true,
          bottom: shape == null,
          first: i == 0 && first,
        );
      }
      if (shape != null) {
        _shapedWall(
          inner,
          shell,
          shape.$1,
          shape.$2,
          u0,
          u1,
          y0,
          y1,
          finish.metres,
          depth: t,
          shellMetres: yard ? sm : null,
        );
      }
      final part = o.style == null
          ? _openingPart(o, u0, u1, doorSwingLimit(d, o))
          : _styledOpening(
              o,
              u0,
              u1,
              _roomOver(d, run, o, u0, u1),
              doorSwingLimit(d, o),
              t,
            );
      // (Over a deck: up at its floor.)
      if (up > 0) {
        part.position.y = up;
        part.extras['floor'] = round4(up);
      }
      doors.add(part);
    }
  }

  build(cols, foot, h);

  // The stub: a low band, open at the doors.
  final stubB = MeshBuilder(), stubShell = MeshBuilder();
  final sh = math.min(stubHeight, h);
  // (Those over a deck do not come down to it.)
  final low = openings.every((x) => x.$1.level == 0)
      ? cols
      : columns(
          [
            for (final x in openings)
              if (x.$1.level == 0) x,
          ],
          start,
          end,
        );
  for (final (i, (u0, u1, o)) in low.indexed) {
    if (o != null && o.kind == OpeningKind.door) continue;
    final l = u1 - u0;
    final prevDoor = i > 0 && low[i - 1].$3?.kind == OpeningKind.door;
    final nextDoor =
        i < low.length - 1 && low[i + 1].$3?.kind == OpeningKind.door;
    final iu0 = i == 0 ? 0.0 : u0;
    _face(
      stubB,
      [iu0, 0, 0],
      [u1 - iu0, 0, 0],
      [0, sh, 0],
      ((u1 - iu0) / (0.5 * g)).ceil(),
      1,
      finish.metres,
      u0: iu0,
    );
    _face(
      stubShell,
      [u0, sh, 0],
      [l, 0, 0],
      [0, 0, -t],
      (l / (0.5 * g)).ceil(),
      1,
      1,
    );
    _face(stubShell, [u1, 0, -t], [-l, 0, 0], [0, sh, 0], (l / g).ceil(), 1, 1);
    if ((i == 0 && convex) || prevDoor) {
      _face(stubShell, [u0, 0, -t], [0, 0, t], [0, sh, 0], 1, 1, 1);
    }
    if (nextDoor) {
      _face(stubShell, [u1, 0, 0], [0, 0, -t], [0, sh, 0], 1, 1, 1);
    }
  }

  final rot = Quaternion.axisAngle(Vector3(0, 1, 0), f.turn);
  final (nx, nz) = wall.inward;
  final extras = {
    'wall': wall.name,
    // (Which way its inside faces: a game cuts away the walls whose
    // inside faces away from its camera.)
    'inward': [nx, 0, nz],
    // (Where it runs: its grid line, its cells along it, its ends in
    // metres (inside face, room space) and its height.)
    'line': run.line,
    'cells': [run.from, run.to],
    'from': [round4(f.at.x), round4(f.at.z)],
    'to': [
      round4(f.at.x + math.cos(f.turn) * f.len),
      round4(f.at.z - math.sin(f.turn) * f.len),
    ],
    'height': h,
    if (yard) 'thickness': t,
    if (d.outdoor) 'fence': true,
    // (Its foot on the ground all along: 'height' is over the ground.)
    if (drape) 'followsGround': true,
  };
  // (Rough rock: the inside bulges, rough_build.dart; the holes' edges
  // stay true.)
  final holes = [
    for (final (o, a, b) in openings)
      () {
        final (y0, y1) = _spanOver(d, run, o, a, b);
        return (a, b, y0, y1);
      }(),
  ];
  Mesh onGround(Mesh m) =>
      drape ? _fenceOnGround(m, d, f.at, f.turn) : _weathered(m, d, f, holes);
  final faces = <(Mesh, Mesh)>[];
  final name = run.name, stubName = run.name.replaceFirst('wall_', 'stub_');
  final full = RoomPart(
    name,
    position: f.at.clone(),
    rotation: rot,
    wall: wall,
    run: run,
    extras: extras,
    children: [
      ..._wallInsides(
        d,
        wall,
        '${name}_inside',
        inner.build(),
        onGround,
        faces,
      ),
      RoomPart(
        '${name}_edge',
        mesh: yard
            ? onGround(shell.build())
            : _coloured(onGround(shell.build()), edge),
        // (The wall that differs is its own finish outside too.)
        material: !yard
            ? 'shell'
            : d.trim.wall == wall && d.trim.wallFinish != null
            ? ledgeMaterial(d.trim.wallFinish!)
            : 'walls',
      ),
      ..._wallMouldings(
        d,
        run,
        f,
        d.rough || d.crumbled ? _onFaces(faces) : (m) => m,
      ),
      ...doors,
    ],
  );
  final stub = RoomPart(
    stubName,
    position: f.at.clone(),
    rotation: rot,
    wall: wall,
    run: run,
    stub: true,
    extras: {...extras, 'stub': true},
    children: [
      ..._wallInsides(d, wall, '${stubName}_inside', stubB.build(), onGround),
      RoomPart(
        '${stubName}_edge',
        mesh: _coloured(onGround(stubShell.build()), edge),
        material: 'shell',
      ),
      // (The doors stay: a cut-away wall still shows them and their swing.)
      for (final p in doors)
        for (final leaf in p.children)
          // (A shutter's curtain goes with its wall: it hangs from the
          // housing.)
          if (leaf.extras['door'] case final Map door when door['roll'] != true)
            RoomPart(
              '${leaf.name}_stub',
              position: p.position.clone(),
              children: [leaf],
            ),
    ],
  );
  return (full, stub);
}

/// Wall mesh [m] (wall space) as a ruin's or a rock's is, clear of its
/// [holes] (a whole smooth wall, or a fence: as it is).
Mesh _weathered(
  Mesh m,
  RoomDesign d,
  ({Vector3 at, double turn, double len, double Function(int) u}) f,
  List<(double, double, double, double)> holes,
) => d.outdoor
    ? m
    : d.crumbled
    // (Broken down first, along the run as it was; then roughened.)
    ? (d.rough
          ? _roughWall(_crumbledWall(m, d, f, holes), d, f, holes)
          : _crumbledWall(m, d, f, holes))
    : d.rough
    ? _roughWall(m, d, f, holes)
    : m;

/// [m], lying on the wall of [run] in room space, in that wall's own
/// space, following the wall where it is rough or broken down.
Mesh _onWallFace(RoomDesign d, WallRun run, Mesh m) {
  final f = _wallFrame(d, run);
  final back = Matrix4.inverted(
    Matrix4.compose(
      f.at,
      Quaternion.axisAngle(Vector3(0, 1, 0), f.turn),
      Vector3.all(1),
    ),
  );
  final pos = Float32List(m.positions.length);
  final nor = Float32List(m.normals.length);
  final o = back.getTranslation();
  for (var i = 0; i + 2 < pos.length; i += 3) {
    pos.setAll(i, back.transformed3(_v3(m.positions, i ~/ 3)).storage);
    nor.setAll(i, (back.transformed3(_v3(m.normals, i ~/ 3)) - o).storage);
  }
  return _weathered(
    Mesh(
      positions: pos,
      normals: nor,
      uvs: m.uvs,
      indices: m.indices,
      colors: m.colors,
    ),
    d,
    f,
    [
      for (final w in d.openings)
        if (d.runOf(w) == run)
          if (_holeOf(d, w) case final g?) (g.u0, g.u1, g.y0, g.y1),
    ],
  );
}

/// A door's leaf on its hinges, or a window's glass and sill, in the gap
/// from [u0] to [u1] (wall space).
RoomPart _openingPart(
  RoomOpening o,
  double u0,
  double u1, [
  double maxOpen = doorOpenAngle,
]) {
  const t = wallThickness;
  final l = u1 - u0;
  if (o.kind == OpeningKind.window) {
    final k = ShapeKit()
      ..box(
        l + 0.08,
        0.05,
        t + 0.1,
        0xFFF0EEE8,
        l / 2,
        o.bottom - 0.02,
        -t / 2 + 0.03,
      )
      ..box(
        0.04,
        o.top - o.bottom,
        0.04,
        0xFFF0EEE8,
        l / 2,
        (o.top + o.bottom) / 2,
        -t / 2,
      );
    // The glass: two panes either side of the bar, each a sheet
    // [paneGap] thick (its inner and outer faces apart, never one plane),
    // standing on the sill: nothing cuts through it.
    final glass = MeshBuilder();
    final y0 = o.bottom + 0.005, gh = o.top - y0;
    for (final (a, b) in [(0.0, l / 2 - 0.02), (l / 2 + 0.02, l)]) {
      _face(
        glass,
        [a, y0, -t / 2 + paneGap / 2],
        [b - a, 0, 0],
        [0, gh, 0],
        1,
        2,
        1,
      );
      _face(
        glass,
        [b, y0, -t / 2 - paneGap / 2],
        [a - b, 0, 0],
        [0, gh, 0],
        1,
        2,
        1,
      );
    }
    return RoomPart(
      'window_${o.id}',
      position: Vector3(u0, 0, 0),
      extras: {
        'opening': o.id,
        'window': {'width': round4(l), 'sill': o.bottom, 'top': o.top},
        if (o.pane != null) 'pane': o.pane!.toJson(),
      },
      children: [
        RoomPart(
          'window_${o.id}_frame',
          mesh: _merge(k.parts),
          material: 'objects',
        ),
        if (o.pane == null)
          RoomPart(
            'window_${o.id}_glass',
            mesh: _coloured(glass.build(), 0xFF9CC4D8),
            material: 'glass',
          )
        else
          ..._insideWindow(o, glass.build(), l, o.bottom, o.top),
      ],
    );
  }
  // The leaf: from its hinge along +u (hinge left) or -u. It turns about
  // the corner of its face on the side it swings to, so its hinge end
  // moves away from the post instead of into it.
  final dir = o.hingeLeft ? 1.0 : -1.0;
  final hinge = o.hingeLeft ? u0 : u1;
  // (The leaf hangs a gap clear of the floor, the head and the posts:
  // never flat on them nor into them.)
  const gap = 0.028, pivotZ = 0.025;
  final side = o.swingIn ? 1.0 : -1.0;
  final leafW = l - 0.056, hh = o.top - 0.03;
  final k = ShapeKit()
    ..box(leafW, hh, 0.045, 0xFF8A5A34, dir * leafW / 2, hh / 2, -side * pivotZ)
    ..box(
      leafW - 0.16,
      hh - 0.3,
      0.05,
      0xFF9A6A40,
      dir * leafW / 2,
      hh / 2 + 0.05,
      -side * pivotZ,
    )
    ..box(
      0.03,
      0.03,
      0.16,
      0xFFC8CCD2,
      dir * (leafW - 0.08),
      1.0,
      -side * pivotZ,
    );
  final swing = o.open ? -side * dir * maxOpen : 0.0;
  final frame = ShapeKit();
  for (final x in [0.0, l]) {
    frame.box(0.05, o.top, t + 0.02, 0xFF7A5232, x, o.top / 2, -t / 2);
  }
  frame.box(l + 0.05, 0.05, t + 0.02, 0xFF7A5232, l / 2, o.top, -t / 2);
  return RoomPart(
    'doorway_${o.id}',
    position: Vector3(u0, 0, 0),
    children: [
      RoomPart(
        'doorway_${o.id}_frame',
        mesh: _merge(frame.parts),
        material: 'objects',
      ),
      RoomPart(
        'door_${o.id}',
        mesh: _merge(k.parts),
        position: Vector3(hinge - u0 + dir * gap, 0.01, -t / 2 + side * pivotZ),
        rotation: Quaternion.axisAngle(Vector3(0, 1, 0), swing),
        extras: {
          'opening': o.id,
          'tags': ['door'],
          ...o.logicExtras,
          'door': {
            'width': round4(l),
            'height': RoomOpening.doorHeight,
            'swing': o.swingIn ? 'in' : 'out',
            'hinge': o.hingeLeft ? 'left' : 'right',
            'openAngle': round4(o.swingIn ? -dir * maxOpen : dir * maxOpen),
            'axis': 'Y',
          },
        },
      ),
    ],
  );
}

/// How many looks objects of type [t] have: the original, the swap
/// ([RoomTags.swap]) and its more looks ([RoomTags.looks]).
int lookCount(RoomObjectType t) =>
    t.tags.swap == null ? 1 : 2 + (t.tags.looks?.length ?? 0);

/// The flags that show look [l] ([lookIndex] the other way round).
Map<String, Object?> lookFlags(int l) => {
  'alt': l == 1,
  'look': l < 2 ? 0 : l - 1,
};

/// What an object's state changes in how it looks, for its node's
/// extras (`switch`): its looks (each with the flags that show it, and
/// the one shown now), the states it glows in, opens in and runs in.
/// Null: nothing.
Map<String, Object?>? _switches(
  String id,
  RoomObjectType t,
  ShapeKit k,
  int current,
  List<String> glowIn,
  String? value,
) {
  final looks = lookCount(t);
  final glows = k.parts.any((p) => p.group == 'glow' || p.lit);
  final opens = t.tags.container != null && k.moving.isNotEmpty;
  final runs = t.tags.states.contains('running');
  final stateKeys = {
    for (final p in k.parts)
      if (p.inStates != null) stateKey(p.inStates!),
  };
  if (looks < 2 && !glows && !opens && !runs && stateKeys.isEmpty) {
    return null;
  }
  return {
    if (looks > 1) ...{
      'looks': [
        for (var l = 0; l < looks; l++)
          {
            'look': l,
            'name': l == 0
                ? 'original'
                : l == 1
                ? t.tags.swap
                : t.tags.looks![l - 2],
            'flags': lookFlags(l),
            'node': '${id}_look_$l',
          },
      ],
      'lookNow': current,
    },
    if (glows) 'glowIn': glowIn,
    if (opens)
      'openIn': [
        for (final v in t.tags.states)
          if (PlacedObject.opens(v)) v,
      ],
    if (runs) 'runningIn': const ['running'],
    // (Parts shown in some states only: each node and the states it
    // shows in; [RoomView.setState].)
    if (stateKeys.isNotEmpty)
      'stateParts': [
        for (final key in stateKeys)
          {'node': '${id}_state_$key', 'shownIn': key.split('+')},
      ],
  };
}

/// The name part of a node shown in [states] (`<id>_state_<key>`): the
/// states in order, joined by `+`.
String stateKey(Set<String> states) => ([...states]..sort()).join('+');

/// [k] with only the parts in look [look] ([ShapePart.inLooks]).
ShapeKit _inLook(ShapeKit k, int look) {
  bool shown(ShapePart p) => p.inLooks?.contains(look) ?? true;
  if (k.parts.every(shown) && k.inside.every(shown)) return k;
  final out = ShapeKit()
    ..moving.addAll(k.moving)
    ..parts.addAll(k.parts.where(shown))
    ..inside.addAll(k.inside.where(shown));
  out.solidOnly.addAll(k.solidOnly.where(shown));
  return out;
}

/// A covering ([RoomObjectType.cover]: a towel, a blanket, a splat) laid
/// on [d]'s ground: [part] (placed, its feet at [y], the lowest ground
/// under it) with every corner of its meshes raised by the ground under
/// that corner, so it lies along a slope or over a bump instead of
/// cutting into it (its own shape kept over the ground). On level ground
/// it is [part] as it was.
RoomPart _drape(RoomDesign d, RoomPart part, double y) {
  RoomPart lay(RoomPart p, Matrix4 parent) {
    final m = parent * Matrix4.compose(p.position, p.rotation, Vector3.all(1));
    final inv = Matrix4.inverted(m);
    Mesh? mesh = p.mesh;
    if (mesh != null) {
      final pos = Float32List.fromList(mesh.positions);
      for (var i = 0; i < pos.length; i += 3) {
        final w = m.transform3(Vector3(pos[i], pos[i + 1], pos[i + 2]));
        final lift = groundHeight(d, w.x, w.z) - y;
        if (lift.abs() < 1e-5) continue;
        // (Straight up in the room, in the part's own space.)
        final up = inv.rotated3(Vector3(0, lift, 0));
        pos
          ..[i] += up.x
          ..[i + 1] += up.y
          ..[i + 2] += up.z;
      }
      mesh = Mesh(
        positions: pos,
        normals: mesh.normals,
        uvs: mesh.uvs,
        indices: mesh.indices,
        colors: mesh.colors,
        sortOffsets: mesh.sortOffsets,
      );
    }
    return RoomPart(
      p.name,
      mesh: mesh,
      material: p.material,
      position: p.position.clone(),
      rotation: p.rotation.clone(),
      children: [for (final c in p.children) lay(c, m)],
      extras: p.extras,
      layer: p.layer,
      visible: p.visible,
      wall: p.wall,
      run: p.run,
      stub: p.stub,
    );
  }

  return lay(part, Matrix4.identity());
}

/// An object: its body, its glow (lit up while its light is on), and its
/// moving parts on their pivots, opened as its state says. Its extras
/// carry its logic; a link names its target's node ([doors]: the ids
/// that are doors, `door_<id>`; the rest objects, `obj_<id>`).
RoomPart _object(
  RoomObjectType t,
  PlacedObject o, {
  Set<String> doors = const {},
  bool allLooks = false,
}) {
  o = startedObject(t, o);
  // (Painted in its colourway: the same blocks, other colours and maybe
  // a photo material.)
  // (Only the parts in the look it shows: a plate's topping, a pan's
  // contents. [allLooks]: every look's, those that differ by look in
  // nodes of their own.)
  final looks = lookCount(t);
  final current = lookIndex(o.state);
  final every = allLooks && looks > 1;
  final k = every
      ? colouredShape(t, o.colourway)
      : _inLook(colouredShape(t, o.colourway), current);
  final on = o.flag('on');
  final groups = <String, List<ShapePart>>{};
  for (final p in k.parts) {
    groups.putIfAbsent(p.group, () => []).add(p);
  }
  final children = <RoomPart>[];
  // (Faces hidden inside another block are left out, and faces cut where
  // a block goes into another: across the moving parts too, where they
  // are (shut: a drawer in its desk; open: the drawer out through the
  // desk's front, which opens round it).)
  final open = t.tags.container != null && o.flag('open');
  // (A ride's parts posed [time] seconds into running: its pictures and
  // the flush check's frames. At rest, 0: horses at their own heights.)
  final time = o.flag('running')
      ? ((o.state['time'] as num?)?.toDouble() ?? 0)
      : 0.0;
  // How far along its travel a part that opens stands (0 shut, 1 open):
  // a container's as its flag says; a gate's, a door's, a hatch's where
  // its own `at` has the object's state.
  bool gate(Movable? m) =>
      (m?.info['at'] as Map?)?.containsKey('open') ?? false;
  double opened(Movable m) {
    if (t.tags.container != null) return open ? 1 : 0;
    if (!gate(m)) return 0;
    return ((m.info['at']! as Map)[o.value] as num?)?.toDouble() ?? 0;
  }

  // A moving part's own move, in its parent's unmoved space.
  Matrix4 own(String group) {
    final m = k.moving[group];
    if (m == null) return Matrix4.identity();
    if (m.rides) {
      final (q, lift) = m.poseAt(time);
      return Matrix4.translation(m.pivot + Vector3(0, lift, 0)) *
          Matrix4.compose(Vector3.zero(), q, Vector3.all(1)) *
          Matrix4.translation(-m.pivot);
    }
    final far = opened(m);
    if (far == 0 && m.rest == 0) return Matrix4.identity();
    if (m.axis != null) {
      return Matrix4.translation(m.pivot) *
          Matrix4.compose(
            Vector3.zero(),
            Quaternion.axisAngle(m.axis!, m.rest + m.angle * far),
            Vector3.all(1),
          ) *
          Matrix4.translation(-m.pivot);
    }
    return Matrix4.translation((m.slide ?? Vector3.zero()) * far);
  }

  // Where a group is (its parents' moves and its own), object space.
  final moves = <String, Matrix4>{};
  Matrix4 move(String group) => moves[group] ??= () {
    final parent = k.moving[group]?.parent;
    return parent == null ? own(group) : move(parent) * own(group);
  }();
  bool still(String g) => move(g).isIdentity();

  // Whether part [p] is in look [l].
  bool inLook(ShapePart p, int l) => p.inLooks?.contains(l) ?? true;
  // Whether it comes and goes with the object's state (a broken screen).
  bool stated(ShapePart p) => p.inStates != null;
  // Whether it is in every look.
  bool always(ShapePart p) =>
      p.inLooks == null ||
      [for (var l = 0; l < looks; l++) l].every((l) => p.inLooks!.contains(l));

  // The blocks as group [g] sees them (in its own, unmoved space): those
  // in look [l], or (null) those in every look (only what is always
  // there cuts into what is always there).
  // (What is there in some states only cuts into nothing: [mine], the
  // blocks of such a node (shown in those states), are cut by what is
  // always there and by what is there in one of the same states.)
  // (In a file what opens and what it opens out of cut nothing out of
  // each other: a game moves it, and no face of either may be missing
  // then.)
  List<ShapePart> cullFor(String g, [int? l, Set<String>? mine]) {
    final back = Matrix4.inverted(move(g));
    final gStill = still(g);
    bool opens(String h) => h == t.tags.container || gate(k.moving[h]);
    bool apart(String h) => allLooks && h != g && (opens(g) || opens(h));
    final keep = [
      for (final q in k.parts)
        if (!apart(q.group) &&
            (!stated(q) || (mine != null && q.inStates!.any(mine.contains))) &&
            (!every || (l == null ? always(q) : inLook(q, l))))
          q,
    ];
    return [
      for (final q in keep)
        if (q.group == g || (gStill && still(q.group)))
          q
        else
          ShapePart(
            q.group,
            q.mesh,
            q.colour,
            back * move(q.group) * q.transform,
            half: q.half,
          ),
    ];
  }

  // (Textured parts go in a mesh of their own per texture: the swapped
  // look's texture while state `alt` is on.)
  // (State `look` n > 0: the part's nth more look, if it has one.)
  final alt = o.flag('alt');
  final look = (o.state['look'] as num?)?.toInt() ?? 0;
  String? texOf(ShapePart p) {
    final looks = p.lookTex;
    if (look > 0 && looks != null && look <= looks.length) {
      return looks[look - 1];
    }
    return alt && p.altTex != null ? p.altTex : p.tex;
  }

  // (Its texture in look [l]: the one it shows now as [texOf] has it.)
  String? texIn(ShapePart p, int l) {
    if (l == current) return texOf(p);
    if (l >= 2) {
      final ls = p.lookTex;
      return ls != null && l - 1 <= ls.length ? ls[l - 2] : p.tex;
    }
    return l == 1 ? p.altTex ?? p.tex : p.tex;
  }

  // Whether part [p] looks different from one look to another (it comes
  // and goes, or its picture changes).
  bool differs(ShapePart p) {
    if (!every) return false;
    if (!always(p)) return true;
    if (p.map == null) return false;
    final t0 = texIn(p, 0);
    for (var l = 1; l < looks; l++) {
      if (texIn(p, l) != t0) return true;
    }
    return false;
  }

  // (One that comes and goes with the state too is in its state's node,
  // by look inside it.)
  bool varies(ShapePart p) => !stated(p) && differs(p);

  Map<String?, List<ShapePart>> byTex(List<ShapePart> ps, [int? l]) {
    final out = <String?, List<ShapePart>>{};
    for (final p in ps) {
      (out[p.map == null ? null : (l == null ? texOf(p) : texIn(p, l))] ??= [])
          .add(p);
    }
    return out;
  }

  // The states it glows in (a light: `on`; a TV `static` too; a ride
  // `running`).
  final glowIn = [
    for (final v in t.tags.states)
      if (PlacedObject.glows(v)) v,
  ];
  String glowMaterial(String? tex, [bool lit = true]) => tex == null
      ? (on && lit ? 'glow' : 'dim')
      : '${on && lit ? 'glow' : 'dim'}:$tex';
  // (A glow part's switch: the states it glows in, its material lit and
  // dark. A ride's bulb: also lit by its pattern while running.)
  Map<String, Object?> glowExtras(String? tex) => {
    'glow': true,
    'glowIn': glowIn,
    'materials': {
      'on': tex == null ? 'glow' : 'glow:$tex',
      'off': tex == null ? 'dim' : 'dim:$tex',
    },
  };

  // The nodes of [ps] (group [g]): those the same in every look as
  // [make] makes them; the rest in a node per look, `<id>_look_<n>`
  // (hidden while it is not the look shown).
  List<RoomPart> byLook(
    List<ShapePart> ps,
    String g,
    RoomPart Function(String? tex, List<ShapePart> ps, List<ShapePart> cull)
    make,
  ) {
    final same = [
      for (final p in ps)
        if (!varies(p) && !stated(p)) p,
    ];
    final out = [
      for (final e in byTex(same).entries) make(e.key, e.value, cullFor(g)),
    ];
    // (Those shown in some states only: a node per set of states,
    // hidden while the object is in another.)
    final byStates = <String, List<ShapePart>>{};
    for (final p in ps) {
      if (stated(p)) (byStates[stateKey(p.inStates!)] ??= []).add(p);
    }
    // (A node per look of those of [some] that differ by look, those of
    // the states [shownIn] only, if any.)
    List<RoomPart> lookNodes(List<ShapePart> some, [Set<String>? shownIn]) => [
      if (every)
        for (var l = 0; l < looks; l++)
          if ([
                for (final p in some)
                  if (inLook(p, l)) p,
              ]
              case final mine when mine.isNotEmpty)
            RoomPart(
              '${o.id}_look_$l',
              children: [
                for (final e in byTex(mine, l).entries)
                  make(e.key, e.value, cullFor(g, l, shownIn)),
              ],
              extras: {
                'look': l,
                'shownWhen': lookFlags(l),
                if (l != current) 'visible': false,
              },
            ),
    ];
    for (final e in byStates.entries) {
      final shownIn = e.key.split('+');
      out.add(
        RoomPart(
          '${o.id}_state_${e.key}',
          children: [
            for (final b in byTex([
              for (final p in e.value)
                if (!differs(p)) p,
            ]).entries)
              make(b.key, b.value, cullFor(g, null, shownIn.toSet())),
            ...lookNodes([
              for (final p in e.value)
                if (differs(p)) p,
            ], shownIn.toSet()),
          ],
          extras: {
            'shownIn': shownIn,
            if (!shownIn.contains(o.value)) 'visible': false,
          },
        ),
      );
    }
    out.addAll(
      lookNodes([
        for (final p in ps)
          if (varies(p)) p,
      ]),
    );
    return out;
  }

  final body = groups.remove('body');
  if (body != null) {
    // (A lit part of the body glows as the glow group does.)
    final lit = [
      for (final p in body)
        if (p.lit) p,
    ];
    body.removeWhere((p) => p.lit);
    if (lit.isNotEmpty) (groups['glow'] ??= []).addAll(lit);
    children.addAll(
      byLook(
        body,
        'body',
        (tex, ps, cull) => RoomPart(
          tex == null ? '${o.id}_body' : '${o.id}_body_$tex',
          mesh: _merge(ps, all: k.parts, cull: cull),
          material: tex == null ? 'objects' : 'tex:$tex',
          layer: t.cover ? -1 : 0,
          // (A covering on a deck or on a thing is not under everything:
          // it sorts with what it lies on, nudged forward, below.)
          extras: t.cover && (o.level > 0 || o.on != null)
              ? const {'liesOnTop': true}
              : null,
        ),
      ),
    );
  }
  final glow = groups.remove('glow');
  if (glow != null) {
    children.addAll(
      byLook(
        glow,
        'glow',
        (tex, ps, cull) => RoomPart(
          '${o.id}_glow',
          mesh: _merge(ps, all: k.parts, cull: cull),
          // ('dim': lit and darker; a switch swaps the material only.)
          material: glowMaterial(tex),
          extras: glowExtras(tex),
        ),
      ),
    );
  }
  // Clear plastic (a blister pack's bubble): a see-through node of its
  // own.
  final clear = groups.remove('clear');
  if (clear != null) {
    children.addAll(
      byLook(
        clear,
        'clear',
        (tex, ps, cull) => RoomPart(
          '${o.id}_clear',
          mesh: _merge(ps, all: k.parts, cull: cull),
          material: 'clear',
        ),
      ),
    );
  }
  // Moving parts: each a node on its pivot, in its parent's node (a
  // carousel's horses on its platform, a plane on its arm on the rotor),
  // its lit and textured blocks in nodes of their own inside it.
  RoomPart moving(String g) {
    final m = k.moving[g];
    final ps = groups[g] ?? const <ShapePart>[];
    final pivot = m?.pivot ?? Vector3.zero();
    final Quaternion rot;
    final Vector3 at;
    if (m != null && m.rides) {
      final (q, lift) = m.poseAt(time);
      final base = m.parent == null
          ? Vector3.zero()
          : k.moving[m.parent!]?.pivot ?? Vector3.zero();
      rot = q;
      at = pivot - base + Vector3(0, lift, 0);
    } else {
      final far = m == null ? 0.0 : opened(m);
      rot = m?.axis != null && (far != 0 || m!.rest != 0)
          ? Quaternion.axisAngle(m!.axis!, m.rest + m.angle * far)
          : Quaternion.identity();
      at = pivot + (m?.slide ?? Vector3.zero()) * far;
    }
    // (What sinks into the floor is cut off at it where the room is
    // drawn: the floor is drawn first, so it would show through. A file
    // has the whole of it.)
    final sinks =
        !allLooks &&
        t.mount == RoomMount.floor &&
        m?.axis == null &&
        !(m?.rides ?? false) &&
        at.y < pivot.y - 1e-6;
    // (A part with its own axes: its node turned as it lies, its blocks
    // turned back in it, so they stand where they did.)
    final own = m?.lies;
    Mesh drawn(Mesh mesh) {
      final cut = sinks ? _above(mesh, -at.y) : mesh;
      return own == null ? cut : _turnedBack(cut, own);
    }

    final cull = cullFor(g);
    // (A ride's marquee bulb: lit as its pattern has it at [time].)
    final lights = t.tags.ride?.lights;
    final bulbLit = lights == null || m?.info['bulb'] == null
        ? true
        : o.flag('running') &&
              lights.on(
                m!.info['string']! as int,
                m.info['bulb']! as int,
                time,
              );
    // (Its plain blocks are its own mesh; those that differ by look go
    // in their look's node, `<id>_<g>_plain`.)
    final plain = [
      for (final p in ps)
        if (!p.lit && !p.clear && p.map == null && !varies(p) && !stated(p)) p,
    ];
    final kids = <RoomPart>[
      ...byLook(
        [
          for (final p in ps)
            if (!p.lit && !p.clear && (p.map != null || varies(p) || stated(p)))
              p,
        ],
        g,
        (tex, ps, cull) => RoomPart(
          tex == null ? '${o.id}_${g}_plain' : '${o.id}_${g}_$tex',
          mesh: drawn(_merge(ps, offset: -pivot, all: k.parts, cull: cull)),
          material: tex == null ? 'objects' : 'tex:$tex',
        ),
      ),
      ...byLook(
        [
          for (final p in ps)
            if (p.lit) p,
        ],
        g,
        (tex, ps, cull) => RoomPart(
          '${o.id}_glow',
          mesh: drawn(_merge(ps, offset: -pivot, all: k.parts, cull: cull)),
          material: glowMaterial(tex, bulbLit),
          extras: glowExtras(tex),
        ),
      ),
      ...byLook(
        [
          for (final p in ps)
            if (p.clear) p,
        ],
        g,
        (tex, ps, cull) => RoomPart(
          '${o.id}_${g}_clear',
          mesh: drawn(_merge(ps, offset: -pivot, all: k.parts, cull: cull)),
          material: 'clear',
        ),
      ),
      for (final c in k.moving.keys)
        if (k.moving[c]!.parent == g) moving(c),
    ];
    return RoomPart(
      '${o.id}_$g',
      mesh: plain.isEmpty
          ? null
          : drawn(_merge(plain, offset: -pivot, all: k.parts, cull: cull)),
      position: at,
      rotation: own == null ? rot : rot * own,
      children: kids,
      extras: {
        'moves': g,
        'pivot': [round4(pivot.x), round4(pivot.y), round4(pivot.z)],
        if (m != null && m.rides)
          ...m.rideJson(g)
        else ...{
          if (m?.axis != null && m!.rest == 0) 'openAngle': round4(m.angle),
          if (m != null && m.rest != 0) 'rest': round4(m.rest),
          if (m?.axis != null) 'axis': [m!.axis!.x, m.axis!.y, m.axis!.z],
          if (m?.slide != null) 'slide': [m!.slide!.x, m.slide!.y, m.slide!.z],
          // (What a game may want to know about the part: a stocked
          // thing's object id and colourway, a claw, a puck.)
          ...?m?.info,
        },
        // (What goes about with someone on it has its own: solids.dart.)
        if (solidsMove(m))
          'solids': [for (final s in _solidsOf(o, t, g)) s.toJson()],
      },
    );
  }

  for (final g in {...groups.keys, ...k.moving.keys}) {
    if (k.moving[g]?.parent case final p? when k.moving.containsKey(p)) {
      continue;
    }
    children.add(moving(g));
  }
  return RoomPart(
    'obj_${o.id}',
    children: children,
    extras: {
      'object': o.type,
      'id': o.id,
      'label': t.label,
      // (Which style it is drawn in, and the other style's one of it.)
      ...objectStyleJson(t),
      'cell': [o.x, o.z],
      'footprint': [
        ...() {
          final (w, d) = t.footprint(o.turn);
          return [w, d];
        }(),
      ],
      'turn': o.turn,
      if (o.colourway != null) 'colourway': o.colourway,
      // (A Car Creator car as scenery: which car goes on this node.)
      if (isCarType(o.type) && o.car != null) 'car': roomCarExtras(o),
      'standsOn': o.on,
      'tags': t.tags.names,
      'logic': {...t.tags.toJson(), 'breaks': ?breaksJson(t, o)},
      // (What is in the way of a car or a walker: solids.dart.)
      if (objectSolids(t) case final solids when solids.isNotEmpty)
        'solids': [for (final x in solids) x.toJson()],
      if (walkThroughObjects.contains(o.type)) 'walkThrough': true,
      if (o.value != null) 'state': o.value,
      if (t.tags.states.isNotEmpty) 'states': t.tags.states,
      'flags': o.state,
      'switch': ?_switches(o.id, t, k, current, glowIn, o.value),
      if (o.links.isNotEmpty)
        'links': [
          for (final l in o.links)
            {
              ...l.toJson(),
              'node':
                  '${doors.contains(l.target) ? 'door' : 'obj'}_${l.target}',
            },
        ],
      if (t.tags.holds) 'contents': [for (final c in o.contents) c.toJson()],
      if (o.text != null) 'text': o.text,
      if (t.tags.ride != null)
        'rideParts': [
          for (final e in k.moving.entries)
            if (e.value.rides) e.value.rideJson(e.key),
        ],
    },
  );
}

/// The solids of [o]'s moving part [g], from its node: a platform's are
/// its box (a grid's bars are one floor), like its `motion.solid`.
List<Solid> _solidsOf(PlacedObject o, RoomObjectType t, String g) {
  if (o.platform case final p? when g == 'platform') {
    final (w, thick, d) = p.size;
    return [platformSolid(w, thick, d, round: p.round)];
  }
  return movingSolids(t, g);
}

/// [m] with everything below [y] cut off.
Mesh _above(Mesh m, double y) {
  final uvs = m.uvs, colors = m.colors, sort = m.sortOffsets;
  final pos = <double>[], nor = <double>[], uv = <double>[];
  final idx = <int>[], col = <int>[], off = <double>[];
  // A corner on the edge from [a] to [b], [f] of the way (0: [a] itself).
  int corner(int a, int b, double f) {
    double mix(List<double> v, int n, int i) =>
        v[a * n + i] + (v[b * n + i] - v[a * n + i]) * f;
    for (var i = 0; i < 3; i++) {
      pos.add(mix(m.positions, 3, i));
      nor.add(mix(m.normals, 3, i));
    }
    uv.addAll([mix(uvs, 2, 0), mix(uvs, 2, 1)]);
    // (A block is one colour all over.)
    if (colors != null) col.add(colors[a]);
    return pos.length ~/ 3 - 1;
  }

  double over(int v) => m.positions[v * 3 + 1] - y;
  for (var i = 0; i < m.indices.length; i += 3) {
    final ring = <int>[];
    for (var e = 0; e < 3; e++) {
      final a = m.indices[i + e], b = m.indices[i + (e + 1) % 3];
      final ha = over(a), hb = over(b);
      if (ha >= 0) ring.add(corner(a, b, 0));
      if ((ha > 0 && hb < 0) || (ha < 0 && hb > 0)) {
        ring.add(corner(a, b, ha / (ha - hb)));
      }
    }
    for (var e = 2; e < ring.length; e++) {
      idx.addAll([ring[0], ring[e - 1], ring[e]]);
      if (sort != null) off.addAll([sort[i], sort[i + 1], sort[i + 2]]);
    }
  }
  return Mesh(
    positions: Float32List.fromList(pos),
    normals: Float32List.fromList(nor),
    uvs: Float32List.fromList(uv),
    indices: Uint32List.fromList(idx),
    colors: colors == null ? null : Uint32List.fromList(col),
    sortOffsets: sort == null ? null : Float32List.fromList(off),
  );
}

/// [parts] as one mesh, each vertex in its part's colour (times [dim]),
/// moved by [offset] (a moving part's pivot).
///
/// With no depth buffer, two things help it sort: a box face hidden
/// inside another box of the object ([all]: every block of it) is left
/// out, and each triangle sorts a little out along its normal, the
/// smaller blocks further ([Mesh.sortOffsets]): a cushion on a seat, a
/// screen on a TV, a handle on a door are drawn after what they sit on.
/// A face of a block lying flat on (or within [flushGap] of) a face of a
/// bigger block is moved out to [flushGap] in front of it ([_flushPush]):
/// no two layers share a plane, so every one has an order that is right
/// from all sides (docs/MODEL_RULES.md).
Mesh _merge(
  List<ShapePart> parts, {
  Vector3? offset,
  double dim = 1,
  List<ShapePart>? all,
  List<ShapePart>? cull,
}) {
  final everything = all ?? parts;
  final boxes = [
    for (final b in cull ?? parts)
      if (b.half != null) (b, Matrix4.inverted(b.transform)),
  ];
  // (Worked out once for an object's blocks: each of its moving parts
  // and textures is merged against the same ones.)
  final (bySize, pushes) = _bySizeOf[everything] ??= () {
    final bySize = [...everything]
      ..sort((a, b) => _volume(b).compareTo(_volume(a)));
    return (bySize, _flushPush(bySize));
  }();
  final pos = <double>[], nor = <double>[], uv = <double>[];
  final idx = <int>[], col = <int>[], sort = <double>[];
  for (final p in parts) {
    final m = p.half == null ? p.mesh : _carved(p, boxes), xf = p.transform;
    final planes = pushes[p] ?? const <_Push>[];
    final r = xf.getRotation();
    final base = pos.length ~/ 3;
    final c = dim == 1 ? p.colour : shade(p.colour, dim);
    final push = bySize.length < 2
        ? 0.0
        : 0.05 * bySize.indexOf(p) / (bySize.length - 1);
    final vs = <Vector3>[], ns = <Vector3>[];
    for (var i = 0; i < m.vertexCount; i++) {
      final v = xf.transformed3(
        Vector3(
          m.positions[i * 3],
          m.positions[i * 3 + 1],
          m.positions[i * 3 + 2],
        ),
      );
      for (final q in planes) {
        if ((q.n.dot(v) - q.d).abs() < 1e-5) v.addScaled(q.n, q.by);
      }
      final n = r.transformed(
        Vector3(m.normals[i * 3], m.normals[i * 3 + 1], m.normals[i * 3 + 2]),
      )..normalize();
      vs.add(v);
      ns.add(n);
      pos.addAll([
        v.x + (offset?.x ?? 0),
        v.y + (offset?.y ?? 0),
        v.z + (offset?.z ?? 0),
      ]);
      nor.addAll([n.x, n.y, n.z]);
      final map = p.map;
      if (map == null || map.mesh) {
        uv.addAll([m.uvs[i * 2], m.uvs[i * 2 + 1]]);
      } else {
        final (u, w) = _planarUv(
          map,
          m.positions[i * 3],
          m.positions[i * 3 + 1],
          m.positions[i * 3 + 2],
          m.normals[i * 3],
          m.normals[i * 3 + 1],
          m.normals[i * 3 + 2],
        );
        uv.addAll([u, w]);
      }
      col.add(c);
    }
    for (var t = 0; t < m.triangleCount; t++) {
      final a = m.indices[t * 3],
          b = m.indices[t * 3 + 1],
          cc = m.indices[t * 3 + 2];
      final n = ns[a];
      // (Hidden: all three corners inside one other box; a clear one
      // hides nothing: a clear colourway's shell shows what is inside.)
      var hidden = false;
      for (final (o, inv) in boxes) {
        if (identical(o, p) || o.group == 'clear' || o.clear) continue;
        final h = o.half! + Vector3.all(1e-4);
        hidden = true;
        for (final v in [vs[a], vs[b], vs[cc]]) {
          final q = inv.transformed3(v + n * 0.004);
          if (q.x.abs() > h.x || q.y.abs() > h.y || q.z.abs() > h.z) {
            hidden = false;
            break;
          }
        }
        if (hidden) break;
      }
      if (hidden) continue;
      idx.addAll([base + a, base + b, base + cc]);
      // (A sheet on the ground, [ShapePart.lying]: far under it all.)
      sort.addAll(
        p.lying ? const [0, -20, 0] : [n.x * push, n.y * push, n.z * push],
      );
    }
  }
  return Mesh(
    positions: Float32List.fromList(pos),
    normals: Float32List.fromList(nor),
    uvs: Float32List.fromList(uv),
    indices: Uint32List.fromList(idx),
    colors: Uint32List.fromList(col),
    sortOffsets: Float32List.fromList(sort),
  );
}

/// [m] turned back by [q]: what a node turned [q] draws as [m].
Mesh _turnedBack(Mesh m, Quaternion q) {
  final r = q.inverted().asRotationMatrix();
  Float32List turned(Float32List v) {
    final out = Float32List(v.length);
    for (var i = 0; i < v.length; i += 3) {
      final p = r.transformed(Vector3(v[i], v[i + 1], v[i + 2]));
      out.setAll(i, [p.x, p.y, p.z]);
    }
    return out;
  }

  return Mesh(
    positions: turned(m.positions),
    normals: turned(m.normals),
    uvs: m.uvs,
    indices: m.indices,
    colors: m.colors,
    sortOffsets: m.sortOffsets == null ? null : turned(m.sortOffsets!),
  );
}

final _bySizeOf = Expando<(List<ShapePart>, Map<ShapePart, List<_Push>>)>();

/// Box [p]'s faces less what lies inside the other [boxes] turned the
/// same way (an arm's side inside a seat's base, a shelf's ends inside
/// its sides, a top resting on its legs): blocks pushed into each other
/// leave no faces cutting through one another, which no draw order could
/// show right. Its own space; big faces in cells of about half a metre.
Mesh _carved(ShapePart p, List<(ShapePart, Matrix4)> boxes) {
  final h = p.half!;
  final inv = Matrix4.inverted(p.transform);
  // The others in [p]'s space: (middle, halves), same turn only.
  final others = <(Vector3, Vector3)>[];
  for (final (b, _) in boxes) {
    if (identical(b, p)) continue;
    final m = inv * b.transform;
    var same = true;
    for (var r = 0; r < 3 && same; r++) {
      for (var c = 0; c < 3; c++) {
        if ((m.entry(r, c) - (r == c ? 1 : 0)).abs() > 1e-6) same = false;
      }
    }
    if (same) others.add((m.getTranslation(), b.half!));
  }
  final pos = <double>[], nor = <double>[], uv = <double>[];
  final idx = <int>[];
  for (var a = 0; a < 3; a++) {
    for (final s in const [1.0, -1.0]) {
      var ua = (a + 1) % 3, va = (a + 2) % 3;
      if (s < 0) (ua, va) = (va, ua);
      final c = s * h[a];
      var rects = <(double, double, double, double)>[
        (-h[ua], -h[va], h[ua], h[va]),
      ];
      // (Hidden: a little way out from the face is inside the other.)
      final probe = c + s * 0.004;
      for (final (bc, bh) in others) {
        if (probe <= bc[a] - bh[a] || probe >= bc[a] + bh[a]) continue;
        final bu0 = bc[ua] - bh[ua], bu1 = bc[ua] + bh[ua];
        final bv0 = bc[va] - bh[va], bv1 = bc[va] + bh[va];
        rects = [
          for (final (u0, v0, u1, v1) in rects)
            if (bu1 <= u0 || bu0 >= u1 || bv1 <= v0 || bv0 >= v1)
              (u0, v0, u1, v1)
            else ...[
              if (bu0 > u0) (u0, v0, bu0, v1),
              if (bu1 < u1) (bu1, v0, u1, v1),
              if (bv0 > v0) (math.max(u0, bu0), v0, math.min(u1, bu1), bv0),
              if (bv1 < v1) (math.max(u0, bu0), bv1, math.min(u1, bu1), v1),
            ],
        ];
      }
      for (final (u0, v0, u1, v1) in rects) {
        if ((u1 - u0) < 1e-5 || (v1 - v0) < 1e-5) continue;
        final nu = ((u1 - u0) / 0.5).ceil(), nv = ((v1 - v0) / 0.5).ceil();
        for (var i = 0; i < nu; i++) {
          for (var j = 0; j < nv; j++) {
            final base = pos.length ~/ 3;
            for (final (fu, fv) in const [(0, 0), (1, 0), (1, 1), (0, 1)]) {
              final v = [0.0, 0.0, 0.0];
              v[a] = c;
              v[ua] = u0 + (u1 - u0) * (i + fu) / nu;
              v[va] = v0 + (v1 - v0) * (j + fv) / nv;
              pos.addAll(v);
              nor.addAll([a == 0 ? s : 0, a == 1 ? s : 0, a == 2 ? s : 0]);
              uv.addAll([fu.toDouble(), fv.toDouble()]);
            }
            idx.addAll([base, base + 1, base + 2, base, base + 2, base + 3]);
          }
        }
      }
    }
  }
  return Mesh(
    positions: Float32List.fromList(pos),
    normals: Float32List.fromList(nor),
    uvs: Float32List.fromList(uv),
    indices: Uint32List.fromList(idx),
  );
}

/// A window pane's thickness: its two faces this far apart (metres).
const paneGap = 0.006;

/// Gap a layer keeps in front of the bigger one it lies on (metres).
const flushGap = 0.002;

/// A plane of a part moved out along its normal [n] (from nÂ·x = [d]) by
/// [by].
class _Push {
  _Push(this.n, this.d, this.by);
  final Vector3 n;
  final double d, by;
}

/// Whether [a] and [b] are parts of different looks, with no look that
/// shows both ([ShapePart.inLooks]).
bool _apartLooks(ShapePart a, ShapePart b) {
  final la = a.inLooks, lb = b.inLooks;
  return la != null && lb != null && !la.any(lb.contains);
}

/// For each part of [bySize] (biggest first), its faces that lie on a
/// face of a bigger part facing the same way (within [flushGap], with
/// some area in common), moved out to [flushGap] in front of where that
/// face ends up.
Map<ShapePart, List<_Push>> _flushPush(List<ShapePart> bySize) {
  // Every triangle in object space: part, corners, normal, plane.
  final tris = <(int, List<Vector3>, Vector3, double)>[];
  for (final (k, p) in bySize.indexed) {
    final m = p.mesh, xf = p.transform;
    final vs = [
      for (var i = 0; i < m.vertexCount; i++)
        xf.transformed3(
          Vector3(
            m.positions[i * 3],
            m.positions[i * 3 + 1],
            m.positions[i * 3 + 2],
          ),
        ),
    ];
    for (var t = 0; t < m.triangleCount; t++) {
      final c = [
        vs[m.indices[t * 3]],
        vs[m.indices[t * 3 + 1]],
        vs[m.indices[t * 3 + 2]],
      ];
      final n = (c[1] - c[0]).cross(c[2] - c[0]);
      if (n.length < 1e-9) continue;
      n.normalize();
      tris.add((k, c, n, n.dot(c[0])));
    }
  }
  final out = <ShapePart, List<_Push>>{};
  // Where each part's planes end up: (normal, original d, final d).
  final moved = <int, List<(Vector3, double, double)>>{};
  double finalD(int k, Vector3 n, double d) {
    for (final (pn, pd, f) in moved[k] ?? const <(Vector3, double, double)>[]) {
      if (pn.dot(n) > 0.9999 && (pd - d).abs() < 1e-5) return f;
    }
    return d;
  }

  for (var k = 1; k < bySize.length; k++) {
    for (final (pk, c, n, d) in tris) {
      if (pk != k) continue;
      var want = d;
      for (final (qk, qc, qn, qd) in tris) {
        if (qk >= k || qn.dot(n) < 0.9999) continue;
        // (Never shown together: a part of one look does not lie on a
        // part of another.)
        if (_apartLooks(bySize[k], bySize[qk])) continue;
        // (Lying on it as built, within the gap either way.)
        if ((d - qd).abs() >= flushGap - 1e-6) continue;
        final q = finalD(qk, qn, qd);
        if (_flatOverlap(c, qc, n) < 1e-5) continue;
        want = math.max(want, q + flushGap);
      }
      if (want <= d + 1e-7) continue;
      final list = moved[k] ??= [];
      final at = list.indexWhere(
        (e) => e.$1.dot(n) > 0.9999 && (e.$2 - d).abs() < 1e-5,
      );
      if (at < 0) {
        list.add((n, d, want));
      } else if (list[at].$3 < want) {
        list[at] = (n, d, want);
      }
    }
    if (moved[k] case final list?) {
      out[bySize[k]] = [for (final (n, d, f) in list) _Push(n, d, f - d)];
    }
  }
  return out;
}

/// Area two triangles have in common seen along [n] (mÂ²).
double _flatOverlap(List<Vector3> a, List<Vector3> b, Vector3 n) {
  final u = (n.x.abs() < 0.9 ? Vector3(1, 0, 0) : Vector3(0, 1, 0)).cross(n)
    ..normalize();
  final w = n.cross(u);
  var poly = [for (final v in a) (v.dot(u), v.dot(w))];
  final clip = [for (final v in b) (v.dot(u), v.dot(w))];
  final s =
      (clip[1].$1 - clip[0].$1) * (clip[2].$2 - clip[0].$2) -
              (clip[2].$1 - clip[0].$1) * (clip[1].$2 - clip[0].$2) <
          0
      ? -1.0
      : 1.0;
  for (var e = 0; e < 3 && poly.length > 2; e++) {
    final (px, py) = clip[e];
    final (qx, qy) = clip[(e + 1) % 3];
    double side((double, double) v) =>
        s * ((qx - px) * (v.$2 - py) - (qy - py) * (v.$1 - px));
    final next = <(double, double)>[];
    for (var i = 0; i < poly.length; i++) {
      final a0 = poly[i], a1 = poly[(i + 1) % poly.length];
      final d0 = side(a0), d1 = side(a1);
      if (d0 >= 0) next.add(a0);
      if ((d0 >= 0) != (d1 >= 0)) {
        final t = d0 / (d0 - d1);
        next.add((a0.$1 + (a1.$1 - a0.$1) * t, a0.$2 + (a1.$2 - a0.$2) * t));
      }
    }
    poly = next;
  }
  if (poly.length < 3) return 0;
  var area = 0.0;
  for (var i = 0; i < poly.length; i++) {
    final (x0, y0) = poly[i];
    final (x1, y1) = poly[(i + 1) % poly.length];
    area += x0 * y1 - x1 * y0;
  }
  return area.abs() / 2;
}

/// Texture coordinates of a part's vertex ([x], [y], [z], facing [nx],
/// [ny], [nz], in the part's own space) by [map] (see [TexMap]).
(double, double) _planarUv(
  TexMap map,
  double x,
  double y,
  double z,
  double nx,
  double ny,
  double nz,
) {
  final ax = nx.abs(), ay = ny.abs(), az = nz.abs();
  final double a, b;
  if (ay >= ax && ay >= az) {
    (a, b) = (x - map.u0, z - map.v0);
  } else if (az >= ax) {
    (a, b) = ((nz > 0 ? x : -x) - map.u0, map.v0 - y);
  } else {
    (a, b) = ((nx > 0 ? -z : z) - map.u0, map.v0 - y);
  }
  return (a / map.metresU, b / map.metresV);
}

double _volume(ShapePart p) {
  final b = p.mesh.bounds;
  return (b[3] - b[0]) * (b[4] - b[1]) * (b[5] - b[2]);
}

/// [m] with every vertex [colour].
Mesh _coloured(Mesh m, int colour) => Mesh(
  positions: m.positions,
  normals: m.normals,
  uvs: m.uvs,
  indices: m.indices,
  colors: Uint32List(m.vertexCount)..fillRange(0, m.vertexCount, colour),
);

/// A room in a scene: its root node, its lights, and the walls that cut
/// away toward the camera.
class RoomView {
  RoomView._(
    this.model,
    this.root,
    this._walls,
    this._ceiling,
    this.lights,
    this._images,
    this._named,
    this._glow,
    this._dim,
    this._itemPages,
  );
  final RoomModel model;

  /// The items' pages (released, not disposed: they may still be drawn).
  final List<ui.Image> _itemPages;
  final Node root;

  /// Each run of wall: the run, its whole wall and its stub.
  final List<(WallRun, Node, Node)> _walls;
  final Node? _ceiling;

  /// Every light of the room, in [RoomModel.lights]' order (one that is
  /// off has no intensity).
  final List<PointLight> lights;
  final List<ui.Image> _images;
  final Map<String, List<Node>> _named;

  // How far each door can swing (doorSwingLimit), worked out once.
  final _swingLimits = <String, double>{};
  final Surface _glow, _dim;

  /// A lit lamp's point light.
  static const lightIntensity = 1.2;

  /// Cuts away the walls between a camera looking along [forward] and
  /// the room (and the ceiling), shows the rest whole. Null: all whole.
  void cutaway(Vector3? forward) {
    for (final (r, full, stub) in _walls) {
      final cut = forward != null && wallFacesCamera(r.side, forward);
      full.visible = !cut;
      stub.visible = cut;
    }
    _ceiling?.visible = forward == null;
  }

  /// Cuts away by where the camera is ([eye], room space): a wall goes
  /// when the camera is outside it, the ceiling when the camera is above
  /// it or outside the room. A camera inside sees the room whole.
  void cutawayAt(Vector3 eye) {
    final d = model.design;
    final hw = d.widthM / 2, hd = d.depthM / 2;
    const m = 0.02, c = RoomDesign.cell;
    for (final (r, full, stub) in _walls) {
      // (Outside a run: behind the plane of its inside face.)
      final l = r.line * c;
      final cut = switch (r.side) {
        RoomWall.back => eye.z < l - hd - m,
        RoomWall.front => eye.z > l - hd + m,
        RoomWall.left => eye.x < l - hw - m,
        RoomWall.right => eye.x > l - hw + m,
      };
      full.visible = !cut;
      stub.visible = cut;
    }
    final inside = d.isFloor(
      ((eye.x + hw) / c).floor(),
      ((eye.z + hd) / c).floor(),
    );
    _ceiling?.visible = inside && eye.y < d.height;
  }

  /// Keeps the sky (`area_sky`) round a camera at [eye] (room space),
  /// its dome [far] of the way to the view's [drawDistance]: what a game
  /// does with it, so its clouds and stars are never cut off by how far
  /// the view draws, wherever the camera stands. No sky: nothing.
  /// ([skyDomeFar]: its stars, sun and moon, a little past its dome,
  /// still inside the view.)
  void skyAt(Vector3 eye, double drawDistance, {double far = skyDomeFar}) {
    final r = skyRadius(model.design);
    for (final n in _named[skyNode] ?? const <Node>[]) {
      n
        ..position = eye.clone()
        ..scale = Vector3.all(drawDistance * far / r);
    }
  }

  /// Switches object [id]'s light: its glow, and its point light (no
  /// rebuild). False: it has neither (a switch's lamp glows without a
  /// point light).
  bool setLight(String id, bool on) {
    final i = model.lights.indexWhere((l) => l.objectId == id);
    final glows = _named['${id}_glow'];
    if (i < 0 && glows == null) return false;
    if (i >= 0) {
      lights[i].intensity = on ? lightIntensity * model.lights[i].tag.power : 0;
    }
    for (final n in _named['${id}_halo'] ?? const <Node>[]) {
      n.visible = on;
    }
    // (A window's: what it casts goes with it.)
    if (i >= 0 && model.lights[i].direction != null) {
      for (final e in _named.entries) {
        if (!e.key.startsWith('${id}_cast')) continue;
        for (final n in e.value) {
          n.visible = on;
        }
      }
    }
    for (final n in glows ?? const <Node>[]) {
      final name = n.material?.name ?? '';
      final tex = name.contains(':') ? name.split(':').last : null;
      n.material = tex == null
          ? (on ? _glow : _dim)
          : texturedSurface('${on ? 'glow' : 'dim'}:$tex') ?? n.material;
    }
    return true;
  }

  /// Shows object [id]'s parts for state [value] ([ShapePart.inStates]:
  /// an arcade cabinet's cracked screen while `broken`), hiding those of
  /// other states (no rebuild). False: it has none.
  bool setState(String id, String? value) {
    final prefix = '${id}_state_';
    var any = false;
    for (final e in _named.entries) {
      if (!e.key.startsWith(prefix)) continue;
      any = true;
      final shown = e.key.substring(prefix.length).split('+').contains(value);
      for (final n in e.value) {
        n.visible = shown;
      }
    }
    return any;
  }

  /// Shows look [look] of object [id] ([lookIndex]: 0 the original, 1
  /// the swap, 2... the more looks), as the flags [lookFlags] gives
  /// show it: its `<id>_look_<n>` nodes, in a room built with every look
  /// ([buildRoomModel]'s `allLooks`, as its .glb has them). False: it
  /// has no such look.
  bool setLook(String id, int look) {
    final o = model.design.object(id);
    final t = o == null ? null : roomObjectType(o.type);
    if (t == null || look < 0 || look >= lookCount(t)) return false;
    for (var l = 0; l < lookCount(t); l++) {
      for (final n in _named['${id}_look_$l'] ?? const <Node>[]) {
        n.visible = l == look;
      }
    }
    return true;
  }

  /// Poses every running ride [t] seconds in: its moving parts turned,
  /// bobbed and rocked on their pivots (rides that are off stay as
  /// built). Cheap: call it every frame.
  void animateRides(double t) {
    for (final o in model.design.objects) {
      if (o.flag('running')) setRide(o.id, t);
    }
  }

  final _platforms = <String, (PlatformMotion, PlatformState, double)>{};

  /// Poses every moving platform [t] seconds in. With [riders], the ones
  /// that wait for something get it, to show what they do: someone on
  /// for 3 seconds in every 8, a lever thrown and thrown back. Cheap:
  /// call it every frame.
  void animatePlatforms(double t, {bool riders = false}) {
    for (final o in model.design.objects) {
      if (o.platform == null) continue;
      final (m, s, last) = _platforms[o.id] ??= () {
        final m = platformMotionIn(model.design, o)!;
        // (One running by the clock is as far as it would be by now.)
        final s = PlatformState(m);
        if (m.kind.clock && m.on) s.time = t;
        return (m, s, t);
      }();
      _platforms[o.id] = (m, s, t);
      final by = riders && !m.kind.clock && t % 8 < 3;
      if (m.kind == PlatformKind.drop) s.on = riders ? t % 8 < 4 : m.on;
      _posePlatform(o, platformAt(m, s, (t - last).clamp(0.0, 0.1), by));
    }
  }

  /// Shows the moving platforms where walk mode has them ([WalkMap]'s).
  void showPlatforms(Iterable<WalkPlatform> platforms) {
    for (final p in platforms) {
      final o = model.design.object(p.id);
      if (o?.platform != null) _posePlatform(o!, p.now);
    }
  }

  /// Puts every moving platform back where it starts.
  void restPlatforms() {
    if (_platforms.isEmpty) return;
    _platforms.clear();
    for (final o in model.design.objects) {
      if (o.platform == null) continue;
      final m = platformMotionIn(model.design, o)!;
      _posePlatform(o, platformAt(m, PlatformState(m), 0, false));
    }
  }

  void _posePlatform(PlacedObject o, PlatformNow now) {
    final (x, y, z) = now.offset;
    final (sx, sz) = now.shake;
    // (A spring pressed down.)
    final down = 0.12 * now.squash;
    for (final n in _named['${o.id}_platform'] ?? const <Node>[]) {
      n
        ..position.setValues(x + sx, o.platform!.top + y - down, z + sz)
        ..rotation = Quaternion.axisAngle(Vector3(0, 1, 0), now.turn)
        ..visible = now.shown;
    }
    for (var i = 0; i < 2; i++) {
      for (final n in _named['${o.id}_chain$i'] ?? const <Node>[]) {
        n.rotation = Quaternion.axisAngle(Vector3(0, 0, 1), now.chain);
      }
    }
  }

  final _rides = <String, List<(String, Movable, Vector3)>>{};

  /// Poses ride [id]'s moving parts [t] seconds into running. False: it
  /// is not a ride with moving parts.
  bool setRide(String id, double t) {
    final parts = _rides[id] ??= () {
      final o = model.design.object(id);
      final type = o == null ? null : roomObjectType(o.type);
      if (type?.tags.ride == null) return <(String, Movable, Vector3)>[];
      final k = type!.shape();
      return [
        for (final e in k.moving.entries)
          if (e.value.rides)
            (
              e.key,
              e.value,
              e.value.parent == null
                  ? Vector3.zero()
                  : k.moving[e.value.parent!]?.pivot ?? Vector3.zero(),
            ),
      ];
    }();
    if (parts.isEmpty) return false;
    final lights = roomObjectType(model.design.object(id)!.type)!
        .tags
        .ride!
        .lights;
    for (final (g, m, base) in parts) {
      final (q, lift) = m.poseAt(t);
      final s = m.info['string'], b = m.info['bulb'];
      final lit = lights != null && s is int && b is int
          ? lights.on(s, b, t)
          : null;
      for (final n in _named['${id}_$g'] ?? const <Node>[]) {
        n.rotation = q;
        n.position = m.pivot - base + Vector3(0, lift, 0);
        // (A marquee bulb: its glow swapped as its pattern has it.)
        if (lit != null) {
          for (final c in n.children) {
            if (c.name == '${id}_glow') c.material = lit ? _glow : _dim;
          }
        }
      }
    }
    return true;
  }

  /// Opens object [id]'s moving part [k] of the way (0 shut, 1 open): a
  /// lid, doors or a drawer. False: it has none.
  bool setOpen(String id, double k) {
    final o = model.design.object(id);
    final t = o == null ? null : roomObjectType(o.type);
    final part = t?.tags.container;
    if (t == null || part == null) return false;
    final m = t.shape().moving[part];
    if (m == null) return false;
    for (final n in _named['${id}_$part'] ?? const <Node>[]) {
      n.rotation = m.axis == null
          ? Quaternion.identity()
          : Quaternion.axisAngle(m.axis!, m.angle * k);
      n.position = m.pivot + (m.slide == null ? Vector3.zero() : m.slide! * k);
    }
    return true;
  }

  /// Swings door [id] (an opening's id) [k] of the way open (0 shut, 1
  /// open; a little past 0 or 1 rattles it); a roll-up shutter goes [k]
  /// of the way up. False: no such door.
  bool setDoor(String id, double k) {
    final o = model.design.opening(id);
    final nodes = _named['door_$id'];
    if (o == null || o.kind != OpeningKind.door || nodes == null) return false;
    if (o.roll) {
      // (The curtain was built [o.lift] up: scaled from there.)
      final d = model.design;
      final l = o.width * RoomDesign.cell - 2 * openingInset;
      final (y0, y1) = openingSpan(o, l, d.wallHeight - d.floorOf(o));
      final down = (1 - k).clamp(0.0, 1.0);
      final hh = y1 - y0;
      final drop = shutterDrop(hh, down);
      final built = math.max(0.001, shutterDrop(hh, 1 - o.lift));
      for (final n in nodes) {
        n.scale = Vector3(1, math.max(0.001, drop) / built, 1);
        n.visible = drop > 0.001;
      }
      for (final n in _named['shutterbar_$id'] ?? const <Node>[]) {
        n.position = Vector3(n.position.x, y1 - (y1 - y0) * down, n.position.z);
      }
      return true;
    }
    final dir = o.hingeLeft ? 1.0 : -1.0;
    final open =
        (o.swingIn ? -1.0 : 1.0) *
        dir *
        (_swingLimits[id] ??= doorSwingLimit(model.design, o));
    for (final n in nodes) {
      n.rotation = Quaternion.axisAngle(Vector3(0, 1, 0), open * k);
    }
    return true;
  }

  /// Where door [id]'s middle is, and its inward facing (x, z), in room
  /// space (null: no such opening).
  (Vector3, (double, double))? openingAt(String id) {
    final o = model.design.opening(id);
    if (o == null) return null;
    final d = model.design;
    final a = (o.at + o.width / 2) * RoomDesign.cell;
    final l = d.lineOf(o) * RoomDesign.cell;
    final p = o.wall.alongX
        ? Vector3(a - d.widthM / 2, d.floorOf(o), l - d.depthM / 2)
        : Vector3(l - d.widthM / 2, d.floorOf(o), a - d.depthM / 2);
    return (p, o.wall.inward);
  }

  /// Puts the room's lights in [scene] (taking out any earlier room's).
  void light(Scene scene, {List<PointLight> previous = const []}) {
    scene.lights
      ..removeWhere(previous.contains)
      ..addAll(lights);
  }

  void dispose() {
    for (final i in _images) {
      i.dispose();
    }
    _itemPages.forEach(releaseImage);
  }
}

final _texSurfaces = <String, Surface>{};

/// The surface of a textured room material: `tex:id` (lit), `glow:id`
/// (unlit), `dim:id` (a light that is off), the texture of
/// [roomTextures] (null: not such a material).
Surface? texturedSurface(String material) {
  final cached = _texSurfaces[material];
  if (cached != null) return cached;
  final at = material.indexOf(':');
  if (at < 0) return null;
  final kind = material.substring(0, at);
  final img = roomTextureImage(material.substring(at + 1));
  if (img == null) return null;
  return _texSurfaces[material] =
      switch (kind) {
        'tex' => Surface(texture: img, name: material),
        // (A shadow: its picture multiplied into what is under it.)
        'shade' => Surface(
          texture: img,
          lit: false,
          clear: shadowClear,
          name: material,
        ),
        // (A window's light: its picture added to what it falls on.)
        'cast' => Surface(
          texture: img,
          lit: false,
          clear: castClear,
          doubleSided: true,
          name: material,
        ),
        'glow' => Surface(texture: img, lit: false, name: material),
        'dim' => Surface(texture: img, color: dimColour, name: material),
        _ => null,
      } ??
      Surface(texture: img, name: material);
}

/// Puts [m] in a scene: textures made, nodes built, lights placed.
Future<RoomView> instantiateRoom(RoomModel m) async {
  final images = <ui.Image>[];
  final surfaces = <String, Surface>{};
  for (final e in m.textures.entries) {
    final img = await imageFromArgb(
      e.value.$2,
      e.value.$1.size,
      e.value.$1.size,
    );
    images.add(img);
    // (The ground past an area's edge: its light and haze in its colours.)
    final far = isBackdropMaterial(e.key);
    surfaces[e.key] = Surface(
      texture: img,
      lit: !far && !ownLit(e.key),
      fogged: !far,
      name: e.key,
    );
  }
  surfaces['shell'] = Surface(name: 'shell');
  surfaces['objects'] = Surface(name: 'objects');
  surfaces['glow'] = Surface(lit: false, name: 'glow');
  // (The battle backdrop: its haze is in its colours.)
  surfaces['backdrop'] = Surface(
    lit: false,
    fogged: false,
    doubleSided: true,
    name: 'backdrop',
  );
  // (The sky's clouds, and its sun, moon and stars added over it.)
  surfaces[skyMaterial] = Surface(
    lit: false,
    fogged: false,
    doubleSided: true,
    name: skyMaterial,
  );
  surfaces[skyGlowMaterial] = Surface(
    lit: false,
    fogged: false,
    clear: skyGlowClear,
    doubleSided: true,
    name: skyGlowMaterial,
  );
  // (A light's halo: its colours added over what is behind it.)
  // (A wet street's shine: added too, most at a low angle.)
  surfaces[wetShineMaterial] = Surface(
    lit: false,
    clear: wetShineClear,
    name: wetShineMaterial,
  );
  surfaces[haloMaterial] = Surface(
    lit: false,
    clear: haloClear,
    doubleSided: true,
    name: haloMaterial,
  );
  surfaces['dim'] = Surface(color: dimColour, name: 'dim');
  // (Puddles: their light in their colours.)
  surfaces['puddle'] = Surface(lit: false, name: 'puddle');
  surfaces['glass'] = Surface(
    clear: Clear.glass,
    doubleSided: true,
    name: 'glass',
  );
  // (A race track's see-through deck.)
  surfaces[trackClearMaterial] = Surface(
    clear: trackClear,
    doubleSided: true,
    name: trackClearMaterial,
  );
  surfaces['clear'] = Surface(
    clear: Clear.plastic,
    doubleSided: true,
    name: 'clear',
  );
  // (Each Item Creator item: its page, its surfaces as the Item Creator
  // draws them.)
  final itemPages = <ui.Image>[];
  for (final e in m.items.entries) {
    final page = await imageFromArgb(
      e.value.page,
      e.value.pageSize,
      e.value.pageSize,
    );
    itemPages.add(page);
    for (final s in itemSurfaces(e.value, page).entries) {
      surfaces[itemMaterial(s.key, e.key)] = s.value;
    }
  }
  final fulls = <WallRun, Node>{}, stubs = <WallRun, Node>{};
  final named = <String, List<Node>>{};
  Node? ceiling;
  // (On a terrain with height the ground is not all under the rest: it
  // sorts with the objects (the Classic renderer), so a hill in front
  // draws over what stands behind it; the exact sort orders it with
  // what stands on it. Its old layer's nudge back stays, as a bias.)
  final hilly =
      m.design.terrain != null &&
      (hasTerrain(m.design) || m.design.landforms.isNotEmpty);
  Node make(RoomPart p) {
    // (A covering laid on a deck or on a thing: drawn with what it lies
    // on, in their exact sort, a hair nearer: [RoomPart.extras]
    // `liesOnTop`.)
    final onTop = p.extras['liesOnTop'] == true && p.layer < 0 && p.layer > -3;
    final under = hilly && !onTop && p.layer < 0 && p.layer > -3;
    final layer = under || onTop ? 0 : p.layer;
    final n = Node(
      name: p.name,
      mesh: p.mesh,
      material: p.mesh == null
          ? null
          : surfaces[p.material] ??
                texturedSurface(p.material) ??
                surfaces['objects'],
      position: p.position.clone(),
      rotation: Quaternion.copy(p.rotation),
      // (A look it does not show now: hidden, [RoomView.setLook].)
      visible: p.visible && p.extras['visible'] != false,
      layer: layer,
      // (`depthBias` of its own: the sky's, which stands at its own
      // distance and is not set back as a ground layer is.)
      depthBias:
          (p.extras['depthBias'] as num?)?.toDouble() ??
          (under ? p.layer * 0.01 : (onTop ? 0.01 : 0)),
      // (The ground sorts by its triangles' middles, set back into it
      // (terrainSortBack); the exact sort's pairs would cost too much.)
      sortGroup: under ? 0 : roomSortGroupOf(layer),
      sortSlack: roomSortSlack,
      children: [for (final c in p.children) make(c)],
    );
    if (p.run != null) (p.stub ? stubs : fulls)[p.run!] = n;
    (named[p.name] ??= []).add(n);
    if (p.name == 'ceiling') ceiling = n;
    return n;
  }

  final root = make(m.root);
  final lights = [
    for (final l in m.lights)
      if (l.direction case final to?)
        SpotLight(
          position: l.position,
          direction: to,
          color: l.tag.colour,
          range: l.tag.range,
          intensity: l.on ? RoomView.lightIntensity * l.tag.power : 0,
          inner: l.inner,
          outer: l.outer,
        )
      else
        PointLight(
          position: l.position,
          color: l.tag.colour,
          range: l.tag.range,
          intensity: l.on ? RoomView.lightIntensity * l.tag.power : 0,
        ),
  ];
  return RoomView._(
    m,
    root,
    [
      for (final e in fulls.entries)
        if (stubs[e.key] case final s?) (e.key, e.value, s),
    ],
    ceiling,
    lights,
    images,
    named,
    surfaces['glow']!,
    surfaces['dim']!,
    itemPages,
  );
}

/// An object on its own (a picture in the grid, the one in hand): its
/// node, standing on y = 0, facing +z, lit up if [on], in [colourway]
/// (null: its own look), in state [value] (null: the one a new one
/// starts in): only the parts of that state are shown (a fence's
/// damage, an arcade cabinet's cracked screen). [realistic]: in the
/// realistic look ([RoomStyle]).
Node objectNode(
  RoomObjectType t, {
  bool on = true,
  int turn = 0,
  Map<String, Object?>? state,
  String? colourway,
  String? value,
  bool realistic = false,
}) {
  final o = PlacedObject(
    id: 'x',
    type: t.id,
    x: 0,
    z: 0,
    turn: turn,
    state: state ?? {'on': on},
    value: value ?? t.tags.startValue,
    colourway: colourway,
  );
  final made = _object(t, o);
  final p = realistic ? _realisticThing(made, t.id) : made;
  final glow = Surface(lit: false), body = Surface();
  final dim = Surface(color: dimColour);
  final clear = Surface(clear: Clear.plastic, doubleSided: true);
  Node make(RoomPart p) => Node(
    name: p.name,
    mesh: p.mesh,
    material: p.mesh == null
        ? null
        : switch (p.material) {
            'glow' => glow,
            'dim' => dim,
            'clear' => clear,
            _ => texturedSurface(p.material) ?? body,
          },
    position: p.position.clone(),
    rotation: Quaternion.copy(p.rotation),
    // (Parts of another state than the one it is in: hidden.)
    visible: p.extras['visible'] != false,
    layer: p.layer,
    sortGroup: roomSortGroupOf(p.layer),
    sortSlack: roomSortSlack,
    children: [for (final c in p.children) make(c)],
  );
  return make(p);
}

/// An object on its own as the room builds it (object space: standing
/// on y = 0, facing +z): its parts, each with its mesh and material
/// (`objects`, `tex:<id>`, `glow…`, `dim…`, `clear`), in [state] (null:
/// off) and [colourway] (null: its own look). For other creators that
/// set room objects in their own models (a car's back: car_kit).
///
/// [low]: the round small things (soda cans, bottles, a drinking glass)
/// in low detail, about as fine as a car (low_detail.dart); the rest
/// are as they are.
RoomPart objectPart(
  RoomObjectType t, {
  Map<String, Object?>? state,
  String? colourway,
  bool low = false,
}) {
  RoomPart make() => _object(
    t,
    PlacedObject(
      id: 'x',
      type: t.id,
      x: 0,
      z: 0,
      turn: 0,
      state: state ?? const {'on': false},
      colourway: colourway,
    ),
  );
  return low ? lowDetail(make) : make();
}

/// A door or window of [style] (null: the plain [kind]) in a piece of
/// plain wall, on its own (a picture in the Openings grid).
Node openingPreviewNode(String? style, {OpeningKind kind = OpeningKind.door}) {
  final s = openingStyle(style);
  final cells = s?.cells ?? 2;
  final d = RoomDesign(
    name: 'preview',
    width: math.max(RoomDesign.minSize, cells + 2),
    depth: RoomDesign.minSize,
    // (A tall window in a wall that takes it.)
    height: s?.tall == null ? 2.6 : s!.top + 0.4,
    openings: [RoomOpening.of('p', s, RoomWall.back, 1, kind: kind)],
  );
  final wall = buildRoomModel(d).root.children
      .firstWhere((p) => p.name == 'wall_back');
  final plain = Surface(color: 0xFFC8C0B4), body = Surface();
  final glass = Surface(clear: Clear.glass, doubleSided: true);
  Node make(RoomPart p) => Node(
    name: p.name,
    mesh: p.mesh,
    material: p.mesh == null
        ? null
        : switch (p.material) {
            'walls' => plain,
            'glass' => glass,
            _ => texturedSurface(p.material) ?? body,
          },
    position: p.position.clone(),
    rotation: Quaternion.copy(p.rotation),
    visible: p.visible,
    layer: p.layer,
    sortGroup: roomSortGroupOf(p.layer),
    sortSlack: roomSortSlack,
    children: [for (final c in p.children) make(c)],
  );
  return make(wall);
}
