// The second plan drawn: the whole road network, and the races picked out.
//
//   flutter test tool/world_plan/v2/roads_sheet_test.dart --dart-define=OUT=<folder>
//
// Writes world_roads.png and world_tracks.png, prints the check, and writes
// world_roads.json beside this file (every road's line, the races' lengths).
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../geom.dart';
import 'net.dart';
import 'roads.dart' as v2;

const _out = String.fromEnvironment('OUT', defaultValue: '.');
const _strict = bool.fromEnvironment('STRICT', defaultValue: true);

Future<void> _fonts() async {
  for (final (family, file) in const [
    ('Inter', 'Inter-Regular.otf'),
    ('InterBold', 'Inter-Bold.otf'),
  ]) {
    final f = File('/usr/share/fonts/opentype/inter/$file');
    if (!f.existsSync()) continue;
    await (FontLoader(
      family,
    )..addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())))).load();
  }
}

void text(
  ui.Canvas c,
  String t,
  ui.Offset o, {
  double size = 16,
  int color = 0xFF2B2740,
  bool bold = false,
  bool centre = false,
  double width = 600,
  int? halo,
  double spacing = 0,
}) {
  ui.Paragraph build(ui.TextStyle st) {
    final pb =
        ui.ParagraphBuilder(
            ui.ParagraphStyle(
              fontFamily: bold ? 'InterBold' : 'Inter',
              fontSize: size,
              height: 1.2,
              textAlign: centre ? ui.TextAlign.center : ui.TextAlign.left,
            ),
          )
          ..pushStyle(st)
          ..addText(t);
    return pb.build()..layout(ui.ParagraphConstraints(width: width));
  }

  final p = centre ? o - ui.Offset(width / 2, size * 0.6) : o;
  if (halo != null) {
    c.drawParagraph(
      build(
        ui.TextStyle(
          letterSpacing: spacing,
          foreground: ui.Paint()
            ..style = ui.PaintingStyle.stroke
            ..strokeWidth = size * 0.28
            ..strokeJoin = ui.StrokeJoin.round
            ..color = ui.Color(halo),
        ),
      ),
      p,
    );
  }
  c.drawParagraph(
    build(ui.TextStyle(color: ui.Color(color), letterSpacing: spacing)),
    p,
  );
}

ui.Paint stroke(int col, double w, {bool butt = false}) => ui.Paint()
  ..style = ui.PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeJoin = ui.StrokeJoin.round
  ..strokeCap = butt ? ui.StrokeCap.butt : ui.StrokeCap.round
  ..color = ui.Color(col);

ui.Path dashed(ui.Path src, double on, double off) {
  final out = ui.Path();
  for (final m in src.computeMetrics()) {
    for (var d = 0.0; d < m.length; d += on + off) {
      out.addPath(m.extractPath(d, math.min(m.length, d + on)), ui.Offset.zero);
    }
  }
  return out;
}

