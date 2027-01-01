import 'dart:io';
import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wizard_school/src/exports/glb.dart';
import 'package:wizard_school/src/game/input.dart';
import 'package:wizard_school/src/scene/place_view.dart';
import 'package:wizard_school/src/scene/see_past.dart';

import 'support/files.dart';
import 'support/street_player.dart';

/// A camera at ([x], [z]), eye high, looking at ([toX], [toZ]).
Camera _at(double x, double y, double z, double toX, double toZ) => Camera(
  position: Vector3(x, y, z),
  yaw: math.atan2(x - toX, z - toZ),
  pitch: -0.1,
);

void main() {
  late SeePast past;
  late Fading pole;
  late double px, pz;
  setUpAll(() async {
    final glb = await File('assets/exports/street.glb').readAsBytes();
    final place = await PlaceView.load(glb);
    past = SeePast(GlbFile.parse(glb), place.root);
    pole = past.all.firstWhere((f) => f.node.name == 'obj_sfUtilityPole2');
    final (p, _, _) = pole.faces.first;
    px = p.x;
    pz = p.z;
  });

  test('a pole before her fades and is whole again after', () {
    final looks = [
      for (final n in pole.node.byName().values) (n, n.material, n.parts),
    ];
    // (Three metres off, further than what is simply close by.)
    final behind = _at(px, 1.6, pz + 3, px, pz - 2);
    past.look(behind, px, 0, pz - 2, 0.05);
    expect(pole.solid, inExclusiveRange(SeePast.least, 1), reason: 'softly');
    for (var i = 0; i < 60; i++) {
      past.look(behind, px, 0, pz - 2, 1 / 60);
    }
    expect(pole.solid, SeePast.least);
    // She is before it: nothing in the way.
    for (var i = 0; i < 60; i++) {
      past.look(behind, px, 0, pz + 1.5, 1 / 60);
    }
    expect(pole.solid, 1);
    for (final (n, material, parts) in looks) {
      expect(n.material, same(material));
      expect(n.parts, same(parts));
    }
  });

  test('fences and gates never fade', () {
    expect(past.all.where((f) => f.node.name.contains('fc')), isEmpty);
    expect(past.all.length, greaterThan(40));
  });

  test(
    'the man with the monitors fades too, and the camera goes as it did',
    () async {
      final s = (await loadStreetFromDisk()).$1;
      final man = s.seePast!.movers.single;
      StreetPlayer(s).wait(1);
      expect(man.solid, 1);
      final c = _at(s.man.x, 1.8, s.man.z + 3, s.man.x, s.man.z - 2);
      final from = c.position.clone();
      s.seePast!.look(c, s.man.x, 0, s.man.z - 2, 1);
      expect(man.solid, SeePast.least);
      expect(c.position, from);
      s.advance(1, const Asked());
      expect(man.solid, 1);
    },
  );
}
