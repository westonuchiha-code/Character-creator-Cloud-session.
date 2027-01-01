import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'package:synth_engine/synth_engine.dart';
String one(String f) {
  final t = File(f).readAsStringSync(); final p = Patch.fromText(t);
  final j = jsonDecode(t) as Map; (j['links'] as List).removeWhere((l) => l['from'] == 'finger'); if ((j['links'] as List).isEmpty) j.remove('links');
  final a = render(p), b = render(Patch.fromText(jsonEncode(j)));
  if (a.length != b.length) return '$f length ${a.length} ${b.length}';
  var d = 0.0, s = 0.0;
  for (var c = 0; c < 2; c++) for (var i = 0; i < a.length; i++) { final x = a.channels[c][i] - b.channels[c][i]; d += x * x; s += b.channels[c][i] * b.channels[c][i]; }
  return '${f.split('/').last} ${d == 0 ? 'same' : (10 * math.log(d / s) / math.ln10).toStringAsFixed(0)}';
}
Future<void> main(List<String> a) async { var k = 0; Future<void> w() async { while (k < a.length) { final f = a[k++]; print(await Isolate.run(() => one(f))); } } await Future.wait([w(), w(), w(), w()]); }
