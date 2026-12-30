// The third plan drawn: the network at its true widths, and each race
// zoomed in on.
//
//   flutter test tool/world_plan/v3/roads_sheet_test.dart --dart-define=OUT=<folder>
//
// Writes world_roads.png and world_tracks.png, prints the check, and writes
// world_roads.json beside this file.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../geom.dart' show Pt;
import '../v2/roads_sheet_test.dart' show dashed, stroke, text;
import 'roads.dart' as v3;
import 'track.dart';

const _out = String.fromEnvironment('OUT', defaultValue: '.');
const _strict = bool.fromEnvironment('STRICT', defaultValue: true);

/// World metres to the picture: [o] is where the world's north-west corner
/// lands, [k] pixels a metre.
class View {
  const View(this.o, this.k);
  final ui.Offset o;
  final double k;
  ui.Offset at(double x, double z) =>
      o + ui.Offset((x + 960) * k, (z + 864) * k);
}

void land(ui.Canvas c, View v, {bool pale = false}) {
  final frame = ui.Rect.fromLTWH(v.o.dx, v.o.dy, 1920 * v.k, 1728 * v.k);
  c.save();
  c.clipRect(frame);
  c.drawRect(
    frame,
    ui.Paint()..color = ui.Color(pale ? 0xFFF6F3E6 : 0xFFF1ECD6),
  );
  if (!pale) {
    for (final d in v3.districtNames) {
      c.drawCircle(
        v.at(d[1] as double, d[2] as double),
        (d[0] == 'ISLAND' ? 130 : 330) * v.k,
        ui.Paint()
          ..color = ui.Color(d[3] as int)
          ..maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, 90 * v.k),
      );
    }
  }
  final water = ui.Paint()..color = ui.Color(pale ? 0xFFD3ECF3 : 0xFF8FD3E8);
  final sea = ui.Path()..moveTo(v.o.dx, v.o.dy + 1728 * v.k);
  for (final p in v3.coast) {
    final q = v.at(p[0], p[1]);
    sea.lineTo(q.dx, q.dy);
  }
  sea
    ..lineTo(v.o.dx + 1920 * v.k, v.o.dy + 1728 * v.k)
    ..close();
  c.drawPath(sea, water);
  for (final r in v3.rivers) {
    final p = ui.Path();
    for (final (i, q) in r.indexed) {
      final a = v.at(q[0], q[1]);
      i == 0 ? p.moveTo(a.dx, a.dy) : p.lineTo(a.dx, a.dy);
    }
    c.drawPath(p, stroke(water.color.toARGB32(), 44 * v.k));
  }
  c.drawOval(
    ui.Rect.fromCenter(
      center: v.at(v3.lake[0], v3.lake[1]),
      width: v3.lake[2] * 2 * v.k,
      height: v3.lake[3] * 2 * v.k,
    ),
    water,
  );
  c.drawOval(
    ui.Rect.fromCenter(
      center: v.at(v3.island[0], v3.island[1]),
      width: v3.island[2] * 2 * v.k,
      height: v3.island[3] * 2 * v.k,
    ),
    ui.Paint()..color = ui.Color(pale ? 0xFFF6F3E6 : 0xFFF6EBC0),
  );
  c.restore();
}

ui.Path pathOf(Iterable<Pt> pts, View v) {
  final p = ui.Path();
  var first = true;
  for (final q in pts) {
    final a = v.at(q.x, q.z);
    first ? p.moveTo(a.dx, a.dy) : p.lineTo(a.dx, a.dy);
    first = false;
  }
  return p;
}

const fills = {
  'highway': 0xFFFFC53D,
  'avenue': 0xFFFFFFFF,
  'street': 0xFFEDE8F7,
  'link': 0xFFFFE19A,
  'pass': 0xFFFF8A76,
};

