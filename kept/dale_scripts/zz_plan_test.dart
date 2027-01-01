import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter_test/flutter_test.dart';
import 'mountain_tracks.dart';

const _t = String.fromEnvironment('T');
void main() {
  test('plan', () async {
    final all = {for (final m in trackMakers) m().id: m()};
    final t = all[_t]!;
    final l = t.line;
    var x0 = 1e9, x1 = -1e9, z0 = 1e9, z1 = -1e9;
    final pts = <(double, double, double)>[];
    for (var s = 0.0; s <= l.length; s += 1) {
      final (x, z, _) = l.at(s);
      pts.add((x, z, l.heightAt(s)));
      x0 = math.min(x0, x); x1 = math.max(x1, x);
      z0 = math.min(z0, z); z1 = math.max(z1, z);
    }
    print('${l.length.round()} m, ${(x1 - x0).round()} x ${(z1 - z0).round()}, end ${l.at(l.length)} pieces ${l.pieces.length}');
    const k = 3.2;
    final rec = ui.PictureRecorder();
    final c = ui.Canvas(rec);
    final w = ((x1 - x0 + 60) * k).round(), h = ((z1 - z0 + 60) * k).round();
    c.drawRect(ui.Rect.fromLTWH(0, 0, w * 1.0, h * 1.0), ui.Paint()..color = const ui.Color(0xFFFFFFFF));
    ui.Offset p(double x, double z) => ui.Offset((x - x0 + 30) * k, (z - z0 + 30) * k);
    for (var i = 1; i < pts.length; i++) {
      final g = (pts[i].$3 - pts[i - 1].$3).abs();
      c.drawLine(p(pts[i - 1].$1, pts[i - 1].$2), p(pts[i].$1, pts[i].$2),
        ui.Paint()..strokeWidth = t.width * k ..color = ui.Color.fromARGB(255, (g * 1600).clamp(0, 255).round(), 90, 160));
    }
    final file = <String>[];
    for (var i = 0; i < pts.length; i += 50) {
      final o = p(pts[i].$1, pts[i].$2);
      c.drawCircle(o, 6, ui.Paint()..color = const ui.Color(0xFFFFCC00));
      final b = ui.ParagraphBuilder(ui.ParagraphStyle(fontSize: 18, fontFamily: 'R'))
        ..pushStyle(ui.TextStyle(color: const ui.Color(0xFF000000)))
        ..addText('$i/${pts[i].$3.round()}');
      final q = b.build()..layout(const ui.ParagraphConstraints(width: 200));
      c.drawParagraph(q, o + const ui.Offset(8, -10));
    }
    // closest other leg
    for (var i = 0; i < pts.length; i += 10) {
      var best = 1e9; var at = 0;
      for (var j = 0; j < pts.length; j++) {
        if ((i - j).abs() < 75) continue;
        final d = math.sqrt(math.pow(pts[i].$1 - pts[j].$1, 2) + math.pow(pts[i].$2 - pts[j].$2, 2));
        if (d < best) { best = d; at = j; }
      }
      final dy = (pts[i].$3 - pts[at].$3).abs();
      final gap = best - t.width;
      if (dy / math.max(1, gap) > 0.75 || best < t.width + 8) file.add('$i~$at: ${best.round()} m, ${dy.round()} up, ${(math.atan2(dy, math.max(.1, gap)) * 57.3).round()} deg');
    }
    print('STEEP ${file.join('\n')}');
    for (final p in l.pieces) {
      if (p.grade.abs() > 0.14) print('grade ${p.s.round()} ${(p.grade * 100).toStringAsFixed(1)}');
    }
    for (final q in l.corners) print('${q.from.round()}-${q.to.round()} ${q.name}');
    final img = await rec.endRecording().toImage(w, h);
    final b = await img.toByteData(format: ui.ImageByteFormat.png);
    File('/tmp/claude-0/s/529021773904/scratchpad/plan_$_t.png').writeAsBytesSync(b!.buffer.asUint8List());
  });
}
