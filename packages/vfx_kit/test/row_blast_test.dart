// The blast that runs along a row: its three pieces meet with no gap and
// no step, however they are turned, at every moment; it fills its squares,
// is gone in half a second, and is read back from its exported files.
import 'dart:convert';
import 'dart:io';

import 'package:image/image.dart' as img;
import 'package:test/test.dart';
import 'package:vfx_kit/vfx_kit.dart';

/// The pixels along one side of [f] ('right', 'up', 'left', 'down'), in
/// the order of going round it anticlockwise.
List<List<int>> _side(FxImage f, String side) {
  final n = f.width;
  List<int> at(int x, int y) =>
      f.rgba.sublist((y * n + x) * 4, (y * n + x) * 4 + 4);
  return [
    for (var i = 0; i < n; i++)
      switch (side) {
        'right' => at(n - 1, n - 1 - i),
        'up' => at(n - 1 - i, 0),
        'left' => at(0, i),
        _ => at(i, n - 1),
      },
  ];
}

int _solid(List<List<int>> line) => line.where((p) => p[3] >= 90).length;

/// How far two lines of pixels that touch differ: those of [a] with no
/// like pixel within two of the same place in [b].
int _steps(List<List<int>> a, List<List<int>> b) {
  bool like(List<int> p, List<int> q) =>
      (p[3] < 90 && q[3] < 90) ||
      (p[3] >= 90 &&
          q[3] >= 90 &&
          [0, 1, 2].every((c) => (p[c] - q[c]).abs() < 40));
  var n = 0;
  for (var i = 0; i < a.length; i++) {
    if (![
      for (var j = i - 2; j <= i + 2; j++)
        if (j >= 0 && j < b.length) like(a[i], b[j]),
    ].contains(true)) {
      n++;
    }
  }
  return n;
}