/// The roads at their true widths. [grey]: as a quiet background.
void network(
  ui.Canvas c,
  Net net,
  View v, {
  bool grey = false,
  double fat = 1,
}) {
  for (final pass in [0, 1]) {
    for (final kind in ['link', 'street', 'pass', 'avenue', 'highway']) {
      for (final l in net.lines.values.where((l) => l.kind == kind)) {
        final p = pathOf(l.pts, v);
        final w = v3.widths[kind]! * v.k * fat;
        if (grey) {
          if (pass == 0) c.drawPath(p, stroke(0xFFC4C0CE, w));
        } else if (pass == 0) {
          c.drawPath(p, stroke(0xFF3A3550, w + 3 * v.k * fat));
        } else {
          c.drawPath(p, stroke(fills[kind]!, w));
          if (kind == 'highway') {
            c.drawPath(p, stroke(0xFF3A3550, 2 * v.k * fat));
          }
        }
      }
    }
  }
  if (grey) return;
  for (final l in net.lines.values) {
    final w = v3.widths[l.kind]! * v.k * fat;
    for (final sp in l.spans) {
      final p = pathOf(l.pts.where((p) => p.s >= sp.$2 && p.s <= sp.$3), v);
      if (sp.$1 == 'bridge') {
        c.drawPath(p, stroke(0xFF15121F, w + 9 * v.k * fat, butt: true));
        c.drawPath(p, stroke(fills[l.kind]!, w, butt: true));
      } else {
        c.drawPath(p, stroke(0xFF8A5A2B, w + 3 * v.k * fat, butt: true));
        c.drawPath(
          dashed(p, 12 * v.k, 8 * v.k),
          stroke(0xFFF1DDBE, w * 0.7, butt: true),
        );
      }
    }
  }
}

void marks(ui.Canvas c, Net net, View v, double size) {
  for (final l in net.lines.values) {
    for (final m in l.marks) {
      final o = v.at(m.x, m.z);
      final col = switch (m.kind) {
        'bank' => 0xFF7A3FF2,
        'crest' => 0xFF1E8E5A,
        _ => 0xFFFF7A00,
      };
      c.drawCircle(o, size, ui.Paint()..color = ui.Color(col));
      c.drawCircle(o, size, stroke(0xFFFFFFFF, size * 0.22));
      text(
        c,
        switch (m.kind) {
          'bank' => 'B',
          'crest' => 'C',
          _ => 'J',
        },
        o,
        size: size * 1.25,
        bold: true,
        color: 0xFFFFFFFF,
        centre: true,
        width: size * 4,
      );
    }
  }
}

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

