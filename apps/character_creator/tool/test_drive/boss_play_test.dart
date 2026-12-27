// The export test drive, a boss's battle: a pack's big monster in its
// battle place against a party, from the files alone, drawn as frames for
// a GIF (OUT/shots): it walks in, uses each of its attacks, takes two hits
// and falls. OUT holds the pack's rooms/, monsters/ and characters/.
//   flutter test --enable-impeller --enable-flutter-gpu
//     tool/test_drive/boss_play_test.dart --dart-define=OUT=<pack>
//     --dart-define=PLACE=<room> --dart-define=BOSS=<monster>
import 'dart:io';
import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';

import 'game.dart';

const _out = String.fromEnvironment('OUT', defaultValue: 'build/boss_drive');
const _place = String.fromEnvironment('PLACE', defaultValue: 'The scrapyard');
const _boss = String.fromEnvironment('BOSS', defaultValue: 'Knuckle Wrecker');

void _say(Object o) {
  // ignore: avoid_print
  print(o);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(GpuRenderer.prepare);
  test('the boss battle', () async {
    final s = Stage('$_out/shots');
    final yard = s.place = Place(await Glb.load('$_out/rooms/$_place.glb'));
    final b = asJson(yard.glb.extras['battle']);
    _say('battle $b');
    final ape = Actor('ape', await Glb.load('$_out/monsters/$_boss.glb'));
    final (ap, ay) = yard.mark((b['enemies']! as List).first as String);
    _say('enemy at $ap $ay ground ${yard.ground(ap.x, ap.z)}');
    final party = <Actor>[];
    for (final (i, n) in ['Juno', 'Kei', 'Bo', 'Hana'].indexed) {
      final a = Actor(n, await Glb.load('$_out/characters/$n.glb'));
      a.loadout =
          (asJson(a.glb.extras['clipSet'])['carried'] as String?) ?? 'unarmed';
      for (final (slot, node) in [
        ('rightHand', 'grip_R'),
        ('leftArm', 'shield_L'),
      ]) {
        final f = '$_out/characters/$n - carried $slot.glb';
        if (File(f).existsSync()) await a.hold(f, node: node);
      }
      final (p, y) = yard.mark((b['party']! as List)[i] as String);
      party.add(a..place(p, y));
    }
    s.actors
      ..addAll(party)
      ..add(ape);
    // (Low behind the party, so its size shows: the place's own
    // `battle_camera` takes in the whole yard.)
    final c = party.map((p) => p.at).reduce((a, b) => a + b) / 4.0;
    final out = (c - ap)
      ..y = 0
      ..normalize();
    final side = Vector3(out.z, 0, -out.x);
    _say('party ${[for (final p in party) p.at]}');
    final near = lookAt(
      c + out * 5.2 + side * 2.6 + Vector3(0, 2.3, 0),
      ap + Vector3(0, 3.3, 0),
      fov: 46,
    );
    var t = 0.0;
    const fps = 12;
    Future<void> clip(
      String id, {
      double? secs,
      Vector3? from,
      Map<int, (String, double)> who = const {},
    }) async {
      final a = ape.glb.model.animations[id]!;
      final d = secs ?? a.duration;
      for (var k = 0; k < (d * fps).round(); k++) {
        final u = k / fps;
        for (final (i, p) in party.indexed) {
          final w = who[i];
          final an = w == null ? null : p.glb.model.animations[p.clipFor(w.$1)];
          if (w != null && an == null && k == 0) {
            _say('party ${p.name} has no ${w.$1}');
          }
          if (an != null && u >= w!.$2 && u - w.$2 < an.duration) {
            p.pose(w.$1, u - w.$2);
          } else {
            p.pose('battleIdle', t + i * 0.3);
          }
        }
        final at = from == null ? ap : from + (ap - from) * (u / d);
        ape.place(at, ay);
        ape.pose(id, a.loop ? u : math.min(u, a.duration - 1e-4));
        await s.shot(id, near, w: 640, h: 360, ps1: false);
        t += 1 / fps;
      }
    }

    final speed = num_(ape.glb.clipExtras('walk')['rootSpeed']);
    final fwd = turned(Vector3(0, 0, 1), ay);
    await clip('walk', secs: 3.2, from: ap - fwd * (speed * 3.2));
    await clip('battleIdle');
    await clip('attack', who: {0: ('hit', 0.8), 1: ('hit', 0.85)});
    await clip('attackSwipe', who: {2: ('hit', 0.62), 3: ('hit', 0.68)});
    await clip('attackBite', who: {0: ('guard', 0.2)});
    await clip('castMagic', who: {1: ('dodge', 0.6)});
    await clip('hit', who: {0: ('attack', 0)});
    await clip('battleIdle', secs: 0.5);
    await clip('hit', who: {1: ('attack', 0)});
    await clip('ko', secs: 5.0);
  }, timeout: const Timeout(Duration(minutes: 12)));
}
