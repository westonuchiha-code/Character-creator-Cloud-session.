// Review sheets: the beach town set (master list step 10b, the owner's
// beach photos). MODE picks the sheet:
//   palms  the palms (room_kit nature_objects.dart)
//   props  the beach props (umbrellas, loungers, towels, surfboards, life
//          rings, volleyball net, sandcastles, starfish, shells, coconuts)
//   shore  the lifeguard tower, the jetty, its end and the rowboat
//   ground the beach grounds and a water's wet band and surf foam
//   scene  a small beach put together
// An object's row: beside Juno (a creator character, for scale and to
// check they belong together) from the front-left and from behind, each
// of its colourways, then placed in the lakeside edge of town with its
// lake made a beach (beachTown: white sand, a wet band, surf foam): on
// the sand, on a grassy slope and at the water's edge (a boat on the
// water, a jetty out over it), Juno beside it.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/beach_sheet_test.dart --dart-define=MODE=palms \
//     --dart-define=OUT=/some/dir   (ONLY=id,id: just those)
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_creator/src/rooms/room_stage.dart' show roomScene;
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'outdoor_fix_sheet_test.dart' show labelFont;
import 'terrain_sheet_test.dart' show sheet;

const _mode = String.fromEnvironment('MODE', defaultValue: 'palms');
const _only = String.fromEnvironment('ONLY');
const _w = 360, _h = 360;

Camera _look(Vector3 from, Vector3 at, {double fov = 40}) {
  final f = at - from;
  final flat = math.sqrt(f.x * f.x + f.z * f.z);
  return Camera(
    yaw: math.atan2(-f.x, -f.z),
    pitch: math.atan2(f.y, flat),
    fov: fov,
    near: 0.05,
  )..position = from;
}

/// A camera at [yaw] round ([x], [z]) and [pitch] down, far enough to see
/// a box [span] across and [tall] high standing at [y].
Camera _frame(
  double x,
  double y,
  double z,
  double span,
  double tall,
  double yaw,
  double pitch, {
  double fov = 40,
}) {
  final size = math.max(tall, span) * 0.62;
  final dist = size / math.tan(fov / 2 * math.pi / 180) + span * 0.3;
  final mid = Vector3(x, y + tall / 2, z);
  final dir = Vector3(
    math.sin(yaw) * math.cos(pitch),
    math.sin(-pitch),
    math.cos(yaw) * math.cos(pitch),
  );
  return _look(mid + dir * dist, mid, fov: fov);
}

/// The lakeside edge of town with its lake made a beach: a flat white sand
/// shore 5 m wide, wet sand at the waterline and surf foam on the water.
RoomDesign beachTown() {
  final d = townEdgeSample;
  return d.copyWith(
    waters: [
      for (final w in d.waters)
        w.copyWith(
          shore: 'phSandWhite',
          beach: 5,
          wet: 1,
          foam: true,
          flat: true,
          colour: 0xFF2EA6B4,
        ),
    ],
  );
}

/// A cove: 30 × 30 m of open ground running down to a big lake made a
/// beach like [beachTown]'s, for what the town's small lake has no room
/// for (a lifeguard tower) and for the beach scene.
RoomDesign beachCove() {
  var d = const RoomDesign(
    name: 'Beach cove',
    width: 60,
    depth: 60,
    floor: 'phSandWhite',
    outdoor: true,
    sky: 0xFF8CC0EC,
  );
  d = d.copyWith(terrain: () => RoomTerrain.flat(d));
  return repairRoom(
    d.copyWith(
      waters: const [
        RoomWater(
          id: 'sea',
          points: [(30, 46)],
          width: 26,
          length: 12,
          depth: 1.6,
          shore: 'phSandWhite',
          beach: 5,
          wet: 1,
          foam: true,
          flat: true,
          colour: 0xFF2EA6B4,
        ),
      ],
    ),
  );
}

/// The kinds of ground an object is tried on.
const grounds = ['sand', 'slope', 'edge'];

