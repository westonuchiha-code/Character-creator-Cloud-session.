p='packages/room_kit/test/platforms_test.dart'; s=open(p).read()
m="    test('a yard has no ceiling: up over its walls, no headroom', () {"
assert s.count(m)==1
s=s.replace(m,"""    RoomPlatform low(
      double top, {
      PlatformKind kind = PlatformKind.glide,
      PlatformMade made = PlatformMade.stone,
    }) => RoomPlatform.of(made, kind).copyWith(top: top);

    test('level with the floor, or lower: every kind and make, exported', () {
      for (final made in PlatformMade.values) {
        for (final kind in PlatformKind.values) {
          for (final top in const [0.0, -1.5]) {
            // (A hung one: from a ceiling its chains reach.)
            final hung = kind == PlatformKind.swing || kind == PlatformKind.drop;
            var p = low(top, kind: kind, made: made);
            if (hung) {
              p = p.copyWith(motion: p.motion.copyWith(hang: 12, rise: 12));
            }
            final who = '${made.name} ${kind.name} $top';
            final n = put(over(sky: !hung), p);
            final o = n.objects.single;
            expect(o.platform!.top, top, reason: who);
            expect(roomObjectType(o.type), isNotNull, reason: who);
            // (Saved, read back and made whole: as it was.)
            expect(repairRoom(n).objects, n.objects, reason: who);
            final again = RoomDesign.fromJson(jsonDecode(jsonEncode(n)));
            expect(again!.objects.single, o, reason: who);
            if (made != PlatformMade.stone) continue;
            final glb = json(exportRoomGlb(n));
            final nodes = (glb['nodes']! as List).cast<Map>();
            final e =
                nodes.firstWhere((e) => e['name'] == 'obj_${o.id}')['extras']
                    as Map;
            expect((e['motion'] as Map)['rest'], [0, top, 0], reason: who);
            final it = nodes.firstWhere(
              (e) => e['name'] == '${o.id}_platform',
            );
            final y = (it['translation'] as List?)?[1] as num? ?? 0;
            final up = kind == PlatformKind.drop ? o.platform!.motion.rise : 0;
            expect(y, closeTo(top + up, 1e-3), reason: who);
          }
        }
      }
    });

    test('on a floor, a pit\\'s edge or its stairs its underside stays up', () {
      double top(RoomDesign d, int x, int z, [double at = -1]) {
        final o = platformObject(low(at));
        final (n, why) = placeObject(d, o.type, x, z, 0, id: 'p', from: o);
        expect(why, isNull);
        return n!.objects.single.platform!.top;
      }

      final thick = PlatformMade.stone.thick;
      expect(top(over(), 2, 2), thick);
      expect(top(over(), 10, 18), thick);
      expect(top(over(), 12, 18), -1);
      // (No lower than the pit's floor.)
      expect(top(over(deep: 2), 18, 18, -9), closeTo(thick - 2, 0.011));
      expect(top(over(bottomless: true), 18, 18, -9), -9);
      // Moved off the pit it comes up; the pit filled in, too.
      final n = put(over(), low(-1));
      final o = n.objects.single;
      final (off, _) = placeObject(n, o.type, 2, 2, 0, id: o.id, from: o);
      expect(off!.objects.single.platform!.top, thick);
      final filled = repairRoom(n.copyWith(pits: const []));
      expect(filled.objects.single.platform!.top, thick);
      // Stairs down into the pit: up over them, and in a low one's way.
      final deep = over(deep: 2);
      final stairs = repairRoom(
        deep.withPit(
          deep.pits.single.copyWith(
            stairs: const [
              RoomStair(id: 's', side: RoomWall.left, at: 6, width: 4),
            ],
          ),
        ),
      );
      expect(stairs.pits.single.stairs, hasLength(1));
      expect(top(stairs, 12, 18), thick);
      final m = PlatformMotion(to: (-4, 0, 0));
      double kept(RoomDesign d) {
        final o = platformObject(low(-0.5).copyWith(motion: m));
        final n = placeObject(d, o.type, 23, 18, 0, id: 'p', from: o).$1!;
        return platformKept(n, n.objects.single);
      }

      expect(kept(deep), 1);
      expect(kept(stairs), lessThan(1));
    });

    test('a lift from the pit\\'s floor up to the floor\\'s level', () {
      final p = low(-5.5).copyWith(motion: PlatformMotion(to: (0, 5.5, 0)));
      final n = put(over(), p);
      expect(platformKept(n, n.objects.single), 1);
      final w = WalkMap(n);
      final (x, _, z, _) = objectPlacement(n, n.objects.single);
      expect(w.surfaces(x, z), contains(closeTo(-5.5, 1e-6)));
      var high = -9.0;
      var y = -5.5;
      for (var i = 0; i < 60 * 30; i++) {
        final c = w.carried(1 / 60, x, z, y);
        expect(c.fell, isFalse);
        y = c.y;
        high = math.max(high, y);
      }
      expect(high, closeTo(0, 0.01));
    });

    group('walked on', () {
      /// The moat bridged from its left side to its right by tiles level
      /// with the floor.
      RoomDesign bridge(PlatformKind kind) {
        var d = over();
        for (var x = 12; x < 28; x += 4) {
          final o = platformObject(low(0, kind: kind));
          final (n, why) = placeObject(d, o.type, x, 18, 0, from: o);
          expect(why, isNull);
          d = n!;
        }
        return d;
      }

      test('a run of tiles is walked like floor, and only over them', () {
        final w = WalkMap(bridge(PlatformKind.crumble));
        var (x, z, y) = (-6.0, 0.0, 0.0);
        for (var i = 0; i < 200; i++) {
          (x, z, y) = w.move(x, z, y, 0.06, 0);
          expect(y, 0);
        }
        expect(x, greaterThan(5));
        // Beside them there is only the pit.
        expect(w.standAt(0, 3, 0), isNull);
        final (_, side, _) = w.move(0, 0, 0, 0, 3);
        expect(side, lessThan(1));
      });

      test('one gives way underfoot, and comes back', () {
        final w = WalkMap(bridge(PlatformKind.crumble));
        final (x, z) = (1.0, 0.0);
        var fell = -1.0;
        for (var i = 0; i < 60 * 10 && fell < 0; i++) {
          if (w.carried(1 / 60, x, z, 0).fell) fell = i / 60;
        }
        expect(fell, greaterThan(0.1));
        expect(w.standAt(x, z, 0), isNull);
        for (var i = 0; i < 60 * 30; i++) {
          w.unridden(1 / 60);
        }
        expect(w.standAt(x, z, 0), 0);
      });

      test('it carries whoever stands on it, and turns them', () {
        final glide = put(
          over(),
          low(0).copyWith(motion: PlatformMotion(to: (3, 0, 0))),
        );
        final w = WalkMap(glide);
        final (ox, _, oz, _) = objectPlacement(glide, glide.objects.single);
        var (x, z, y) = (ox + 0.4, oz - 0.3, 0.0);
        var far = 0.0;
        for (var i = 0; i < 60 * 12; i++) {
          final c = w.carried(1 / 60, x, z, y);
          expect(c.fell, isFalse);
          (x, z, y) = (c.x, c.z, c.y);
          far = math.max(far, x - ox - 0.4);
        }
        expect(far, closeTo(3, 0.02));
        final turn = put(over(), low(0, kind: PlatformKind.turn));
        final t = WalkMap(turn);
        final (tx, _, tz, _) = objectPlacement(turn, turn.objects.single);
        (x, z, y) = (tx + 0.6, tz, 0);
        var turned = 0.0;
        for (var i = 0; i < 60 * 5; i++) {
          final c = t.carried(1 / 60, x, z, y);
          (x, z, y) = (c.x, c.z, c.y);
          turned += c.turned.abs();
        }
        expect(turned, greaterThan(0.3));
        expect(math.sqrt(math.pow(x - tx, 2) + math.pow(z - tz, 2)), closeTo(0.6, 1e-6));
      });

      test('on a plain floor: under a high one, not through a low one', () {
        final room = over();
        final high = put(
          room,
          RoomPlatform.of(PlatformMade.stone, PlatformKind.blink),
          x: 4,
          z: 4,
        );
        final o = high.objects.single;
        final (x, _, z, _) = objectPlacement(high, o);
        // (Its top 1 m up: too low to go under, too high to step on.)
        expect(WalkMap(high).surfaces(x, z), [1]);
        final up = changePlatform(high, o.id, o.platform!.copyWith(top: 2.5)).$1!;
        expect(WalkMap(up).surfaces(x, z), [0, 2.5]);
        // A step's height: stepped up on.
        final step = changePlatform(high, o.id, o.platform!.copyWith(top: 0.25)).$1!;
        final w = WalkMap(step);
        final (_, _, y) = w.move(x - 2, z, 0, 2, 0);
        expect(y, 0.25);
      });
    });

"""+m)
open(p,'w').write(s)
