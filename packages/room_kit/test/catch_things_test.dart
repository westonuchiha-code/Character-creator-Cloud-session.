// The catching things: every grade of every idea is a Room Creator
// object with a clear colourway, and its file has its moving parts, its
// moves as glTF animations and the same moves as data.
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

Map<String, Object?> _json(Uint8List glb) {
  final d = ByteData.sublistView(glb);
  expect(d.getUint32(0, Endian.little), 0x46546C67);
  expect(d.getUint32(8, Endian.little), glb.length);
  final n = d.getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(Uint8List.sublistView(glb, 20, 20 + n)))
      as Map<String, Object?>;
}

void main() {
  test('at least fourteen ideas, four grades each, all in the catalogue', () {
    expect(catchThings.length, greaterThanOrEqualTo(14));
    expect({for (final t in catchThings) t.id}.length, catchThings.length);
    for (final t in catchThings) {
      expect(t.grades.length, catchGrades, reason: t.id);
      expect(t.gradeLooks.length, catchGrades, reason: t.id);
      for (var g = 0; g < catchGrades; g++) {
        final type = roomObjectType(t.typeId(g));
        expect(type, isNotNull, reason: t.typeId(g));
        expect(type!.group, 'Catching');
        expect(catchThingOf(type.id), (t, g));
      }
    }
  });

  for (final t in catchThings) {
    for (var g = 0; g < catchGrades; g++) {
      final id = t.typeId(g);
      test('$id: hand sized, opens, has every move and a clear colourway', () {
        final type = roomObjectType(id)!;
        final k = type.shape();
        expect(k.moving, isNotEmpty, reason: 'nothing on it opens');
        expect(type.height, lessThan(0.45), reason: 'not hand sized');
        final clips = t.clips(g);
        final names = {for (final c in clips) c.name};
        expect(names.length, clips.length, reason: 'a move twice');
        expect(names, containsAll(catchClipNames));
        expect(names, contains(t.delivered));
        for (final c in clips) {
          expect(c.seconds, greaterThan(0), reason: c.name);
          for (final e in c.tracks.entries) {
            expect(
              e.key == catchBody || k.moving.containsKey(e.key),
              isTrue,
              reason: '${c.name}: no part ${e.key}',
            );
            var last = -1.0;
            for (final key in e.value) {
              expect(key.t, greaterThanOrEqualTo(last), reason: c.name);
              expect(key.t, lessThanOrEqualTo(c.seconds + 1e-9));
              last = key.t;
            }
          }
          for (final m in c.marks.values) {
            expect(m, inInclusiveRange(0, c.seconds), reason: c.name);
          }
        }
        // Taking in, and letting out as a move of its own.
        expect(t.clip(g, catchTakeIn).marks, contains('in'));
        expect(t.clip(g, catchLetOut).marks, contains('out'));
        expect(t.clip(g, catchBreakOpen).marks, contains('burst'));
        final into = t.clip(g, catchTakeIn), out = t.clip(g, catchLetOut);
        expect(
          jsonEncode(
            out.tracks.map(
              (k, v) => MapEntry(k, [
                for (final key in v.reversed)
                  {...key.toJson(), 't': out.seconds - key.t},
              ]),
            ),
          ),
          isNot(
            jsonEncode(
              into.tracks.map(
                (k, v) => MapEntry(k, [for (final key in v) key.toJson()]),
              ),
            ),
          ),
          reason: 'letting out is taking in backwards',
        );
        final ways = colourwaysOf(type);
        expect(ways.where((w) => w.isClear), isNotEmpty);
        expect(colourSlotsOf(type), isNotEmpty);
      });

      test('$id: its file has its parts, its moves and their data', () {
        final type = roomObjectType(id)!;
        final clear = colourwaysOf(type).firstWhere((w) => w.isClear);
        for (final way in [null, clear.id]) {
          final json = _json(catchThingGlb(id, colourway: way));
          final nodes = (json['nodes']! as List).cast<Map>();
          final root = nodes.indexWhere((n) => n['name'] == 'obj_x');
          expect(root, isNonNegative);
          final extras = nodes[root]['extras'] as Map;
          expect(extras['object'], id);
          final data = extras['catch'] as Map;
          expect(data['thing'], t.id);
          expect(data['grade'], g + 1);
          expect((data['clips'] as List).length, t.clips(g).length);
          expect(data['mouth'], hasLength(3));
          final moving = type.shape().moving.keys;
          for (final part in moving) {
            expect(
              nodes.where((n) => n['name'] == 'x_$part'),
              hasLength(1),
              reason: part,
            );
          }
          final anims = (json['animations']! as List).cast<Map>();
          expect(
            [for (final a in anims) a['name']],
            [for (final c in t.clips(g)) c.name],
          );
          final accessors = (json['accessors']! as List).cast<Map>();
          for (final a in anims) {
            final clip = t.clip(g, a['name'] as String);
            final channels = (a['channels'] as List).cast<Map>();
            // The whole thing and every moving part, moved and turned.
            expect(channels.length, (moving.length + 1) * 2);
            for (final s in (a['samplers'] as List).cast<Map>()) {
              final input = accessors[s['input'] as int];
              expect(
                ((input['max'] as List)[0] as num).toDouble(),
                closeTo(clip.seconds, 1e-4),
              );
              expect(accessors[s['output'] as int]['count'], input['count']);
            }
          }
          if (way != null) {
            expect(
              nodes.where(
                (n) => (n['name'] as String?)?.endsWith('_clear') ?? false,
              ),
              isNotEmpty,
              reason: 'nothing of it is clear in $way',
            );
          }
        }
      });
    }
  }

  test('a move puts a part where its keys say', () {
    final (open, at, turn) = catchTrackAt(const [
      CatchKey(0, open: 0),
      CatchKey(1, open: 1, at: [0, 0.2, 0]),
      CatchKey(2, turn: [0, 90, 0]),
    ], 0.5);
    expect(open, closeTo(0.5, 1e-9));
    expect(at.y, closeTo(0.1, 1e-9));
    expect(turn.y, 0);
    final (o2, a2, t2) = catchTrackAt(const [
      CatchKey(0, open: 0),
      CatchKey(1, open: 1, at: [0, 0.2, 0]),
      CatchKey(2, turn: [0, 90, 0]),
    ], 1.5);
    expect(o2, 1);
    expect(a2.y, closeTo(0.2, 1e-9));
    expect(t2.y, closeTo(45, 1e-9));
  });
}
