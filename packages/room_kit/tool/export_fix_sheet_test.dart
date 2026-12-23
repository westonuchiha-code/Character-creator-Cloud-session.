// Close-ups of the four game areas as exported (each .glb read back and
// drawn by the GPU renderer), for the export fixes the racing game asked
// for: the chevron boards on a curve, the guardrails at a curve (front
// and back), the asphalt where two streets' styles meet, and a road's
// painted lines (all of it, and the `street: surface` nodes alone). One
// PNG a view; run it on two checkouts to compare.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/export_fix_sheet_test.dart --dart-define=OUT=/some/dir
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const _out = String.fromEnvironment('OUT', defaultValue: '.');

Camera _look(Vector3 from, Vector3 to, double fov) {
  final dd = to - from;
  return Camera(
    yaw: math.atan2(-dd.x, -dd.z),
    pitch: math.asin(dd.y / dd.length),
    fov: fov,
    near: 0.05,
  )..position = from;
}

final _renderer = GpuRenderer();

Future<void> _shot(
  RoomDesign d,
  Node area,
  Camera cam,
  String name, {
  int w = 960,
  int h = 640,
}) async {
  final s = Scene(
    sky: d.sky,
    ambient: 0xFFB0B4BC,
    sunDirection: Vector3(-0.4, -1, -0.3),
    fogColor: d.sky,
    fogNear: 70,
    fogFar: 220,
  )..root.add(area);
  final img = await _renderer.renderImage(
    s,
    cam,
    RenderOptions.clean,
    width: w,
    height: h,
  );
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  Directory(_out).createSync(recursive: true);
  File('$_out/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
}

/// Every node under [n] whose name [hide] answers true for hidden.
void _hideWhere(Node n, bool Function(String name) hide) {
  if (hide(n.name)) n.visible = false;
  for (final c in n.children) {
    _hideWhere(c, hide);
  }
}

Vector3 _p((double, double, double) p) => Vector3(p.$1, p.$2, p.$3);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(GpuRenderer.prepare);

  test(
    'track: chevrons and guardrails at a curve',
    timeout: const Timeout(Duration(minutes: 10)),
    () async {
      final d = trackSample;
      final glb = exportRoomGlb(d, look: FacetLook.clean);
      final l = trackLinesOf(d).single;
      final t = l.track;
      // (The first curve: the driver's view coming into it, and the rail
      // on its outside.)
      final i = t.pieces.indexWhere((p) => p.kind == TrackPieceKind.curve);
      final (a, e) = l.pieceSpans[i];
      final turn = t.pieces[i].turn;
      final outSign = turn > 0 ? -1.0 : 1.0;
      final q0 = l.sampleAt(a - 14);
      final eye = _p(q0.at(0)) + Vector3(0, 1.3, 0);
      final mid = l.sampleAt(a + (e - a) * 0.3);
      final target = _p(mid.at(outSign * mid.width / 2)) + Vector3(0, 1.2, 0);
      var node = (await loadGltfModel(glb, name: 'a')).node;
      await _shot(d, node, _look(eye, target, 50), 'chevrons');

      // The outside rail on the curve, from the track a metre off it,
      // looking along it.
      final qa = l.sampleAt(a + (e - a) * 0.45);
      final qb = l.sampleAt(a + (e - a) * 0.6);
      final railOut = qa.width / 2 + trackBarrierOut;
      node = (await loadGltfModel(glb, name: 'b')).node;
      await _shot(
        d,
        node,
        _look(
          _p(qa.at(outSign * (railOut - 1.2))) + Vector3(0, 0.75, 0),
          _p(qb.at(outSign * railOut)) + Vector3(0, 0.55, 0),
          40,
        ),
        'rail_front',
      );
      // And its back, from outside, close.
      node = (await loadGltfModel(glb, name: 'c')).node;
      await _shot(
        d,
        node,
        _look(
          _p(qa.at(outSign * (railOut + 1.4))) + Vector3(0, 0.8, 0),
          _p(qb.at(outSign * railOut)) + Vector3(0, 0.55, 0),
          40,
        ),
        'rail_back',
      );
    },
  );

  test(
    'streets: the asphalt join and the painted lines',
    timeout: const Timeout(Duration(minutes: 10)),
    () async {
      // The interchange's slip roads meeting the crossing road (x about
      // 21, z -3 to 3), from above.
      final x = interchangeSample;
      final xg = exportRoomGlb(x, look: FacetLook.clean);
      for (final sx in const [-21.0, 21.0]) {
        final node = (await loadGltfModel(xg, name: 'x$sx')).node;
        final centre = Vector3(sx, 0, 0);
        await _shot(
          x,
          node,
          _look(centre + Vector3(0, 9, 4.5), centre, 55),
          'asphalt_join_${sx < 0 ? 'west' : 'east'}',
        );
      }
      // Town streets' north street: its centre line close up, all of it
      // and the surface nodes alone (what a reader taking only
      // `street: surface` gets).
      final t = townStreetsSample;
      final tg = exportRoomGlb(t, look: FacetLook.clean);
      final net = streetNetOf(t);
      final k = net.streets.indexWhere((s) => s.id == 'north');
      final (px, pz) = net.at(k, net.length(k) * 0.35);
      final (qx, qz) = net.at(k, net.length(k) * 0.35 + 4);
      final from = Vector3(px, 2.2, pz), to = Vector3(qx, 0, qz);
      var node = (await loadGltfModel(tg, name: 't1')).node;
      await _shot(t, node, _look(from, to, 55), 'lines_all');
      node = (await loadGltfModel(tg, name: 't2')).node;
      _hideWhere(node, (n) => n.startsWith('street_street_paint'));
      await _shot(t, node, _look(from, to, 55), 'lines_surface_only');
    },
  );
}