/// Whether [t] at [cells] of [d] is on [ground]: the beach's sand (dry,
/// clear of the water); a grassy slope (rising 6 cm or more across it,
/// off the street, away from the water and the buildings); or the
/// water's edge (afloat things: a boat all on the water, a jetty from
/// the sand out over it; the rest on the wet sand at the waterline).
bool isGround(
  RoomDesign d,
  RoomObjectType t,
  Set<(int, int)> cells,
  String ground,
) {
  final net = streetNetOf(d);
  final edges = [
    for (final (cx, cz) in cells)
      () {
        final (x, z) = d.cellCentre(cx, cz);
        return waterEdge(d, x, z).$1;
      }(),
  ];
  final lo = edges.reduce(math.min), hi = edges.reduce(math.max);
  // (Clear of the street and its pavements.)
  bool offStreet() => cells.every((c) {
    final (x, z) = d.cellCentre(c.$1, c.$2);
    return net.outer(x, z) > 0.3;
  });
  switch (ground) {
    case 'sand':
      // (A big thing, a lifeguard tower, may run back off the sand.)
      return lo > 0.6 &&
          (hi < 4.8 || (t.w * t.d > 40 && lo < 2.5)) &&
          offStreet();
    case 'edge':
      // (Its water side on the wet sand, the rest on the beach.)
      if (t.tags.afloat == null) {
        return lo > 0.05 && lo < 0.8 && hi < 4.8 && offStreet();
      }
      // (A jetty: its back on the sand, its front well out; a boat: all
      // of it on the water.)
      return t.d > 6 ? hi > 0.4 && hi < 1.5 && lo < -2.0 : hi < -0.4;
    case 'slope':
      for (final (cx, cz) in cells) {
        final (x, z) = d.cellCentre(cx, cz);
        if (net.outer(x, z) < 1.5) return false;
        for (final b in d.buildings) {
          final s = math.max(b.width, b.depth);
          if (cx > b.x - 10 - s &&
              cx < b.x + s + 10 &&
              cz > b.z - 10 - s &&
              cz < b.z + s + 10) {
            return false;
          }
        }
      }
      if (lo < 6) return false;
      // (Clear of trees and other things 6 m round, so the camera sees
      // it.)
      for (final o in d.objects) {
        for (final (cx, cz) in cells) {
          if ((o.x - cx).abs() < 7 && (o.z - cz).abs() < 7) return false;
        }
      }
      final (glo, ghi) = groundSpan(d, cells);
      return ghi - glo > 0.06;
  }
  return false;
}

/// [d] with [t] on [ground] (its first place that fits, any turn but on a
/// slope), in its second colourway, as `st_<id>` (null: nowhere).
RoomDesign? placeOn(RoomDesign d, RoomObjectType t, String ground) {
  final id = 'st_${t.id}';
  final turns = ground == 'slope' ? const [0] : const [0, 1, 2, 3];
  for (final turn in turns) {
    for (var z = d.depth > 80 ? 40 : 2; z < d.depth - 2; z++) {
      for (var x = 2; x < d.width - 2; x++) {
        final cells = footprintCells(t, x, z, turn);
        if (!isGround(d, t, cells, ground)) continue;
        // (A jetty points out over the water: its front row the deepest.)
        if (ground == 'edge' && t.tags.afloat != null && t.d > 6) {
          final (fx, fz) = switch (turn) {
            0 => (x + t.w ~/ 2, z + t.d - 1),
            1 => (x + t.d - 1, z + t.w ~/ 2),
            2 => (x + t.w ~/ 2, z),
            _ => (x, z + t.w ~/ 2),
          };
          final (bx, bz) = switch (turn) {
            0 => (x + t.w ~/ 2, z),
            1 => (x, z + t.w ~/ 2),
            2 => (x + t.w ~/ 2, z + t.d - 1),
            _ => (x + t.d - 1, z + t.w ~/ 2),
          };
          final (ax, az) = d.cellCentre(fx, fz);
          final (cx, cz) = d.cellCentre(bx, bz);
          if (waterEdge(d, ax, az).$1 > waterEdge(d, cx, cz).$1 - 2) {
            continue;
          }
        }
        final (next, _) = placeObject(d, t.id, x, z, turn, id: id);
        if (next == null) continue;
        return next.withObject(
          next.object(id)!.copyWith(colourway: () => colourwaysOf(t)[1].id),
        );
      }
    }
  }
  return null;
}

Future<ui.Image> _blank() async {
  final rec = ui.PictureRecorder();
  ui.Canvas(rec);
  return rec.endRecording().toImage(4, 4);
}

/// The types of [_mode].
List<RoomObjectType> _types() {
  if (_only.isNotEmpty) {
    return [for (final id in _only.split(',')) roomObjectType(id)!];
  }
  return switch (_mode) {
    'palms' => [
      for (final id in const [
        'ntTreePalm',
        'ntPalmTall',
        'ntPalmLean',
        'ntPalmTwin',
      ])
        roomObjectType(id)!,
    ],
    'shore' => [
      for (final t in beachObjects)
        if (beachShoreIds.contains(t.id)) t,
    ],
    _ => [
      for (final t in beachObjects)
        if (!beachShoreIds.contains(t.id)) t,
    ],
  };
}

