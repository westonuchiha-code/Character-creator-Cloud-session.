// The export standard (EXPORTS.md at the top of the repo): one of each
// kind of .glb the creators write, each held to the same rules: its
// `kind`, its axes, its size, its texture filter following the look, the
// same node names for the same jobs, and engine3d reading it back.
import 'dart:convert';
import 'dart:typed_data';

import 'package:car_kit/car_kit.dart';
import 'package:character_creator/src/held_props.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_kit/item_kit.dart';
import 'package:ride_kit/ride_kit.dart';
import 'package:room_kit/room_kit.dart' hide glbJson;
import 'package:vehicle_kit/vehicle_kit.dart';

(Map<String, Object?>, Uint8List) _split(Uint8List glb) {
  final bd = ByteData.sublistView(glb);
  final len = bd.getUint32(12, Endian.little);
  final json = jsonDecode(
    utf8.decode(glb.sublist(20, 20 + len)),
  ) as Map<String, Object?>;
  return (json, glb.sublist(20 + len + 8));
}

/// One export to check: what it is, its bytes, the `kind` and `forward`
/// it must write, and the look it was made in (null: no textures).
typedef _Export = ({
  String what,
  Uint8List glb,
  String kind,
  String forward,
  FacetLook? look,
});

/// A skateboard with a seat (none of the presets has one), to check its
/// seat node's name.
RideModel _seated(FacetLook look) {
  final board = buildRideModel(skateboardPresets.first, look);
  return RideModel(
    design: board.design,
    look: board.look,
    pieces: board.pieces,
    page: board.page,
    pageSize: board.pageSize,
    attach: RideAttach(
      frontFoot: board.attach.frontFoot,
      backFoot: board.attach.backFoot,
      tailFoot: board.attach.tailFoot,
      seat: Vector3(-0.1, 0.6, 0.05),
    ),
    shots: board.shots,
    wheelRadius: board.wheelRadius,
  );
}

List<_Export> _exports(FacetLook look) {
  final juno = FacetModel.build(junoDesign.toSpec(), look);
  // (Juno in a beanie: the hat is the equipment piece.)
  final hatted = junoDesign.copyWith(
    accessories: {...junoDesign.accessories, PartSlot.head: 'hat_beanie_cuff'},
  );
  final hat = exportEquipmentGlb(
    FacetModel.build(hatted.toSpec(), look),
    PartSlot.head,
  )!;
  // (Her equip set: a piece that bends and one that is attached.)
  final set = exportEquipSet(hatted, look: look);
  final items = (set.index['items']! as List).cast<Map>();
  Uint8List piece(String mount) =>
      set.files[items.firstWhere((i) => i['mount'] == mount)['file']]!;
  final sword = weaponTypesOf(WeaponKind.sword).first;
  final shield = weaponTypesOf(WeaponKind.shield).first;
  final potion = heldProps.firstWhere((p) => p.id == 'potion');
  return [
    (
      what: 'character',
      glb: exportFacetGlb(juno),
      kind: 'character',
      forward: '+Z',
      look: look,
    ),
    (what: 'equipment', glb: hat, kind: 'equipment', forward: '+Z', look: look),
    (
      what: 'equip piece',
      glb: piece('skin'),
      kind: 'equip_piece',
      forward: '+Z',
      look: look,
    ),
    (
      what: 'equip piece (attached)',
      glb: piece('attach'),
      kind: 'equip_piece',
      forward: '+Z',
      look: look,
    ),
    (
      what: 'sword',
      glb: exportGearGlb(WeaponDesign(sword.id), look: look)!,
      kind: 'weapon',
      forward: '+Z',
      look: look,
    ),
    // (A shield's face looks out of the arm: +X in the shield_L frame.)
    (
      what: 'shield',
      glb: exportGearGlb(WeaponDesign(shield.id), look: look)!,
      kind: 'weapon',
      forward: '+X',
      look: look,
    ),
    (
      what: 'held prop',
      glb: exportPropGlb(potion, junoDesign.toSpec()),
      kind: 'prop',
      forward: '+Z',
      look: null,
    ),
    (
      what: 'ride',
      glb: exportRideGlb(_seated(look)),
      kind: 'ride',
      forward: '+Z',
      look: look,
    ),
    (
      what: 'room',
      glb: exportRoomGlb(startRoom, look: look),
      kind: 'room',
      forward: '+Z',
      look: look,
    ),
    (
      what: 'item',
      glb: exportItemGlb(buildItemModel(gameItemPresets.first, look)),
      kind: 'item',
      forward: '+Z',
      look: look,
    ),
    (
      what: 'vehicle',
      glb: exportVehicleGlb(buildVehicleModel(vehiclePresets.first, look)),
      kind: 'vehicle',
      forward: '+Z',
      look: look,
    ),
    (
      what: 'car',
      glb: exportCarGlb(buildCarModel(CarKit.presets.first), look: look),
      kind: 'car',
      forward: '+Z',
      look: look,
    ),
  ];
}

