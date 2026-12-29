// The vape packaging and the cartridge stand (vape_pack_objects.dart):
// each builds in every picture and colourway, stands on the floor at its
// size, every picture exists, and they stay small; the cartridges stand
// straight inside their packaging, in the exported file too.
import 'dart:math' as math;

import 'package:engine3d/engine3d.dart' show Matrix4, Node, Vector3, loadGltf;
import 'package:engine3d/flush_check.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('each is in the catalogue and builds in every look and colourway', () {
    expect(vapePackObjects.length, 5);
    for (final t in vapePackObjects) {
      expect(roomObjectType(t.id), same(t));
      expect(t.small, isTrue);
      final looks = vapePackLookNames[t.id]!;
      expect(looks.length, 4, reason: t.id);
      for (var l = 0; l < looks.length; l++) {
        final n = objectNode(
          t,
          state: {'alt': l == 1, 'look': l >= 2 ? l - 1 : 0},
        );
        expect(n.children, isNotEmpty);
      }
      final ways = colourwaysOf(t);
      expect(ways.length, greaterThanOrEqualTo(5), reason: t.id);
      expect(ways.where((w) => w.muted), hasLength(1), reason: t.id);
      for (final w in ways) {
        expect(objectNode(t, colourway: w.id).children, isNotEmpty);
      }
    }
  });

  test('every picture exists', () {
    for (final t in vapePackObjects) {
      for (final p in t.shape().parts) {
        final tex = p.tex;
        if (tex == null) continue;
        expect(roomTexture(tex), isNotNull, reason: '${t.id} $tex');
        for (final l in [?p.altTex, ...?p.lookTex]) {
          expect(roomTexture(l), isNotNull, reason: '${t.id} $l');
        }
      }
    }
  });

  test('each stands on the floor at its size', () {
    for (final t in vapePackObjects) {
      final b = visibleBounds(objectNode(t))!;
      expect(b[1], closeTo(0, 1e-4), reason: '${t.id} rests on y = 0');
      expect(b[4], closeTo(t.height, 0.002), reason: '${t.id} height');
      expect(b[3] - b[0], lessThan(0.25), reason: t.id);
      expect(b[5] - b[2], lessThan(0.25), reason: t.id);
    }
    expect(roomObjectType('vpStand')!.height, closeTo(vapeStandTop, 0.001));
  });

  test('the window box and the stand hold Weapon Creator cartridges', () {
    for (final id in ['vpWindowBox', 'vpStand']) {
      final parts = roomObjectType(id)!.shape().parts;
      expect(
        parts.where((p) => p.tex?.startsWith('vp_wand_') ?? false),
        isNotEmpty,
        reason: id,
      );
    }
    // The tube's only in its clear colourways.
    final k = roomObjectType('vpTube')!.shape();
    expect(
      k.parts.where((p) => p.tex?.startsWith('vp_wand_') ?? false),
      isEmpty,
    );
    expect(
      k.inside.where((p) => p.tex?.startsWith('vp_wand_') ?? false),
      isNotEmpty,
    );
  });

  test(
    'the cartridges stand straight inside their packaging, from the .glb',
    () async {
      // How far a cartridge may reach from its thing's middle (x, z) and up:
      // the card box's inside, the tube's.
      for (final (id, way, x, z, top) in [
        ('vpWindowBox', null, 0.025, 0.013, 0.11),
        ('vpTube', 'clearSmoke', 0.011, 0.011, 0.088),
      ]) {
        var (d, _) = placeObject(
          const RoomDesign(name: 'Test', width: 12, depth: 12),
          id,
          5,
          5,
          0,
        );
        final o = d!.objects.single;
        if (way != null) {
          d = d.copyWith(objects: [o.copyWith(colourway: () => way)]);
        }
        final root = await loadGltf(exportRoomGlb(d));
        final thing = root.find('obj_${o.id}')!;
        var (seen, wide, deep, high, low) = (0, 0.0, 0.0, 0.0, 1.0);
        void look(Node n, Matrix4 at) {
          if (!n.name.contains('vp_wand_')) return;
          final p = n.mesh?.positions ?? const <double>[];
          for (var i = 0; i < p.length; i += 3) {
            seen++;
            final v = at.transformed3(Vector3(p[i], p[i + 1], p[i + 2]));
            wide = math.max(wide, v.x.abs());
            deep = math.max(deep, v.z.abs());
            high = math.max(high, v.y);
            low = math.min(low, v.y);
          }
        }

        for (final c in thing.children) {
          c.visit(Matrix4.identity(), look);
        }
        expect(seen, greaterThan(0), reason: id);
        expect(wide, lessThan(x), reason: '$id: out through its sides');
        expect(deep, lessThan(z), reason: '$id: out through its front or back');
        expect(high, lessThan(top), reason: '$id: out through its top');
        expect(low, greaterThan(0), reason: '$id: out through its bottom');
      }
    },
  );

  test('they stay small', () {
    for (final t in vapePackObjects) {
      var tris = 0;
      final k = t.shape();
      for (final p in [...k.parts, ...k.inside]) {
        tris += p.mesh.triangleCount;
      }
      // ignore: avoid_print
      print('${t.id}: $tris triangles, ${t.height} m tall');
      expect(tris, lessThan(4000), reason: t.id);
    }
  });
}
