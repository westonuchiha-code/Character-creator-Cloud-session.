import 'dart:io'; import 'dart:math' as math; import 'dart:ui' as ui;
import 'package:creature_collector/src/battle/monsters.dart';
import 'package:creature_collector/src/game/input.dart';
import 'package:creature_collector/src/game/play_page.dart';
import 'package:creature_collector/src/game/session.dart';
import 'package:creature_collector/src/scene/battle_view.dart';
import 'package:creature_collector/src/scene/world_view.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/widgets.dart' show Size;
import 'package:flutter_test/flutter_test.dart';
import 'support/files.dart';
void main() { TestWidgetsFlutterBinding.ensureInitialized(); test('n', () async { await GpuRenderer.prepare(); final r = GpuRenderer();
  final s = Session(await WorldView.load(exported), await BattleView.load(exported, partners))..shape(const Size(960, 600), () => const []);
  final w = s.world; w.story..clockSet = true..momCalled = true..you = 'Nico'..rival = 'Dex'; w.clock.set(11, 0);
  final road = w.places['road_1']!;
  // Every patch: is the middle of the fight level, and near?
  var far = 0.0, steep = 0.0; 
  for (final (x, z, _) in road.tall) { final y = road.solids.floorBelow(x, z, 30)?.y; if (y == null || x.abs() > 51) continue; final (a, b) = road.roomBy(x, y, z); final h = road.solids.floorBelow(a, b, y + 1.2)!.y; far = math.max(far, math.sqrt(math.pow(a - x, 2) + math.pow(b - z, 2)));
    for (final (dx, dz) in const [(-1.4, 1.1), (1.4, -1.1)]) { final k = road.solids.floorBelow(a + dx, b + dz, h + 1)?.y ?? -99; if ((k - h).abs() > steep) { steep = (k - h).abs(); print('NN steep $steep at $a $b'); } } }
  print('NN patches ${road.tall.length} far $far');
  var n = 0;
  for (final i in [120]) { final (x, z, _) = road.tall[i]; w..box = null..fight = null; w.goTo('road_1', 'start_0'); w.picked('waterCrab'); w.story.won = true;
    w.goTo('road_1', 'start_0'); w.you..x = x..z = z..y = road.solids.floorBelow(x, z, 30)!.y; s.advance(1/60, const Asked());
    w.fight = (mine: w.team.first!, theirs: Monster('poisonMushroom', 3), wild: true, warden: null, others: const []);
    for (var k = 0; k < 60 * 5; k++) { s.advance(1/60, const Asked()); }
    final img = await r.renderImage(s.scene, s.camera, worldOptions, width: 1200, height: 750);
    File('/tmp/scratch/fight${n++}.png').writeAsBytesSync((await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List()); print('NN fight at ${w.you.y}'); 
    while (s.battle != null && false) {} 
    break; }
}, timeout: const Timeout.factor(6)); }
