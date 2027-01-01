/// One prepared file of a big world (a tile, its far version, the sky,
/// the backdrop) as nodes for a scene, with what its colours need to
/// follow the time of day.
library;

import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';

import '../../exports/glb.dart';
import '../../exports/world_source.dart';
import '../../world/area.dart';
import '../../sim/vec.dart' show Vec3;
import '../car_lamps.dart' show takesLight;
import '../prepared.dart';
import '../rail_breaks.dart' show RailMeshes;
import 'tile_prepare.dart';

/// One mesh of a tile.
class TileMesh {
  TileMesh(PreparedMesh prepared, this.node, this.ids, this.group, this.box)
    : triangles = prepared.mesh.triangleCount;

  /// (The mesh it came with is not kept: once its colours have been
  /// mixed again the node has a new one, and the first would stay on
  /// the graphics card beside it for as long as the tile is here.)
  final int triangles;
  final Node node;

  /// Each vertex's place in a colour table (null: never recoloured).
  final Uint32List? ids;

  /// 0: always there, 1: only with the lights on, 2: only with them off.
  final int group;

  /// The box round it in the world (minX, minY, minZ, maxX, maxY, maxZ).
  final List<double> box;

  /// The colours it has now: which blend they were mixed for.
  int stamp = -1;

  /// Drawn see-through (sorted and sent again by engine3d every frame).
  late final bool clear = node.material?.clear != null;

  /// How far it was from the eye when last in view, metres squared.
  double toEye = 0;
}

class TileView {
  /// [pictures]: the pictures by file name (from the map file's
  /// folder), held by whoever builds this ([pictureFiles] says which).
  /// It stands at [at]; its meshes have the colours of blend [stamp].
  /// [from]: its own file, or the folder it is in (the sky and the
  /// backdrop lie beside the map file, not in `tiles/`).
  TileView(
    PreparedTile p,
    Map<String, ui.Image> pictures, {
    Vector3? at,
    required int stamp,
    this.far = false,
    this.times,
    String from = 'tiles/',
  }) : id = p.id,
       area = p.area,
       tables = p.tables,
       layout = p.layout,
       movers = p.movers,
       extras = p.extras,
       pictureFiles = picturesOf(p.model, from: from),
       root = Node(name: p.id, position: at, visible: false) {
    final m = p.model;
    for (final (i, s) in m.surfaces.indexed) {
      final file = m.pictureFiles[m.pictureOf[i]];
      s
        ..texture = file == null
            ? null
            : pictures[worldFileOf(file, from: from)]
        ..crisp = false;
      if (takesLight(s)) _lightable.add(s);
    }
    final ox = at?.x ?? 0, oy = at?.y ?? 0, oz = at?.z ?? 0;
    final apart = <String, Node>{};
    final railed = <String, List<Node>>{};
    for (final (i, pm) in m.meshes.indexed) {
      final node = Node(
        name: pm.group,
        mesh: pm.mesh,
        material: m.surfaces[pm.surface],
        layer: pm.layer,
        depthBias: pm.depthBias,
        sortGroup: pm.sortGroup,
      );
      if (pm.node case final String name) (railed[name] ??= []).add(node);
      final group = switch (pm.group) {
        groupLightsOn => 1,
        groupLightsOff => 2,
        _ => 0,
      };
      final b = pm.box;
      meshes.add(
        TileMesh(pm, node, p.ids[i], group, [
          b[0] + ox,
          b[1] + oy,
          b[2] + oz,
          b[3] + ox,
          b[4] + oy,
          b[5] + oz,
        ])..stamp = stamp,
      );
      vertices += pm.mesh.vertexCount;
      if (movers.containsKey(pm.group)) {
        // (A thing of its own: under a node that can be turned.)
        (apart[pm.group] ??= root.add(Node(name: pm.group))).add(node);
      } else {
        root.add(node);
      }
    }
    moverNodes = apart;
    if (railed.isNotEmpty) {
      rails = RailMeshes(area!.rails, railed, root, at: Vec3(ox, oy, oz));
    }
    if (meshes.isNotEmpty) {
      box = [
        for (var k = 0; k < 3; k++)
          meshes.map((m) => m.box[k]).reduce((a, b) => a < b ? a : b),
        for (var k = 3; k < 6; k++)
          meshes.map((m) => m.box[k]).reduce((a, b) => a > b ? a : b),
      ];
    }
  }

  /// The picture files [model] draws with, from the map file's folder:
  /// [from] is where its own file is.
  static List<String> picturesOf(
    PreparedModel model, {
    String from = 'tiles/',
  }) => {
    for (final i in model.pictureOf)
      if (model.pictureFiles[i] case final String uri)
        worldFileOf(uri, from: from),
  }.toList();

  final String id;
  final bool far;

  final _lightable = <Surface>[];

  /// Whether lamps light it ([takesLight]). Its look is the same without
  /// one, as long as the scene's own light is white.
  set takingLight(bool on) {
    for (final s in _lightable) {
      s.lit = on;
    }
  }

  /// Its other times' files, by time (null: it has every time's colours
  /// already, as the sky and the backdrop).
  final Map<String, String>? times;

  /// The ground and the walls (a tile in full only).
  final Area? area;

  /// Its guardrails and the like as they are drawn (null: it has none).
  RailMeshes? rails;
  final Node root;
  final List<TileMesh> meshes = [];
  int vertices = 0;

  /// The box round all of it in the world.
  List<double> box = const [0, 0, 0, 0, 0, 0];

  /// Its colours at the times it has, by time.
  final Map<String, Uint32List> tables;
  final ColourLayout layout;

  /// The times being read for it now.
  final Set<String> reading = {};

  /// Nodes kept apart and their place at each time (the sun, the moon).
  final Map<String, Map<String, Float64List>> movers;
  late final Map<String, Node> moverNodes;

  /// The pictures it holds.
  final List<String> pictureFiles;

  /// Meshes not yet on the graphics card; shown once there are none.
  int warming = 0;
  bool get shown => warming == 0 && !dead;

  /// Taken out of the world (what is still on its way to it is void).
  bool dead = false;

  /// How far it is from the car, metres (kept by the streamer).
  double distance = 0;

  /// The file's extras (a sky's and a backdrop's only).
  final Json extras;
}