/// A PNG's width and height (its IHDR).
(int, int) _pngSize(Uint8List png) {
  final bd = ByteData.sublistView(png);
  return (bd.getUint32(16), bd.getUint32(20));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every kind of export follows the one standard', () async {
    for (final look in [FacetLook.ps1, FacetLook.clean]) {
      for (final e in _exports(look)) {
        final why = '${e.what} (${look.name})';
        final (json, bin) = _split(e.glb);
        final extras = json['extras'] as Map;

        // What it is, its axes.
        expect(extras['kind'], e.kind, reason: why);
        expect(extras['units'], 'metres', reason: why);
        expect(extras['up'], '+Y', reason: why);
        expect(extras['forward'], e.forward, reason: why);
        expect(extras.containsKey('front'), isFalse, reason: why);

        // Its size: one way for all.
        final size = (extras['size'] as List).cast<num>();
        final bounds = extras['bounds'] as Map;
        final lo = (bounds['min'] as List).cast<num>();
        final hi = (bounds['max'] as List).cast<num>();
        for (var a = 0; a < 3; a++) {
          expect(size[a], closeTo(hi[a] - lo[a], 2e-4), reason: '$why $a');
          expect(size[a], greaterThan(0), reason: '$why $a');
        }

        // Its textures: the look's filter, sizes by picture.
        final images = (json['images'] as List?)?.cast<Map>() ?? const [];
        if (e.look == null) {
          expect(images, isEmpty, reason: why);
        } else {
          expect(extras['look'], look.name, reason: why);
          final filter = look.nearest ? 'nearest' : 'linear';
          expect(extras['textureFilter'], filter, reason: why);
          for (final s in (json['samplers'] as List).cast<Map>()) {
            expect(s['magFilter'], look.nearest ? 9728 : 9729, reason: why);
          }
          final sizes = (extras['textureSizes'] as Map).cast<String, List>();
          final views = (json['bufferViews'] as List).cast<Map>();
          var biggest = 0;
          for (final im in images) {
            final v = views[im['bufferView'] as int];
            final off = (v['byteOffset'] as int?) ?? 0;
            final png = bin.sublist(off, off + (v['byteLength'] as int));
            final (w, h) = _pngSize(png);
            expect(sizes[im['name']], [w, h], reason: '$why ${im['name']}');
            biggest = [biggest, w, h].reduce((a, b) => a > b ? a : b);
          }
          expect(sizes.keys.toSet(), {for (final im in images) im['name']});
          expect(extras['textureSize'], biggest, reason: why);
        }

        // The same names for the same jobs: a hand's hold is `grip`, a
        // seat `seat_<n>`; each says what goes there in `attach`.
        final nodes = (json['nodes'] as List).cast<Map>();
        final names = [for (final n in nodes) n['name']];
        expect(names, isNot(contains('hold')), reason: why);
        expect(names, isNot(contains('seat')), reason: why);
        expect(names.where((n) => n == 'grip').length, lessThan(2));
        for (final n in nodes) {
          final name = n['name'] as String;
          if (name == 'grip' || name.startsWith('seat_')) {
            expect(n['mesh'], isNull, reason: '$why $name');
            expect((n['extras'] as Map?)?['attach'], isNotNull, reason: name);
          }
          if (name.startsWith('seat_')) {
            expect((n['extras'] as Map)['attach'], 'seat', reason: why);
          }
        }
        switch (e.what) {
          case 'sword' || 'held prop':
            final g = nodes.singleWhere((n) => n['name'] == 'grip');
            expect((g['extras'] as Map)['attach'], 'grip_R', reason: why);
          case 'shield':
            final s = nodes.singleWhere((n) => n['name'] == 'strap');
            expect((s['extras'] as Map)['attach'], 'shield_L', reason: why);
          case 'item':
            expect(names, contains('grip'), reason: why);
          case 'ride' || 'vehicle':
            expect(names, contains('seat_0'), reason: why);
        }

        // engine3d reads it back, every triangle there.
        final loaded = await loadGltfModel(e.glb, name: why);
        var tris = 0;
        loaded.node.visit(Matrix4.identity(), (n, _) {
          tris += n.mesh?.triangleCount ?? 0;
        });
        expect(tris, greaterThan(0), reason: why);
      }
    }
  }, timeout: const Timeout(Duration(minutes: 2))); // (24 exports, two looks)

  test('an item with a haft has one grip, where its haft is held', () {
    for (final d in spikePresets) {
      final m = buildItemModel(d);
      final (json, _) = _split(exportItemGlb(m));
      final grips = [
        for (final n in (json['nodes'] as List).cast<Map>())
          if (n['name'] == 'grip') n,
      ];
      expect(grips, hasLength(1), reason: d.name);
      if (m.info.points['grip'] case final p?) {
        final t = (grips.single['translation'] as List).cast<num>();
        expect(t[0], closeTo(p.x, 1e-3), reason: d.name);
        expect(t[1], closeTo(p.y, 1e-3), reason: d.name);
        expect(t[2], closeTo(p.z, 1e-3), reason: d.name);
      }
    }
  });
}
