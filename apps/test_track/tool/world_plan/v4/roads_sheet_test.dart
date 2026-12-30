// The fourth plan drawn: the network at its true widths, and each race
// zoomed in on.
//
//   flutter test tool/world_plan/v4/roads_sheet_test.dart --dart-define=OUT=<folder>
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
const mapH = 864 - v3.north;
const mapW = 960 - v3.west;
const _strict = bool.fromEnvironment('STRICT', defaultValue: true);

/// World metres to the picture: [o] is where the world's north-west corner
/// lands, [k] pixels a metre.
class View {
  const View(this.o, this.k);
  final ui.Offset o;
  final double k;
  ui.Offset at(double x, double z) =>
      o + ui.Offset((x - v3.west) * k, (z - v3.north) * k);
}

void land(ui.Canvas c, View v, {bool pale = false}) {
  final frame = ui.Rect.fromLTWH(v.o.dx, v.o.dy, mapW * v.k, mapH * v.k);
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
  for (final h in v3.hills) {
    c.drawCircle(
      v.at(h[0], h[1]),
      h[2] * v.k,
      ui.Paint()
        ..color = ui.Color(pale ? 0x66D9CFB8 : 0xCCC9BB9A)
        ..maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, 50 * v.k),
    );
  }
  final water = ui.Paint()..color = ui.Color(pale ? 0xFFD3ECF3 : 0xFF8FD3E8);
  final sea = ui.Path()..moveTo(v.o.dx, v.o.dy + mapH * v.k);
  for (final p in v3.coast) {
    final q = v.at(p[0], p[1]);
    sea.lineTo(q.dx, q.dy);
  }
  sea
    ..lineTo(v.o.dx + mapW * v.k, v.o.dy + mapH * v.k)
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

ui.Path polygon(List<List<double>> pts, View v) {
  final p = ui.Path();
  for (final (i, q) in pts.indexed) {
    final a = v.at(q[0], q[1]);
    i == 0 ? p.moveTo(a.dx, a.dy) : p.lineTo(a.dx, a.dy);
  }
  return p..close();
}