/// Draws the land and the water in a frame [k] pixels a metre.
void land(
  ui.Canvas c,
  ui.Offset o,
  double k, {
  bool names = true,
  bool pale = false,
}) {
  ui.Offset at(double x, double z) =>
      o + ui.Offset((x + 960) * k, (z + 864) * k);
  final frame = ui.Rect.fromLTWH(o.dx, o.dy, 1920 * k, 1728 * k);
  c.save();
  c.clipRect(frame);
  c.drawRect(
    frame,
    ui.Paint()..color = ui.Color(pale ? 0xFFF6F3E6 : 0xFFF1ECD6),
  );
  if (!pale) {
    for (final d in v2.districtNames) {
      c.drawCircle(
        at(d[1] as double, d[2] as double),
        (d[0] == 'ISLAND' ? 120 : 330) * k,
        ui.Paint()
          ..color = ui.Color(d[3] as int)
          ..maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, 90 * k),
      );
    }
  }
  final water = ui.Paint()..color = ui.Color(pale ? 0xFFD3ECF3 : 0xFF8FD3E8);
  final sea = ui.Path()..moveTo(o.dx, o.dy + 1728 * k);
  for (final p in v2.coast) {
    final q = at(p[0], p[1]);
    sea.lineTo(q.dx, q.dy);
  }
  sea
    ..lineTo(o.dx + 1920 * k, o.dy + 1728 * k)
    ..close();
  c.drawPath(sea, water);
  for (final r in v2.rivers) {
    final p = ui.Path();
    for (final (i, q) in r.indexed) {
      final a = at(q[0], q[1]);
      i == 0 ? p.moveTo(a.dx, a.dy) : p.lineTo(a.dx, a.dy);
    }
    c.drawPath(p, stroke(water.color.toARGB32(), 44 * k));
  }
  c.drawOval(
    ui.Rect.fromCenter(
      center: at(v2.lake[0], v2.lake[1]),
      width: v2.lake[2] * 2 * k,
      height: v2.lake[3] * 2 * k,
    ),
    water,
  );
  c.drawOval(
    ui.Rect.fromCenter(
      center: at(v2.island[0], v2.island[1]),
      width: v2.island[2] * 2 * k,
      height: v2.island[3] * 2 * k,
    ),
    ui.Paint()..color = ui.Color(pale ? 0xFFF6F3E6 : 0xFFF6EBC0),
  );
  c.restore();
}

ui.Path pathOf(List<Pt> pts, ui.Offset o, double k) {
  final p = ui.Path();
  for (final (i, q) in pts.indexed) {
    final a = o + ui.Offset((q.x + 960) * k, (q.z + 864) * k);
    i == 0 ? p.moveTo(a.dx, a.dy) : p.lineTo(a.dx, a.dy);
  }
  return p;
}

const widths = {
  'highway': 10.0,
  'avenue': 6.5,
  'street': 4.2,
  'link': 4.2,
  'pass': 5.0,
};
const fills = {
  'highway': 0xFFFFC53D,
  'avenue': 0xFFFFFFFF,
  'street': 0xFFFFFFFF,
  'link': 0xFFFFE19A,
  'pass': 0xFFFF7A66,
};

