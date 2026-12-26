// Review sheets of any effect in the library, in any colour, at the size
// it is exported at: each effect a row of frames, over a dark and over a
// bright background.
//
//   dart run tool/shooting_sheet.dart <out dir> [names] [options]
//
// names: comma separated, each the start of a name (`claw` finds
// `claw_light` and `claw_heavy`) or, ending in `!`, a whole name. `all` or
// nothing: the shooting set and the later groups. Any library effect or
// ready-made colour version is found.
//   --colours   each one in its own colours, then in all of shootingTints
//   --metres    drawn to one scale (40 pixels a metre), pivots in line:
//               compares sizes
//   --tiled     two by two, as a scene lays weather out
//   --frames=N  at most N frames a row (10)
//   --as=NAME   the files' name (the first of names)
import 'dart:io';
import 'dart:math' as math;

import 'package:vfx_kit/vfx_kit.dart';

/// [f] repeated [nx] times across and [ny] down.
FxImage _tiled(FxImage f, int nx, int ny) {
  final out = FxImage(f.width * nx, f.height * ny);
  for (var y = 0; y < out.height; y++) {
    for (var x = 0; x < out.width; x++) {
      final s = ((y % f.height) * f.width + x % f.width) * 4;
      out.rgba.setRange(
        (y * out.width + x) * 4,
        (y * out.width + x) * 4 + 4,
        f.rgba,
        s,
      );
    }
  }
  return out;
}

FxImage sheet(
  List<VfxEffect> list,
  int bg, {
  int maxFrames = 10,
  bool metres = false,
  bool tiled = false,
}) {
  const gap = 3;
  // To scale: every cell is as big as the biggest, 80 sheet pixels a metre.
  final span = metres
      ? list.map((e) => e.frameMetres).reduce(math.max)
      : 0.0;
  final rows = <(List<FxImage>, double, int, int)>[];
  var w = 0, h = gap;
  for (final fx in list) {
    final n = exportFrameSize(fx);
    final all = renderFrames(fx, size: drawnFrameSize(fx), room: true);
    final k = math.min(maxFrames, all.length);
    final pick = [
      for (var i = 0; i < k; i++)
        () {
          final f = all[(i * (all.length - 1) / math.max(1, k - 1)).round()];
          return tiled ? _tiled(f, 2, fx.strip ? 1 : 2) : f;
        }(),
    ];
    final scale = metres ? 80 * fx.frameMetres / n : (n <= 96 ? 2.0 : 1.0);
    final cw = metres ? (span * 80).ceil() : (pick.first.width * scale).round();
    final ch = metres
        ? (fx.frameMetres * 80).ceil()
        : (pick.first.height * scale).round();
    rows.add((pick, scale, cw, ch));
    w = math.max(w, gap + k * (cw + gap));
    h += ch + gap;
  }
  final out = FxImage(w, h);
  final br = (bg >> 16) & 0xFF, bgc = (bg >> 8) & 0xFF, bb = bg & 0xFF;
  for (var i = 0; i < out.rgba.length; i += 4) {
    out.rgba
      ..[i] = br * 3 ~/ 4
      ..[i + 1] = bgc * 3 ~/ 4
      ..[i + 2] = bb * 3 ~/ 4
      ..[i + 3] = 255;
  }
  var y0 = gap;
  for (final (ri, (pick, scale, cw, ch)) in rows.indexed) {
    final additive = list[ri].blend == BlendMode.additive;
    for (final (c, f) in pick.indexed) {
      final x0 = gap + c * (cw + gap);
      final inset = ((cw - f.width * scale) / 2).round();
      for (var y = 0; y < ch; y++) {
        for (var x = 0; x < cw; x++) {
          final sx = ((x - inset) / scale).floor(), sy = (y / scale).floor();
          final inside = sx >= 0 && sx < f.width && sy >= 0 && sy < f.height;
          final s = inside ? (sy * f.width + sx) * 4 : 0;
          final a = inside ? f.rgba[s + 3] / 255 : 0.0;
          final o = ((y0 + y) * out.width + x0 + x) * 4;
          int mix(int src, int back) => additive
              ? math.min(255, (src * a + back).round())
              : (src * a + back * (1 - a)).round();
          out.rgba[o] = mix(f.rgba[s], br);
          out.rgba[o + 1] = mix(f.rgba[s + 1], bgc);
          out.rgba[o + 2] = mix(f.rgba[s + 2], bb);
        }
      }
    }
    y0 += ch + gap;
  }
  return out;
}

void main(List<String> args) {
  final a = args.where((e) => !e.startsWith('--')).toList();
  String? opt(String name) {
    for (final e in args) {
      if (e == '--$name') return '';
      if (e.startsWith('--$name=')) return e.substring(name.length + 3);
    }
    return null;
  }

  final dir = a.isEmpty ? 'build/shooting' : a[0];
  final names = a.length > 1 && a[1] != 'all'
      ? a[1].split(',').where((n) => n != '').toList()
      : null;
  final every = <String, VfxEffect>{
    for (final fx in [
      ...vfxLibrary,
      ...shootingVariants(),
      ...wastelandVariants(),
      for (final (fx, _) in moreVariants()) fx,
    ])
      fx.name: fx,
  };
  final found = names == null
      ? [...shootingEffects, ...wastelandEffects, ...moreEffects]
      : <VfxEffect>{
          for (final n in names)
            if (n.endsWith('!'))
              ?every[n.substring(0, n.length - 1)]
            else
              ...vfxLibrary.where((e) => e.name.startsWith(n)),
          for (final n in names)
            if (!n.endsWith('!') &&
                !vfxLibrary.any((e) => e.name.startsWith(n)))
              ...every.values.where((e) => e.name.startsWith(n)),
        }.toList();
  if (found.isEmpty) {
    stderr.writeln('No effect called ${names?.join(', ')}');
    exit(1);
  }
  final list = [
    for (final fx in found) ...[
      fx,
      if (opt('colours') != null)
        for (final t in shootingTints.entries)
          fx.withTint(t.value, suffix: t.key),
    ],
  ];
  Directory(dir).createSync(recursive: true);
  final as = opt('as') ?? names?.first.replaceAll('!', '');
  final tag = as == null ? '' : '_$as';
  for (final (scene, bg) in const [
    ('dark', 0xFF1C1C28),
    ('bright', 0xFFB8D0E8),
  ]) {
    File('$dir/shooting${tag}_$scene.png').writeAsBytesSync(
      encodePng(
        sheet(
          list,
          bg,
          maxFrames: int.tryParse(opt('frames') ?? '') ?? 10,
          metres: opt('metres') != null,
          tiled: opt('tiled') != null,
        ),
      ),
    );
  }
  stdout.writeln(
    list
        .map((e) => '${e.name} ${exportFrameSize(e)}px x${e.frames}')
        .join('\n'),
  );
}
