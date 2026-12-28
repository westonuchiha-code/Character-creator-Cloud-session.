// The junkyard monsters' effects: two or three of each kind, each what
// its table in EXPORTS.md says, and all of it in the exported files.
import 'dart:convert';
import 'dart:io';

import 'package:image/image.dart' as img;
import 'package:test/test.dart';
import 'package:vfx_kit/vfx_kit.dart';

const _kinds = {
  'junk_sparks': ['junk_sparks', 'junk_sparks_heavy'],
  'exhaust': ['exhaust_puff', 'exhaust_belch', 'exhaust_chug'],
  'steam': ['steam_burst', 'steam_leak', 'steam_blowout'],
  'oil': ['oil_spurt', 'oil_gush'],
  'oil_splat': ['oil_splat_round', 'oil_splat_streak', 'oil_splat_drips'],
  'bolts': ['bolts_burst', 'bolts_shower', 'bolts_drop'],
  'rust': ['rust_puff', 'rust_cloud', 'rust_fall'],
  'shadow': ['shadow_mist'],
};

const _loops = {'exhaust_chug', 'steam_leak'};

/// Where the picture's covered pixels lie, in metres from the pivot (y
/// up), and how many there are over all of [frames].
({double left, double right, double up, double down, int n}) _reach(
  VfxEffect fx,
  Iterable<FxImage> frames,
) {
  final size = drawnFrameSize(fx), m = fx.billboardMetres / size;
  var l = 0.0, r = 0.0, u = 0.0, d = 0.0, n = 0;
  for (final f in frames) {
    for (var y = 0; y < size; y++) {
      for (var x = 0; x < size; x++) {
        if (f.rgba[(y * size + x) * 4 + 3] < 100) continue;
        final dx = (x - fx.pivotX * size) * m, dy = (fx.pivotY * size - y) * m;
        if (dx < l) l = dx;
        if (dx > r) r = dx;
        if (dy > u) u = dy;
        if (dy < d) d = dy;
        n++;
      }
    }
  }
  return (left: -l, right: r, up: u, down: -d, n: n);
}

({double left, double right, double up, double down, int n}) _of(
  VfxEffect fx,
) => _reach(fx, renderFrames(fx, size: drawnFrameSize(fx)));

void main() {
  test('the group: each kind, loops and stills as listed', () {
    expect(junkyardEffects.map((e) => e.name), [
      for (final k in _kinds.values) ...k,
    ]);
    for (final fx in junkyardEffects) {
      expect(moreGroupOf(fx.name), 'Junkyard');
      expect(fx.loop, _loops.contains(fx.name), reason: fx.name);
      expect(fx.frames == 1, fx.name.startsWith('oil_splat'), reason: fx.name);
      expect(
        fx.anchorName,
        isIn(const ['impact', 'exhaust', 'feet', 'chest']),
        reason: fx.name,
      );
    }
  });

  test('the big ones are bigger', () {
    for (final (small, big) in [
      (junkSparks, junkSparksHeavy),
      (exhaustPuff, exhaustBelch),
      (steamBurst, steamBlowout),
      (oilSpurt, oilGush),
      (boltsBurst, boltsShower),
      (rustPuff, rustCloud),
    ]) {
      final a = _of(small), b = _of(big);
      double span(
        ({double left, double right, double up, double down, int n}) r,
      ) => r.left + r.right + r.up + r.down;
      expect(span(b), greaterThan(span(a) * 1.2), reason: big.name);
    }
  });

  test('each goes the way it says', () {
    // Sparks back at the hitter, steam out of the split, smoke up, rust
    // out along the ground, a fall down.
    for (final fx in [junkSparks, junkSparksHeavy]) {
      expect(_of(fx).left, greaterThan(_of(fx).right), reason: fx.name);
    }
    for (final fx in [steamBurst, steamLeak, oilSpurt, oilGush]) {
      expect(_of(fx).right, greaterThan(_of(fx).left * 3), reason: fx.name);
    }
    expect(_of(shadowMist).up, greaterThan(_of(shadowMist).down * 1.5));
    for (final fx in [exhaustPuff, exhaustBelch, exhaustChug]) {
      expect(_of(fx).up, greaterThan(_of(fx).down * 4), reason: fx.name);
    }
    for (final fx in [rustPuff, rustCloud]) {
      final r = _of(fx);
      expect(r.left + r.right, greaterThan(r.up * 1.4), reason: fx.name);
    }
    for (final fx in [rustFall, boltsDrop]) {
      expect(_of(fx).down, greaterThan(_of(fx).up * 3), reason: fx.name);
    }
  });

  test('exported and read back: sheet, timing, placing', () {
    final dir = Directory.systemTemp.createTempSync('junkyard');
    addTearDown(() => dir.deleteSync(recursive: true));
    for (final fx in junkyardEffects) {
      exportEffect(fx, dir.path);
      final j = jsonDecode(
        File('${dir.path}/${fx.name}.vfx.json').readAsStringSync(),
      ) as Map<String, Object?>;
      final n = j['frameCount']! as int, w = j['frameWidth']! as int;
      expect(n, fx.frames, reason: fx.name);
      expect(j['loop'], fx.loop, reason: fx.name);
      if (fx.loop) expect(j['seamless'], isTrue, reason: fx.name);
      expect(j['anchor'], fx.anchorName, reason: fx.name);
      expect(j['aimDegrees'], fx.aimDegrees, reason: fx.name);
      final png = img.decodePng(
        File('${dir.path}/${fx.name}.png').readAsBytesSync(),
      )!;
      final cols = j['columns']! as int, rows = j['rows']! as int;
      expect((png.width, png.height), (w * cols, w * rows), reason: fx.name);
      // The sheet is the frames as drawn.
      final frames = renderFrames(fx, size: drawnFrameSize(fx), room: true);
      for (final (i, f) in frames.indexed) {
        var wrong = 0;
        for (var y = 0; y < w; y++) {
          for (var x = 0; x < w; x++) {
            if (png.getPixel(i % cols * w + x, i ~/ cols * w + y).a !=
                f.rgba[(y * w + x) * 4 + 3]) {
              wrong++;
            }
          }
        }
        expect(wrong, 0, reason: '${fx.name} frame $i');
      }
    }
  });
}
