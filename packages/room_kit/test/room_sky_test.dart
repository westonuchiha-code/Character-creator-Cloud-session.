// An outdoor area's sky fade and glow (room_sky.dart): saved with the
// design, kept outdoors only, set on a scene, and in the .glb's extras
// for a game to draw the same sky.
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const _fade = SkyFade(0xFFF2C47C, glow: 0xCCFFD890, glowTurn: 90);

final _yard = const RoomDesign(
  name: 'Late yard',
  width: 12,
  depth: 12,
  floor: 'phGrass',
  outdoor: true,
  sky: 0xFF5C78C8,
).copyWith(skyFade: () => _fade);

void main() {
  test('saved with the design; outdoors only', () {
    final back = RoomDesign.fromJson(_yard.toJson())!;
    expect(back, _yard);
    expect(back.skyFade, _fade);
    expect(repairRoom(_yard).skyFade, _fade);
    // (Indoors there is no sky.)
    expect(repairRoom(_yard.copyWith(outdoor: false)).skyFade, isNull);
    // (An area without one reads as before: one colour.)
    final plain = _yard.copyWith(skyFade: () => null);
    expect(plain.toJson().containsKey('skyFade'), isFalse);
    expect(RoomDesign.fromJson(plain.toJson())!.skyFade, isNull);
  });

  test('set on a scene: the fade, the glow, the fog the horizon', () {
    final s = Scene();
    roomSkyOn(s, _yard);
    expect(s.sky, _yard.sky);
    expect(s.skyHorizon, _fade.horizon);
    expect(s.skyGlow, _fade.glow);
    expect(s.fogColor, _fade.horizon);
    expect(s.skyFadeAngle, skyFadeHeight);
    // (Turned 90°: to the right (+x), a little over the horizon.)
    final g = s.skyGlowDirection!;
    expect(g.x, closeTo(1, 0.02));
    expect(g.y, greaterThan(0.05));
    expect(g.z.abs(), lessThan(1e-6));
    roomSkyOn(s, _yard.copyWith(skyFade: () => null));
    expect(s.skyHorizon, isNull);
    expect(s.skyGlow, isNull);
    expect(s.fogColor, _yard.sky);
  });

  test('in the .glb', () {
    final x = glbJson(exportRoomGlb(_yard))['extras']! as Map;
    expect(x['skyFade'], {
      'horizon': '#F2C47C',
      'glow': '#CCFFD890',
      'glowTurn': 90.0,
      'glowHeight': skyGlowHeight,
      'fadeHeight': skyFadeHeight,
    });
    expect(RoomDesign.fromJson(x['design'])!.skyFade, _fade);
  });
}
