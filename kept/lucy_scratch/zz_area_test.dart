import 'dart:io';
import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';
void main() => test('x', () {
  final out = File(const String.fromEnvironment('OUT')).openWrite();
  const want = {'Beach town','Cedar pass','Interchange','Road network','Snowy mountain town','The town street','The works','Town streets','Lakeside edge of town'};
  final all = {for (final d in [...roomSamples, ...battlePlaces]) if (want.contains(d.name)) d.name: d};
  for (final d in all.values) for (final p in buildRoomModel(d).root.all) { final m = p.mesh; if (m == null || !(p.name.startsWith('street_')||p.name.startsWith('path_')||p.name.startsWith('edge_')) || p.name.endsWith('_shine')) continue;
    var flat = 0.0, tall = 0.0, thin = 0; final q = m.positions; final ix = m.indices;
    for (var t = 0; t < ix.length; t += 3) {
      double e(int k, int c) => q[ix[t+k]*3+c]-q[ix[t]*3+c];
      final x = e(1,1)*e(2,2)-e(1,2)*e(2,1), y = e(1,2)*e(2,0)-e(1,0)*e(2,2), z = e(1,0)*e(2,1)-e(1,1)*e(2,0);
      final l = math.sqrt(x*x+y*y+z*z)/2; if (l < 2e-5) thin++;
      if (l > 0 && y.abs()/2/l > .5) flat += y.abs()/2; else tall += l;
    }
    out.writeln('${d.name}|${p.name}|${flat.toStringAsFixed(3)}|${tall.toStringAsFixed(3)}|$thin|${ix.length~/3}');
  }
  return out.close();
}, timeout: const Timeout(Duration(minutes: 20)));
