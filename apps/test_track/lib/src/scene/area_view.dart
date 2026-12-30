/// An exported area as it is drawn and driven on: its file read in the
/// background once ([prepareArea]), then its nodes in a scene, with what
/// the camera cannot see left out of each frame.
library;

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';

import '../exports/glb.dart';
import '../sim/vec.dart' show Vec3;
import '../world/area.dart';
import '../world/rails.dart' show railNodesOf;
import 'car_lamps.dart' show takesLight;
import 'loaded_model.dart';
import 'prepared.dart';
import 'rail_breaks.dart';

/// What the background makes of an area's file.
class PreparedArea {
  PreparedArea(this.area, this.model);
  final Area area;
  final PreparedModel model;
}

/// How wide the squares are the ground is drawn in, metres: half of
/// today's areas, so about half of one is behind the camera.
const _cell = 50.0;

/// The group of an area's sky: kept round the camera.
const skyGroup = 'area_sky';

/// Reads an area's file (a background job: [job] is its id and bytes).
Future<PreparedArea> prepareArea((String id, Uint8List bytes) job) async {
  final (id, bytes) = job;
  final glb = GlbFile.parse(bytes);
  final area = Area.fromGlb(id, glb);
  // (What breaks stays a thing of its own, under its node's name.)
  final apart = <int, int>{};
  for (final b in area.breakables) {
    final top = glb.nodeNamed(b.node);
    if (top == null) continue;
    void under(int i) {
      apart[i] = top;
      glb.childrenOf(i).forEach(under);
    }

    under(top);
  }
  // (The sky and the far backdrop stand all round the area: whole, not
  // cut into the ground's squares.)
  final sky = <int>{}, backdrop = <int>{};
  void far(int i, Set<int>? within) {
    final into = switch (glb.extrasOf(i)['area']) {
      'sky' => sky,
      'backdrop' => backdrop,
      _ => within,
    };
    into?.add(i);
    for (final c in glb.childrenOf(i)) {
      far(c, into);
    }
  }

  for (final r in glb.roots) {
    far(r, null);
  }
  final rails = railNodesOf(glb.extras);
  final pieces = railPiecePlaces(glb);
  final model = await prepareModel(
    glb,
    bytes,
    cell: _cell,
    entire: rails.isEmpty ? null : (node) => rails.contains(glb.nameOf(node)),
    whole: (node) =>
        sky.contains(node) ||
        backdrop.contains(node) ||
        pieces.containsKey(node),
    place: (node, hidden) => hidden
        ? pieces[node]
        : (
            group: sky.contains(node)
                ? skyGroup
                : apart[node] == null
                ? ''
                : glb.nameOf(apart[node]!),
            origin: null,
          ),
  );
  return PreparedArea(area, model);
}

/// `#RRGGBB` as ARGB ([or] when it is not one).
int _colour(Object? v, int or) =>
    v is String && v.length == 7 && v.startsWith('#')
    ? 0xFF000000 | int.parse(v.substring(1), radix: 16)
    : or;

class AreaView {
  AreaView._(this.area, this._model, this.skidPictures);

  /// Puts the pictures on ([skids]: the skid mark pictures beside the
  /// file, by their set, PNG).
  static Future<AreaView> build(
    PreparedArea p,
    Map<String, Uint8List> skids,
  ) async {
    final model = await LoadedModel.from(p.model);
    final marks = {
      for (final e in skids.entries) e.key: await imageFromBytes(e.value),
    };
    // (The broken pieces are kept aside, for when something breaks.)
    final pieces = [
      for (final (:mesh, :node) in model.nodes)
        if (mesh.group.startsWith(railPieceGroup))
          (mesh.group, mesh.mesh, node.material!),
    ];
    model.nodes.removeWhere((n) => n.mesh.group.startsWith(railPieceGroup));
    final view = AreaView._(p.area, model, marks);
    final railed = <String, List<Node>>{};
    for (final (:mesh, :node) in model.nodes) {
      view.root.add(node);
      if (mesh.node case final String name) (railed[name] ??= []).add(node);
    }
    if (railed.isNotEmpty) {
      view
        ..rails = RailMeshes(p.area.rails, railed, view.root)
        ..railPieces = RailPieces(
          pieces,
          (p.area.extras['railRuns']! as Json)['pieces'] as Json?,
        );
    }
    return view;
  }