Future<void> _objectsSheet(GpuRenderer r, FacetCharacter juno) async {
  const look = RenderOptions.clean;
  final types = _types();
  final town = beachTown(), cove = beachCove();
  final pics = <(String, ui.Image)>[];
  for (final t in types) {
    final row = <(String, ui.Image)>[];
    final b = visibleBounds(objectNode(t))!;
    final span = math.max(b[3] - b[0], b[5] - b[2]);
    final tall = b[4] - math.min(0, b[1]);
    final jx = b[3] + 0.45;
    for (final (i, w) in colourwaysOf(t).indexed) {
      // (Flat things, towels to starfish, seen from well above.)
      final flat = tall < span * 0.5;
      final views = i == 0
          ? [(0.55, flat ? -0.6 : -0.12), (-2.4, flat ? -0.8 : -0.4)]
          : [(0.55, flat ? -0.75 : -0.2)];
      for (final (yaw, pitch) in views) {
        final n = objectNode(t, colourway: w.id);
        final scene = Scene(
          sky: 0xFF8CC0EC,
          ambient: roomAmbient,
          sunDirection: roomSunDirection.clone(),
          sunColor: roomSunColour,
          fogNear: 4000,
          fogFar: 5000,
        )..root.add(n);
        if (i == 0) {
          juno.root.position = Vector3(jx, 0, 0.3);
          juno.root.rotation = Quaternion.axisAngle(Vector3(0, 1, 0), 0.4);
          scene.root.add(juno.root);
        }
        final mx = i == 0 ? (b[0] + jx + 0.3) / 2 : (b[0] + b[3]) / 2;
        final sp = math.max(i == 0 ? jx + 0.3 - b[0] : span, b[5] - b[2]);
        final cam = _frame(
          mx,
          math.min(0, b[1]),
          (b[2] + b[5]) / 2,
          sp,
          math.max(tall, i == 0 ? 1.7 : 0),
          yaw,
          pitch,
        );
        final img = await r.renderImage(
          scene,
          cam,
          look,
          width: _w,
          height: _h,
        );
        scene.root.children.remove(juno.root);
        row.add((
          i == 0
              ? '${t.label}${yaw < 0 ? ' (back)' : ''}'
              : '${t.label}: ${w.label}',
          img,
        ));
      }
    }
    // In the beach town.
    for (final g in grounds) {
      // (Too big for the town's small lake: in the cove.)
      var where = 'Beach';
      RoomDesign? found = placeOn(town, t, g);
      if (found == null && g != 'slope') {
        found = placeOn(cove, t, g);
        where = 'Cove';
      }
      final d = found;
      if (d == null) {
        row.add(('No place: $g', await _blank()));
        continue;
      }
      final v = await instantiateRoom(buildRoomModel(d));
      final scene = roomScene()
        ..fogNear = 4000
        ..fogFar = 5000;
      roomSkyOn(scene, d);
      scene.root.add(v.root);
      v.light(scene);
      final o = d.object('st_${t.id}')!;
      final (x, y, z, turn) = objectPlacement(d, o);
      final fx = math.sin(turn), fz = math.cos(turn);
      final sx = fz, sz = -fx;
      final off = b[3] + 0.45;
      var px = x + sx * off + fx * 0.3, pz = z + sz * off + fz * 0.3;
      // (Juno on dry land: beside a boat or a jetty, on the shore.)
      if (t.tags.afloat != null) {
        for (var k = 0; k < 40 && waterEdge(d, px, pz).$1 < 0.4; k++) {
          final (_, ws) = waterEdge(d, px, pz);
          final (sx2, sz2) = (px - x, pz - z);
          final l = math.max(1e-6, math.sqrt(sx2 * sx2 + sz2 * sz2));
          px += sx2 / l * 0.3;
          pz += sz2 / l * 0.3;
          if (ws == null) break;
        }
      }
      juno.root.position = Vector3(px, groundHeight(d, px, pz), pz);
      juno.root.rotation = Quaternion.axisAngle(Vector3(0, 1, 0), turn + 0.4);
      scene.root.add(juno.root);
      // (On the beach the camera stands out over the water, a little to
      // the side, looking back at the beach and the town.)
      var yaw = turn + 0.6;
      if (g != 'slope') {
        double e(double ax, double az) => waterEdge(d, ax, az).$1;
        final gx = e(x + 0.5, z) - e(x - 0.5, z);
        final gz = e(x, z + 0.5) - e(x, z - 0.5);
        if (gx * gx + gz * gz > 1e-6) yaw = math.atan2(-gx, -gz) + 0.5;
      }
      final cam = _frame(
        (x + px) / 2,
        y,
        (z + pz) / 2,
        span + off + 1.5,
        math.max(tall, 1.7),
        yaw,
        -0.3,
        fov: 50,
      );
      final img = await r.renderImage(scene, cam, look, width: _w, height: _h);
      scene.root.children.remove(juno.root);
      v.dispose();
      row.add(('$where: $g', img));
    }
    pics.addAll(row);
    while (pics.length % 9 != 0) {
      pics.add(('', await _blank()));
    }
  }
  await sheet('beach_$_mode.png', pics, cols: 9, cw: _w ~/ 1.5, ch: _h ~/ 1.5);
}

void main() {
  testWidgets('beach sheet', (tester) async {
    await tester.runAsync(() async {
      await labelFont();
      await GpuRenderer.prepare();
      final r = GpuRenderer();
      final juno = await instantiateFacet(
        FacetModel.build(junoDesign.toSpec()),
      );
      await _objectsSheet(r, juno);
    });
  }, timeout: const Timeout(Duration(minutes: 40)));
}
