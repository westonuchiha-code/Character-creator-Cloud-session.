import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:synth_engine/synth_engine.dart';
const S = 'SCRATCH';
List<Float32List> one(String id, String kind) {
  final a = render(Patch.fromText(File('sounds/$id.synth.json').readAsStringSync()));
  final most = const {'Atmosphere': 6.0, 'Pad': 5.0, 'Patterns': 4.5}[kind] ?? 3.2;
  final n = math.min(a.length, (most * 44100).round()), f = 13000;
  return [for (final c in a.channels) Float32List.fromList([for (var i = 0; i < n; i++) c[i] * (a.length > n && i > n - f ? (n - i) / f : 1.0)])];
}
Future<void> main() async {
  final fresh = {...(jsonDecode(File('$S/ids9.json').readAsStringSync()) as List)};
  final all = [for (final s in jsonDecode(File('sounds/sounds.json').readAsStringSync()) as List) if (fresh.contains(s['id'])) s as Map];
  final got = List<List<Float32List>?>.filled(all.length, null); var k = 0;
  Future<void> w() async { while (k < all.length) { final i = k++; final id = all[i]['id'] as String, kd = all[i]['kind'] as String; got[i] = await Isolate.run(() => one(id, kd)); } }
  await Future.wait([w(), w(), w()]);
  final l = <double>[], r = <double>[]; final t = StringBuffer('# New sounds, in the order you hear them\n'); var kind = '';
  for (final (i, s) in all.indexed) {
    if (s['kind'] != kind) { kind = s['kind']; t.writeln('\n## $kind\n'); if (i > 0) { l.addAll(Float32List(30000)); r.addAll(Float32List(30000)); } }
    final at = l.length ~/ 44100;
    t.writeln('- ${at ~/ 60}:${(at % 60).toString().padLeft(2, '0')}  ${s['name']}');
    l.addAll(got[i]!.first); r.addAll(got[i]!.last);
    l.addAll(Float32List(9000)); r.addAll(Float32List(9000));
  }
  File('$S/new_sounds.md').writeAsStringSync('$t');
  final wav = writeWav(Audio([Float64List.fromList(l), Float64List.fromList(r)], 44100));
  File('$S/new_sounds.wav').writeAsBytesSync(wav);
  print(l.length / 44100);
}