String clock(int s) => '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('the roads', () async {
    await _fonts();
    final net = Net();
    var paved = 0.0;
    final byKind = <String, double>{};
    for (final l in net.lines.values) {
      byKind[l.kind] = (byKind[l.kind] ?? 0) + l.length;
      paved += l.length;
    }
    final raceOut = <Map<String, Object>>[];
    for (final r in v3.races) {
      try {
        final (len, t, back) = net.raced(r);
        raceOut.add({
          ...r,
          'length': len.round(),
          'seconds': t.round(),
          'secondsBack': back.round(),
        });
      } on StateError catch (e) {
        net.problems.add('${r['name']}: ${e.message}');
      }
    }
    // ignore: avoid_print
    print(
      '${net.notes.join('\n')}\nROAD ${paved.round()} m: ${byKind.map((k, v) => MapEntry(k, v.round()))}\n'
      '${raceOut.map((r) => '${r['n']} ${r['name']}: ${r['length']} m, ${r['seconds']} s / ${r['secondsBack']} s').join('\n')}\n'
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

    // 1. The whole network, roads at their true width.
    {
      const m = 30.0, head = 96.0, foot = 150.0;
      const w = 1920 + m * 2, h = head + 1728 + foot;
      final rec = ui.PictureRecorder();
      final c = ui.Canvas(rec);
      c.drawRect(
        const ui.Rect.fromLTWH(0, 0, w, h),
        ui.Paint()..color = const ui.Color(0xFFFBF4E6),
      );
      const v = View(ui.Offset(m, head), 1);
      land(c, v);
      c.save();
      c.clipRect(const ui.Rect.fromLTWH(m, head, 1920, 1728));
      network(c, net, v);
      marks(c, net, v, 9);
      for (final d in v3.districtNames) {
        text(
          c,
          d[0] as String,
          v.at(d[1] as double, d[2] as double),
          size: 30,
          bold: true,
          centre: true,
          spacing: 5,
          halo: 0xCCFFFFFF,
        );
      }
      for (final (label, x, z) in const [
        ('HIGHWAY', -430.0, -52.0),
        ('hill tunnel', 60.0, -150.0),
        ('bay bridge', -255.0, 792.0),
        ('bay tunnel', 290.0, 640.0),
        ('the dam', -20.0, -520.0),
        ('goes on', -900.0, -262.0),
        ('goes on', 905.0, -100.0),
        ('top', -735.0, -850.0),
        ('top', 745.0, -850.0),
      ]) {
        text(
          c,
          label,
          v.at(x, z),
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
        'THE ROADS, third plan',
        const ui.Offset(m, 16),
        size: 40,
        bold: true,
        spacing: 2,
        width: 1900,
      );
      text(
        c,
        '1.92 x 1.73 km, ${(paved / 1000).toStringAsFixed(1)} km of road, drawn at its true width. '
        'Straights, hairpins and bends set out as race track; every junction is a fork. North is up.',
        const ui.Offset(m + 2, 64),
        size: 20,
        width: 1900,
      );
      var kx = m + 6.0;
      const ky = head + 1728 + 22.0;
      for (final (label, kind) in const [
        ('Highway 22 m', 'highway'),
        ('Avenue 14 m', 'avenue'),
        ('Street 11 m', 'street'),
        ('Pass 9 m', 'pass'),
        ('Slip road 8 m', 'link'),
      ]) {
        final p = ui.Path()
          ..moveTo(kx, ky + 12)
          ..lineTo(kx + 60, ky + 12);
        c.drawPath(p, stroke(0xFF3A3550, v3.widths[kind]! + 3));
        c.drawPath(p, stroke(fills[kind]!, v3.widths[kind]!));
        text(c, label, ui.Offset(kx + 76, ky), size: 20);
        kx += 76 + label.length * 11.5 + 44;
      }
      kx = m + 6;
      const ky2 = ky + 56;
      for (final (letter, col, label) in const [
        ('B', 0xFF7A3FF2, 'Banked bend'),
        ('C', 0xFF1E8E5A, 'Crest'),
        ('J', 0xFFFF7A00, 'Jump'),
      ]) {
        c.drawCircle(
          ui.Offset(kx + 12, ky2 + 12),
          12,
          ui.Paint()..color = ui.Color(col),
        );
        text(
          c,
          letter,
          ui.Offset(kx + 12, ky2 + 12),
          size: 15,
          bold: true,
          color: 0xFFFFFFFF,
          centre: true,
          width: 40,
        );
        text(c, label, ui.Offset(kx + 32, ky2), size: 20);
        kx += 60 + label.length * 11.5;
      }
      final q = ui.Path()
        ..moveTo(kx + 20, ky2 + 12)
        ..lineTo(kx + 80, ky2 + 12);
      c.drawPath(q, stroke(0xFF15121F, 22, butt: true));
      c.drawPath(q, stroke(0xFFFFFFFF, 12, butt: true));
      text(c, 'Bridge', ui.Offset(kx + 94, ky2), size: 20);
      final t = q.shift(const ui.Offset(200, 0));
      c.drawPath(t, stroke(0xFF8A5A2B, 17, butt: true));
      c.drawPath(dashed(t, 12, 8), stroke(0xFFF1DDBE, 9, butt: true));
      text(c, 'Tunnel', ui.Offset(kx + 294, ky2), size: 20);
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

    // 2. The races, each zoomed in on.
    {
      const pw = 640.0, ph = 520.0, cap = 66.0, note = 96.0, gap = 16.0;
      const head = 92.0;
      const cols = 3;
      final n = raceOut.length + 1;
      final rows = (n / cols).ceil();
      const w = cols * pw + (cols + 1) * gap;
      final h = head + rows * (ph + cap + note + gap) + gap;
      final rec = ui.PictureRecorder();
      final c = ui.Canvas(rec);
      c.drawRect(
        ui.Rect.fromLTWH(0, 0, w, h),
        ui.Paint()..color = const ui.Color(0xFFFBF4E6),
      );
      text(
        c,
        'THE RACES, third plan',
        const ui.Offset(gap, 14),
        size: 38,
        bold: true,
        spacing: 2,
        width: 1900,
      );
      text(
        c,
        'Each panel is zoomed in on its race; the small map shows where it is. Roads at true width. Times are for both ways round '
        '(a 155 km/h car on the grip the bends allow). B banked, C crest, J jump.',
        const ui.Offset(gap + 2, 58),
        size: 17,
        width: 1930,
      );
      for (var i = 0; i < n; i++) {
        final o = ui.Offset(
          gap + (i % cols) * (pw + gap),
          head + (i ~/ cols) * (ph + cap + note + gap) + cap,
        );
        final panel = ui.Rect.fromLTWH(o.dx, o.dy, pw, ph);
        final all = i >= raceOut.length;
        final shown = all ? raceOut : [raceOut[i]];
        final line = all ? <Pt>[] : net.race(shown.first);
        View v;
        if (all) {
          v = View(o + const ui.Offset(31, 0), ph / 1728);
        } else {
          var x0 = 1e9, x1 = -1e9, z0 = 1e9, z1 = -1e9;
          for (final p in line) {
            x0 = math.min(x0, p.x);
            x1 = math.max(x1, p.x);
            z0 = math.min(z0, p.z);
            z1 = math.max(z1, p.z);
          }
          final k = math.min(
            1.7,
            math.min((pw - 70) / (x1 - x0 + 1), (ph - 70) / (z1 - z0 + 1)),
          );
          v = View(
            o +
                ui.Offset(
                  pw / 2 - ((x0 + x1) / 2 + 960) * k,
                  ph / 2 - ((z0 + z1) / 2 + 864) * k,
                ),
            k,
          );
        }
        c.save();
        c.clipRect(panel);
        c.drawRect(panel, ui.Paint()..color = const ui.Color(0xFFF6F3E6));
        land(c, v, pale: true);
        network(c, net, v, grey: true);
        for (final r in shown) {
          final p = pathOf(all ? net.race(r) : line, v);
          final wd = all ? 3.2 : math.max(5.0, 11 * v.k);
          if (!all) c.drawPath(p, stroke(0xFF2B2740, wd + 3.5));
          c.drawPath(p, stroke(r['colour']! as int, wd));
        }
        if (!all) {
          marks(c, net, v, math.max(7, 9 * v.k));
          final s = v.at(line.first.x, line.first.z);
          c.drawCircle(s, 10, ui.Paint()..color = const ui.Color(0xFFFFFFFF));
          c.drawCircle(s, 10, stroke(0xFF2B2740, 4));
          // Where it is on the whole map.
          const iw = 150.0, ik = iw / 1920;
          final inset = ui.Rect.fromLTWH(
            panel.right - iw - 8,
            panel.top + 8,
            iw,
            1728 * ik,
          );
          final iv = View(inset.topLeft, ik);
          c.drawRect(
            inset.inflate(3),
            ui.Paint()..color = const ui.Color(0xFFFFFFFF),
          );
          land(c, iv, pale: true);
          network(c, net, iv, grey: true, fat: 1.6);
          c.drawPath(
            pathOf(line, iv),
            stroke(shown.first['colour']! as int, 3.2),
          );
          c.drawRect(inset, stroke(0xFF2B2740, 1.5));
        }
        c.restore();
        c.drawRect(panel, stroke(0xFF2B2740, 2));
        if (!all) {
          final r = shown.first;
          c.drawRRect(
            ui.RRect.fromRectAndRadius(
              ui.Rect.fromLTWH(o.dx, o.dy - cap + 8, 16, 50),
              const ui.Radius.circular(4),
            ),
            ui.Paint()..color = ui.Color(r['colour']! as int),
          );
          text(
            c,
            '${r['n']}. ${r['name']}',
            o + const ui.Offset(26, -cap + 4),
            size: 28,
            bold: true,
          );
          text(
            c,
            '${((r['length']! as int) / 1000).toStringAsFixed(2)} km   ${clock(r['seconds']! as int)} one way, '
            '${clock(r['secondsBack']! as int)} the other   ${r['kind']}',
            o + const ui.Offset(26, -cap + 38),
            size: 19,
            width: 620,
          );
          text(
            c,
            r['corners']! as String,
            o + ui.Offset(2, ph + 8),
            size: 18,
            width: pw - 4,
          );
        } else {
          text(
            c,
            'All of them together',
            o + const ui.Offset(4, -cap + 4),
            size: 28,
            bold: true,
          );
          text(
            c,
            'where the colours pile up, races share the road',
            o + const ui.Offset(4, -cap + 38),
            size: 19,
            width: 620,
          );
        }
      }
      await save(rec, w, h, 'world_tracks.png');
    }

    double r2(double x) => (x * 100).round() / 100;
    File(
      '${Directory.current.path}/tool/world_plan/v3/world_roads.json',
    ).writeAsStringSync(
      '${const JsonEncoder.withIndent(' ').convert({
        'kind': 'worldRoads',
        'version': 3,
        'units': 'metres; the middle at 0,0; +Y up; X east, Z south',
        'size': v3.size,
        'widths': v3.widths,
        'gates': v3.gates,
        'roads': [
          for (final (i, l) in net.lines.values.indexed) {
              'id': l.id,
              'kind': l.kind,
              'length': l.length.round(),
              'from': v3.roads[i]['from'],
              'sequence': v3.roads[i]['seq'],
              'gates': {for (final g in l.gates) g.$1: r2(g.$2)},
              'spans': [
                for (final s in l.spans) {'kind': s.$1, 'from': r2(s.$2), 'to': r2(s.$3)},
              ],
              'marks': [
                for (final m in l.marks) {
                    'kind': m.kind,
                    'at': [r2(m.x), r2(m.z)],
                  },
              ],
              // Every 6 m: [x, z, y].
              'line': [
                for (var k = 0; k < l.pts.length; k += 2) [r2(l.pts[k].x), r2(l.pts[k].z), r2(l.pts[k].y)],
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
