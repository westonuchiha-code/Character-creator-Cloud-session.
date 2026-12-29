// The plan drawn from above, to scale.
//
//   flutter test tool/world_plan/map_sheet_test.dart --dart-define=OUT=<folder>
//
// Writes world_map.png: land with heights, sea, woods, districts, every road
// by kind, bridges, the tunnel, buildings as blocks, landmarks, shortcuts,
// jumps, drift corners, the tile grid, north and a scale.
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'checks.dart';
import 'dressing.dart' as dress;
import 'geom.dart';
import 'plan.dart' as plan;

const _out = String.fromEnvironment('OUT', defaultValue: '.');

const s = 4.0; // pixels a metre
const left = 44.0, top = 96.0, panel = 500.0, bottom = 64.0;
const mapW = 480 * s, mapH = 384 * s;

ui.Offset at(double x, double z) =>
    ui.Offset(left + (x + 240) * s, top + (z + 192) * s);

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
  double size = 13,
  int color = 0xFF2B2740,
  bool bold = false,
  bool centre = false,
  double width = 460,
  int? halo,
  double spacing = 0,
}) {
  ui.Paragraph build(ui.TextStyle st) {
    final pb =
        ui.ParagraphBuilder(
            ui.ParagraphStyle(
              fontFamily: bold ? 'InterBold' : 'Inter',
              fontSize: size,
              textAlign: centre ? ui.TextAlign.center : ui.TextAlign.left,
              height: 1.25,
            ),
          )
          ..pushStyle(st)
          ..addText(t);
    return pb.build()..layout(ui.ParagraphConstraints(width: width));
  }

  final p = centre ? o - ui.Offset(width / 2, size * 0.62) : o;
  if (halo != null) {
    c.drawParagraph(
      build(
        ui.TextStyle(
          letterSpacing: spacing,
          foreground: ui.Paint()
            ..style = ui.PaintingStyle.stroke
            ..strokeWidth = 3.5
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

int _mix(int a, int b, double t) {
  int ch(int sh) {
    final x = (a >> sh) & 255, y = (b >> sh) & 255;
    return (x + (y - x) * t).round().clamp(0, 255);
  }

  return 0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
}

int _shade(int c, double k) {
  int ch(int sh) => (((c >> sh) & 255) * k).round().clamp(0, 255);
  return 0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
}

/// The land as a picture, two pixels a metre.
Future<ui.Image> landImage(Land land) async {
  const w = 960, h = 768;
  final px = Uint8List(w * h * 4);
  final rnd = math.Random(7);
  final noise = List<double>.generate(w * h, (_) => rnd.nextDouble());
  for (var j = 0; j < h; j++) {
    for (var i = 0; i < w; i++) {
      final x = -240 + (i + 0.5) / 2, z = -192 + (j + 0.5) / 2;
      final y = land.at(x, z);
      final gx = land.at(x + 1.5, z) - land.at(x - 1.5, z);
      final gz = land.at(x, z + 1.5) - land.at(x, z - 1.5);
      final slope = math.sqrt(gx * gx + gz * gz) / 3;
      final cover = coverAt(x, z, y, slope);
      final n = noise[j * w + i];
      int col;
      switch (cover) {
        case 'sea':
          final d = (-inland(x, z)).clamp(0.0, 60.0);
          col = _mix(0xFF7FE0DC, 0xFF1E9BD2, (d / 34).clamp(0.0, 1.0));
          // Surf, and long soft swells.
          if (d < 1.6) col = 0xFFFFFFFF;
          if (d > 3 && d < 4 && n > 0.45) col = _mix(col, 0xFFFFFFFF, 0.6);
          final swell = math.sin((z + x * 0.25) * 0.5 + math.sin(x * 0.07) * 2);
          if (swell > 0.93) col = _mix(col, 0xFFFFFFFF, 0.18);
        case 'sand':
          col = _mix(0xFFFBE9B8, 0xFFF3D592, n * 0.5);
          if (inland(x, z) < 4) col = _mix(col, 0xFFD9BC83, 0.6);
        case 'lot':
          col = _mix(0xFFCFCBD8, 0xFFC2BECC, n);
        case 'woods':
          col = _mix(0xFF2E8A5F, 0xFF237350, n);
        case 'field':
          final stripe = ((x * 0.8 + z * 0.6) / 5).floor().isEven;
          col = stripe ? 0xFFDDE06E : 0xFFC4D860;
        case 'rock':
          col = _mix(0xFFD3A9BE, 0xFFB98FB0, n);
        default:
          col = _mix(0xFF8FD16C, 0xFFC5DC78, ((y - 3) / 26).clamp(0.0, 1.0));
          if (y > 30) {
            col = _mix(col, 0xFFCDB6C8, ((y - 30) / 30).clamp(0.0, 1.0));
          }
          col = _mix(col, _shade(col, 0.95), n);
      }
      if (cover != 'sea') {
        // Light from the north-west.
        final k = (1 + (gx + gz) * 0.24).clamp(0.55, 1.35);
        col = _shade(col, k);
        // A line every 5 m of height, a stronger one every 10.
        final a = (y / 5).floor(),
            b = (land.at(x + 0.5, z) / 5).floor(),
            d = (land.at(x, z + 0.5) / 5).floor();
        if (a != b || a != d) {
          final ten = math.max(a, math.max(b, d)).isEven;
          col = _mix(col, 0xFF4A3B55, ten ? 0.5 : 0.28);
        }
      }
      final o = (j * w + i) * 4;
      px[o] = (col >> 16) & 255;
      px[o + 1] = (col >> 8) & 255;
      px[o + 2] = col & 255;
      px[o + 3] = 255;
    }
  }
  final b = await ui.ImmutableBuffer.fromUint8List(px);
  final d = ui.ImageDescriptor.raw(
    b,
    width: w,
    height: h,
    pixelFormat: ui.PixelFormat.rgba8888,
  );
  return (await (await d.instantiateCodec()).getNextFrame()).image;
}

ui.Path lineOf(Street st, [double from = 0, double? to]) {
  final p = ui.Path();
  var first = true;
  for (final q in st.pts) {
    if (q.s < from - 0.01 || q.s > (to ?? st.length) + 0.01) continue;
    final o = at(q.x, q.z);
    first ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
    first = false;
  }
  return p;
}

ui.Path dashed(ui.Path src, double on, double off) {
  final out = ui.Path();
  for (final m in src.computeMetrics()) {
    for (var d = 0.0; d < m.length; d += on + off) {
      out.addPath(m.extractPath(d, math.min(m.length, d + on)), ui.Offset.zero);
    }
  }
  return out;
}

const roadFill = {
  'highway': 0xFFFFC53D,
  'main': 0xFFFFF6DC,
  'town': 0xFFFFFFFF,
  'touge': 0xFFFF7A66,
  'ramp': 0xFFFFE19A,
};

const placeLook = {
  'home': ('H', 0xFF1F9E8F),
  'shop': ('S', 0xFFF2A23A),
  'service': ('S', 0xFFF2A23A),
  'job': ('J', 0xFF4C8FE0),
  'taxi': ('T', 0xFFE8B80C),
  'meet': ('M', 0xFF3B2F63),
  'race': ('R', 0xFFD92B6A),
  'hide': ('?', 0xFF6B7A3A),
  'view': ('V', 0xFF8E7DBE),
  'secret': ('?', 0xFF6B7A3A),
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('the map', () async {
    await _fonts();
    final net = Network();
    final land = Land(net);
    final rep = check(net, land);
    final img = await landImage(land);
    const w = left + mapW + panel, h = top + mapH + bottom;
    final rec = ui.PictureRecorder();
    final c = ui.Canvas(rec);
    c.drawRect(
      const ui.Rect.fromLTWH(0, 0, w, h),
      ui.Paint()..color = const ui.Color(0xFFFBF4E6),
    );
    const frame = ui.Rect.fromLTWH(left, top, mapW, mapH);
    c.drawImageRect(
      img,
      const ui.Rect.fromLTWH(0, 0, 960, 768),
      frame,
      ui.Paint()..filterQuality = ui.FilterQuality.medium,
    );
    c.save();
    c.clipRect(frame);

    // Woods: tree tops.
    final rnd = math.Random(3);
    final tree = ui.Paint()..color = const ui.Color(0xFF1C6A48);
    final treeLit = ui.Paint()..color = const ui.Color(0xFF46A877);
    for (var i = 0; i < 5200; i++) {
      final x = -240 + rnd.nextDouble() * 480,
          z = -192 + rnd.nextDouble() * 384;
      final y = land.at(x, z);
      if (coverAt(x, z, y, 0) != 'woods') continue;
      var clear = true;
      for (final st in net.streets.values) {
        final (ss, d) = st.nearest(x, z);
        if (d < st.halfAll + 3 && st.spanAt(ss) != 'tunnel') clear = false;
      }
      if (!clear) continue;
      final r = (2.2 + rnd.nextDouble() * 1.6) * s / 2;
      c.drawCircle(at(x, z), r, tree);
      c.drawCircle(at(x - 0.5, z - 0.5), r * 0.55, treeLit);
    }

    ui.Path poly(List pts) {
      final p = ui.Path();
      for (final (i, q) in pts.indexed) {
        final o = at((q as List)[0] as double, q[1] as double);
        i == 0 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
      }
      return p;
    }

    ui.Paint stroke(int col, double wd) => ui.Paint()
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = wd
      ..strokeJoin = ui.StrokeJoin.round
      ..strokeCap = ui.StrokeCap.round
      ..color = ui.Color(col);

    // Water inland, paths.
    for (final wa in plan.waters) {
      if (wa['kind'] == 'lake') {
        final p = (wa['at']! as List).cast<double>(),
            sz = (wa['size']! as List).cast<double>();
        c.drawOval(
          ui.Rect.fromCenter(
            center: at(p[0], p[1]),
            width: sz[0] * s,
            height: sz[1] * s,
          ),
          ui.Paint()..color = const ui.Color(0xFF3FB6C8),
        );
      }
      if (wa['id'] == 'stream') {
        c.drawPath(poly(wa['points']! as List), stroke(0xFF3FB6C8, 2.5 * s));
      }
    }
    for (final p in plan.paths) {
      final path = poly(p['points']! as List);
      final wd = (p['width']! as double) * s;
      switch (p['id']) {
        case 'channel':
          c.drawPath(path, stroke(0xFF6E6A80, wd + 4 * s));
          c.drawPath(path, stroke(0xFFD8D4DC, wd + 2.6 * s));
          c.drawPath(path, stroke(0xFFBDB9C6, wd));
          c.drawPath(path, stroke(0xFF3FB6C8, 1.6 * s));
        case 'beach_run':
          c.drawPath(dashed(path, 10, 9), stroke(0xFFFFFFFF, 2.5));
        case 'lane':
          c.drawPath(path, stroke(0xFF5A546E, wd + 3));
          c.drawPath(path, stroke(0xFFE4DFD2, wd));
        default:
          c.drawPath(path, stroke(0xFF7A5230, wd + 2.5));
          c.drawPath(
            path,
            stroke(p['ground'] == 'phGravel' ? 0xFFD9D2C4 : 0xFFC99A62, wd),
          );
      }
    }

    // Buildings.
    for (final b in dress.buildings) {
      final tint = plan.districts[b[1]]!['tint']! as int;
      final r = ui.Rect.fromCenter(
        center: at(b[3] as double, b[4] as double),
        width: (b[5] as double) * s,
        height: (b[6] as double) * s,
      );
      final round = ui.Radius.circular(
        (b[2] as String).contains('dome') || b[2] == 'glassTower' ? 14 : 4,
      );
      c.drawRRect(
        ui.RRect.fromRectAndRadius(r.shift(const ui.Offset(4, 5)), round),
        ui.Paint()..color = const ui.Color(0x55302840),
      );
      c.drawRRect(
        ui.RRect.fromRectAndRadius(r, round),
        ui.Paint()..color = ui.Color(_mix(tint, 0xFFFFFFFF, 0.25)),
      );
      c.drawRRect(
        ui.RRect.fromRectAndRadius(r.deflate(r.shortestSide * 0.22), round),
        ui.Paint()..color = ui.Color(_mix(tint, 0xFFFFFFFF, 0.62)),
      );
      c.drawRRect(
        ui.RRect.fromRectAndRadius(r, round),
        stroke(_shade(tint, 0.55), 2),
      );
    }

    // Roads: what runs under first.
    void road(Street st, double from, double to, String? span) {
      final path = lineOf(st, from, to);
      final wd = st.half * 2 * s;
      final fill = roadFill[st.kind]!;
      if (span == 'tunnel') {
        c.saveLayer(null, ui.Paint());
        c.drawPath(
          dashed(path, 14, 9),
          stroke(0xFF2B2740, wd + 7)..strokeCap = ui.StrokeCap.butt,
        );
        c.drawPath(
          path,
          stroke(0xFF000000, wd)
            ..strokeCap = ui.StrokeCap.butt
            ..blendMode = ui.BlendMode.clear,
        );
        c.restore();
        c.drawPath(path, stroke(0x38FFC53D, wd)..strokeCap = ui.StrokeCap.butt);
        return;
      }
      final cap = span == 'bridge' ? ui.StrokeCap.butt : ui.StrokeCap.round;
      if (st.data['walk'] != 0.0 && span == null) {
        c.drawPath(
          path,
          stroke(0xFFE9DFCB, (st.halfAll * 2) * s)
            ..strokeCap = ui.StrokeCap.butt,
        );
      }
      c.drawPath(
        path,
        stroke(
          span == 'bridge' ? 0xFF1F1B30 : 0xFF4A4460,
          wd + (span == 'bridge' ? 9 : 5),
        )..strokeCap = cap,
      );
      c.drawPath(
        path,
        stroke(fill, wd)
          ..strokeCap = st.kind == 'highway' ? ui.StrokeCap.butt : cap,
      );
      if (st.kind == 'highway') {
        c.drawPath(
          path,
          stroke(0xFF4A4460, 2 * s)..strokeCap = ui.StrokeCap.butt,
        );
      } else if (st.kind != 'ramp') {
        c.drawPath(dashed(path, 9, 9), stroke(0x664A4460, 1.6));
      }
    }

    final order = [
      for (final st in net.streets.values)
        if (st.kind != 'highway' && st.kind != 'ramp') st,
      for (final st in net.streets.values)
        if (st.kind == 'ramp') st,
      net.streets['highway']!,
    ];
    for (final r in net.rings.values) {
      final o = at(
        ((r['at']! as List)[0]) as double,
        (r['at']! as List)[1] as double,
      );
      c.drawCircle(
        o,
        14 * s,
        stroke(0xFFE9DFCB, (4.5 + 2 * (r['walk']! as double)) * s),
      );
      c.drawCircle(o, 14 * s, stroke(0xFF4A4460, 4.5 * s + 5));
      c.drawCircle(o, 14 * s, stroke(0xFFFFFFFF, 4.5 * s));
      c.drawCircle(o, 11.2 * s, ui.Paint()..color = const ui.Color(0xFF7CC46A));
    }
    for (final st in order) {
      var from = 0.0;
      final spans = [...st.spans]..sort((a, b) => a.$3.compareTo(b.$3));
      for (final sp in spans) {
        road(st, from, sp.$3, null);
        from = sp.$4;
      }
      road(st, from, st.length, null);
    }
    for (final st in order) {
      for (final sp in st.spans) {
        road(st, sp.$3, sp.$4, sp.$1);
      }
    }
    // The tunnel's mouths.
    final hw = net.streets['highway']!;
    for (final sp in hw.spans.where((e) => e.$1 == 'tunnel')) {
      for (final ss in [sp.$3, sp.$4]) {
        final p = hw.at(ss);
        final o = at(p.x, p.z);
        final n = ui.Offset(-p.hz, p.hx) * (hw.half + 2) * s;
        c.drawLine(o - n, o + n, stroke(0xFF1F1B30, 7));
      }
    }

    // Drift corners, jumps, places, landmarks.
    for (final d in plan.drifts) {
      final p = (d['at']! as List).cast<double>();
      final o = at(p[0], p[1]);
      c.drawCircle(o, 15, ui.Paint()..color = const ui.Color(0xFFFF4FA3));
      c.drawCircle(o, 15, stroke(0xFFFFFFFF, 2.5));
      text(
        c,
        d['id']! as String,
        o,
        size: 13,
        bold: true,
        color: 0xFFFFFFFF,
        centre: true,
        width: 40,
      );
    }
    for (final j in plan.jumps) {
      final p = (j['at']! as List).cast<double>();
      final hd = (j['heading']! as List).cast<double>();
      final o = at(p[0], p[1]);
      final a = math.atan2(hd[1], hd[0]);
      final tri = ui.Path();
      for (final (i, t) in [0.0, 2.45, -2.45].indexed) {
        final q =
            o +
            ui.Offset(math.cos(a + t), math.sin(a + t)) * (i == 0 ? 22 : 15);
        i == 0 ? tri.moveTo(q.dx, q.dy) : tri.lineTo(q.dx, q.dy);
      }
      tri.close();
      c.drawPath(tri, ui.Paint()..color = const ui.Color(0xFFFF8A1F));
      c.drawPath(tri, stroke(0xFFFFFFFF, 2.5));
      text(
        c,
        j['id']! as String,
        o + const ui.Offset(0, -24),
        size: 12,
        bold: true,
        color: 0xFFB84E00,
        centre: true,
        width: 40,
        halo: 0xFFFFFFFF,
      );
    }
    for (final p in plan.places) {
      final q = (p['at']! as List).cast<double>();
      final (letter, col) = placeLook[p['kind']]!;
      final r = ui.Rect.fromCenter(
        center: at(q[0], q[1]),
        width: 21,
        height: 21,
      );
      c.drawRRect(
        ui.RRect.fromRectAndRadius(r, const ui.Radius.circular(5)),
        ui.Paint()..color = ui.Color(col),
      );
      c.drawRRect(
        ui.RRect.fromRectAndRadius(r, const ui.Radius.circular(5)),
        stroke(0xFFFFFFFF, 2),
      );
      text(
        c,
        letter,
        r.center,
        size: 13,
        bold: true,
        color: 0xFFFFFFFF,
        centre: true,
        width: 30,
      );
    }
    for (final l in plan.landmarks) {
      final q = (l['at']! as List).cast<double>();
      final o = at(q[0], q[1]);
      c.drawCircle(o, 13, ui.Paint()..color = const ui.Color(0xFFFFFFFF));
      c.drawCircle(o, 13, stroke(0xFF2B2740, 2.5));
      text(c, '${l['n']}', o, size: 13, bold: true, centre: true, width: 40);
    }

    // The tiles.
    for (var i = 1; i < plan.columns; i++) {
      final x = left + i * 96 * s;
      c.drawPath(
        dashed(
          ui.Path()
            ..moveTo(x, top)
            ..lineTo(x, top + mapH),
          8,
          10,
        ),
        stroke(0x99FFFFFF, 1.6),
      );
    }
    for (var j = 1; j < plan.rows; j++) {
      final y = top + j * 96 * s;
      c.drawPath(
        dashed(
          ui.Path()
            ..moveTo(left, y)
            ..lineTo(left + mapW, y),
          8,
          10,
        ),
        stroke(0x99FFFFFF, 1.6),
      );
    }
    for (var i = 0; i < plan.columns; i++) {
      for (var j = 0; j < plan.rows; j++) {
        text(
          c,
          '${i}_$j',
          ui.Offset(left + i * 96 * s + 7, top + j * 96 * s + 5),
          size: 12,
          color: 0xFFFFFFFF,
          halo: 0x88302840,
          bold: true,
        );
      }
    }

    // Names and heights.
    for (final (name, x, z, col) in const [
      ('BEACH STRIP', 20.0, 127.0, 0xFFB5476A),
      ('TOWN CENTRE', -108.0, 52.0, 0xFFB56A10),
      ('TERRACES', -104.0, -30.0, 0xFF167F7C),
      ('JUNCTION', 60.0, -128.0, 0xFF4A4460),
      ('WEST QUAY', -206.0, 183.0, 0xFF4A3FA8),
      ('CEDAR SIDE', 84.0, -34.0, 0xFFFFFFFF),
      ('SEA-VIEW HAIRPINS', 134.0, 64.0, 0xFF8A6A12),
      ('CAPE', 206.0, 132.0, 0xFFA83A22),
      ('WINDMILL HILLS', -196.0, -84.0, 0xFF5F7F16),
      ('THE PEAK', 196.0, -150.0, 0xFFFFFFFF),
      ('THE BAY', -100.0, 168.0, 0xFFFFFFFF),
    ]) {
      text(
        c,
        name,
        at(x, z),
        size: 15,
        bold: true,
        color: col,
        centre: true,
        width: 300,
        spacing: 2.2,
        halo: col == 0xFFFFFFFF ? 0xAA1C4A3A : 0xDDFFFFFF,
      );
    }
    for (final (label, x, z) in const [
      ('4 m', -186.0, 100.0),
      ('19 m', -30.0, -82.0),
      ('25 m', 160.0, 15.0),
      ('34 m', 152.0, -28.0),
      ('12 m', 226.0, 30.0),
      ('8 m', 14.0, 16.0),
      ('12 m', -8.0, -45.0),
      ('4 m', 0.0, 97.0),
      ('26 m', -190.0, -138.0),
      ('74 m', 188.0, -126.0),
      ('15 m', -6.0, -170.0),
    ]) {
      text(
        c,
        label,
        at(x, z),
        size: 11,
        centre: true,
        width: 80,
        halo: 0xCCFFFFFF,
      );
    }
    for (final (label, x, z) in const [
      ('big bend', -152.0, -48.0),
      ('viaduct', -112.0, -100.0),
      ('tunnel', 176.0, -66.0),
      ('cape bend', 184.0, 84.0),
      ('the loop', -26.0, -142.0),
      ('storm channel', -10.0, 60.0),
      ('the pass', 118.0, 4.0),
      ('back lane', -112.0, 76.0),
      ('beach run', 40.0, 138.0),
      ('mill lane', -168.0, -22.0),
      ('ridge track', -118.0, -164.0),
      ('to the west, later', -226.0, 106.0),
      ('to the island, later', 226.0, 108.0),
    ]) {
      text(
        c,
        label,
        at(x, z),
        size: 11.5,
        centre: true,
        width: 160,
        halo: 0xDDFFFFFF,
      );
    }
    c.restore();
    c.drawRect(frame, stroke(0xFF2B2740, 3));

    // Title, north, scale.
    text(
      c,
      'THE FIRST MAP',
      const ui.Offset(left, 18),
      size: 34,
      bold: true,
      spacing: 3,
    );
    text(
      c,
      'Working plan, drawn to scale: 480 x 384 m, 5 x 4 tiles of 96 m, sea level to 74 m. Lines of height every 5 m. '
      'Town, highway, beach and mountain pass on one ring.',
      const ui.Offset(left + 2, 64),
      size: 14,
      width: mapW,
    );
    const no = ui.Offset(left + mapW - 44, top + 50);
    c.drawCircle(no, 30, ui.Paint()..color = const ui.Color(0xEEFFFFFF));
    c.drawPath(
      ui.Path()
        ..moveTo(no.dx, no.dy - 24)
        ..lineTo(no.dx + 9, no.dy + 10)
        ..lineTo(no.dx, no.dy + 4)
        ..lineTo(no.dx - 9, no.dy + 10)
        ..close(),
      ui.Paint()..color = const ui.Color(0xFF2B2740),
    );
    text(
      c,
      'N',
      no + const ui.Offset(0, 19),
      size: 12,
      bold: true,
      centre: true,
      width: 30,
    );
    const sb = ui.Offset(left + 8, top + mapH + 22);
    for (var i = 0; i < 4; i++) {
      c.drawRect(
        ui.Rect.fromLTWH(sb.dx + i * 25 * s, sb.dy, 25 * s, 9),
        ui.Paint()..color = ui.Color(i.isEven ? 0xFF2B2740 : 0xFFFFFFFF),
      );
    }
    c.drawRect(
      ui.Rect.fromLTWH(sb.dx, sb.dy, 100 * s, 9),
      stroke(0xFF2B2740, 1.5),
    );
    text(c, '0', sb + const ui.Offset(-3, 12), size: 12);
    text(c, '50', sb + const ui.Offset(50 * s - 8, 12), size: 12);
    text(c, '100 m', sb + const ui.Offset(100 * s - 10, 12), size: 12);
    text(
      c,
      'Traffic keeps left. Middle of the world at the middle of the map; X east, Z south.',
      sb + const ui.Offset(120 * s, -3),
      size: 12.5,
      width: 900,
    );

    // The key.
    const kx = left + mapW + 26;
    var ky = top;
    void head(String t) {
      text(c, t, ui.Offset(kx, ky), size: 14, bold: true, spacing: 1.5);
      ky += 24;
    }

    head('ROADS');
    for (final (name, kind) in const [
      ('Highway, four lanes divided', 'highway'),
      ('Coast road', 'main'),
      ('Town street', 'town'),
      ('The pass', 'touge'),
      ('Slip road, one way', 'ramp'),
    ]) {
      final p = ui.Path()
        ..moveTo(kx, ky + 8)
        ..lineTo(kx + 54, ky + 8);
      c.drawPath(p, stroke(0xFF4A4460, 15));
      c.drawPath(p, stroke(roadFill[kind]!, 10));
      text(c, name, ui.Offset(kx + 68, ky), size: 12.5);
      ky += 22;
    }
    {
      final p = ui.Path()
        ..moveTo(kx + 4, ky + 8)
        ..lineTo(kx + 50, ky + 8);
      c.drawPath(p, stroke(0xFF1F1B30, 19)..strokeCap = ui.StrokeCap.butt);
      c.drawPath(p, stroke(0xFFFFFFFF, 10)..strokeCap = ui.StrokeCap.butt);
      text(c, 'Bridge', ui.Offset(kx + 68, ky), size: 12.5);
      ky += 22;
      final q = ui.Path()
        ..moveTo(kx + 4, ky + 8)
        ..lineTo(kx + 50, ky + 8);
      c.drawPath(
        dashed(q.shift(const ui.Offset(0, -7)), 9, 6),
        stroke(0xFF2B2740, 3),
      );
      c.drawPath(
        dashed(q.shift(const ui.Offset(0, 7)), 9, 6),
        stroke(0xFF2B2740, 3),
      );
      c.drawPath(q, stroke(0x55FFC53D, 10)..strokeCap = ui.StrokeCap.butt);
      text(c, 'Tunnel', ui.Offset(kx + 68, ky), size: 12.5);
      ky += 22;
      final d = ui.Path()
        ..moveTo(kx, ky + 8)
        ..lineTo(kx + 54, ky + 8);
      c.drawPath(d, stroke(0xFF7A5230, 9));
      c.drawPath(d, stroke(0xFFC99A62, 6));
      text(
        c,
        'Dirt or gravel track (shortcut)',
        ui.Offset(kx + 68, ky),
        size: 12.5,
      );
      ky += 22;
      final e = d.shift(const ui.Offset(0, 22));
      c.drawPath(e, stroke(0xFF6E6A80, 13));
      c.drawPath(e, stroke(0xFFBDB9C6, 9));
      c.drawPath(e, stroke(0xFF3FB6C8, 3));
      text(
        c,
        'Storm channel (drive its bed)',
        ui.Offset(kx + 68, ky),
        size: 12.5,
      );
      ky += 22;
      c.drawPath(
        dashed(d.shift(const ui.Offset(0, 44)), 10, 9),
        stroke(0xFF2B2740, 2.5),
      );
      text(c, 'Beach run on wet sand', ui.Offset(kx + 68, ky), size: 12.5);
      ky += 30;
    }
    head('MARKS');
    void mark(void Function(ui.Offset) draw, String t) {
      draw(ui.Offset(kx + 14, ky + 9));
      text(c, t, ui.Offset(kx + 40, ky), size: 12.5, width: 420);
      ky += 24;
    }

    mark((o) {
      c.drawCircle(o, 11, ui.Paint()..color = const ui.Color(0xFFFFFFFF));
      c.drawCircle(o, 11, stroke(0xFF2B2740, 2.5));
      text(c, '1', o, size: 12, bold: true, centre: true, width: 30);
    }, 'Landmark');
    mark((o) {
      c.drawCircle(o, 11, ui.Paint()..color = const ui.Color(0xFFFF4FA3));
      text(
        c,
        'D',
        o,
        size: 12,
        bold: true,
        color: 0xFFFFFFFF,
        centre: true,
        width: 30,
      );
    }, 'Drift corner or spot');
    mark((o) {
      c.drawPath(
        ui.Path()
          ..moveTo(o.dx + 13, o.dy)
          ..lineTo(o.dx - 9, o.dy - 10)
          ..lineTo(o.dx - 9, o.dy + 10)
          ..close(),
        ui.Paint()..color = const ui.Color(0xFFFF8A1F),
      );
    }, 'Jump (points the way you fly)');
    for (final (kind, t) in const [
      ('home', 'Home garage'),
      ('shop', 'Shops, auto shop, petrol'),
      ('job', 'Delivery depot and drops'),
      ('taxi', 'Taxi rank'),
      ('meet', 'Car meet (night)'),
      ('race', 'Race start (night)'),
      ('view', 'View point'),
      ('hide', 'Hideout or secret'),
    ]) {
      final (letter, col) = placeLook[kind]!;
      mark((o) {
        final r = ui.Rect.fromCenter(center: o, width: 20, height: 20);
        c.drawRRect(
          ui.RRect.fromRectAndRadius(r, const ui.Radius.circular(5)),
          ui.Paint()..color = ui.Color(col),
        );
        text(
          c,
          letter,
          o,
          size: 12,
          bold: true,
          color: 0xFFFFFFFF,
          centre: true,
          width: 30,
        );
      }, t);
    }
    ky += 8;
    head('LANDMARKS');
    for (final l in plan.landmarks) {
      text(c, '${l['n']}', ui.Offset(kx, ky), size: 12.5, bold: true);
      text(
        c,
        l['name']! as String,
        ui.Offset(kx + 26, ky),
        size: 12.5,
        width: 440,
      );
      ky += 19;
    }
    ky += 10;
    head('JUMPS');
    for (final j in plan.jumps) {
      text(
        c,
        j['id']! as String,
        ui.Offset(kx, ky),
        size: 12.5,
        bold: true,
        color: 0xFFB84E00,
      );
      text(c, j['name']! as String, ui.Offset(kx + 26, ky), size: 12.5);
      ky += 19;
    }
    ky += 10;
    head('DRIFT');
    for (final d in plan.drifts) {
      text(
        c,
        d['id']! as String,
        ui.Offset(kx, ky),
        size: 12.5,
        bold: true,
        color: 0xFFD92B6A,
      );
      text(
        c,
        '${d['name']}, ${d['radius']} m',
        ui.Offset(kx + 26, ky),
        size: 12.5,
      );
      ky += 19;
    }
    ky += 10;
    head('LOOPS');
    for (final l in (rep.data['loops']! as List).cast<Map>()) {
      text(c, l['name'] as String, ui.Offset(kx, ky), size: 12.5, bold: true);
      text(
        c,
        '${l['length']} m, ${l['raceSeconds']} s raced, ${l['daySeconds']} s by day',
        ui.Offset(kx + 172, ky),
        size: 12.5,
        width: 300,
      );
      ky += 19;
    }
    ky += 10;
    final len = rep.data['lengths']! as Map;
    text(
      c,
      '${len['paved']} m of road, ${len['paths']} m of tracks and paths. '
      '${dress.buildings.length} buildings. Blocks are tinted by district.',
      ui.Offset(kx, ky),
      size: 12.5,
      width: 450,
    );

    final pic = rec.endRecording();
    final out = await pic.toImage(w.round(), h.round());
    final png = await out.toByteData(format: ui.ImageByteFormat.png);
    Directory(_out).createSync(recursive: true);
    File('$_out/world_map.png').writeAsBytesSync(png!.buffer.asUint8List());
  });
}
