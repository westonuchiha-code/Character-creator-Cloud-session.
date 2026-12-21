// Snowboards in the skateboard creator: every snow option builds, and
// what makes it a snowboard is in its .glb (read back with the engine's
// own loader and checked).
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ride_kit/ride_kit.dart';

ItemDesign _set(ItemDesign d, RideSlotKind kind, String slot, String id) =>
    skateboardType.slot(kind, slot)!.setIn(d, id);

ItemDesign _snow(ItemDesign d) => _set(d, RideSlotKind.part, 'rideOn', 'snow');

Map _json(Uint8List glb) {
  final len = ByteData.sublistView(glb).getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(glb.sublist(20, 20 + len))) as Map;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final type = skateboardType;
  final base = type.presets.firstWhere((p) => p.name == 'Park Rat');

  test('every shape, length, width, bend, setback and binding builds', () {
    for (final s in allDeckShapes) {
      for (final l in snowLengths) {
        for (final p in type.slot(RideSlotKind.part, 'profile')!.options) {
          for (final bi in type.slot(RideSlotKind.part, 'bindings')!.options) {
            var d = _set(base, RideSlotKind.part, 'shape', s.id);
            d = _set(d, RideSlotKind.part, 'length', l.id);
            d = _set(d, RideSlotKind.part, 'profile', p.id);
            d = _set(d, RideSlotKind.part, 'bindings', bi.id);
            final why = '${s.id} ${l.id} ${p.id} ${bi.id}';
            expect(RideKit.validate(d), isEmpty, reason: why);
            final m = buildRideModel(d);
            final b = BoardSpec(d);
            expect(b.snow, isTrue, reason: why);
            expect(m.wheelRadius, 0, reason: why);
            expect(m.pieces.where((q) => q.wheel), isEmpty, reason: why);
            expect(b.shape.length, closeTo(l.length, 1e-9), reason: why);
            // The bindings sit their length's stance apart.
            final a = m.attach;
            expect(
              a.frontFoot.x - a.backFoot.x,
              closeTo(l.stance, 1e-6),
              reason: why,
            );
            expect(a.stance, snowStanceOf(l.id).id, reason: why);
            for (final q in m.pieces) {
              expect(q.mesh.positions.every((v) => v.isFinite), isTrue);
            }
          }
        }
      }
    }
    for (final w in type.slot(RideSlotKind.style, 'boardWidth')!.options) {
      for (final sb in type.slot(RideSlotKind.style, 'setback')!.options) {
        var d = _set(base, RideSlotKind.style, 'boardWidth', w.id);
        d = _set(d, RideSlotKind.style, 'setback', sb.id);
        expect(RideKit.validate(d), isEmpty);
        final a = buildRideModel(d).attach;
        // Set back: the feet's middle behind the board's.
        final mid = (a.frontFoot.x + a.backFoot.x) / 2;
        // (Its setback is for a 1.5 m board, scaled to its length.)
        final l = BoardSpec(d).shape.length;
        expect(
          mid,
          closeTo(-snowSetbacks[sb.id]! * l / 1.5, 1e-6),
          reason: sb.id,
        );
      }
    }
  });

  test('a snow-only shape cannot take trucks: repair puts it on snow', () {
    final twin = _set(type.start, RideSlotKind.part, 'shape', 'twinSki');
    final onWheels = _set(twin, RideSlotKind.part, 'rideOn', 'wheels');
    expect(RideKit.validate(onWheels), isNotEmpty);
    final fixed = RideKit.repair(onWheels);
    expect(fixed.parts['rideOn'], 'snow');
    expect(RideKit.validate(fixed), isEmpty);
    expect(BoardSpec(fixed).snow, isTrue);
  });

  test('a street deck with no snow choices is exactly as it was', () {
    for (final p in type.presets.where((p) => p.parts['rideOn'] == null)) {
      // (Its JSON gains none of the snowboard's parts or colours.)
      final json = jsonEncode(RideKit.repair(p).toJson());
      for (final id in ['rideOn', 'length', 'profile', 'bindings']) {
        expect(json, isNot(contains('"$id"')), reason: p.name);
      }
      expect(BoardSpec(p).snow, isFalse);
    }
  });

  test('street decks and snowboards mix both ways', () {
    // A snowboard shape on trucks: a street deck's size, four wheels.
    for (final s in snowShapes.where((s) => !s.snowOnly)) {
      final d = _set(
        _set(type.start, RideSlotKind.part, 'shape', s.id),
        RideSlotKind.part,
        'rideOn',
        'wheels',
      );
      expect(RideKit.validate(d), isEmpty, reason: s.id);
      final m = buildRideModel(d);
      expect(m.pieces.where((q) => q.wheel), hasLength(4), reason: s.id);
      expect(
        BoardSpec(d).shape.length,
        deckShape('popsicle').length,
        reason: s.id,
      );
      expect(m.attach.stance, stanceOfShape('popsicle').id, reason: s.id);
      expect(stanceOfShape('popsicle').shapes, contains(s.id));
    }
    // A street deck on snow: longer, bent, in bindings; its outline kept.
    for (final s in deckShapes) {
      final d = _snow(_set(type.start, RideSlotKind.part, 'shape', s.id));
      expect(RideKit.validate(d), isEmpty, reason: s.id);
      final b = BoardSpec(d);
      expect(b.snow, isTrue);
      expect(b.shape.length, greaterThan(s.length * 1.3), reason: s.id);
      expect(b.shape.outline, s.outline, reason: s.id);
      expect(b.shape.tailNotch, s.tailNotch, reason: s.id);
      expect(b.shape.bend, isNotNull);
      expect(buildRideModel(d).wheelRadius, 0);
    }
  });

  test('a snowboard .glb says it is one and comes back whole', () async {
    for (final p in type.presets.where((p) => BoardSpec(p).snow)) {
      final m = buildRideModel(p, FacetLook.r480);
      final glb = exportRideGlb(m);
      final json = _json(glb);
      final extras = json['extras'] as Map;
      expect(extras['wheelRadius'], isNull, reason: p.name);
      final sn = extras['snowboard'] as Map;
      final b = BoardSpec(p);
      expect(sn['bindings'], b.bindings, reason: p.name);
      expect(sn['profile'], b.profile);
      expect((sn['length'] as num).toDouble(), closeTo(b.shape.length, 1e-3));
      expect((sn['width'] as num).toDouble(), closeTo(b.shape.width, 1e-3));
      final yaw = sn['bindingYaw'] as Map;
      expect(yaw['front'], bindingYaw.$1);
      expect(yaw['back'], bindingYaw.$2);
      final stance = rideStances.firstWhere((c) => c.id == extras['stance']);
      expect(stance.bound, isTrue);
      expect(
        (sn['stanceWidth'] as num).toDouble(),
        closeTo(m.attach.frontFoot.x - m.attach.backFoot.x, 1e-3),
      );
      expect(
        (sn['pivotBack'] as num).toDouble(),
        closeTo(stance.pivotBack, 1e-3),
      );
      // The feet, nose +Z in the file: front ahead, on the bindings.
      final front = (extras['frontFoot'] as List).cast<num>();
      final back = (extras['backFoot'] as List).cast<num>();
      expect(
        front[2] - back[2],
        closeTo(m.attach.frontFoot.x - m.attach.backFoot.x, 1e-3),
      );
      // The design (every snow choice) comes back out of the file.
      expect(
        ItemDesign.fromJson(extras['design']).toJson(),
        p.toJson(),
        reason: p.name,
      );
      // And the engine loads it: the deck and the bindings are there,
      // no wheels.
      final node = await loadGltf(glb, name: p.name);
      final names = <String>{};
      void walk(Node n) {
        names.add(n.name);
        n.children.forEach(walk);
      }

      walk(node);
      expect(names, containsAll(['deckTop', 'deckBottom', 'bindings']));
      expect(names.where((n) => n.contains('Wheel')), isEmpty);
      if (b.shape.gap > 0) expect(names, contains('crossPlates'));
      if (b.extras.contains('fins')) expect(names, contains('fins'));
    }
  });

  test('snowboard stance classes: one per length, bound in', () {
    final bound = rideStances.where((c) => c.bound).toList();
    expect(bound, hasLength(snowLengths.length));
    for (final l in snowLengths) {
      final c = snowStanceOf(l.id);
      expect(c.bound, isTrue);
      expect(c.widest, closeTo(l.stance, 1e-9));
      expect(c.narrowest, closeTo(l.stance, 1e-9));
      expect(c.pivotBack, closeTo((l.length - l.stance) / 2, 1e-9));
      // Every shape rides in it on snow.
      expect(c.shapes, containsAll(allDeckShapes.map((s) => s.id)));
      final j = c.toJson();
      expect(j['bound'], isTrue);
      expect(j['deckY'], c.deckY);
    }
    // The street classes are not bound and say nothing of it.
    for (final c in rideStances.where((c) => !c.bound)) {
      expect(c.toJson().containsKey('bound'), isFalse);
    }
  });

  test('bindings fitted to a rider\'s shoe: in the .glb, and only then', () {
    // A shoe a fifth longer and wider than the bindings' own, its top
    // 0.2 m up.
    const foot = RideFoot(
      heelBack: 0.2,
      toeFront: 0.16,
      halfWidth: 0.07,
      openFront: 0.02,
      tops: [(-0.2, 0.2), (0.0, 0.2), (0.16, 0.1)],
    );
    for (final style in ['strap', 'shell', 'plate']) {
      final d = RideKit.repair(
        skateboardType.start.copyWith(
          parts: {
            ...skateboardType.start.parts,
            'rideOn': 'snow',
            'bindings': style,
          },
        ),
      );
      final alone = buildRideModel(d);
      final fitted = buildRideModel(d, FacetLook.ps1, const {}, foot);
      Map snow(RideModel m) =>
          (_json(exportRideGlb(m))['extras'] as Map)['snowboard'] as Map;
      expect(snow(alone).containsKey('fitTo'), isFalse);
      expect(snow(fitted)['fitTo'], foot.toJson());
      expect(RideFoot.fromJson(foot.toJson()).toJson(), foot.toJson());
      // The bindings grew round the bigger shoe; the deck is the same.
      double reach(RideModel m) {
        final p = m.pieces.firstWhere((p) => p.name == 'bindings').mesh;
        var most = 0.0;
        for (var i = 1; i < p.positions.length; i += 3) {
          most = math.max(most, p.positions[i]);
        }
        return most;
      }

      expect(reach(fitted), greaterThan(reach(alone)), reason: style);
      final deck = alone.pieces.firstWhere((p) => p.name == 'deckTop').mesh;
      final deck2 = fitted.pieces.firstWhere((p) => p.name == 'deckTop').mesh;
      expect(deck2.positions, deck.positions);
    }
  });
}
