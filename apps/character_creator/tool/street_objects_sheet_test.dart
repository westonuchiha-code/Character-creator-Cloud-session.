// Review sheet: the street objects (room_kit street_objects.dart, master
// list step 10). One row an object: beside Juno (a creator character, for
// scale and to check they belong together) from the front-left and from
// above-right, each of its colourways, then placed in the lakeside edge of
// town (town_edge_sample.dart): on the front pavement facing the road, on
// level grass and on a slope, Juno beside it.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/street_objects_sheet_test.dart --dart-define=OUT=/some/dir
//   (ONLY=sfLampTall,sfLampPost: just those; NAME=lamps: street_lamps.png)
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

const _only = String.fromEnvironment('ONLY');
const _name = String.fromEnvironment('NAME', defaultValue: 'all');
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

/// The kinds of ground tried (the same as room_kit's street_objects_test).
bool _isGround(RoomDesign d, Set<(int, int)> cells, String ground) {
  final net = streetNetOf(d);
  for (final (cx, cz) in cells) {
    final (x, z) = d.cellCentre(cx, cz);
    if (ground == 'pavement') {
      if (z < 8 || net.road(x, z) < 0.2 || net.outer(x, z) > -0.2) {
        return false;
      }
    } else if (net.outer(x, z) < 1.5 || waterEdge(d, x, z).$1 < 1) {
      return false;
    }
  }
  if (ground == 'pavement') return true;
  // Open ground round it (no building within 5 m), so the
  // in-town camera is not up against a wall.
  const clear = 10;
  for (final (cx, cz) in cells) {
    for (final b in d.buildings) {
      final s = math.max(b.width, b.depth);
      if (cx > b.x - clear - s &&
          cx < b.x + s + clear &&
          cz > b.z - clear - s &&
          cz < b.z + s + clear) {
        return false;
      }
    }
  }
  final (lo, hi) = groundSpan(d, cells);
  return ground == 'flat' ? hi - lo < 0.03 : hi - lo > 0.06;
}

/// The town edge with each of [types] on [ground], spread out (a gap of
/// 6 cells, so each shot shows one), in its second colourway.
RoomDesign _placed(List<RoomObjectType> types, String ground) {
  var d = townEdgeSample;
  final turn = ground == 'pavement' ? 2 : 0;
  var x0 = 4;
  for (final t in types) {
    final id = 'st_${t.id}';
    var done = false;
    for (var z = 50; z < d.depth - 4 && !done; z++) {
      for (var x = x0; x < d.width - 6 && !done; x++) {
        if (!_isGround(d, footprintCells(t, x, z, turn), ground)) continue;
        final (next, _) = placeObject(d, t.id, x, z, turn, id: id);
        if (next == null) continue;
        d = next.withObject(
          next.object(id)!.copyWith(colourway: () => colourwaysOf(t)[1].id),
        );
        x0 = (x + t.w + 6) % (d.width - 10);
        done = true;
      }
    }
  }
  return d;
}

void main() {
  testWidgets('street objects sheet', (tester) async {
    await tester.runAsync(() async {
      await labelFont();
      await GpuRenderer.prepare();
      final r = GpuRenderer();
      const look = RenderOptions.clean;
      final types = _only.isEmpty
          ? streetObjects
          : [for (final id in _only.split(',')) roomObjectType(id)!];
      final juno = await instantiateFacet(
        FacetModel.build(junoDesign.toSpec()),
      );
      final pics = <(String, ui.Image)>[];
      var cols = 0;

      // The town, once per ground, with all of them in it.
      final towns = <String, (RoomDesign, RoomView, Scene)>{};
      for (final g in const ['pavement', 'flat', 'slope']) {
        final d = _placed(types, g);
        final v = await instantiateRoom(buildRoomModel(d));
        final scene = roomScene()
          ..fogNear = 4000
          ..fogFar = 5000;
        roomSkyOn(scene, d);
        scene.root.add(v.root);
        v.light(scene);
        towns[g] = (d, v, scene);
      }

      for (final t in types) {
        final row = <(String, ui.Image)>[];
        final b = visibleBounds(objectNode(t))!;
        final span = math.max(b[3] - b[0], b[5] - b[2]);
        final tall = t.height;
        // Beside Juno: she stands to its right, a little forward.
        final jx = b[3] + 0.45;
        for (final (i, w) in colourwaysOf(t).indexed) {
          final views = i == 0
              ? const [(0.55, 0.12), (-2.4, 0.5)]
              : const [(0.55, 0.2)];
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
            final sp = i == 0 ? jx + 0.3 - b[0] : span;
            final cam = _frame(
              mx,
              0,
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
        // In the town.
        for (final g in const ['pavement', 'flat', 'slope']) {
          final (d, _, scene) = towns[g]!;
          final o = d.object('st_${t.id}');
          if (o == null) {
            continue;
          }
          final (x, y, z, turn) = objectPlacement(d, o);
          // (Juno beside it, on the ground there.)
          final fx = math.sin(turn), fz = math.cos(turn);
          final sx = fz, sz = -fx;
          final off = b[3] + 0.45;
          final px = x + sx * off + fx * 0.3, pz = z + sz * off + fz * 0.3;
          juno.root.position = Vector3(px, groundHeight(d, px, pz), pz);
          juno.root.rotation = Quaternion.axisAngle(
            Vector3(0, 1, 0),
            turn + 0.4,
          );
          scene.root.add(juno.root);
          final yaw = turn + 0.6;
          final cam = _frame(
            x + sx * off / 2,
            y,
            z + sz * off / 2,
            span + off + 1.5,
            math.max(tall, 1.7),
            yaw,
            -0.25,
            fov: 50,
          );
          final img = await r.renderImage(
            scene,
            cam,
            look,
            width: _w,
            height: _h,
          );
          scene.root.children.remove(juno.root);
          row.add(('In town: $g', img));
        }
        cols = math.max(cols, row.length);
        pics.addAll(row);
        // (Each object on its own line.)
        while (pics.length % 9 != 0) {
          pics.add(('', await _blank()));
        }
      }
      await sheet(
        'street_$_name.png',
        pics,
        cols: 9,
        cw: _w ~/ 1.5,
        ch: _h ~/ 1.5,
      );
      for (final (_, v, _) in towns.values) {
        v.dispose();
      }
    });
  }, timeout: const Timeout(Duration(minutes: 30)));
}

Future<ui.Image> _blank() async {
  final rec = ui.PictureRecorder();
  ui.Canvas(rec);
  return rec.endRecording().toImage(4, 4);
}