  final Area area;
  final LoadedModel _model;
  final Map<String, ui.Image> skidPictures;
  final Node root = Node(name: 'area');

  /// Its guardrails and the like as they are drawn, and what they leave
  /// broken (null: it has none).
  RailMeshes? rails;
  RailPieces? railPieces;

  /// How many triangles it has, and how many the last [cull] left in.
  int get triangles =>
      _model.nodes.fold(0, (n, m) => n + m.mesh.mesh.triangleCount);
  int shownTriangles = 0;

  /// How far there is anything to see: across everything the file
  /// shows, its far backdrop too.
  late final double reach = () {
    final b = area.extras['bounds']! as Json;
    final (x0, y0, z0) = jsonXyz(b['min'], 'bounds.min');
    final (x1, y1, z1) = jsonXyz(b['max'], 'bounds.max');
    return Vec3(x1 - x0, y1 - y0, z1 - z0).length + 20;
  }();

  /// The time of day it was exported at (null: by day, no time set).
  late final Json? _look = () {
    final times = area.extras['timeOfDay'];
    if (times is Json) {
      for (final l in (times['looks'] as List?) ?? const []) {
        if (l is Json && l['name'] == times['now']) return l;
      }
    }
    return null;
  }();

  /// Its street lamps are on.
  late final bool lightsOn = _look?['lightsOn'] == true;

  /// The light it puts on added things (`onThings`, ARGB).
  late final int onThings = () {
    final light = area.extras['light'];
    final on = _look?['onThings'] ?? (light is Json ? light['onThings'] : null);
    return _colour(on is Json ? on['multiply'] : null, 0xFFFFFFFF);
  }();

  /// Whether lamps light it.
  set takingLight(bool on) {
    for (final (:mesh, :node) in _model.nodes) {
      final s = node.material!;
      if (mesh.group != skyGroup && takesLight(s)) s.lit = on;
    }
  }

  /// [scene]'s sky and fog as the export has them (its light is baked
  /// into the colours, so it needs none).
  void lightScene(Scene scene) {
    final x = area.extras;
    final look = _look;
    final sky = _colour(look?['sky'] ?? x['sky'], 0xFF8CC0EC);
    final fade = x['skyFade'];
    final horizon = look?['horizon'] ?? (fade is Json ? fade['horizon'] : null);
    scene
      ..sky = sky
      ..skyHorizon = horizon == null ? null : _colour(horizon, sky)
      ..fogColor = _colour(look?['fog'], _colour(horizon, sky))
      ..fogNear = reach * 0.7
      ..fogFar = reach * 1.6;
  }

  /// Shows the pieces [camera] can see in a view [aspect] times as wide
  /// as high, and hides the rest.
  void cull(Camera camera, double aspect) {
    final f = camera.forward;
    final right = Vector3(math.cos(camera.yaw), 0, -math.sin(camera.yaw));
    final up = right.cross(f);
    final tv = math.tan(camera.fov * math.pi / 360) * 1.02;
    final th = tv * aspect;
    // The four sides' normals, pointing in, and the camera's own plane.
    final planes = [
      f,
      f * th + right,
      f * th - right,
      f * tv + up,
      f * tv - up,
    ];
    final eye = camera.position;
    shownTriangles = 0;
    for (final (:mesh, :node) in _model.nodes) {
      if (mesh.group == skyGroup) {
        node
          ..position = eye.clone()
          ..visible = true;
        shownTriangles += mesh.mesh.triangleCount;
        continue;
      }
      final b = mesh.box;
      var seen = true;
      for (final p in planes) {
        // The box's corner furthest in.
        final x = (p.x > 0 ? b[3] : b[0]) - eye.x;
        final y = (p.y > 0 ? b[4] : b[1]) - eye.y;
        final z = (p.z > 0 ? b[5] : b[2]) - eye.z;
        if (p.x * x + p.y * y + p.z * z < 0) {
          seen = false;
          break;
        }
      }
      node.visible = seen;
      if (seen) shownTriangles += mesh.mesh.triangleCount;
    }
  }

  void dispose() {
    _model.dispose();
    skidPictures.values.forEach(releaseImage);
  }
}
