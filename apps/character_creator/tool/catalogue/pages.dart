// The creators whose pages the catalogue reads (walk.dart).
import 'package:car_kit/car_kit.dart';
import 'package:character_creator/src/cars/car_controller.dart';
import 'package:character_creator/src/cars/car_render.dart';
import 'package:character_creator/src/cars/car_tabs.dart';
import 'package:character_creator/src/controller.dart';
import 'package:character_creator/src/items/item_controller.dart';
import 'package:character_creator/src/items/item_render.dart';
import 'package:character_creator/src/items/item_tabs.dart';
import 'package:character_creator/src/monsters/monster_controller.dart';
import 'package:character_creator/src/monsters/monster_render.dart';
import 'package:character_creator/src/monsters/monster_tabs.dart';
import 'package:character_creator/src/realistic/realistic_marks.dart';
import 'package:character_creator/src/realistic/realistic_wear.dart';
import 'package:character_creator/src/rides/ride_controller.dart';
import 'package:character_creator/src/rides/ride_render.dart';
import 'package:character_creator/src/rides/ride_tabs.dart';
import 'package:character_creator/src/rooms/room_controller.dart';
import 'package:character_creator/src/rooms/room_tabs.dart';
import 'package:character_creator/src/rows.dart';
import 'package:character_creator/src/tabs.dart';
import 'package:character_creator/src/vehicles/vehicle_controller.dart';
import 'package:character_creator/src/vehicles/vehicle_render.dart';
import 'package:character_creator/src/vehicles/vehicle_tabs.dart';
import 'package:character_creator/src/weapons/weapon_controller.dart';
import 'package:character_creator/src/weapons/weapon_render.dart';
import 'package:character_creator/src/weapons/weapon_tabs.dart';
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:item_kit/item_kit.dart';
import 'package:monster_kit/monster_kit.dart';
import 'package:ride_kit/ride_kit.dart';
import 'package:room_kit/room_kit.dart';
import 'package:vehicle_kit/vehicle_kit.dart';

import '../../test/room_rows.dart'
    show closedInArea, groundArea, roadArea, trackArea;
import 'walk.dart';

final _look = FacetLook.values.first;

List<SeenRow> characterRows() {
  final c = CreatorController();
  final ctx = TabCtx(c, _look);
  return walkPages<CharacterDesign>(
    // (Every body: some parts are cut for one alone.)
    starts: [
      junoDesign,
      keiDesign,
      boDesign,
      for (final b in FacetParts.inSlot(PartSlot.body))
        if (!{junoDesign.body, keiDesign.body, boDesign.body}.contains(b.id))
          junoDesign.copyWith(body: b.id),
      // (Prints go on a tee, jewels for the hair on locs.)
      junoDesign.copyWith(top: 'tee_boxy_oversized', hair: 'locsLong'),
    ],
    load: c.load,
    design: () => c.design,
    // (The moves and the weapons have lists of their own; a garment's
    // colourways are its kit's.)
    pages: () => [
      for (final cat in categories)
        if (cat.id != 'moves' && cat.id != 'gear')
          for (final p in cat.subs)
            ('${cat.label} > ${p.label}', () => p.rows(ctx)),
    ],
    json: (d) => d.toJson(),
    skip: (page, r) => r.label == 'Colourway' && !page.startsWith('Hair'),
    samePage: true,
    flatPage: (page) => page.startsWith('Outfits') || page.startsWith('Start'),
  );
}

List<SeenRow> itemRows(String family) {
  final c = ItemController();
  final ctx = ItemCtx(c, _look, ItemThumbs(ItemFactory(), enabled: false));
  return walkPages<GameItemDesign>(
    starts: [
      for (final d in gameItemPresets)
        if (d.family == family) d,
    ],
    load: c.load,
    design: () => c.design,
    pages: () => [
      if (c.design.family == family)
        for (final cat in itemCategoriesFor(family))
          for (final p in cat.pages)
            ('${cat.label} > ${p.label}', () => p.rows(ctx)),
    ],
    json: (d) => d.toJson(),
  );
}

List<SeenRow> weaponRows(WeaponKind kind) {
  final c = WeaponController();
  final ctx = WeaponCtx(
    c,
    _look,
    WeaponThumbs(WeaponFactory(), enabled: false),
  );
  return walkPages<WeaponDesign>(
    starts: [for (final t in weaponTypesOf(kind)) WeaponDesign(t.id, '', t.id)],
    load: c.load,
    design: () => c.design,
    pages: () => [
      if (c.type.kind == kind)
        for (final cat in weaponCategoriesFor(kind))
          for (final p in cat.pages)
            ('${cat.label} > ${p.label}', () => p.rows(ctx)),
    ],
    json: (d) => d.toJson(),
    skip: (_, r) => r.label == 'Colourway',
  );
}

