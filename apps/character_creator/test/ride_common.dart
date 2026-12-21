// What the riding tests share.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:ride_kit/ride_kit.dart';

/// A deck of class [c] in [shape] (a snowboard class's: on snow at its
/// length).
ItemDesign rideDeckFor(RideStance c, String shape) {
  final d = skateboardType.start;
  if (!c.bound) return d.copyWith(parts: {...d.parts, 'shape': shape});
  final l = snowLengths.firstWhere((l) => snowStanceOf(l.id).id == c.id);
  return RideKit.repair(
    d.copyWith(
      parts: {...d.parts, 'shape': shape, 'rideOn': 'snow', 'length': l.id},
    ),
  );
}

/// What is wrong with a snowboard .glb's bindings ([glb], fitted to the
/// shoe of [s]): any of their points inside the shoe standing in them
/// (both shoes, the right a mirror of the left), a highback not up
/// behind the heel or a strap not over the shoe's top. Empty: the rider
/// reads as strapped in.
Future<List<String>> bindingsOffShoe(Uint8List glb, FacetSpec s) async {
  final json = () {
    final len = ByteData.sublistView(glb).getUint32(12, Endian.little);
    return jsonDecode(utf8.decode(glb.sublist(20, 20 + len))) as Map;
  }();
  final extras = json['extras'] as Map;
  final snow = extras['snowboard'] as Map;
  final style = snow['bindings'] as String;
  final yaw = snow['bindingYaw'] as Map;
  // File axes (nose +Z) to the ride's (nose +X).
  Vector3 model(Vector3 f) => Vector3(f.z, f.y, -f.x);
  Vector3 v3(Object? l) {
    final a = (l as List).cast<num>();
    return model(Vector3(a[0].toDouble(), a[1].toDouble(), a[2].toDouble()));
  }

  final feet = [
    (v3(extras['frontFoot']), (yaw['front'] as num).toDouble()),
    (v3(extras['backFoot']), (yaw['back'] as num).toDouble()),
  ];
  final root = await loadGltf(glb, name: 'ride');
  final points = <Vector3>[];
  root.visit(Matrix4.identity(), (n, w) {
    if (n.name != 'bindings' || n.mesh == null) return;
    final p = n.mesh!.positions;
    for (var i = 0; i + 2 < p.length; i += 3) {
      points.add(model(w.transformed3(Vector3(p[i], p[i + 1], p[i + 2]))));
    }
  });
  final form = ShoeForm.of(s);
  final foot = rideFootOf(s);
  final mid = 0.08 * s.ankleY / 0.105;
  final out = <String>{};
  if (points.isEmpty) return ['no bindings'];
  var behind = false, over = 0;
  for (final v in points) {
    // Its binding: the nearer foot's.
    final (p, deg) = (v.x - feet[0].$1.x).abs() < (v.x - feet[1].$1.x).abs()
        ? feet[0]
        : feet[1];
    final t = deg * math.pi / 180;
    final d = v - p;
    final a = d.x * math.sin(t) + d.z * math.cos(t);
    final c = d.x * math.cos(t) - d.z * math.sin(t);
    final y = d.y;
    for (final side in [c, -c]) {
      final at = Vector3(s.footX + side, y, mid + a);
      final top = form.topAt(at);
      if (top != null && y > 0.003 && y < top - 0.003) {
        out.add(
          'inside the shoe: along ${a.toStringAsFixed(3)} across '
          '${side.toStringAsFixed(3)} up ${y.toStringAsFixed(3)} '
          '(its top ${top.toStringAsFixed(3)})',
        );
      }
    }
    if (a < -foot.heelBack && y > 0.1) behind = true;
    if (c.abs() < foot.halfWidth * 0.3 && y > 0.03) {
      final top = form.topAt(Vector3(s.footX + c, 0, mid + a));
      if (top != null && y > top) over++;
    }
  }
  if (style != 'plate' && !behind) out.add('no highback behind the heel');
  if (over == 0) out.add('no strap over the shoe');
  return out.toList();
}