/// The ground between the roads: steep faces hatched, rock and built-up
/// blocks solid, the derby bowl; all the rest is open to drive.
void ground(ui.Canvas c, Net net, View v) {
  final steep = ui.Path();
  for (final h in v3.hills) {
    steep.addOval(
      ui.Rect.fromCircle(center: v.at(h[0], h[1]), radius: h[2] * 0.82 * v.k),
    );
  }
  c.save();
  c.clipPath(steep);
  final hatch = stroke(0x59935F2A, 1.6 * v.k);
  for (var d = -mapH; d < mapW; d += 15) {
    c.drawLine(
      v.at(v3.west + d, v3.north),
      v.at(v3.west + d + mapH, 864),
      hatch,
    );
  }
  c.restore();
  for (final r in v3.rocks) {
    final p = polygon(r, v);
    c.drawPath(p, ui.Paint()..color = const ui.Color(0xFF857B6E));
    c.drawPath(p, stroke(0xFF4A4038, 2 * v.k));
  }
  final sea = ui.Path()..moveTo(v.o.dx, v.o.dy + mapH * v.k);
  for (final p in v3.coast) {
    final q = v.at(p[0], p[1]);
    sea.lineTo(q.dx, q.dy);
  }
  sea
    ..lineTo(v.o.dx + mapW * v.k, v.o.dy + mapH * v.k)
    ..close();
  final near = <(double, double, double)>[
    for (final l in net.lines.values)
      for (var i = 0; i < l.pts.length; i += 2)
        (l.pts[i].x, l.pts[i].z, v3.widths[l.kind]! / 2 + 19),
    for (final cut in net.cuts)
      for (final p in cut.$3) (p.x, p.z, 17.0),
    for (final r in v3.rivers)
      for (var i = 0; i < r.length - 1; i++)
        for (var u = 0.0; u < 1; u += 0.04)
          (
            r[i][0] + (r[i + 1][0] - r[i][0]) * u,
            r[i][1] + (r[i + 1][1] - r[i][1]) * u,
            40.0,
          ),
  ];
  for (final b in v3.built) {
    final a = b[5] * math.pi / 180;
    final paint = ui.Paint()..color = ui.Color(b[4] as int);
    for (var gx = -b[2].toDouble(); gx <= b[2]; gx += 29) {
      for (var gz = -b[3].toDouble(); gz <= b[3]; gz += 29) {
        if (gx * gx / (b[2] * b[2]) + gz * gz / (b[3] * b[3]) > 1) continue;
        final x = b[0] + gx * math.cos(a) - gz * math.sin(a),
            z = b[1] + gx * math.sin(a) + gz * math.cos(a);
        final o = v.at(x, z);
        if (sea.contains(o)) continue;
        var free = true;
        for (final n in near) {
          final dx = n.$1 - x, dz = n.$2 - z;
          if (dx * dx + dz * dz < n.$3 * n.$3) {
            free = false;
            break;
          }
        }
        if (!free) continue;
        c.save();
        c.translate(o.dx, o.dy);
        c.rotate(a);
        final r = ui.RRect.fromRectAndRadius(
          ui.Rect.fromCenter(
            center: ui.Offset.zero,
            width: 23 * v.k,
            height: 23 * v.k,
          ),
          ui.Radius.circular(4 * v.k),
        );
        c.drawRRect(r, paint);
        c.drawRRect(r, stroke(0x55000000, 1 * v.k));
        c.restore();
      }
    }
  }
  for (final r in v3.races) {
    final a = r['arena'] as List<double>?;
    if (a == null) continue;
    final o = ui.Rect.fromCenter(
      center: v.at(a[0], a[1]),
      width: a[2] * 2 * v.k,
      height: a[3] * 2 * v.k,
    );
    c.drawOval(o, ui.Paint()..color = const ui.Color(0xFFCFA772));
    c.drawPath(
      dashed(ui.Path()..addOval(o), 12 * v.k, 7 * v.k),
      stroke(0xFF5A3D1E, 4 * v.k, butt: true),
    );
  }
}

