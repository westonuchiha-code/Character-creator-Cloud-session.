import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter_test/flutter_test.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:room_kit/room_kit.dart';
void main() => test('x', () async {
  expect(await GpuRenderer.prepare(), isTrue);
  final d = [...roomSamples, ...battlePlaces].firstWhere((d) => d.name == 'Cedar pass');
  final m = buildRoomModel(d);
  final set = <String>{};
  for (final p in m.root.all) { if (!p.name.startsWith('edge_road_') || p.mesh == null) continue; final q = p.mesh!.positions, ix = p.mesh!.indices;
    for (var t = 0; t < ix.length; t += 3) { var x = 0.0, y = 0.0, z = 0.0; for (var k = 0; k < 3; k++) { x += q[ix[t+k]*3]/3; y += q[ix[t+k]*3+1]/3; z += q[ix[t+k]*3+2]/3; } set.add('${x.toStringAsFixed(1)},${y.toStringAsFixed(1)},${z.toStringAsFixed(1)}'); } }
  final f = File(const String.fromEnvironment('PTS'));
  const old = bool.fromEnvironment('OLD');
  if (old) f.writeAsStringSync(jsonEncode(set.toList()));
  final at = File('${f.path}.at');
  if (!old) { final was = (jsonDecode(f.readAsStringSync()) as List).toSet(); final fresh = [for (final s in set) if (!was.contains(s)) [for (final v in s.split(',')) double.parse(v)]];
    // (The place with most new pieces within 6 m.)
    var best = fresh.first; var n = 0; for (final a in fresh) { final c = fresh.where((b) => (a[0]-b[0]).abs() < 5 && (a[2]-b[2]).abs() < 5).length; if (c > n) { n = c; best = a; } }
    print('$n $best'); at.writeAsStringSync(jsonEncode(best)); }
  if (!at.existsSync()) return;
  final b = (jsonDecode(at.readAsStringSync()) as List).cast<num>();
  final v = await instantiateRoom(m);
  final s = Scene(sky: 0xFFB4B8B8, ambient: 0xFF90969A, sunDirection: Vector3(-0.5,-1,-0.6), sunColor: 0xFF706C60, fogNear: 200, fogFar: 400)..root.add(v.root);
  final cam = Camera(yaw: 0.0, pitch: -1.1, fov: 60, near: 0.1)..position = Vector3(b[0]+0.0, b[1]+7.0, b[2]+3.0);
  final img = await GpuRenderer().renderImage(s, cam, RenderOptions.clean.copyWith(drawDistance: 300), width: 800, height: 640);
  File(const String.fromEnvironment('OUT')).writeAsBytesSync((await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
}, timeout: const Timeout(Duration(minutes: 4)));
