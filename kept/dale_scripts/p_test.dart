import 'package:flutter_test/flutter_test.dart';
import '/home/user/Character-creator-Cloud-session./apps/test_track/test/support/exports.dart';
import 'package:test_track/src/sim/car_setup.dart';
import 'package:test_track/src/sim/tuning.dart';
void main(){ test('x',(){ for(final s in allCars()){ final u=CarSetup(s,const DrivingTuning());
print('${s.body} ${s.layout} m ${s.massKg.round()} front ${s.frontShare} comY ${s.centreOfMass.y.toStringAsFixed(2)} wb ${s.wheelbase.toStringAsFixed(2)} l ${s.length.toStringAsFixed(2)} w ${s.width.toStringAsFixed(2)} h ${s.height.toStringAsFixed(2)} tyre ${s.wheels.first.width}/${s.wheels.last.width} iy/m ${(u.inertia.y/u.mass).toStringAsFixed(2)} kW ${s.powerKw}');}
for (final id in areaIds){final a=area(id); for(final r in a.roads){ final l=r.lanes.first; print('$id ${r.id} lanes ${r.lanes.length} pts ${l.points.length} w ${l.width}'); }}
});}
