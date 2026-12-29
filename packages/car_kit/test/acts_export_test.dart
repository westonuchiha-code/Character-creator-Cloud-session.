// Every feeling and move in the file of every body: read back from the
// .glb and played, each part is where the act puts it.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:car_kit/car_kit.dart';
import 'package:car_kit/src/acts/acts.dart';
import 'package:character_kit/facet.dart' show turnNoseXToZ;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vfx_kit/vfx_kit.dart' show vfxLibrary;

/// A .glb played by hand: its nodes and clips straight from its bytes.
class _File {
  _File(this.glb) {
    final d = ByteData.sublistView(glb);
    final n = d.getUint32(12, Endian.little);
    json = jsonDecode(utf8.decode(glb.sublist(20, 20 + n))) as Map;
    bin = 28 + n;
    expect(d.getUint32(8, Endian.little), glb.length);
    expect(
      (json['buffers'] as List).first['byteLength'],
      lessThanOrEqualTo(glb.length - bin),
    );
    nodes = (json['nodes'] as List).cast<Map>();
    for (final (i, x) in nodes.indexed) {
      for (final c in (x['children'] as List? ?? const [])) {
        expect(parent[c], isNull, reason: 'one parent');
        parent[c as int] = i;
      }
      byName[x['name'] as String] = i;
    }
  }
  final Uint8List glb;
  late final Map json;
  late final int bin;
  late final List<Map> nodes;
  final parent = <int, int>{}, byName = <String, int>{};
  final _read = <int, List<double>>{};

  List<double> floats(int a) => _read[a] ??= () {
    final acc = (json['accessors'] as List)[a] as Map;
    final v = (json['bufferViews'] as List)[acc['bufferView'] as int] as Map;
    final wide = const {'SCALAR': 1, 'VEC3': 3, 'VEC4': 4}[acc['type']]!;
    final from = bin + (v['byteOffset'] as int);
    expect(from % 4, 0);
    final d = ByteData.sublistView(glb);
    return [
      for (var i = 0; i < (acc['count'] as int) * wide; i++)
        d.getFloat32(from + i * 4, Endian.little),
    ];
  }();

  /// Each moved node's place and turn at [t] of [clip].
  Map<int, (Vector3?, Quaternion?)> at(Map clip, double t) {
    final out = <int, (Vector3?, Quaternion?)>{};
    for (final c in (clip['channels'] as List).cast<Map>()) {
      final s = (clip['samplers'] as List)[c['sampler'] as int] as Map;
      final ts = floats(s['input'] as int), v = floats(s['output'] as int);
      var k = 0;
      while (k < ts.length - 2 && t > ts[k + 1]) {
        k++;
      }
      final u = ((t - ts[k]) / (ts[k + 1] - ts[k])).clamp(0.0, 1.0);
      final node = c['target']['node'] as int;
      final was = out[node];
      double mix(int w, int i) =>
          v[k * w + i] + (v[(k + 1) * w + i] - v[k * w + i]) * u;
      out[node] = c['target']['path'] == 'rotation'
          ? (
              was?.$1,
              Quaternion(mix(4, 0), mix(4, 1), mix(4, 2), mix(4, 3))
                ..normalize(),
            )
          : (Vector3(mix(3, 0), mix(3, 1), mix(3, 2)), was?.$2);
    }
    return out;
  }

  Matrix4 world(int node, Map<int, (Vector3?, Quaternion?)> now) {
    final n = nodes[node];
    final t = (n['translation'] as List? ?? const [0, 0, 0]).cast<num>();
    final (p, q) = now[node] ?? (null, null);
    final own = Matrix4.compose(
      p ?? Vector3(t[0].toDouble(), t[1].toDouble(), t[2].toDouble()),
      q ?? Quaternion.identity(),
      Vector3.all(1),
    );
    final up = parent[node];
    return up == null ? own : world(up, now) * own;
  }
}

Vector3 _file(Vector3 v) {
  final t = turnNoseXToZ(v.x, v.y, v.z);
  return Vector3(t[0], t[1], t[2]);
}