void network(ui.Canvas c, Net net, ui.Offset o, double k, {bool grey = false}) {
  final order = ['shortcut', 'street', 'link', 'pass', 'avenue', 'highway'];
  for (final pass in [0, 1]) {
    for (final kind in order) {
      for (final l in net.lines.values.where((l) => l.kind == kind)) {
        final p = pathOf(l.pts, o, k);
        if (l.shortcut) {
          if (pass == 1) {
            c.drawPath(
              dashed(p, 9 * k, 6 * k),
              stroke(
                grey ? 0xFFD9B4B0 : 0xFFE0261B,
                grey ? 2.4 * k : 3.4 * k,
                butt: true,
              ),
            );
          }
          continue;
        }
        final w = widths[kind]! * k;
        if (grey) {
          if (pass == 0) c.drawPath(p, stroke(0xFFB9B5C4, w * 0.75));
          continue;
        }
        if (pass == 0) {
          c.drawPath(p, stroke(0xFF3A3550, w + 4.5 * k));
        } else {
          c.drawPath(p, stroke(fills[kind]!, w));
        }
      }
    }
  }
  if (grey) return;
  // Bridges and tunnels on top.
  for (final l in net.lines.values) {
    for (final sp in l.spans) {
      final part = [
        for (final p in l.pts)
          if (p.s >= sp.$3 && p.s <= sp.$4) p,
      ];
      final p = pathOf(part, o, k);
      final w = widths[l.kind]! * k;
      if (sp.$1 == 'bridge') {
        c.drawPath(p, stroke(0xFF15121F, w + 9 * k, butt: true));
        c.drawPath(p, stroke(fills[l.kind]!, w, butt: true));
      } else {
        c.drawPath(p, stroke(0xFF8A5A2B, w + 4.5 * k, butt: true));
        c.drawPath(
          dashed(p, 10 * k, 7 * k),
          stroke(0xFFF1DDBE, w * 0.7, butt: true),
        );
      }
    }
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('the roads', () async {
    await _fonts();
    final net = Net();
    // ignore: avoid_print
    print(net.notes.join('\n'));
    var paved = 0.0, cuts = 0.0;
    final byKind = <String, double>{};
    for (final l in net.lines.values) {
      byKind[l.kind] = (byKind[l.kind] ?? 0) + l.length;
      l.shortcut ? cuts += l.length : paved += l.length;
    }
    final raceOut = <Map<String, Object>>[];
    for (final r in v2.races) {
      try {
        final (len, t) = net.raced(r);
        raceOut.add({...r, 'length': len.round(), 'seconds': t.round()});
      } on StateError catch (e) {
        net.problems.add('${r['name']}: ${e.message}');
      }
    }
    // ignore: avoid_print
    print(
      'ROAD ${paved.round()} m, shortcuts ${cuts.round()} m: $byKind\n'
      '${raceOut.map((r) => '${r['name']}: ${r['length']} m, ${r['seconds']} s').join('\n')}\n'
      'PROBLEMS: ${net.problems.isEmpty ? 'none' : ''}\n${net.problems.map((p) => '  $p').join('\n')}',
    );
    if (_strict) expect(net.problems, isEmpty);

    Directory(_out).createSync(recursive: true);
    Future<void> save(
      ui.PictureRecorder rec,
      double w,
      double h,
      String name,
    ) async {
      final img = await rec.endRecording().toImage(w.round(), h.round());
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      File('$_out/$name').writeAsBytesSync(png!.buffer.asUint8List());
    }

    // 1. The whole network.
    {
      const m = 30.0, head = 96.0, foot = 150.0;
      const w = 1920 + m * 2, h = head + 1728 + foot;
      final rec = ui.PictureRecorder();
      final c = ui.Canvas(rec);
      c.drawRect(
        const ui.Rect.fromLTWH(0, 0, w, h),
        ui.Paint()..color = const ui.Color(0xFFFBF4E6),
      );
      const o = ui.Offset(m, head);
      land(c, o, 1);
      c.save();
      c.clipRect(const ui.Rect.fromLTWH(m, head, 1920, 1728));
      network(c, net, o, 1);
      ui.Offset at(double x, double z) => o + ui.Offset(x + 960, z + 864);
      for (final d in v2.districtNames) {
        text(
          c,
          d[0] as String,
          at(d[1] as double, d[2] as double),
          size: 30,
          bold: true,
          centre: true,
          spacing: 5,
          color: 0xFF2B2740,
          halo: 0xCCFFFFFF,
        );
      }
      for (final (label, x, z) in const [
        ('HIGHWAY', -430.0, -52.0),
        ('hill tunnel', 60.0, -122.0),
        ('bay bridge', -265.0, 622.0),
        ('bay tunnel', 270.0, 672.0),
        ('the dam', -10.0, -505.0),
        ('reservoir', 140.0, -562.0),
        ('the bay', 60.0, 500.0),
        ('goes on', -905.0, -232.0),
        ('goes on', 910.0, -95.0),
        ('top', -720.0, -812.0),
        ('top', 850.0, -845.0),
      ]) {
        text(
          c,
          label,
          at(x, z),
          size: 17,
          centre: true,
          width: 200,
          halo: 0xDDFFFFFF,
          bold: label == 'HIGHWAY',
        );
      }
      c.restore();
      c.drawRect(
        const ui.Rect.fromLTWH(m, head, 1920, 1728),
        stroke(0xFF2B2740, 3),
      );
      text(
        c,
        'THE ROADS, second plan',
        const ui.Offset(m, 16),
        size: 40,
        bold: true,
        spacing: 2,
        width: 1900,
      );
      text(
        c,
        '1.92 x 1.73 km. ${(paved / 1000).toStringAsFixed(1)} km of road, ${(cuts / 1000).toStringAsFixed(1)} km of shortcuts. '
        'Every road is part of a race. North is up.',
        const ui.Offset(m + 2, 64),
        size: 20,
        width: 1900,
      );
      var kx = m + 6.0;
      const ky = head + 1728 + 26.0;
      for (final (label, kind) in const [
        ('Highway', 'highway'),
        ('Avenue (wide, fast)', 'avenue'),
        ('Street (tight)', 'street'),
        ('Mountain run', 'pass'),
        ('To the highway', 'link'),
      ]) {
        final p = ui.Path()
          ..moveTo(kx, ky + 12)
          ..lineTo(kx + 60, ky + 12);
        c.drawPath(p, stroke(0xFF3A3550, widths[kind]! * 1.6 + 6));
        c.drawPath(p, stroke(fills[kind]!, widths[kind]! * 1.6));
        text(c, label, ui.Offset(kx + 74, ky), size: 20);
        kx += 74 + label.length * 11.5 + 40;
      }
      kx = m + 6;
      const ky2 = ky + 52;
      final p = ui.Path()
        ..moveTo(kx, ky2 + 12)
        ..lineTo(kx + 60, ky2 + 12);
      c.drawPath(dashed(p, 12, 8), stroke(0xFFE0261B, 5, butt: true));
      text(c, 'Shortcut', ui.Offset(kx + 74, ky2), size: 20);
      final q = p.shift(const ui.Offset(220, 0));
      c.drawPath(q, stroke(0xFF15121F, 22, butt: true));
      c.drawPath(q, stroke(0xFFFFFFFF, 10, butt: true));
      text(c, 'Bridge', ui.Offset(kx + 294, ky2), size: 20);
      final t = p.shift(const ui.Offset(420, 0));
      c.drawPath(t, stroke(0xFF8A5A2B, 16, butt: true));
      c.drawPath(dashed(t, 10, 7), stroke(0xFFF1DDBE, 7, butt: true));
      text(c, 'Tunnel', ui.Offset(kx + 494, ky2), size: 20);
      for (var i = 0; i < 4; i++) {
        c.drawRect(
          ui.Rect.fromLTWH(m + 1420 + i * 100.0, ky2 + 6, 100, 12),
          ui.Paint()..color = ui.Color(i.isEven ? 0xFF2B2740 : 0xFFFFFFFF),
        );
      }
      c.drawRect(
        const ui.Rect.fromLTWH(m + 1420, ky2 + 6, 400, 12),
        stroke(0xFF2B2740, 1.5),
      );
      text(c, '0', const ui.Offset(m + 1414, ky2 + 22), size: 18);
      text(c, '400 m', const ui.Offset(m + 1790, ky2 + 22), size: 18);
      await save(rec, w, h, 'world_roads.png');
    }

    // 2. The races, one a panel.
    {
      const k = 1 / 3,
          pw = 640.0,
          ph = 576.0,
          cap = 74.0,
          gap = 16.0,
          head = 92.0;
      const cols = 3;
      final n = raceOut.length + 1;
      final rows = (n / cols).ceil();
      const w = cols * pw + (cols + 1) * gap;
      final h = head + rows * (ph + cap + gap) + gap;
      final rec = ui.PictureRecorder();
      final c = ui.Canvas(rec);
      c.drawRect(
        ui.Rect.fromLTWH(0, 0, w, h),
        ui.Paint()..color = const ui.Color(0xFFFBF4E6),
      );
      text(
        c,
        'THE RACES on the same roads',
        const ui.Offset(gap, 14),
        size: 38,
        bold: true,
        spacing: 2,
        width: 1900,
      );
      text(
        c,
        'Each is driven both ways. Times: a 155 km/h car on the grip the bends allow. The dot is the start.',
        const ui.Offset(gap + 2, 60),
        size: 19,
        width: 1900,
      );
      for (var i = 0; i < n; i++) {
        final o = ui.Offset(
          gap + (i % cols) * (pw + gap),
          head + (i ~/ cols) * (ph + cap + gap) + cap,
        );
        land(c, o, k, pale: true);
        c.save();
        c.clipRect(ui.Rect.fromLTWH(o.dx, o.dy, pw, ph));
        network(c, net, o, k, grey: true);
        final shown = i < raceOut.length ? [raceOut[i]] : raceOut;
        for (final r in shown) {
          final line = net.race(r);
          final p = pathOf(line, o, k);
          if (shown.length == 1) c.drawPath(p, stroke(0xFF2B2740, 9));
          c.drawPath(
            p,
            stroke(r['colour']! as int, shown.length == 1 ? 6 : 3.2),
          );
          if (shown.length == 1) {
            final s =
                o +
                ui.Offset((line.first.x + 960) * k, (line.first.z + 864) * k);
            c.drawCircle(s, 9, ui.Paint()..color = const ui.Color(0xFFFFFFFF));
            c.drawCircle(s, 9, stroke(0xFF2B2740, 3.5));
          }
        }
        c.restore();
        c.drawRect(ui.Rect.fromLTWH(o.dx, o.dy, pw, ph), stroke(0xFF2B2740, 2));
        if (i < raceOut.length) {
          final r = raceOut[i];
          c.drawRRect(
            ui.RRect.fromRectAndRadius(
              ui.Rect.fromLTWH(o.dx, o.dy - cap + 10, 16, 52),
              const ui.Radius.circular(4),
            ),
            ui.Paint()..color = ui.Color(r['colour']! as int),
          );
          text(
            c,
            '${i + 1}. ${r['name']}',
            o + const ui.Offset(26, -cap + 6),
            size: 28,
            bold: true,
          );
          final sec = r['seconds']! as int;
          text(
            c,
            '${((r['length']! as int) / 1000).toStringAsFixed(2)} km   ${sec ~/ 60}:${(sec % 60).toString().padLeft(2, '0')}   ${r['kind']}, ${r['feel']}',
            o + const ui.Offset(26, -cap + 40),
            size: 20,
          );
        } else {
          text(
            c,
            'All of them together',
            o + const ui.Offset(4, -cap + 6),
            size: 28,
            bold: true,
          );
          text(
            c,
            'where the colours pile up, races share the road',
            o + const ui.Offset(4, -cap + 40),
            size: 20,
          );
        }
      }
      await save(rec, w, h, 'world_tracks.png');
    }

    double r2(double v) => (v * 100).round() / 100;
    File(
      '${Directory.current.path}/tool/world_plan/v2/world_roads.json',
    ).writeAsStringSync(
      '${const JsonEncoder.withIndent(' ').convert({
        'kind': 'worldRoads',
        'version': 2,
        'units': 'metres; the middle at 0,0; +Y up; X east, Z south',
        'size': v2.size,
        'junctions': v2.nodes,
        'roads': [
          for (final l in net.lines.values) {
              'id': l.id,
              'kind': l.kind,
              'district': l.district,
              'length': l.length.round(),
              'junctions': {for (final e in l.at.entries) e.key: r2(e.value)},
              'spans': [
                for (final s in l.spans) {'kind': s.$1, 'name': s.$2, 'from': r2(s.$3), 'to': r2(s.$4)},
              ],
              // Every 6 m: [x, z, y].
              'line': [
                for (var i = 0; i < l.pts.length; i += 2) [r2(l.pts[i].x), r2(l.pts[i].z), r2(l.pts[i].y)],
                [r2(l.pts.last.x), r2(l.pts.last.z), r2(l.pts.last.y)],
              ],
            },
        ],
        'races': raceOut,
        'lengths': {for (final e in byKind.entries) e.key: e.value.round()},
      })}\n',
    );
  });
}
