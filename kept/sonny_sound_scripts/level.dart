
import 'dart:convert'; import 'dart:io'; import 'dart:isolate'; import 'dart:math' as math;
import 'package:synth_engine/synth_engine.dart';
Map one(String f, String out, bool level) {
  final id = f.split('/').last.split('.').first;
  try {
    var p = Patch.fromText(File(f).readAsStringSync());
    final t = switch (p.kind) { 'Drums' => -13.0, 'Atmosphere' => -20.0, 'Pad' => -17.5, 'Game effects' || 'Machines' => -15.0, 'Bass' || 'Patterns' => -14.5, _ => -16.0 };
    var a = render(p); var r = Report.of(a).toJson();
    if (level) for (var i = 0; i < 4; i++) {
      final d = math.min(t - (r['loudness_db'] as num), -1.8 - (r['peak_db'] as num));
      if (d.abs() < .4) break;
      final v = (p['voice.volume'] + d).clamp(-36.0, 12.0);
      if ((v - p['voice.volume']).abs() < .1) break;
      p = p.copyWith(change: {'voice.volume': double.parse(v.toStringAsFixed(1))});
      a = render(p); r = Report.of(a).toJson();
    }
    File('$out/$id.wav').writeAsBytesSync(writeWav(a));
    return {'id': id, 'kind': p.kind, 'vol': p['voice.volume'], ...r};
  } catch (e) { return {'id': id, 'error': '$e'}; }
}
Future<void> main(List<String> a) async {
  final ids = [...a.skip(2)]; final res = <Map>[]; var i = 0;
  Future<void> work() async { while (i < ids.length) { final f = ids[i++]; res.add(await Isolate.run(() => one(f, a[0], a[1] == 'level'))); } }
  await Future.wait([for (var k = 0; k < 4; k++) work()]);
  res.sort((x, y) => '${x['kind']}${x['id']}'.compareTo('${y['kind']}${y['id']}')); print(jsonEncode(res));
}