import 'dart:io'; import 'dart:isolate'; import 'dart:math' as math; import 'package:synth_engine/synth_engine.dart';
double d(Audio a, Audio b) { final n = math.min(a.length, b.length); var e = 0.0, s = 1e-12; for (var c = 0; c < 2; c++) for (var i = 0; i < n; i++) { final x = a.channels[c][i], y = b.channels[c][i]; e += (x-y)*(x-y); s += x*x; } return 10*math.log(e/s+1e-9)/math.ln10; }
String one(String f) { final p = Patch.fromText(File(f).readAsStringSync()); Audio at(double x, double y) => render(p.copyWith(change: {'pad.x': x, 'pad.y': y}));
  final z = at(0,0); final l = [at(1,0), at(-1,0), at(0,1), at(0,-1), at(1,1)]; final r = [for (final a in l) d(z,a).round()];
  final rep = [for (final a in l) Report.of(a).toJson()]; final base = Report.of(z).toJson()['loudness_db'] as num;
  final loud = [for (final q in rep) ((q['loudness_db'] as num) - base).round()];
  final clip = rep.any((q) => (q['clipped_samples'] as num) > 0), jump = rep.any((q) => (q['edge_jump'] as num) > .01);
  final bad = clip || jump || (math.max(r[0], r[1]) < -20) || (math.max(r[2], r[3]) < -20) || loud.any((v) => v > 7) || (loud[0] < -9 && loud[1] < -9);
  return bad ? '${f.split('/').last.split('.').first} diff $r loud $loud ${clip ? 'CLIP' : ''} ${jump ? 'JUMP' : ''}' : ''; }
Future<void> main(List<String> a) async { var k = 0; Future<void> w() async { while (k < a.length) { final f = a[k++]; final r = await Isolate.run(() => one(f)); if (r != '') print(r); } } await Future.wait([w(), w(), w(), w()]); }