/// Where a car through the rail of a mountain leg lands on a road further
/// down: arrows from the upper road to the lower.
void plunges(ui.Canvas c, Net net, View v) {
  final all = [
    for (final l in net.lines.values)
      if (l.kind != 'sky' && l.kind != 'highway')
        for (var i = 0; i < l.pts.length; i += 3) (l, l.pts[i]),
  ];
  final paint = stroke(0xFFD9480F, 2.6 * v.k);
  for (final l in net.lines.values.where((l) => l.kind == 'pass')) {
    for (var i = 12; i < l.pts.length; i += 27) {
      final p = l.pts[i];
      Pt? best;
      var bd = 1e9;
      for (final (m, q) in all) {
        if (q.y > p.y - 7) continue;
        if (m == l && (q.s - p.s).abs() < 150) continue;
        final dx = q.x - p.x, dz = q.z - p.z;
        final d = math.sqrt(dx * dx + dz * dz);
        if (d < 26 || d > 105 || d >= bd) continue;
        if ((dx * p.hx + dz * p.hz).abs() / d > 0.45) continue;
        bd = d;
        best = q;
      }
      if (best == null) continue;
      final ux = (best.x - p.x) / bd, uz = (best.z - p.z) / bd;
      final a = v.at(p.x + ux * 8, p.z + uz * 8),
          b = v.at(best.x - ux * 8, best.z - uz * 8);
      final n = ui.Offset(-uz, ux) * (5 * v.k),
          back = ui.Offset(ux, uz) * (9 * v.k);
      c.drawLine(a, b, paint);
      c.drawLine(b, b - back + n, paint);
      c.drawLine(b, b - back - n, paint);
    }
  }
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
  'dirt': 0xFFD9A066,
  'highway': 0xFFFFC53D,
  'avenue': 0xFFFFFFFF,
  'street': 0xFFEDE8F7,
  'link': 0xFFFFE19A,
  'pass': 0xFFFF8A76,
  'sky': 0xFF7DF9FF,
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
    for (final kind in const [
      'dirt',
      'link',
      'street',
      'pass',
      'avenue',
      'highway',
      'sky',
    ]) {
      for (final l in net.lines.values.where((l) => l.kind == kind)) {
        final p = pathOf(l.pts, v);
        final w = v3.widths[kind]! * v.k * fat;
        if (grey) {
          if (pass == 0) c.drawPath(p, stroke(0xFFC4C0CE, w));
        } else if (pass == 0) {
          c.drawPath(
            p,
            stroke(
              kind == 'sky' ? 0xFFB5179E : 0xFF3A3550,
              w + (kind == 'sky' ? 5 : 3) * v.k * fat,
            ),
          );
        } else {
          c.drawPath(p, stroke(fills[kind]!, w));
          if (kind == 'highway') {
            c.drawPath(p, stroke(0xFF3A3550, 2 * v.k * fat));
          }
          if (kind == 'sky') {
            c.drawPath(
              dashed(p, 10 * v.k * fat, 10 * v.k * fat),
              stroke(0xFFFFFFFF, 3 * v.k * fat, butt: true),
            );
          }
        }
      }
    }
  }
  for (final cut in net.cuts) {
    c.drawPath(
      dashed(pathOf(cut.$3, v), 9 * v.k * fat, 6 * v.k * fat),
      stroke(
        grey ? 0xFFE0B9B4 : 0xFFE0261B,
        (grey ? 3 : 4.5) * v.k * fat,
        butt: true,
      ),
    );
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
      const m = 30.0, head = 96.0, foot = 262.0;
      const w = mapW + m * 2, h = head + mapH + foot;
      final rec = ui.PictureRecorder();
      final c = ui.Canvas(rec);
      c.drawRect(
        const ui.Rect.fromLTWH(0, 0, w, h),
        ui.Paint()..color = const ui.Color(0xFFFBF4E6),
      );
      const v = View(ui.Offset(m, head), 1);
      land(c, v);
      c.save();
      c.clipRect(const ui.Rect.fromLTWH(m, head, mapW, mapH));
      ground(c, net, v);
      network(c, net, v);
      plunges(c, net, v);
      marks(c, net, v, 9);
      c.drawPath(
        dashed(polygon(v3.firstPiece, v), 22, 12),
        stroke(0xFF0B7285, 6, butt: true),
      );
      text(
        c,
        'FIRST PIECE',
        v.at(60, 452),
        size: 26,
        bold: true,
        centre: true,
        spacing: 4,
        color: 0xFF0B7285,
        halo: 0xEEFFFFFF,
        width: 400,
      );
      for (final j in v3.jobs) {
        final o = v.at(j[0], j[1]);
        final d = ui.Path()
          ..moveTo(o.dx, o.dy - 13)
          ..lineTo(o.dx + 11, o.dy)
          ..lineTo(o.dx, o.dy + 13)
          ..lineTo(o.dx - 11, o.dy)
          ..close();
        c.drawPath(d, ui.Paint()..color = const ui.Color(0xFFFFD43B));
        c.drawPath(d, stroke(0xFF2B2740, 2.5));
      }
      {
        final o = v.at(v3.home[0], v3.home[1]);
        final r = ui.Rect.fromCenter(center: o, width: 34, height: 30);
        c.drawRect(r, ui.Paint()..color = const ui.Color(0xFF0B7285));
        c.drawRect(r, stroke(0xFFFFFFFF, 3));
        text(
          c,
          'H',
          o,
          size: 22,
          bold: true,
          color: 0xFFFFFFFF,
          centre: true,
          width: 40,
        );
      }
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
      for (final l in v3.labels) {
        text(
          c,
          l[0] as String,
          v.at(l[1] as double, l[2] as double),
          size: l[0] == (l[0] as String).toUpperCase() ? 19 : 17,
          centre: true,
          width: 220,
          halo: 0xDDFFFFFF,
          bold: l[0] == (l[0] as String).toUpperCase(),
        );
      }
      c.restore();
      c.drawRect(
        const ui.Rect.fromLTWH(m, head, mapW, mapH),
        stroke(0xFF2B2740, 3),
      );
      text(
        c,
        'THE ROADS, fourth plan',
        const ui.Offset(m, 16),
        size: 40,
        bold: true,
        spacing: 2,
        width: 1900,
      );
      text(
        c,
        '${(mapW / 1000).toStringAsFixed(2)} x ${(mapH / 1000).toStringAsFixed(2)} km, ${(paved / 1000).toStringAsFixed(1)} km of road at its true width, ${net.cuts.length} shortcuts in red. '
        'A city with mountains round it, the sea side open. You can drive off the road almost anywhere: only rock and built-up blocks stop you. North is up.',
        const ui.Offset(m + 2, 64),
        size: 19,
        width: 2200,
      );
      var kx = m + 6.0;
      const ky = head + mapH + 22.0;
      for (final (label, kind) in const [
        ('Highway 22 m', 'highway'),
        ('Avenue 14 m', 'avenue'),
        ('Street 11 m', 'street'),
        ('Pass 9 m', 'pass'),
        ('Slip road 8 m', 'link'),
        ('Dirt 8 m', 'dirt'),
        ('Sky track 10 m, in the air', 'sky'),
      ]) {
        final p = ui.Path()
          ..moveTo(kx, ky + 12)
          ..lineTo(kx + 60, ky + 12);
        c.drawPath(
          p,
          stroke(kind == 'sky' ? 0xFFB5179E : 0xFF3A3550, v3.widths[kind]! + 3),
        );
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
      {
        final sp = ui.Path()
          ..moveTo(kx + 400, ky2 + 12)
          ..lineTo(kx + 460, ky2 + 12);
        c.drawPath(dashed(sp, 9, 6), stroke(0xFFE0261B, 4.5, butt: true));
        text(c, 'Shortcut', ui.Offset(kx + 474, ky2), size: 20);
        // The ground.
        const ky3 = ky2 + 54, ky4 = ky3 + 50;
        var gx = m + 6.0;
        void swatch(
          String label,
          void Function(ui.Rect) draw, [
          double y = ky3,
        ]) {
          final r = ui.Rect.fromLTWH(gx, y, 46, 26);
          draw(r);
          c.drawRect(r, stroke(0xFF2B2740, 1.5));
          text(c, label, ui.Offset(gx + 56, y), size: 20, width: 700);
          gx += 56 + label.length * 10.6 + 36;
        }

        swatch(
          'Open ground: drive anywhere (fields, sand, scrub, shallow river)',
          (r) => c.drawRect(r, ui.Paint()..color = const ui.Color(0xFFF1ECD6)),
        );
        swatch('Steep face: plunge down it', (r) {
          c.drawRect(r, ui.Paint()..color = const ui.Color(0xFFD5C9AC));
          c.save();
          c.clipRect(r);
          for (var d = -30.0; d < 50; d += 8) {
            c.drawLine(
              r.topLeft + ui.Offset(d, 0),
              r.topLeft + ui.Offset(d + 26, 26),
              stroke(0x99935F2A, 1.6),
            );
          }
          c.restore();
        });
        swatch('Rock, buildings, stacks: no way through', (r) {
          c.drawRect(
            ui.Rect.fromLTWH(r.left, r.top, 23, 26),
            ui.Paint()..color = const ui.Color(0xFF857B6E),
          );
          c.drawRect(
            ui.Rect.fromLTWH(r.left + 23, r.top, 23, 26),
            ui.Paint()..color = const ui.Color(0xFFE2A3AE),
          );
        });
        gx = m + 6.0;
        final ar = stroke(0xFFD9480F, 2.6);
        c.drawLine(ui.Offset(gx, ky4 + 13), ui.Offset(gx + 46, ky4 + 13), ar);
        c.drawLine(
          ui.Offset(gx + 46, ky4 + 13),
          ui.Offset(gx + 37, ky4 + 8),
          ar,
        );
        c.drawLine(
          ui.Offset(gx + 46, ky4 + 13),
          ui.Offset(gx + 37, ky4 + 18),
          ar,
        );
        text(
          c,
          'Through the rail here and you land on the road below',
          ui.Offset(gx + 56, ky4),
          size: 20,
          width: 700,
        );
        gx += 640;
        swatch(
          'First piece to build',
          (r) => c.drawRect(r.deflate(3), stroke(0xFF0B7285, 5)),
          ky4,
        );
        swatch(
          'Home garage',
          (r) => c.drawRect(r, ui.Paint()..color = const ui.Color(0xFF0B7285)),
          ky4,
        );
        swatch(
          'Day-job stop',
          (r) => c.drawRect(r, ui.Paint()..color = const ui.Color(0xFFFFD43B)),
          ky4,
        );
        swatch(
          'Derby ground',
          (r) => c.drawRect(r, ui.Paint()..color = const ui.Color(0xFFCFA772)),
          ky4,
        );
      }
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
      const pw = 640.0, ph = 520.0, cap = 66.0, note = 124.0, gap = 16.0;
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
        'THE RACES, fourth plan',
        const ui.Offset(gap, 14),
        size: 38,
        bold: true,
        spacing: 2,
        width: 1900,
      );
      text(
        c,
        'Each panel is zoomed in on its race; the small map shows where it is. Roads at true width. Times are for both ways round '
        '(a 155 km/h car on the grip the bends allow; a downhill run: down, then up). B banked, C crest, J jump.',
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
          v = View(o + const ui.Offset(31, 0), ph / mapH);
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
                  pw / 2 - ((x0 + x1) / 2 - v3.west) * k,
                  ph / 2 - ((z0 + z1) / 2 - v3.north) * k,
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
          const iw = 150.0, ik = iw / mapW;
          var inset = ui.Rect.zero;
          var fewest = 1 << 30;
          for (final corner in [
            ui.Offset(panel.right - iw - 8, panel.top + 8),
            ui.Offset(panel.left + 8, panel.top + 8),
            ui.Offset(panel.right - iw - 8, panel.bottom - mapH * ik - 8),
            ui.Offset(panel.left + 8, panel.bottom - mapH * ik - 8),
          ]) {
            final r = ui.Rect.fromLTWH(corner.dx, corner.dy, iw, mapH * ik);
            final hits = line
                .where((p) => r.inflate(14).contains(v.at(p.x, p.z)))
                .length;
            if (hits < fewest) {
              fewest = hits;
              inset = r;
            }
          }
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
            r['arena'] != null
                ? 'open ground   suits: ${r['suits']}'
                : '${((r['length']! as int) / 1000).toStringAsFixed(2)} km   ${clock(r['seconds']! as int)} / '
                      '${clock(r['secondsBack']! as int)}   ${r['kind']}   suits: ${r['suits']}',
            o + const ui.Offset(26, -cap + 38),
            size: 19,
            width: 620,
          );
          text(
            c,
            r['idea']! as String,
            o + ui.Offset(2, ph + 6),
            size: 19,
            bold: true,
            width: pw - 4,
          );
          text(
            c,
            r['corners']! as String,
            o + ui.Offset(2, ph + 58),
            size: 16.5,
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
      '${Directory.current.path}/tool/world_plan/v4/world_roads.json',
    ).writeAsStringSync(
      '${const JsonEncoder.withIndent(' ').convert({
        'kind': 'worldRoads',
        'version': 4,
        'units': 'metres; the middle at 0,0; +Y up; X east, Z south',
        'size': v3.size,
        'north': v3.north,
        'frames': v3.frames,
        'gateFrames': v3.gateFrames,
        'shortcuts': v3.shortcuts,
        'widths': v3.widths,
        'gates': v3.gates,
        'roads': [
          for (final (l, road) in [for (final l in net.lines.values) (l, v3.roads.firstWhere((r) => r['id'] == l.id))]) {
              'id': l.id,
              'kind': l.kind,
              'length': l.length.round(),
              'from': road['from'],
              'frame': road['frame'],
              'sequence': road['seq'],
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
