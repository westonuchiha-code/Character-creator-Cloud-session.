import 'dart:io'; import 'dart:math' as math; import 'package:synth_engine/synth_engine.dart';
void main(List<String> a) { for (final f in a) { final p = Patch.fromText(File(f).readAsStringSync()); if (p.layers.isEmpty) continue;
 final x = render(p.withLayers(const [])).channels[0], l = render(p.copyWith(change: {'voice.volume': -60}));
 double peak(List<double> c, int i) { var m = 0.0; for (var k = i; k < math.min(i + 4410, c.length); k++) m = math.max(m, c[k].abs()); return m; }
 // the most the layer stands out over the rest, and when; its loudest
 var best = -99.0, at = 0.0, top = 0.0; final y = l.channels[0];
 for (var i = 0; i < y.length; i += 4410) { final b = peak(y, i); top = math.max(top, b); if (b < .01) continue; final r = 20 * math.log(b / (peak(x, i) + 1e-3)) / math.ln10; if (r > best) { best = r; at = i / 44100; } }
 stdout.writeln('${f.split('/').last.split('.').first} loudest ${top.toStringAsFixed(3)}, over the rest ${best.toStringAsFixed(1)} dB at ${at.toStringAsFixed(1)} s'); } }
