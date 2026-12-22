// Colours in every .glb are glTF's: `baseColorFactor` linear (as
// `COLOR_0` already was), and engine3d's reader turns them back. A colour
// set in a creator comes back the same through each exporter and the
// reader: the character's see-through tints and see-through jacket, the
// equip set's and the equipment's, a car's window tint, a room's dark
// glow material, a held prop's parts. Weapons and rides write no colour
// factor of their own (their colours are on the page and in COLOR_0).
import 'dart:typed_data';

import 'package:car_kit/car_kit.dart';
import 'package:character_creator/src/held_props.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart'
    show RoomDesign, dimColour, exportRoomGlb, placeObject;

/// The surfaces engine3d's reader makes of [glb], by name.
Future<Map<String, Surface>> _read(List<int> glb) async {
  final root = (await loadGltfModel(Uint8List.fromList(glb), name: 'f')).node;
  final out = <String, Surface>{};
  void walk(Node n) {
    if (n.material case final s?) out[s.name] ??= s;
    // (A mesh of several materials: each part's.)
    for (final (_, _, s) in n.parts ?? const <(int, int, Surface)>[]) {
      out[s.name] ??= s;
    }
    n.children.forEach(walk);
  }

  walk(root);
  return out;
}

/// The see-through surface of [s].
Surface _clear(Map<String, Surface> s) =>
    s.values.firstWhere((v) => v.clear != null);

/// Each channel of [got] within 1 of [want]'s (RGB).
void _same(int got, int want, String why) {
  for (final sh in const [16, 8, 0]) {
    expect(
      ((got >> sh) & 255) - ((want >> sh) & 255),
      inInclusiveRange(-1, 1),
      reason:
          '$why: #${(got & 0xFFFFFF).toRadixString(16)} vs '
          '#${(want & 0xFFFFFF).toRadixString(16)}',
    );
  }
}

/// [json]'s materials' colour factors (RGB), by name.
Map<String, List<double>> _factors(Map<String, Object?> json) => {
  for (final m in (json['materials'] as List? ?? const []).cast<Map>())
    if ((m['pbrMetallicRoughness'] as Map?)?['baseColorFactor']
        case final List f)
      '${m['name']}': [for (final v in f.take(3)) (v as num).toDouble()],
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final ruby = clearTint('glass.ruby')!, pink = clearTint('plastic.pink')!;
  final player = junoDesign.copyWith(
    accessories: {...junoDesign.accessories, PartSlot.face: 'face_round_wood'},
    clear: {'face': ruby.id},
  );

  test('the character: see-through tints and the clear jacket', () async {
    final model = FacetModel.build(player.toSpec());
    final s = await _read(exportFacetGlb(model, faces: false));
    _same(s['clear_face']!.color, ruby.color, 'clear_face');
    final jacket = junoDesign
        .copyWith(outer: 'jacket_clear_vinyl')
        .withClear(CharacterDesign.outerClear, pink);
    final jm = FacetModel.build(jacket.toSpec());
    final j = await _read(exportFacetGlb(jm, faces: false));
    _same(j['plastic']!.color, clearLayerTint(jm.spec).color, 'plastic');
  });

  test('the equip set and the equipment', () async {
    final set = exportEquipSet(player);
    final items = (set.index['items']! as List).cast<Map>();
    final face =
        set.files[items.firstWhere((i) => i['slot'] == 'face')['file']]!;
    _same(_clear(await _read(face)).color, ruby.color, 'equip set');
    final eq = exportFacetWithEquipment(FacetModel.build(player.toSpec())).items
        .firstWhere((i) => i.slot == PartSlot.face);
    _same(_clear(await _read(eq.info.bytes)).color, ruby.color, 'equipment');
  });

  test('a car\'s window tint', () async {
    final smoke = clearTint('glass.smoke')!;
    final d = CarKit.start.withPart(CarKit.windowTint, smoke.id);
    final glb = exportCarGlb(buildCarModel(d));
    final s = await _read(glb);
    final f = _factors(glbJson(glb)!);
    // (The window glass: the material whose factor is the tint.)
    final names = [
      for (final e in s.entries)
        if (e.value.clear != null &&
            f[e.key] != null &&
            (e.value.color & 0xFFFFFF) == (smoke.color & 0xFFFFFF))
          e.key,
    ];
    expect(names, isNotEmpty, reason: 'window glass read back in its tint');
    // (Linear in the file: below the sRGB value for a mid colour.)
    final r = ((smoke.color >> 16) & 255) / 255;
    expect(
      f[names.first]![0],
      closeTo(linearChannel((smoke.color >> 16) & 255), 1e-4),
    );
    expect(f[names.first]![0], lessThan(r));
  });

  test('a room\'s dark glow material (its factor, linear)', () async {
    final d = placeObject(
      const RoomDesign(name: 'x', width: 6, depth: 6),
      'floorLamp',
      1,
      1,
      0,
      id: 'o',
    ).$1!;
    // (The old way of drawing a light that is off, kept for older
    // readers; nothing in the file draws with it, so its factor is read.)
    final f = _factors(glbJson(exportRoomGlb(d))!)['dim']!;
    for (final v in f) {
      expect(v, closeTo(linearChannel(dimColour & 0xFF), 1e-4));
    }
  });

  test('a held prop\'s parts', () async {
    final spec = junoDesign.toSpec();
    for (final p in heldProps) {
      final want = <String, int>{};
      void walk(Node n) {
        if (n.mesh != null) want[n.name] = n.material?.color ?? 0xFFFFFFFF;
        n.children.forEach(walk);
      }

      walk(p.build());
      final s = await _read(exportPropGlb(p, spec));
      for (final e in want.entries) {
        if (s[e.key] case final got?) {
          _same(got.color, e.value, '${p.id} ${e.key}');
        }
      }
    }
  });
}