List<SeenRow> monsterRows(String type) {
  final c = MonsterController();
  final ctx = MonsterCtx(
    c,
    _look,
    MonsterThumbs(MonsterFactory(), enabled: false),
  );
  return walkPages<MonsterDesign>(
    starts: MonsterKit.types[type]!.presets,
    load: c.load,
    design: () => c.design,
    pages: () => [
      if (c.type.id == type)
        for (final cat in monsterCategoriesOf(c.type))
          for (final p in cat.pages)
            ('${cat.label} > ${p.label}', () => p.rows(ctx)),
    ],
    json: (d) => d.toJson(),
  );
}

List<SeenRow> rideRows(String type) {
  final c = RideController();
  final ctx = RideCtx(c, _look, RideThumbs(RideFactory(), enabled: false));
  return walkPages<ItemDesign>(
    starts: RideKit.types[type]!.presets,
    load: c.load,
    design: () => c.design,
    pages: () => [
      if (c.type.id == type)
        for (final cat in rideCategories(c.type))
          for (final p in cat.pages)
            ('${cat.label} > ${p.label}', () => p.rows(ctx)),
    ],
    json: (d) => d.toJson(),
  );
}

List<SeenRow> vehicleRows() {
  final c = VehicleController();
  final ctx = VehicleCtx(
    c,
    _look,
    VehicleThumbs(VehicleFactory(), enabled: false),
  );
  return walkPages<VehicleDesign>(
    starts: vehiclePresets,
    load: c.load,
    design: () => c.design,
    pages: () => [
      for (final cat in vehicleCategories)
        for (final p in cat.pages)
          ('${cat.label} > ${p.label}', () => p.rows(ctx)),
    ],
    json: (d) => d.toJson(),
  );
}

List<SeenRow> carRows() {
  final c = CarController();
  final ctx = CarCtx(c, _look, CarThumbs(CarFactory(), enabled: false));
  return walkPages<CarDesign>(
    starts: CarKit.presets,
    load: c.load,
    design: () => c.design,
    pages: () => [
      for (final cat in carCategories)
        for (final p in cat.pages)
          ('${cat.label} > ${p.label}', () => p.rows(ctx)),
    ],
    json: (d) => d.toJson(),
  );
}

/// The non-anime creator's clothes and skin marks.
List<SeenRow> realisticRows() {
  var d = const RealisticDesign();
  final marks = RealisticMarks(
    design: () => d,
    onSet: (n) => d = n,
    onPreview: (_) {},
    look: () {},
  );
  return walkPages<RealisticDesign>(
    starts: [
      for (final sex in RealisticSex.values)
        RealisticDesign(
          sex: sex,
          outfit: ROutfit.of(sex),
          skinMarks: [
            SkinMark(SkinMarkKind.values.first, SkinMarkArea.of('cheekL')!),
          ],
        ),
    ],
    load: (n) => d = n,
    design: () => d,
    pages: () => [
      for (final p in realisticWearPages)
        (
          'Clothes > ${p.label}',
          () => realisticWearRows(
            RealisticWearCtx(
              design: () => d,
              slot: p.slot,
              look: _look,
              onSet: (n) => d = n,
              onPreview: (_) {},
            ),
            p,
          ),
        ),
      ('Skin marks', marks.rows),
    ],
    json: (d) => d.toJson(),
    samePage: true,
  );
}

/// A road under a retaining wall with a mural on it.
RoomDesign _wallRoad() => repairRoom(
  const RoomDesign(
    name: 'Wall road',
    width: 200,
    depth: 200,
    outdoor: true,
    streets: [
      RoomStreet(
        id: 'street1',
        points: [(100, 30)],
        pieces: [
          RoadPiece(
            length: 60,
            hill: RoadHill(up: HillFace.wall, side: HillSide.right, high: 8),
          ),
        ],
        murals: [RoadMural(20, 32)],
      ),
    ],
  ),
);

/// The Room Creator's rows, on a room, a yard and an area with each thing
/// the ground carries. (Its objects, items and wrecks have lists of their
/// own.)
List<SeenRow> roomRows() {
  final c = RoomController();
  final ctx = RoomCtx(c, onHold: (_) {});
  final sizes = {for (final d in roomSamples) d.name: d};
  return walkPages<RoomDesign>(
    starts: [
      const RoomDesign(name: 'Room'),
      repairRoom(
        const RoomDesign(name: 'Yard', width: 24, depth: 24, outdoor: true),
      ),
      groundArea(),
      trackArea(),
      roadArea(),
      closedInArea(),
      battlePlaces.first,
      ?sizes[mezzanineSample.name],
      _wallRoad(),
      ?sizes['Platform hall'],
    ],
    load: c.load,
    design: () => c.design,
    pages: () => [
      for (final cat in roomCategories)
        if (cat.id != 'place' && cat.id != 'logic')
          (cat.label, () => cat.rows(ctx)),
    ],
    json: (d) => d.toJson(),
    skip: (_, r) => const {'Add', 'items', 'wrecks', 'platform'}.contains(r.id),
    samePage: true,
    idOf: (PageRow r) => rowKey(r).replaceAll(RegExp(r'\d+'), '#'),
  );
}