void main() {
  test('three pieces, each a square metre laid flat, in the Row blast group, '
      'recoloured like the rest', () {
    expect(rowBlasts.map((e) => e.name), [
      'blast_row_centre',
      'blast_row_arm',
      'blast_row_end',
    ]);
    for (final fx in rowBlasts) {
      expect(moreGroupOf(fx.name), 'Row blast');
      expect(fx.flat, isTrue);
      expect(fx.frameMetres, 1);
      expect((fx.framePivotX, fx.framePivotY), (0.5, 0.5));
      expect(fx.duration, 0.5);
      expect(moreTintable, contains(fx.name));
      expect(morePackTinted, contains(fx));
    }
    expect(rowBlastSides('blast_row_arm_blue'), {'left': 'in', 'right': 'out'});
    expect(rowBlastSides('blast_small'), isNull);
  });

  test('wherever two pieces can meet, the fire goes on across the edge at '
      'every moment, each piece turned any quarter', () {
    final frames = {
      for (final fx in rowBlasts)
        fx.name: renderFrames(fx, size: drawnFrameSize(fx)),
    };
    // The same fire, pixel for pixel, goes out of the centre as out of an
    // arm, and into an end as into an arm.
    for (var k = 0; k < rowBlasts.first.frames; k++) {
      List<List<int>> at(VfxEffect fx, String side) =>
          _side(frames[fx.name]![k], side);
      expect(at(blastRowCentre, 'right'), at(blastRowArm, 'right'));
      expect(at(blastRowEnd, 'left'), at(blastRowArm, 'left'));
    }
    List<(String, String)> open(String way) => [
      for (final fx in rowBlasts)
        for (final side in rowBlastSides(fx.name)!.entries)
          if (side.value == way) (fx.name, side.key),
    ];
    expect(open('out'), hasLength(5));
    expect(open('in'), hasLength(2));
    for (final (a, sa) in open('out')) {
      for (final (b, sb) in open('in')) {
        for (var k = 0; k < rowBlasts.first.frames; k++) {
          final why = '$a $sa on $b $sb, frame $k';
          // (Turned to face each other, one runs up and the other down.)
          final la = _side(frames[a]![k], sa);
          final lb = _side(frames[b]![k], sb).reversed.toList();
          final na = _solid(la), nb = _solid(lb);
          // No gap: while it burns it is nearly as wide as the square,
          // and always as wide on one side as on the other.
          if (k >= 1 && k <= 5) {
            expect(na, greaterThan(la.length * 0.7), reason: why);
          }
          // (One flame's tip may end just at the edge.)
          expect((na - nb).abs(), lessThanOrEqualTo(6), reason: why);
          expect(_steps(la, lb), lessThanOrEqualTo(3), reason: why);
        }
      }
    }
  });

  test('no gap inside an arm, and nothing of it is cut off at the sides or '
      'past the end', () {
    for (final fx in rowBlasts) {
      final sides = rowBlastSides(fx.name)!;
      for (final (k, f) in renderFrames(fx, size: 64).indexed) {
        for (final s in ['right', 'up', 'left', 'down']) {
          if (sides.containsKey(s)) continue;
          expect(_solid(_side(f, s)), lessThan(5), reason: '${fx.name} $s $k');
        }
        if (fx == blastRowArm && k >= 1 && k <= 6) {
          for (var x = 0; x < 64; x++) {
            var n = 0;
            for (var y = 0; y < 64; y++) {
              if (f.rgba[(y * 64 + x) * 4 + 3] >= 90) n++;
            }
            expect(n, greaterThan(42), reason: 'column $x frame $k');
          }
        }
      }
    }
  });

  test('at its fullest by a tenth of a second, all but gone at half a one, '
      'with little smoke', () {
    for (final fx in rowBlasts) {
      final lit = [for (final f in renderFrames(fx, size: 64)) f.litPixels];
      final most = lit.reduce((a, b) => a > b ? a : b);
      expect(lit[2], greaterThan(most * 0.9), reason: fx.name);
      expect(lit.last, lessThan(most * 0.03), reason: fx.name);
      for (final f in renderFrames(fx, size: 64)) {
        var grey = 0;
        for (var i = 0; i < f.rgba.length; i += 4) {
          final r = f.rgba[i], b = f.rgba[i + 2];
          if (f.rgba[i + 3] > 20 && r - b < 40 && r < 200 && r > 100) grey++;
        }
        expect(grey, lessThan(most * 0.1), reason: '${fx.name} smoke');
      }
    }
  });

  test('read back from their files: flat, a metre, which sides join, the '
      'sheet the same frames', () {
    final dir = Directory.systemTemp.createTempSync('row_blast');
    addTearDown(() => dir.deleteSync(recursive: true));
    for (final base in rowBlasts) {
      for (final fx in [
        base,
        base.withTint(shootingTints['blue']!, suffix: 'blue'),
      ]) {
        final png = img.decodePng(
          exportEffect(fx, dir.path).readAsBytesSync(),
        )!;
        final j = jsonDecode(
          File('${dir.path}/${fx.name}.vfx.json').readAsStringSync(),
        ) as Map<String, Object?>;
        final joins = j['joins']! as Map;
        expect(joins['set'], 'blast_row');
        expect(joins['metres'], 1);
        expect(joins['sides'], rowBlastSides(base.name));
        expect(j['flat'], isNotNull);
        expect(j['billboardMetres'], 1);
        expect(j['pivot'], [0.5, 0.5]);
        expect(j['loop'], isFalse);
        expect((j['frameCount']! as num) / (j['fps']! as num), 0.5);
        final n = j['frameWidth']! as int;
        final frames = renderFrames(fx, size: n);
        expect(png.width, n * frames.length);
        for (final (k, f) in frames.indexed) {
          for (var y = 0; y < n; y++) {
            for (var x = 0; x < n; x++) {
              final p = png.getPixel(k * n + x, y), i = (y * n + x) * 4;
              expect(p.a, f.rgba[i + 3]);
              if (p.a > 0) expect(p.r, f.rgba[i]);
            }
          }
        }
        // (The effect in the file draws the same again.)
        final again = VfxEffect.fromJson((j['effect']! as Map).cast());
        expect(renderFrames(again, size: n)[3].rgba, frames[3].rgba);
      }
    }
  });
}
