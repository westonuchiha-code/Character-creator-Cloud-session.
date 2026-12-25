// The lighting set: its looks, shot set-ups and fixtures, what they do to
// a scene, and the exported files read back.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lighting_kit/lighting_kit.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final all = [...lightingLooks, ...lightingShots];

  test('the looks the owner named are all there, each id once', () {
    final ids = [for (final l in all) l.id];
    expect(ids.toSet().length, ids.length);
    for (final id in [
      'goldenHour',
      'overcast',
      'harshNoon',
      'moonlight',
      'neonNight',
      'rain',
      'fog',
      'sunsetBacklight',
      'torchlight',
      'spookyGreen',
      'underwater',
      'stageSpotlight',
      'sideLight',
      'flashback',
      'portrait',
      'threePoint',
      'silhouette',
    ]) {
      expect(lightingLookById(id), isNotNull, reason: id);
    }
    final fixtures = [for (final f in lightFixtures) f.id];
    expect(fixtures.toSet().length, fixtures.length);
    for (final id in ['campfire', 'tv', 'policeBar', 'clubSpots', 'strobe']) {
      expect(lightFixtureById(id), isNotNull, reason: id);
    }
    for (final l in all) {
      expect(l.label, isNotEmpty);
      expect(l.about, isNotEmpty);
      expect(
        l.more.length,
        lessThanOrEqualTo(Scene.maxMoreSuns - 1),
        reason: l.id,
      );
      expect({for (final m in l.more) m.name}.length, l.more.length);
      expect({for (final m in l.lights) m.name}.length, l.lights.length);
      expect(['dawn', 'day', 'dusk', 'night'], contains(l.time));
    }
    for (final l in lightingShots) {
      expect(l.group, 'shot');
      expect(l.frame, LookFrame.camera);
    }
  });

  test('the export reads back the same, from the written files', () async {
    final dir = Directory.systemTemp.createTempSync('lighting');
    addTearDown(() => dir.deleteSync(recursive: true));
    final paths = writeLightingSet(dir);
    expect(paths.map((p) => p.split(Platform.pathSeparator).last), [
      'lighting.json',
      'shadow_blots.png',
    ]);
    final j = jsonDecode(File(paths[0]).readAsStringSync()) as Map;
    expect(j['kind'], 'lighting_set');
    expect(j['version'], 1);
    final (looks, shots, fixtures) = readLightingSet(j);
    expect(looks.length, lightingLooks.length);
    expect(shots.length, lightingShots.length);
    expect(fixtures.length, lightFixtures.length);
    // Every number of every look, shot and fixture survives the trip.
    for (final (i, l) in looks.indexed) {
      expect(jsonEncode(l.toJson()), jsonEncode(lightingLooks[i].toJson()));
    }
    for (final (i, l) in shots.indexed) {
      expect(jsonEncode(l.toJson()), jsonEncode(lightingShots[i].toJson()));
    }
    for (final (i, f) in fixtures.indexed) {
      expect(jsonEncode(f.toJson()), jsonEncode(lightFixtures[i].toJson()));
    }
    // A look read back lights a scene as the look itself does.
    for (final (i, l) in [...looks, ...shots].indexed) {
      final a = Scene(), b = Scene();
      applyLook(a, all[i], time: 1.3, cameraTurn: 140);
      applyLook(b, l, time: 1.3, cameraTurn: 140);
      expect(_state(b), _state(a), reason: l.id);
    }
    // The shadows' picture: a real PNG of the size the JSON says, dark
    // in each blot's middle, white at its rim.
    final shadow = j['shadow'] as Map;
    final codec = await ui.instantiateImageCodec(
      File(paths[1]).readAsBytesSync(),
    );
    final img = (await codec.getNextFrame()).image;
    final size = shadow['blotSize'] as int;
    final blots = (shadow['blots'] as List).length;
    expect(blots, ShadowBlot.values.length);
    expect((img.width, img.height), (size, size * blots));
    final px = (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    for (var b = 0; b < blots; b++) {
      final mid = ((b * size + size ~/ 2) * size + size ~/ 2) * 4;
      final rim = ((b * size + size ~/ 2) * size) * 4;
      expect(px.getUint8(mid), lessThan(100), reason: 'blot $b');
      expect(px.getUint8(mid + 2), greaterThan(px.getUint8(mid)));
      expect(px.getUint8(rim), 255, reason: 'blot $b rim');
    }
  });

  test('a look goes on a scene and comes off without a trace', () {
    for (final l in all) {
      final scene = Scene(
        sky: 0xFF123456,
        ambient: 0xFF654321,
        sunColor: 0xFFABCDEF,
        fogColor: 0xFF0F0E0D,
        fogNear: 7,
        fogFar: 77,
      );
      final lamp = PointLight(position: Vector3(1, 2, 3), intensity: 0.7);
      scene.lights.add(lamp);
      final before = _state(scene);
      final rig = applyLook(scene, l);
      rig.adoptLamps([lamp]);
      rig.update(0.37);
      expect(scene.ambient, l.ambient, reason: l.id);
      expect(scene.lights.length, 1 + l.lights.length);
      expect(scene.lights.first, lamp, reason: 'the place keeps its lamps');
      if (l.sky != null) expect(scene.sky, l.sky!.top);
      if (l.fog?.near == null) expect(scene.fogNear, 7);
      rig.remove();
      expect(_state(scene), before, reason: l.id);
    }
  });

  test('directions: where a light comes from', () {
    expect(fromDirection(0, 0).z, closeTo(-1, 1e-9));
    expect(fromDirection(90, 0).x, closeTo(1, 1e-9));
    expect(fromDirection(180, 0).z, closeTo(1, 1e-9));
    expect(fromDirection(0, 90).y, closeTo(1, 1e-9));
    expect(turnOf(Vector3(0, 1, 5), Vector3.zero()), closeTo(180, 1e-9));
    expect(turnOf(Vector3(5, 1, 0), Vector3.zero()), closeTo(90, 1e-9));
    // The creators' own sun, written as a look.
    final scene = Scene();
    applyLook(scene, clearDay);
    final own = Vector3(-0.3, -1, -0.5).normalized();
    expect((scene.sunDirection - own).length, lessThan(0.02));
  });

  test('a shot set-up turns with the camera, a look stays in the place', () {
    Vector3 sun(LightingLook l, double cameraTurn) {
      final s = Scene();
      applyLook(s, l, cameraTurn: cameraTurn);
      return s.sunDirection;
    }

    expect((sun(goldenHour, 180) - sun(goldenHour, 90)).length, lessThan(1e-9));
    final a = sun(threePoint, 180), b = sun(threePoint, 90);
    expect((a - b).length, greaterThan(0.5));
    // (A quarter turn of the camera: the key a quarter turn round.)
    expect(b.x, closeTo(a.z, 1e-9));
    expect(b.z, closeTo(-a.x, 1e-9));
    // The key stays on the camera's side.
    for (final turn in [0.0, 90.0, 180.0, 270.0]) {
      final toCamera = fromDirection(turn, 0);
      expect(-sun(threePoint, turn).dot(toCamera), greaterThan(0.3));
    }
  });

  test('lights round the subject scale with it', () {
    final small = Scene(), big = Scene();
    applyLook(
      small,
      torchlight,
      subject: LightSubject(Vector3(0, 0.5, 0), 0.5),
    );
    applyLook(big, torchlight, subject: LightSubject(Vector3(10, 2, 0), 2));
    final a = small.lights.first, b = big.lights.first;
    expect(b.range, closeTo(a.range * 4, 1e-9));
    expect(
      (b.position - Vector3(10, 2, 0)).length,
      closeTo((a.position - Vector3(0, 0.5, 0)).length * 4, 1e-9),
    );
    final s = LightSubject.standing(
      Vector3(1, 0, 1),
      width: 1.5,
      height: 1.4,
      depth: 3.4,
    );
    expect(s.radius, 1.7);
    expect(s.center.y, 0.7);
  });

  test('changing lights: flicker, pulse, strobe, steps, cycle, spin', () {
    const fire = LightAnim.flicker(depth: 0.4);
    var lo = 9.0, hi = 0.0;
    for (var t = 0.0; t < 5; t += 0.013) {
      final v = fire.levelAt(t);
      lo = v < lo ? v : lo;
      hi = v > hi ? v : hi;
    }
    expect(lo, greaterThanOrEqualTo(0.6 - 1e-9));
    expect(hi, lessThanOrEqualTo(1 + 1e-9));
    expect(hi - lo, greaterThan(0.25), reason: 'it moves');
    expect(const LightAnim.pulse(depth: 0.6).levelAt(0), closeTo(1, 1e-9));
    expect(const LightAnim.pulse(depth: 0.6).levelAt(0.5), closeTo(0.4, 1e-9));
    // A police bar: the two never on together, each flashes twice.
    final bar = lightFixtureById('policeBar')!;
    final red = bar.lights[0].anim!, blue = bar.lights[1].anim!;
    var redOn = 0, blueOn = 0, flips = 0, was = 0.0;
    for (var t = 0.0; t < 1 / red.rate; t += 0.001) {
      final r = red.levelAt(t), b = blue.levelAt(t);
      expect(r + b, lessThanOrEqualTo(1));
      if (r > 0.5) redOn++;
      if (b > 0.5) blueOn++;
      if (r != was) flips++;
      was = r;
    }
    expect(redOn, greaterThan(100));
    expect(blueOn, greaterThan(100));
    expect(flips, 4, reason: 'on, off, on, off');
    // A television: held, then a jump; the same every run.
    const tv = LightAnim.steps(rate: 4, colours: [1, 2, 3]);
    expect(tv.levelAt(0.01), tv.levelAt(0.24));
    expect(tv.levelAt(0.01), isNot(tv.levelAt(0.26)));
    expect([1, 2, 3], contains(tv.colourAt(0.3, 9)));
    // Club colours: each in turn, blended between.
    const club = LightAnim.cycle([0xFFFF0000, 0xFF0000FF], rate: 1);
    expect(club.colourAt(0, 0), 0xFFFF0000);
    expect(club.colourAt(1, 0), 0xFF0000FF);
    expect(club.colourAt(0.5, 0), 0xFF800080);
    // In a scene: the rig drives strength, colour and a beacon's beam.
    final scene = Scene();
    final rig = placeFixture(
      scene,
      lightFixtureById('beacon')!,
      at: Vector3(0, 2, 0),
    );
    final beam = scene.lights.first as SpotLight;
    final d0 = beam.direction.clone();
    rig.update(0.25 / 1.2);
    expect(beam.direction.dot(d0), lessThan(0.2), reason: 'a quarter turn');
    rig.update(1 / 1.2);
    expect((beam.direction - d0).length, lessThan(1e-6), reason: 'once round');
    placeFixture(
      scene,
      lightFixtureById('campfire')!,
      at: Vector3.zero(),
      into: rig,
    );
    final fireLight = scene.lights[2];
    final seen = <double>{};
    for (var t = 0.0; t < 1; t += 0.1) {
      rig.update(t);
      seen.add(fireLight.intensity);
    }
    expect(seen.length, greaterThan(5));
    rig.remove();
    expect(scene.lights, isEmpty);
  });

  test('a place\'s lamps flicker under torchlight and get their own back', () {
    final scene = Scene();
    final lamps = [
      for (var i = 0; i < 3; i++)
        PointLight(position: Vector3(i * 2.0, 2, 0), intensity: 1.2),
    ];
    scene.lights.addAll(lamps);
    final rig = applyLook(scene, torchlight)..adoptLamps(lamps);
    rig.update(0.4);
    expect(
      lamps.map((l) => l.intensity).toSet().length,
      3,
      reason: 'out of step',
    );
    for (final l in lamps) {
      expect(l.intensity, inInclusiveRange(1.2 * 0.6, 1.2));
    }
    rig.remove();
    expect(lamps.map((l) => l.intensity), [1.2, 1.2, 1.2]);
    expect(scene.lights, lamps);
  });

  test('blending two looks', () {
    final a = goldenHour, b = moonlight;
    expect(LightingLook.lerp(a, b, 0), a);
    expect(LightingLook.lerp(a, b, 1), b);
    final m = LightingLook.lerp(a, b, 0.5);
    expect(m.ambient, mixColour(a.ambient, b.ambient, 0.5));
    expect(m.sun.height, closeTo((a.sun.height + b.sun.height) / 2, 1e-9));
    // (The short way round: 250 to 120 goes back through 185.)
    expect(m.sun.turn, closeTo(185, 1e-9));
    expect(m.shadow.strength, closeTo(0.475, 1e-9));
    // A light only one of them has fades in.
    final t = LightingLook.lerp(clearDay, torchlight, 0.25);
    expect(t.lights.length, 2);
    expect(t.lights.first.intensity, closeTo(1.7 * 0.25, 1e-9));
    final s = Scene();
    applyLook(s, m);
    expect(s.ambient, m.ambient);
  });

  test('shadows: short at noon, long and away from a low sun, none in a silhouette', () {
    ShadowPlace at(LightingLook l, {double turn = 0}) =>
        shadowPlace(l, width: 0.6, height: 1.7, depth: 0.4, turn: turn)!;
    final noon = at(harshNoon), gold = at(goldenHour), cloud = at(overcast);
    expect(noon.blot, ShadowBlot.roundFirm);
    expect(cloud.blot, ShadowBlot.roundSoft);
    expect(noon.strength, greaterThan(gold.strength));
    expect(gold.strength, greaterThan(cloud.strength));
    expect(gold.width, greaterThan(noon.width * 2));
    // The golden-hour sun is at turn 250 (from -x, a little toward +z):
    // the shadow slides the other way.
    expect(gold.dx, greaterThan(0.5));
    expect(gold.dz, lessThan(0));
    expect((cloud.dx, cloud.dz), (0, 0));
    // Turned with the thing: in its own space the slide turns back.
    final turned = at(goldenHour, turn: 90);
    expect(turned.dz, closeTo(-gold.dx, 1e-9));
    expect(turned.dx, closeTo(gold.dz, 1e-9));
    expect(shadowPlace(silhouette, width: 1, height: 1, depth: 1), isNull);
    final car = shadowPlace(
      showroom,
      width: 1.5,
      height: 1.4,
      depth: 3.4,
      box: true,
    )!;
    expect(car.blot, ShadowBlot.boxSoft);
    expect(car.depth, greaterThan(car.width * 2));
  });

  test('a shadow node: a flat piece under the thing, multiplied in', () async {
    final img = await shadowImage();
    final node = shadowNode(
      img,
      shadowPlace(goldenHour, width: 0.6, height: 1.7, depth: 0.4)!,
    );
    expect(node.name, 'shadow');
    final m = node.material!;
    expect(m.lit, isFalse);
    expect(m.clear!.tint, goldenHour.shadow.strength);
    expect(m.clear!.cover, 0);
    final p = node.mesh!.positions;
    for (var i = 1; i < p.length; i += 3) {
      expect(p[i], closeTo(shadowLift, 1e-6));
    }
    final uv = node.mesh!.uvs;
    for (var i = 1; i < uv.length; i += 2) {
      expect(uv[i], inInclusiveRange(0, 0.25), reason: 'the soft round blot');
    }
  });

  test('a spotlight\'s pool on the ground: the beam\'s own shape', () {
    final spot = SpotLight(
      position: Vector3(2, 3, 1),
      direction: Vector3(0, -1, 0),
      color: 0xFFFF8000,
      intensity: 2,
      range: 6,
      inner: 20,
      outer: 30,
    );
    // Straight down: a circle of 3 tan 30 round the light's foot.
    final ring = poolOutline(
      spot.position,
      spot.direction,
      30,
      groundY: 0,
      reach: 9,
    );
    for (final (x, z) in ring) {
      final r = Vector3(x - 2, 0, z - 1).length;
      expect(r, closeTo(3 * 0.57735, 1e-6));
    }
    final node = lightPoolNode(spot)!;
    expect(node.position, Vector3(2, 0, 1));
    expect(node.material!.lit, isFalse);
    expect(node.material!.clear!.glow, isTrue);
    // White inside the whole beam, black (adds nothing) at its edge.
    final c = node.mesh!.colors!;
    expect(c.first, 0xFFFFFFFF);
    expect(c.last, 0xFF000000);
    // Its colour: the light's, by its strength on the floor.
    const k = 2 / (1 + 4 * 0.25) * poolShare;
    expect(
      node.material!.color,
      0xFF000000 | (255 * k).round() << 16 | (128 * k).round() << 8,
    );
    // A beam pointing up has none.
    spot.direction = Vector3(0, 1, 0);
    expect(lightPoolNode(spot), isNull);
    // In a rig: there with the look, in step with it, gone with it.
    final scene = Scene();
    final rig = applyLook(scene, clubLights)..addPools(scene.root);
    final pools = scene.root.children.where((n) => n.name == 'light_pool');
    expect(pools.length, 3);
    final first = pools.first.material!.color;
    rig.update(0.6);
    expect(pools.first.material!.color, isNot(first));
    rig.remove();
    expect(scene.root.children, isEmpty);
  });

  test('a look that says the lamps are off turns a place\'s lamps off', () {
    final scene = Scene();
    final lamp = PointLight(position: Vector3.zero(), intensity: 1.3);
    scene.lights.add(lamp);
    final rig = applyLook(scene, stageSpotlight)..adoptLamps([lamp]);
    rig.update(0.5);
    expect(lamp.intensity, 0);
    rig.remove();
    expect(lamp.intensity, 1.3);
    final on = applyLook(scene, moonlight)..adoptLamps([lamp]);
    on.update(0.5);
    expect(lamp.intensity, 1.3);
    on.remove();
  });

  test('the grade: plain changes nothing, a flashback fades to sepia', () {
    final plain = gradeMatrix(const LookGrade());
    expect(
      plain,
      [
        for (var r = 0; r < 4; r++)
          for (var c = 0; c < 5; c++) r == c ? 1.0 : 0.0,
      ].map((v) => closeTo(v, 1e-9)),
    );
    final m = gradeMatrix(flashback.grade!);
    List<double> on(double r, double g, double b) => [
      for (var row = 0; row < 3; row++)
        m[row * 5] * r +
            m[row * 5 + 1] * g +
            m[row * 5 + 2] * b +
            m[row * 5 + 4],
    ];
    final red = on(255, 0, 0), blue = on(0, 0, 255);
    // (A pure red and a pure blue end up much nearer each other, and
    // warm: more red than blue in both.)
    expect((red[0] - blue[0]).abs(), lessThan(120));
    expect(red[0], greaterThan(red[2]));
    expect(blue[0], greaterThan(blue[2] - 60));
  });

  test('the picker steps through none, every look and every shot', () {
    expect(lightingChoices.first, isNull);
    expect(
      lightingChoices.length,
      1 + lightingLooks.length + lightingShots.length,
    );
    // (Round once, forward: every one, and back at none.)
    String? id;
    final seen = <String?>[];
    for (var i = 0; i < lightingChoices.length; i++) {
      seen.add(id);
      id = stepLighting(id, 1);
    }
    expect(id, isNull);
    expect(seen.toSet().length, lightingChoices.length);
    expect(stepLighting(null, -1), lightingShots.last.id);
    expect(stepLighting('no such look', 1), lightingLooks.first.id);
    expect(lightingLabel(null), 'None');
    expect(lightingLabel('goldenHour'), lightingLookById('goldenHour')!.label);
    expect(lightingLabel('no such look'), 'no such look');
  });

  test('a preview puts a look on and takes it off again', () async {
    final blots = await shadowImage();
    final thing = Node(name: 'thing');
    final lamp = PointLight(
      position: Vector3(1, 2, 0),
      color: 0xFFFFE0A0,
      range: 4,
      intensity: 0.8,
    );
    final scene = Scene(sky: 0xFF204060, ambient: 0xFF808080)
      ..root.add(thing)
      ..lights.add(lamp);
    String state() => [
      scene.sky,
      scene.ambient,
      scene.sunColor,
      scene.sunDirection,
      scene.fogColor,
      scene.fogNear,
      scene.fogFar,
      scene.rim,
      scene.moreSuns.length,
      scene.lights.length,
      lamp.intensity,
      lamp.color,
      thing.children.length,
      scene.root.children.length,
    ].toString();
    final before = state();
    final preview = LookPreview(scene);
    for (final look in lightingChoices) {
      preview.show(
        look,
        subject: LightSubject(Vector3(0, 0.9, 0), 0.9),
        lamps: [lamp],
        ground: scene.root,
        under: ShadowUnder(thing, width: 0.5, height: 1.7, depth: 0.3),
        blots: blots,
      );
      expect(preview.look, look);
      if (look != null) {
        expect(scene.ambient, look.ambient);
        // (Its shadow under the thing, where the look has one.)
        expect(thing.children.length, look.shadow.strength > 0 ? 1 : 0);
        if (!look.lampsOn) expect(lamp.intensity, 0, reason: look.id);
        preview.update(0.7, cameraTurn: 140);
        preview.update(1.3, cameraTurn: 100);
        expect(thing.children.length, look.shadow.strength > 0 ? 1 : 0);
      }
    }
    preview.clear();
    expect(state(), before);
  });

  test('a shot set out round the camera follows it round', () {
    final scene = Scene();
    final preview = LookPreview(scene);
    final shot = lightingShots.firstWhere((s) => s.frame == LookFrame.camera);
    preview.show(shot, cameraTurn: 180);
    final a = scene.sunDirection.clone();
    preview.update(0, cameraTurn: 90);
    final b = scene.sunDirection.clone();
    expect((a - b).length, greaterThan(0.3));
    // (The same turn again: left as it is.)
    preview.update(0, cameraTurn: 90.2);
    expect((scene.sunDirection - b).length, lessThan(1e-9));
  });
}

/// Everything a look can change in a scene.
String _state(Scene s) => [
  s.sky,
  s.skyHorizon,
  s.skyGlow,
  s.skyGlowDirection,
  s.skyFadeAngle,
  s.ambient,
  s.sunDirection,
  s.sunColor,
  s.fogColor,
  s.fogNear,
  s.fogFar,
  s.rim == null
      ? null
      : [s.rim!.color, s.rim!.intensity, s.rim!.power, s.rim!.direction],
  for (final m in s.moreSuns) [m.direction, m.color, m.intensity],
  for (final l in s.lights)
    [
      l.position,
      l.color,
      l.range,
      l.intensity,
      if (l is SpotLight) [l.direction, l.inner, l.outer],
    ],
].toString();
