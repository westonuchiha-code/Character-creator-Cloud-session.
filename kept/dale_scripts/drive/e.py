p='test/car_lamps_test.dart'; s=open(p).read()
i=s.index("      // (The export's own cone"); j=s.index("      final scene = Scene();")
s=s[:i]+"""      const tuning = LampTuning();
      final lights = CarLampLights(lamps);
"""+s[j:]
a="expect(now(), hasLength(4), reason: 'two head, two tail');"
assert a in s
s=s.replace(a,"expect(now(), hasLength(5), reason: 'two head, their spill, two tail');")
i=s.index("          final from = at + turned.rotate(h.position);"); j=s.index("      double red() =>")
s=s[:i]+"""          // Over the lamp, aimed at the road as far off as it reaches.
          final up = h.position + const Vec3(0, 6.5, 0);
          final l = now().singleWhere(
            (l) => (_v(l.position) - at - turned.rotate(up)).length < 1e-4,
          );
          final way = turned.unrotate(_v(l.direction));
          final meets = up + way * (up.y / -way.y);
          expect(meets.z - up.z, closeTo(b.range, 0.1));
          expect(meets.x, closeTo(h.position.x, 0.1));
          expect(l.range, closeTo(b.range * tuning.reach, 1e-6));
          expect(l.outer, closeTo(b.cone * tuning.wide, 1e-6));
          expect(l.inner, 0, reason: 'it fades from its middle: no edge');
          expect(l.intensity, closeTo(b.strength * tuning.power, 0.01));
        }
      }
"""+s[j:]
s=s.replace("expect(now(), hasLength(6));","expect(now(), hasLength(7));")
i=s.index("  test('raised, a headlamp"); j=s.index("  test(",i+10)
s=s[:i]+"""  test('the road is lit to race by, and nothing near burns out', () {
    final lamps = carLampsOf(
      'car_hotHatch',
      GlbFile.parse(exportBytes('car_hotHatch')),
    );
    // The hour's light at night on the tracks.
    const night = 0xFF363A4B;
    for (final tuning in const [LampTuning(), LampTuning.cheap()]) {
      final lights = CarLampLights(lamps, tuning: tuning);
      final scene = Scene();
      lights.shine(
        scene,
        on: true,
        brake: false,
        reverse: false,
        at: Vec3.zero,
        turned: Quat.identity,
        kmh: 100,
        onThings: night,
      );
      expect(lights.lit, tuning.merged ? 2 : 5);
      // How many times brighter a place is than with no lamps (engine3d's
      // own sum).
      double at(Vec3 p, Vec3 n) {
        var sum = 1.0;
        for (final l in scene.lights.cast<SpotLight>()) {
          final to = _v(l.position) - p, d = to.length, r = d / l.range;
          final inner = math.cos(l.inner * math.pi / 180);
          final outer = math.cos(l.outer * math.pi / 180);
          final c = -to.dot(_v(l.direction)) / d;
          sum +=
              l.intensity *
              math.max(0, n.dot(to) / d) /
              (1 + 4 * r * r) *
              ((c - outer) / (inner - outer)).clamp(0.0, 1.0);
        }
        return sum;
      }

      double road(double z, [double x = 0]) => at(Vec3(x, 0, z), Vec3.unitY);
      final shown = [
        for (final z in [6.0, 10.0, 20.0, 30.0, 45.0, 60.0, 80.0])
          '${z.round()} m ${road(z).toStringAsFixed(1)}',
      ];
      // ignore: avoid_print
      print('the road, times brighter: ${shown.join(', ')}');
      expect(road(30), greaterThan(2.2));
      expect(road(60), greaterThan(1.5));
      expect(road(80), greaterThan(1.25));
      expect(road(20, 6), greaterThan(1.8), reason: 'the verge');
      // No edge: never a big step from one metre to the next.
      for (var z = 4.0; z < 100; z++) {
        expect(road(z + 1) / road(z), inInclusiveRange(0.8, 1.3), reason: '$z');
      }
      // A board facing the car: at most about twice its look by day.
      for (var z = 6.0; z < 100; z++) {
        final lit = at(Vec3(0, 1.2, z), const Vec3(0, 0, -1));
        expect(lit * 0x3A / 255, lessThan(2.3), reason: '$z m');
      }
    }
  });

"""+s[j:]
s=s.replace("expect(s.scene.lights, hasLength(4));","expect(s.scene.lights, hasLength(5));")
open(p,'w').write(s)

p='tool/night_shots_test.dart'; s=open(p).read()
i=s.index("  const own = LampTuning();"); j=s.index("  return s;\n}",i)
s=s[:i]+s[j:]
s=s.replace("""        ('two headlamps', true, 0.0),
        ('and the tail lamps', true, 0.4),
      ];""","""        ('all five lights', true),
        ('LampTuning.cheap', true),
      ];""").replace("('no beams', false, 0.0),","('no beams', false),")
a="..lamps.tuning = LampTuning(rear: ways[k].$3);"
assert a in s
s=s.replace(a,"..lamps.tuning = k == 2\n              ? const LampTuning.cheap()\n              : const LampTuning();")
s=s.replace("  make('town', () async {","""  make('bends', () async {
    final shots = <(ui.Image, String)>[];
    final s = await _open('ridge_run', 'car_roadster', 22);
    final line = s.track!.racingLine;
    for (final at in const String.fromEnvironment(
      'AT',
      defaultValue: '0.12,0.3,0.5,0.7',
    ).split(',').map(double.parse)) {
      await put(s, line, at, 100, seconds: 0.5);
      shots.add((
        await shoot(s, r, width: 1280, height: 720),
        'Ridge run, night, ${(at * 100).round()}% of the way, '
            '${s.car.speedKmh.round()} km/h, high beam',
      ));
    }
    s.place.leave();
    await sheet('$_out/lights_ridge_night.png', shots);
  });

  make('town', () async {""",1)
s=s.replace("'ridge,town,lamps,cost'","'ridge,bends,town,lamps,cost'").replace("SHEETS=ridge,town,lamps,cost]","SHEETS=ridge,bends,town,lamps,cost]")
open(p,'w').write(s)
