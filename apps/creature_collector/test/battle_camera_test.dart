// The fight's camera: in every shot, for small and tall and huge, indoors
// and out, on every shape of screen: both whole in the picture, no box over
// either, nothing in between, never in a wall.
import 'dart:math' as math;
import 'dart:ui' show Size;

import 'package:creature_collector/src/battle/battle.dart' show Side;
import 'package:creature_collector/src/game/hud.dart';
import 'package:creature_collector/src/game/touch.dart';
import 'package:creature_collector/src/scene/battle_camera.dart';
import 'package:creature_collector/src/world/place.dart';
import 'package:creature_collector/src/world/solids.dart';
import 'package:engine3d/engine3d.dart' show Vector3;
import 'package:flutter_test/flutter_test.dart';

import 'support/files.dart';

/// Across, up and along, metres: the partners as exported, and two the
/// size of what the partners become.
const sizes = {
  'fireCat': (0.14, 0.35, 0.70),
  'waterCrab': (0.55, 0.17, 0.43),
  'poisonMushroom': (0.52, 0.59, 0.49),
  'tall': (1.2, 2.2, 1.2),
  'wide': (2.4, 1.3, 1.9),
};

/// A handheld, an upright phone's picture, a wide window.
const screens = [
  (Size(451, 393), 2.75),
  (Size(412, 612), 2.6),
  (Size(900, 506), 1.0),
  // A phone held sideways, the controls on its picture.
  (Size(915, 412), 2.625),
];

const shots = [
  ...Shot.waiting, Shot.opening, Shot.start, Shot.lands, //
  Shot.happens, Shot.falls,
];

void main() {
  /// Every shot in one place; how many had to give something up.
  Future<Map<int, int>> all(
    Solids? solids,
    (double, double) mid,
    List<String> who,
  ) async {
    final hud = await Hud.load(exported);
    final given = <int, int>{};
    var worst = 0, spent = 0, total = 0, bad = 0;
    for (final (screen, ratio) in screens) {
      var boxes = Hud.battleBoxes(hud, screen, ratio);
      if (screen.height == 412) {
        final touch = await TouchControls.load(exported);
        final dot = Hud.dotOn(screen, ratio);
        touch.begin(screen, ratio, dot);
        final area = touch.clearOn(screen, dot);
        expect(area.width, lessThan(screen.width * 0.7));
        boxes = [
          ...Hud.inside(screen, area, Hud.battleBoxes(hud, area.size, ratio)),
          ...touch.over(screen),
        ];
      }
      for (final a in who) {
        for (final b in who) {
          final (aw, ah, al) = sizes[a]!;
          final (bw, bh, bl) = sizes[b]!;
          final far = math.max(
            1.6,
            (math.max(aw, al) + math.max(bw, bl)) / 2 + 0.95,
          );
          Body body(double k, double w, double h, double l) => Body(
            Vector3(mid.$1 - far * 0.78 * k, 0, mid.$2 + far * 0.62 * k),
            w,
            h,
            l,
          );
          final c = BattleCamera(solids)
            ..frame(screen.width / screen.height, boxes)
            ..begin(body(0.5, aw, ah, al), body(-0.5, bw, bh, bl));
          for (final shot in shots) {
            for (final about in Side.values) {
              final t = Stopwatch()..start();
              c.take(shot, about: about);
              total++;
              spent += t.elapsedMilliseconds;
              worst = math.max(worst, t.elapsedMilliseconds);
              given[c.gaveUp] = (given[c.gaveUp] ?? 0) + 1;
              final why = '$a, $b, $screen, ${shot.from}, $about';
              if (c.gaveUp > 2) continue;
              // (Past any glide over from the shot before.)
              c.advance(0.75, waiting: false);
              for (var i = 0; i < 40; i++) {
                if (!c.fits(c.pose, 2)) {
                  bad++;
                  // ignore: avoid_print
                  if (bad < 12) print('$why at $i, let go ${c.gaveUp}');
                }
                c.advance((shot.lasts - 0.8) / 40, waiting: false);
              }
            }
          }
        }
      }
    }
    // ignore: avoid_print
    print('let go: $given; $worst ms at most, ${spent / total} on average');
    expect(bad, 0);
    return given;
  }

  test('outdoors, all sizes', () async {
    expect((await all(null, (0, 0), [...sizes.keys])).keys, [0]);
  }, skip: haveExports ? false : noExports);

  test(
    'in the lab, the partners',
    () async {
      final lab = Place.read('lab_inside', await exported('lab_inside.glb'));
      final g = await all(lab.solids, (0, 1.6), [...sizes.keys.take(3)]);
      expect(g[3], isNull);
      expect(g[2] ?? 0, 0);
    },
    skip: haveExports ? false : noExports,
    timeout: const Timeout.factor(4),
  );
}