void main() {
  final names = {for (final e in vfxLibrary) e.name};

  test('the same acts, each with a name of its own', () {
    final names = [for (final a in carActs) a.name];
    expect(names.toSet(), hasLength(names.length));
    int of(String group) => carActs.where((a) => a.group == group).length;
    expect(of('feeling') + of('status'), 107);
    expect(of('battle'), 24);
    expect(of('stunt'), 2);
    expect(names, hasLength(133));
  });

  test('engine3d loads it: the clips, the switches', () async {
    final m = buildCarModel(CarKit.start);
    final model = await loadGltfModel(withCarActs(exportCarGlb(m), m));
    expect(model.animations, hasLength(carActs.length));
    for (final a in carActs) {
      expect(
        model.animations[a.name]!.duration,
        closeTo(a.seconds, 0.001),
        reason: a.name,
      );
    }
  });

  for (final b in carBodies) {
    test('${b.id}: every act read back from the .glb', () {
      final m = buildCarModel(
        CarKit.repair(
          CarDesign(
            name: 'Actor',
            parts: {'body': b.id, 'headlights': 'popUp', 'fogLamps': 'square'},
          ),
        ),
      );
      final plain = exportCarGlb(m);
      // (What a file is saved with, nothing asked for: all of them.)
      final all = carActs;
      final glb = withCarActs(plain, m);
      final was = _File(plain), f = _File(glb);
      // ignore: avoid_print
      print('${b.id}: ${plain.length ~/ 1024} -> ${glb.length ~/ 1024} KB');

      // Standing still it is the file it was: every node where it was.
      for (final (i, n) in was.nodes.indexed) {
        expect(f.nodes[i]['name'], n['name']);
        final d =
            f.world(i, const {}).getTranslation() -
            was.world(i, const {}).getTranslation();
        expect(d.length, lessThan(0.0003), reason: '${n['name']}');
        // (Its own place in its node, as a game reads a hub: untouched.)
        expect(f.nodes[i]['translation'], n['translation']);
        expect(f.nodes[i]['extras'], n['extras']);
      }
      expect(f.parent.length, f.nodes.length - 1, reason: 'one tree');

      final clips = {
        for (final c in (f.json['animations'] as List).cast<Map>())
          c['name'] as String: c,
      };
      expect(clips.keys, [for (final a in all) a.name]);
      final acts = (f.json['extras'] as Map)['acts'] as Map;
      final cues = {
        for (final c in (acts['list'] as List).cast<Map>())
          c['clip'] as String: c,
      };
      // The cast has no spell of its own, and says when one leaves it.
      final cast = cues['battle_cast']!;
      expect((cast['release'] as Map)['at'], 1.26);
      expect(
        {for (final e in cast['effects'] as List) (e as Map)['effect']},
        {'cast_circle_flat', 'cast_circle_rise'},
      );
      final stance = CarStance(m);
      final own = CarStance(m);
      for (final act in all) {
        final clip = clips[act.name]!;
        expect(clip['channels'], isNotEmpty, reason: act.name);
        for (final u in const [0.0, 0.21, 0.37, 0.5, 0.68, 0.83, 1.0]) {
          final k = (act.seconds * actRate * u).round(), t = k / actRate;
          final now = f.at(clip, t);
          final s = own.of(stance.poseOf(act, t));
          Matrix4 put(Vector3 p, Quaternion q) =>
              Matrix4.compose(p, q, Vector3.all(1));
          final whole = put(s.at, s.turn);
          final body = whole * put(s.bodyAt, s.bodyTurn);
          void same(String node, Vector3 want) {
            final got = f.world(f.byName[node]!, now).getTranslation();
            expect(
              (got - _file(want)).length,
              lessThan(0.004),
              reason: '${b.id} ${act.name} $t s: $node',
            );
          }

          // The body's own parts, on it; each wheel on its corner.
          for (final name in ['glass.windscreen', 'seat_${m.driverSeat.id}']) {
            final i = was.byName[name]!;
            final home = was.world(i, const {}).getTranslation();
            // (Back in the car's axes.)
            same(name, body.transformed3(Vector3(home.z, home.y, -home.x)));
          }
          for (final (i, c) in stance.corners.indexed) {
            same('wheel.${c.wheel}', whole.transformed3(s.corners[i].at));
            // (Turned and rolled the same way: a point on its rim.)
            final k = s.corners[i], rim = Vector3(0.1, 0.2, 0.05);
            final want =
                whole *
                put(k.at, k.steer * Quaternion.axisAngle(c.axle, k.spin));
            final got = f
                .world(f.byName['act.roll.${c.wheel}']!, now)
                .transformed3(_file(rim));
            expect(
              (got - _file(want.transformed3(rim))).length,
              lessThan(0.006),
              reason: '${b.id} ${act.name} $t s: ${c.wheel} rolled',
            );
          }
          // What opens: as far round (or along) as the act has it.
          for (final mv in m.movers) {
            final k = s.open[mv.id];
            if (k == null) continue;
            final node = f.byName[mv.id]!;
            final (p, q) = now[node] ?? (null, null);
            if (mv.slide case final far?) {
              final t = (f.nodes[node]['translation'] as List).cast<num>();
              final home = Vector3(
                t[0].toDouble(),
                t[1].toDouble(),
                t[2].toDouble(),
              );
              expect(
                ((p ?? home) - home - _file(far) * k).length,
                lessThan(0.002),
                reason: '${act.name} ${mv.id}',
              );
            } else {
              final got =
                  2 *
                  math.acos((q ?? Quaternion.identity()).w.abs().clamp(0, 1));
              final want = (mv.angle * k).abs() % (2 * math.pi);
              expect(
                got,
                closeTo(want > math.pi ? 2 * math.pi - want : want, 0.06),
                reason: '${act.name} ${mv.id} at $t',
              );
            }
          }
        }
        // Its cues: lamps from the start, effects that there are.
        final cue = cues[act.name]!;
        expect((cue['lights'] as List).first['at'], 0);
        expect(cue['seconds'], act.seconds);
        for (final e in (cue['effects'] as List).cast<Map>()) {
          expect(names, contains(e['effect']), reason: act.name);
          expect((acts['points'] as Map)[e['point']], isNotNull);
          expect(e['at'] as num, lessThanOrEqualTo(act.seconds));
        }
        if (cue['washers'] case final Map w?) {
          expect(names, contains((w['drops'] as Map)['effect']));
        }
        if (cue['strands'] != null) {
          final all = (acts['strands'] as List).cast<Map>();
          expect(all, hasLength(6));
          for (final s in all) {
            expect((s['to'] as List)[1], 0, reason: 'pegged to the ground');
          }
        }
        // One that goes round ends as it began.
        if (cue['loops'] == true) {
          final a = f.at(clip, 0), z = f.at(clip, act.seconds);
          for (final name in ['act.move', 'act.body']) {
            final i = f.byName[name]!;
            final d =
                (f.world(i, a).getTranslation() -
                        f.world(i, z).getTranslation())
                    .length;
            expect(d, lessThan(0.03), reason: '${act.name} $name');
          }
        }
      }
      // Up on its back wheels: as far as its tail lets it, the back wheels
      // on the ground and the front ones off it, with smoke and rubber.
      // (All that is on the body, in its node's space.)
      final onBody = [
        for (final p in m.pieces)
          if (!p.wheel && !p.unsprung && !p.ground && p.kingpin == null)
            for (var k = 0; k + 2 < p.mesh.positions.length; k += 3)
              _file(
                p.position +
                    Vector3(
                      p.mesh.positions[k],
                      p.mesh.positions[k + 1],
                      p.mesh.positions[k + 2],
                    ),
              ),
      ];
      for (final name in ['stunt_spin_wheelstand', 'stunt_swing_wheelstand']) {
        final stand = clips[name]!, cue = cues[name]!;
        expect(cue['group'], 'stunt');
        var highest = 0.0;
        for (var t = 1.8; t <= 3.8; t += 0.1) {
          final now = f.at(stand, t);
          for (final c in stance.corners) {
            final hub = f.world(f.byName['wheel.${c.wheel}']!, now);
            final up = hub.getTranslation().y - c.hub.y;
            if (c.front) {
              highest = math.max(highest, up);
              if (t > 2.1 && t < 3.5) {
                expect(up, greaterThan(0.25), reason: '${b.id} ${c.wheel} $t');
              }
            } else {
              expect(up, closeTo(0, 0.006), reason: '${b.id} ${c.wheel} $t');
            }
          }
          final body = f.world(f.byName['act.body']!, now);
          var low = double.infinity;
          for (final v in onBody) {
            low = math.min(low, body.transformed3(v).y);
          }
          expect(
            low,
            greaterThan(0.005),
            reason: '${b.id} at $t: off the road',
          );
        }
        // ignore: avoid_print
        print('${b.id} $name: front wheels ${highest.toStringAsFixed(2)} m up');
        final smoke = [
          for (final e in (cue['effects'] as List).cast<Map>())
            if (e['effect'] == 'smoke_puff' && e['point'] == 'rearWheel')
              e['at'] as num,
        ];
        expect(smoke.where((a) => a < 1.7), isNotEmpty);
        expect(
          smoke.where((a) => a > 1.7 && a < 3.95),
          hasLength(greaterThan(40)),
        );
        expect((cue['tyreMarks'] as Map)['from'], lessThan(0.3));
      }
      expect(own.spare, greaterThan(-0.0005), reason: 'tyres in the arches');
    }, timeout: const Timeout(Duration(minutes: 5)));
  }
}
