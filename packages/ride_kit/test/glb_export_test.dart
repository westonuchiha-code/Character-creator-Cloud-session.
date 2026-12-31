import 'dart:convert';
import 'dart:typed_data';

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ride_kit/ride_kit.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a ride exports as a .glb with its pieces, texture and design', () {
    for (final look in FacetLook.values) {
      for (final preset in skateboardPresets.take(4)) {
        final model = buildRideModel(preset, look);
        final glb = exportRideGlb(model);
        final bd = ByteData.sublistView(glb);
        expect(bd.getUint32(0, Endian.little), 0x46546C67);
        expect(bd.getUint32(8, Endian.little), glb.length);
        final jsonLen = bd.getUint32(12, Endian.little);
        final json =
            jsonDecode(utf8.decode(glb.sublist(20, 20 + jsonLen))) as Map;
        final nodes = json['nodes'] as List;
        // Every piece and its shadow, then the root that holds them.
        bool shadow(Object? n) =>
            ((n as Map)['extras'] as Map?)?['shadow'] == true;
        expect(nodes.where(shadow), hasLength(1));
        expect(nodes.length, model.pieces.length + 2);
        expect(
          (nodes.last as Map)['children'],
          hasLength(model.pieces.length + 1),
        );
        final wheels = nodes.where(
          (n) => (n as Map)['extras'] != null && !shadow(n),
        );
        expect(wheels.length, model.pieces.where((p) => p.wheel).length);
        final extras = json['extras'] as Map;
        expect(extras['triangles'], model.triangleCount);
        // The design comes back out of the file.
        final back = ItemDesign.fromJson(extras['design']);
        expect(back.toJson(), preset.toJson());
        // Every accessor stays inside its view, every view in the buffer.
        final views = json['bufferViews'] as List;
        final total = (json['buffers'] as List).first['byteLength'] as int;
        for (final v in views) {
          expect(
            (v['byteOffset'] as int) + (v['byteLength'] as int),
            lessThanOrEqualTo(total),
          );
          expect((v['byteOffset'] as int) % 4, 0);
        }
        expect(
          (json['materials'] as List).first['alphaMode'],
          model.seeThrough ? 'BLEND' : null,
        );
      }
    }
  });

  test('a ride with a seat has a seat node (scooters and bikes)', () {
    final board = buildRideModel(skateboardPresets.first);
    // (A board has none: it is stood on.)
    expect(board.attach.seat, isNull);
    Map json(RideModel m) {
      final glb = exportRideGlb(m);
      final len = ByteData.sublistView(glb).getUint32(12, Endian.little);
      return jsonDecode(utf8.decode(glb.sublist(20, 20 + len))) as Map;
    }

    final plain = json(board)['nodes'] as List;
    expect(plain.where((n) => (n as Map)['name'] == 'seat_0'), isEmpty);
    final seated = RideModel(
      design: board.design,
      look: board.look,
      pieces: board.pieces,
      page: board.page,
      pageSize: board.pageSize,
      attach: RideAttach(
        frontFoot: board.attach.frontFoot,
        backFoot: board.attach.backFoot,
        tailFoot: board.attach.tailFoot,
        // (Behind the middle, a little to the model's +Z.)
        seat: Vector3(-0.1, 0.6, 0.05),
      ),
      shots: board.shots,
      wheelRadius: board.wheelRadius,
    );
    final j = json(seated);
    final nodes = (j['nodes'] as List).cast<Map>();
    final seat = nodes.singleWhere((n) => n['name'] == 'seat_0');
    expect(seat['mesh'], isNull);
    // Turned with the ride (nose +Z): behind the middle is the file's -Z,
    // the model's +Z its -X.
    expect(seat['translation'], [-0.05, 0.6, -0.1]);
    expect((seat['extras'] as Map)['attach'], 'seat');
    // Under the root, with the pieces.
    expect(nodes.last['children'], contains(nodes.indexOf(seat)));
    expect((j['extras'] as Map)['seat'], [-0.05, 0.6, -0.1]);
  });

  test('engine3d reads the exported ride back', () async {
    final model = buildRideModel(skateboardPresets.first);
    final node = await loadGltf(exportRideGlb(model), name: 'ride');
    var triangles = 0;
    void walk(Node n) {
      // (Its shadow, hidden, is no part of it.)
      if (!n.visible) return;
      triangles += n.mesh?.triangleCount ?? 0;
      n.children.forEach(walk);
    }

    walk(node);
    expect(triangles, model.triangleCount);
  });
}
