import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'package:test_track/src/sim/car_body.dart';
import 'package:test_track/src/sim/controls.dart';
import 'package:test_track/src/sim/vec.dart';
import 'package:test_track/src/world/world.dart';
import 'support/exports.dart';
void main() { test('x', () {
  final a = area('interchange'); final w = World.single(a);
  final cars = allCars(); final n = cars.indexWhere((c)=>c.body=='microVan'); final spec = cars[n];
  final bridge = a.road('cross')!.bridges.single;
  final pier = ((bridge.raw['piers']! as List)[n % 4] as Map)['position'] as List;
  final p = Vec3((pier[0] as num).toDouble(), (pier[1] as num).toDouble(), (pier[2] as num).toDouble());
  final lane = a.road('hw')!.lanes[p.x < 0 ? 1 : 3];
  final start = lane.points.firstWhere((q) => (q.z - p.z).abs() > 9 && (q.z - p.z).abs() < 13);
  print('pier $p start $start');
  final c = CarBody(spec); c.placeOn(w, start.x, start.z, math.atan2(p.x-start.x, p.z-start.z), below: start.y+.6);
  c.velocity = c.forward * (c.setup.topSpeed * 1.5); c.controls = const CarControls(throttle: 1);
  a.forEachWall((ax,az,bx,bz,y0,y1,h,k,s){ if (math.min(ax,bx)<8 && math.max(ax,bx)>5 && math.min(az,bz)<0 && math.max(az,bz)>-8) print('wall $ax,$az -> $bx,$bz y $y0..$y1 $k'); });
  for (var i=0;i<60;i++) { c.step(1/120, w); final o=c.origin; if (o.z.abs()<9) print('$i ${o} up ${c.up} fwd ${c.forward} v ${c.velocity} hits ${c.impacts.map((h)=>'${h.kind?.name}:${h.speed.toStringAsFixed(1)}:${h.normal}').toList()}'); }
}); }
