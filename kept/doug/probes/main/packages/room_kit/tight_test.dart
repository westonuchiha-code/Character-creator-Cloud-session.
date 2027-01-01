import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';
void main() => test('t', () { for (final r in roomSamples) { for (final order in [BattleSide.values, BattleSide.values.reversed.toList()]) {
  final w = Stopwatch()..start(); var b = RoomBattle.standard(r); final t0 = w.elapsedMilliseconds;
  for (final side in order) while (b.spotsOf(side).length < side.max) { final s = b.nextSpotOf(r, side); if (s == null) break; b = b.withSpots(side, [...b.spotsOf(side), s]); }
  print('T ${r.name} ${r.widthM}x${r.depthM} std $t0 all ${w.elapsedMilliseconds}ms n ${[for (final s in BattleSide.values) b.spotsOf(s).length]} warns ${[for (final s in BattleSide.values) b.spotsOf(s).where((x) => battleSideSpotTaken(r, b, x, s)).length]} huge ${b.huge}');
 }}}, timeout: const Timeout(Duration(minutes: 5)));
