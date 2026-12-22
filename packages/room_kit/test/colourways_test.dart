import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

/// Every colour and material in [p]'s meshes, with its children's.
Iterable<(String, int)> _looks(RoomPart p) sync* {
  final m = p.mesh;
  if (m != null) {
    for (final c in m.colors ?? const <int>[]) {
      yield (p.material, c);
    }
  }
  for (final c in p.children) {
    yield* _looks(c);
  }
}

void main() {
  group('old rooms', () {
    test('a room file from before colourways loads identically', () {
      final files = [
        ...Directory('samples').listSync(),
        ...Directory('samples/apartments').listSync(),
      ].whereType<File>().where((f) => f.path.endsWith('.room.json'));
      expect(files, isNotEmpty);
      for (final f in files) {
        final json = jsonDecode(f.readAsStringSync());
        final d = RoomDesign.fromJson(json)!;
        expect(
          jsonEncode(d.toJson()),
          jsonEncode(json),
          reason: '${f.path} reads back as it was written',
        );
        // (Each thing saved without a colourway reads back without one,
        // and each saved with one keeps it.)
        final saved = [for (final o in json['objects'] ?? const []) o as Map];
        expect(d.objects.length, saved.length, reason: f.path);
        for (var i = 0; i < saved.length; i++) {
          final o = d.objects[i];
          expect(o.colourway, saved[i]['colourway'], reason: f.path);
          // (A saved colourway is one its kind of thing has.)
          final way = o.colourway;
          if (way != null) {
            final ways = colourwaysOf(roomObjectType(o.type)!);
            expect(
              ways.map((w) => w.id),
              contains(way),
              reason: '${f.path}: ${o.type} $way',
            );
          }
          expect(
            o.toJson().containsKey('colourway'),
            saved[i].containsKey('colourway'),
            reason: f.path,
          );
        }
        // The same room as a file from before colourways (none saved):
        // nothing gets one, and it reads back as it was written.
        final old = jsonDecode(jsonEncode(json)) as Map<String, dynamic>;
        for (final o in old['objects'] ?? const []) {
          (o as Map).remove('colourway');
        }
        final od = RoomDesign.fromJson(old)!;
        for (final o in od.objects) {
          expect(o.colourway, isNull, reason: '${f.path} (old file)');
        }
        expect(
          jsonEncode(od.toJson()),
          jsonEncode(old),
          reason: '${f.path} (old file) reads back as it was written',
        );
      }
    });

    test('an object without a colourway is built in its own colours', () {
      final d = livingRoomSample;
      final model = buildRoomModel(d);
      for (final o in d.objects) {
        final t = roomObjectType(o.type)!;
        final own = {for (final p in t.shape().parts) p.colour};
        final part = model.root.all.firstWhere((p) => p.name == 'obj_${o.id}');
        for (final (material, c) in _looks(part)) {
          expect(own, contains(c), reason: '${o.type} $c');
          expect(material.contains('ph_'), isFalse, reason: o.type);
        }
        expect(
          [for (final p in colouredShape(t, null).parts) p.colour],
          [for (final p in t.shape().parts) p.colour],
        );
      }
    });

    test('a colourway is saved, read back and kept by moves', () {
      final d = livingRoomSample;
      final o = d.objects.firstWhere((o) => o.type == 'sofa');
      final painted = d.withObject(o.copyWith(colourway: () => 'grapeSoda'));
      final back = RoomDesign.fromJson(
        jsonDecode(jsonEncode(painted.toJson())),
      )!;
      expect(back, painted);
      expect(back.object(o.id)!.colourway, 'grapeSoda');
      // (Turned where it stands: placeObject keeps it.)
      final (turned, _) = placeObject(
        back,
        o.type,
        o.x,
        o.z,
        o.turn,
        id: o.id,
        from: back.object(o.id),
      );
      expect(turned!.object(o.id)!.colourway, 'grapeSoda');
      // An unknown colourway is the type's own look.
      final t = roomObjectType('sofa')!;
      expect(colourwayOf(t, 'noSuchWay').isOriginal, isTrue);
    });
  });

  group('colourways', () {
    test("every type's colourways resolve", () {
      var withWays = 0;
      for (final t in roomObjects) {
        final slots = colourSlotsOf(t);
        final ways = colourwaysOf(t);
        expect(ways.first.isOriginal, isTrue, reason: t.id);
        expect(ways.length, inInclusiveRange(1, 5), reason: t.id);
        expect(
          ways.where((w) => w.muted).length,
          lessThanOrEqualTo(1),
          reason: '${t.id}: at most one muted colourway',
        );
        expect({for (final w in ways) w.id}.length, ways.length);
        if (slots.isEmpty) {
          expect(ways.length, 1, reason: t.id);
          continue;
        }
        withWays++;
        expect(ways.length, inInclusiveRange(4, 5), reason: t.id);
        for (final s in slots) {
          expect(colourSlots, contains(s.name), reason: t.id);
          expect(s.colours, isNotEmpty, reason: '${t.id} ${s.name}');
        }
        final own = t.shape();
        for (final w in ways) {
          expect(colourwayOf(t, w.id), same(w), reason: '${t.id} ${w.id}');
          for (final s in slots) {
            if (!w.isOriginal) {
              expect(w.colours[s.name], isNotNull, reason: '${t.id} ${s.name}');
            }
            if (w.materials[s.name] case final m?) {
              expect(roomPhotos[m], isNotNull, reason: m);
              expect(roomTexture(photoTexId(m)), isNotNull, reason: m);
            }
          }
          final k = colouredShape(t, w.id);
          expect(
            k.parts.length,
            w.isClear
                ? own.parts.length - own.solidOnly.length + own.inside.length
                : own.parts.length,
            reason: t.id,
          );
          for (final p in k.parts) {
            if (p.tex != null) {
              expect(
                roomTexture(p.tex!),
                isNotNull,
                reason: '${t.id} ${p.tex}',
              );
            }
          }
        }
        // (Built, it has every part.)
        expect(objectNode(t, colourway: ways[1].id).children, isNotEmpty);
        // A colourway changes how it looks.
        final other = colouredShape(t, ways[1].id);
        expect(
          [for (final p in other.parts) '${p.colour} ${p.tex}'].join(','),
          isNot([for (final p in own.parts) '${p.colour} ${p.tex}'].join(',')),
          reason: '${t.id} ${ways[1].id}',
        );
      }
      // Pictures (decals, posters, stickers) keep their art; the rest
      // have colourways.
      expect(withWays, greaterThan(roomObjects.length * 0.8));
    });

    test('clear colourways are opt-in', () {
      var clearWays = 0;
      String look(ShapePart p) =>
          '${p.group} ${p.colour} ${p.tex} ${p.mesh.positions.length}';
      for (final t in roomObjects) {
        final own = t.shape();
        final slots = {for (final s in colourSlotsOf(t)) s.name};
        for (final w in colourwaysOf(t)) {
          final k = colouredShape(t, w.id);
          if (!w.isClear) {
            // (The same parts as ever: nothing of the inside, no part
            // left out, no part made clear that was not.)
            expect(k.parts.length, own.parts.length, reason: t.id);
            for (final (i, p) in k.parts.indexed) {
              expect(
                p.mesh.positions,
                own.parts[i].mesh.positions,
                reason: t.id,
              );
              expect(p.group, own.parts[i].group, reason: t.id);
            }
            continue;
          }
          clearWays++;
          expect(w.muted, isFalse, reason: '${t.id} ${w.id}');
          for (final s in w.clear) {
            expect(slots, contains(s), reason: '${t.id} ${w.id}');
            expect(w.colours[s], isNotNull, reason: '${t.id} ${w.id} $s');
          }
          // (Its clear parts are the slot's colour, with no picture.)
          final clear = [
            for (final p in k.parts)
              if (p.group == 'clear') p,
          ];
          expect(
            clear.length,
            greaterThan(own.parts.where((p) => p.group == 'clear').length),
            reason: '${t.id} ${w.id}: something turned clear',
          );
          for (final p in clear) {
            expect(p.tex, isNull, reason: '${t.id} ${w.id}');
          }
          expect(
            [for (final p in k.parts) look(p)].join(','),
            isNot([for (final p in own.parts) look(p)].join(',')),
          );
        }
      }
      expect(clearWays, greaterThan(0));
    });

    test('seats and beds put fabric on their upholstery', () {
      for (final id in ['sofa', 'armchair', 'chair', 'bed', 'grSofa']) {
        final t = roomObjectType(id)!;
        expect(
          colourSlotsOf(t).map((s) => s.name),
          contains('fabric'),
          reason: id,
        );
        // (The patched couch keeps its own painted canvas, recoloured.)
        if (id == 'grSofa') continue;
        final k = colouredShape(t, colourwaysOf(t)[1].id);
        expect(
          k.parts.any((p) => p.tex?.startsWith('ph_') ?? false),
          isTrue,
          reason: '$id: a photo cloth on it',
        );
      }
    });

    test('a recolour keeps shades in step', () {
      const key = 0xFF4A6A9A, darker = 0xFF3A5480;
      final to = recolour(key, key, 0xFFE86AA8);
      expect(to, 0xFFE86AA8);
      int lum(int c) => (c >> 16 & 255) + (c >> 8 & 255) + (c & 255);
      expect(lum(recolour(darker, key, 0xFFE86AA8)), lessThan(lum(to)));
    });
  });

  group('photo tiles', () {
    test('every photo tile is an object texture', () {
      expect(roomPhotos.length, greaterThanOrEqualTo(18));
      for (final p in roomPhotos.values) {
        final t = roomTexture(p.texId)!;
        expect(t.w, p.size);
        expect(t.pixels.length, p.size * p.size);
        for (final c in t.pixels) {
          // (Grey: the part's colour tints it; 15-bit.)
          expect(c >> 16 & 255, c & 255, reason: p.id);
          expect(c >>> 24, 0xFF);
        }
      }
    });

    test('photo finishes are whole pages in 15-bit colour', () {
      expect(photoFinishes.length, greaterThanOrEqualTo(8));
      for (final use in FinishUse.values) {
        expect(
          photoFinishes.where((f) => f.uses.contains(use)),
          isNotEmpty,
          reason: '$use',
        );
      }
      for (final f in photoFinishes) {
        expect(roomFinish(f.id, f.uses.first), same(f));
        final px = f.pixels();
        expect(px.length, f.size * f.size, reason: f.id);
        for (final c in px) {
          expect(to15(c), c, reason: f.id);
        }
        // (32 texels a metre, as the painted finishes.)
        expect(f.size / f.metres, 32);
      }
    });

    test('a room of photo finishes and textured things builds', () {
      final d = livingRoomSample.copyWith(
        floor: 'phCarpetTiles',
        walls: 'phBoardPanels',
        ceiling: 'phBoardCeiling',
        objects: [
          for (final o in livingRoomSample.objects)
            o.copyWith(
              colourway: () => colourwaysOf(roomObjectType(o.type)!).last.id,
            ),
        ],
      );
      final m = buildRoomModel(d);
      expect(m.textures['floor']!.$1.id, 'phCarpetTiles');
      expect(m.root.all.any((p) => p.material.startsWith('tex:ph_')), isTrue);
    });
  });
}
