/// The pure builder: a design in, a model out. No Flutter, no images:
/// run it off the UI thread (`runInBackground(buildCarModel, design)`).
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart' show Vector3;

import 'bodies/bodies.dart';
import 'body_mounts.dart';
import 'damage/damage.dart';
import 'damage/damage_paint.dart';
import 'design.dart';
import 'greybox.dart';
import 'lights.dart';
import 'model.dart';
import 'mounts.dart' show CarMounts;
import 'paint/blood.dart';
import 'paint/finish.dart';
import 'paint/livery.dart';
import 'paint/cabin_page.dart';
import 'paint/page.dart';
import 'paint/rim_split.dart';
import 'paint/tiles.dart' show mix;
import 'parts/aero.dart';
import 'parts/aero_build.dart';
import 'parts/aero_paint.dart';
import 'parts/armour.dart' show ArmourSpec, WheelArmour, isWholeArmour;
import 'parts/armour_build.dart' show buildArmour, paintWheelArmour;
import 'parts/back_fit.dart';
import 'parts/back_fit_build.dart';
import 'parts/back_fit_paint.dart';
import 'parts/bed_gear.dart';
import 'parts/bed_gear_build.dart';
import 'parts/engine.dart';
import 'parts/extras.dart';
import 'parts/extras_build.dart';
import 'parts/engine_build.dart';
import 'parts/engine_picture.dart';
import 'parts/engine_paint.dart';
import 'parts/interior.dart';
import 'parts/interior_build.dart';
import 'parts/interior_paint.dart';
import 'parts/interior_wear.dart';
import 'parts/kit.dart';
import 'parts/kit_build.dart';
import 'parts/kit_paint.dart';
import 'parts/lights_build.dart';
import 'parts/pipes_build.dart';
import 'parts/lights_paint.dart';
import 'parts/service.dart';
import 'parts/service_build.dart';
import 'bodies/shell_lines.dart';
import 'parts/shell_cuts.dart';
import 'parts/shell_cuts_build.dart';
import 'parts/shop_box.dart';
import 'parts/theatre.dart';
import 'parts/work_load.dart';
import 'parts/work_load_build.dart';
import 'parts/theatre_build.dart';
import 'parts/theatre_paint.dart';
import 'parts/tyres.dart';
import 'parts/derby.dart';
import 'parts/weapons.dart';
import 'parts/weapons_build.dart';
import 'parts/wheel_paint.dart';
import 'parts/wheels.dart';
import 'parts/wipers.dart';
import 'registry.dart';
import 'seating.dart';
import 'windows.dart';

/// Builds [d]'s model. A design that does not validate is built as
/// [CarKit.repair] makes it. (Until a body's panels are modelled it is
/// built as its grey box, on real wheels.)
CarModel buildCarModel(CarDesign d) => _build(d, true);

/// [d]'s model on the wheels it asks for, even where they do not fit
/// its arches (to show why: [CarKit.wheelFit]); the rest as
/// [buildCarModel] builds it.
CarModel buildCarModelAsAsked(CarDesign d) => _build(d, false);

/// Moves the front plate forward to stand just off the fitted bumper's
/// skin where that skin crosses it (a deep jaw, a wide mouth).
void _seatFrontPlate(List<CarPiece> shell, List<CarPiece> kit) {
  const off = 0.006, edge = 0.004;
  for (final plate in shell.where((p) => p.name == 'plate.front')) {
    final v = plate.mesh.positions;
    if (v.isEmpty) continue;
    var x = -1e9, y0 = 1e9, y1 = -1e9, z0 = 1e9, z1 = -1e9;
    for (var i = 0; i < v.length; i += 3) {
      x = math.max(x, v[i]);
      y0 = math.min(y0, v[i + 1]);
      y1 = math.max(y1, v[i + 1]);
      z0 = math.min(z0, v[i + 2]);
      z1 = math.max(z1, v[i + 2]);
    }
    var front = -1e9;
    // (A microcar's moulding is skin too.)
    for (final p in kit.where(
      (p) => p.name == 'bumper.front.nose' || p.name == 'bumper.front.micro',
    )) {
      final q = p.mesh.positions, ix = p.mesh.indices;
      for (var t = 0; t + 2 < ix.length; t += 3) {
        var tx = -1e9, ty0 = 1e9, ty1 = -1e9, tz0 = 1e9, tz1 = -1e9;
        for (var c = 0; c < 3; c++) {
          final i = ix[t + c] * 3;
          tx = math.max(tx, q[i] + p.position.x);
          ty0 = math.min(ty0, q[i + 1] + p.position.y);
          ty1 = math.max(ty1, q[i + 1] + p.position.y);
          tz0 = math.min(tz0, q[i + 2] + p.position.z);
          tz1 = math.max(tz1, q[i + 2] + p.position.z);
        }
        if (ty1 > y0 + edge &&
            ty0 < y1 - edge &&
            tz1 > z0 + edge &&
            tz0 < z1 - edge) {
          front = math.max(front, tx);
        }
      }
    }
    // (A plate that already stands before the skin keeps its place.)
    if (front - plate.position.x <= x + 1e-5) continue;
    final to = front + off - plate.position.x;
    for (var i = 0; i < v.length; i += 3) {
      v[i] += to - x;
    }
  }
}

CarModel _build(CarDesign d, bool fit) {
  var r = CarKit.repair(d);
  if (!fit) {
    r = r.copyWith(
      parts: {
        ...r.parts,
        for (final s in CarKit.wheelSlots)
          if (s.option(d.parts[s.id] ?? '') != null) s.id: d.parts[s.id]!,
      },
    );
  }
  final body = CarKit.bodyOf(r);
  // (What cuts into the shell changes the room over the seats: an open
  // top has no roof.)
  final shellSpec = ShellSpec.of(r);
  final mounts = shellMounts(
    mountsFor(body, r.drive),
    shellSpec,
    ShellLines.of(body.id),
  );
  final wheels = WheelSpec.of(r, body);
  // Where the wheels stand: in the body's arches.
  final arches = mounts.arches;
  final modelled = modelledBodies[body.id];
  // The front and rear kits, from the body's mounts.
  final kit = KitSpec.of(r);
  // The livery, the stickers, the plates and the wear.
  final livery = CarKit.liveryOf(r);
  final (built0, movers0) = modelled == null
      ? (greyBox(body), const <CarMover>[])
      : modelled.build(r.drive, kit);
  // What cuts into the shell (an open top...): the body cut by its own
  // lines and closed again (parts/shell_cuts_build.dart).
  final (built, movers) = modelled == null
      ? (built0, movers0)
      : cutShell(shellSpec, body.id, built0, movers0, mounts, modelled.skin());
  final shell = [
    for (final p in built)
      // (The front plate taken off.)
      if (p.name != 'plate.front' || livery.frontPlate == FrontPlate.fitted) p,
  ];
  final skin = modelled?.skin() ?? KitSkin.grey;
  final aero = AeroSpec.of(r);
  final service = ServiceSpec.of(r);
  final engine = EngineSpec.of(r);
  final kitPieces = [
    // (A motor has no tail pipe.)
    ...buildKit(kit, mounts, skin, exhaust: !engine.engine.isElectric),
    // The sides and aero: what stands on a panel that opens moves with
    // it.
    ...buildAero(
      aero,
      mounts,
      skin,
      movers: {for (final m in movers) m.id},
      lids: _lidReach(built),
    ),
    // A taxi's sign, a patrol car's light bar: on the roof.
    ...buildService(service, mounts),
  ];
  // The small parts laid against the shell as built, and the aero parts
  // a body with no bonnet or hatch window carries elsewhere.
  final extras = ExtrasSpec.of(r);
  kitPieces.addAll(
    buildExtras(extras, aero, mounts, skin, shell: shell, kit: [...kitPieces]),
  );
  // What stands on the bed, or on a car's boot or roof's back
  // (parts/bed_gear_build.dart); a work box's sides open.
  final (bedPieces, bedMovers) = buildBedTop(
    BedTop.of(r),
    mounts,
    skin,
    shell: shell,
    movers: {for (final m in movers) m.id},
    lids: _lidReach(built),
  );
  kitPieces.addAll(bedPieces);
  // (A lid with a bed part on it opens only as far as that clears the
  // cabin.)
  final lidMovers = clearLoadedLids(movers, bedPieces, ShellLines.of(body.id));
  // The front plate stands on the bumper that is fitted: before a face
  // that comes further forward than the stock one, never sunk in it.
  _seatFrontPlate(shell, kitPieces);
  // The armour: laid on the car as it now stands, over what is fitted
  // (parts/armour_build.dart).
  final armour = ArmourSpec.of(r);
  final (armourPieces, movedPlates, replaced) = buildArmour(
    armour,
    body: body.id,
    shell: shell,
    kit: kitPieces,
    parts: {for (final p in damagePartsFor(r)) p.id},
    coat: _coat(r),
    ride: wheels.ride,
  );
  kitPieces.addAll(armourPieces);
  // (The number plates on the ram or the girders, where they are seen;
  // the panels a whole door, bonnet or bumper takes the place of.)
  for (final p in movedPlates) {
    shell[shell.indexWhere((q) => q.name == p.name)] = p;
  }
  for (final list in [shell, kitPieces]) {
    for (var i = list.length - 1; i >= 0; i--) {
      if (!replaced.containsKey(list[i])) continue;
      if (replaced[list[i]] case final left?) {
        list[i] = left;
      } else {
        list.removeAt(i);
      }
    }
  }
  // The windscreen's wipers, and the washers' nozzles.
  final (wipers, wiperMovers) = buildWipers(
    shell,
    kitPieces,
    mounts.cabin.driverSide,
  );
  // The finish's answer to the light, baked into the painted faces'
  // colours (a grey box keeps its plain grey).
  if (modelled != null) {
    final coat = _coat(r);
    for (final p in [...shell, ...kitPieces.where((p) => p.paint)]) {
      final m = p.mesh;
      if (p.glass || m.colors == null) continue;
      bakeFinish(m.colors!, m.normals, m.uvs, coat);
    }
  }
  // The body stands at its ride height; the wheels stay on the ground.
  final lift = Vector3(0, wheels.ride, 0);
  // A grey box's page is white but for the wheels' tiles (its own
  // colours are in its vertices).
  final page = modelled == null
      ? Page(
          Uint32List(pageTexels * pageTexels)
            ..fillRange(0, pageTexels * pageTexels, 0xFFFFFFFF),
        )
      : Page(modelled.paint(r));
  if (modelled != null) {
    // Stickers and plates in their own colours, then wear and dirt over
    // everything: painted now, once.
    paintStickers(page, livery, modelled.livery, modelled.spots);
    paintWindowStickers(page, livery);
    paintPlate(page, livery.plate, livery.plateText);
    paintWear(page, modelled.livery, livery.wear, livery.dirt);
  }
  int col(String id) => CarKit.channel(id)!.valueIn(r);
  paintWheels(
    page,
    wheels,
    // (Rear rims of their own colour: the tiles in the colour both are
    // tinted from, paint/rim_split.dart.)
    rim: switch ((wheels.rimFront, wheels.rimRear)) {
      (final front?, final rear?) => rimBase(front, rear),
      _ => col('rim'),
    },
    caliper: col('caliper'),
  );
  if (armour.wheels != WheelArmour.none) {
    paintWheelArmour(page, armour.metals['armourWheelsMetal']!, _coat(r));
  }
  if (livery.wear == Wear.barnFind) {
    paintWheelRust(page, wheels.radius, wheels.rimRadius);
  }
  paintKit(page, kit, accent: col('accent'), greyBox: modelled == null);
  paintAero(page, aero, coat: modelled == null ? null : _coat(r));
  if (modelled != null && livery.wear == Wear.barnFind) paintBarnTiles(page);
  paintService(page, service);
  if (extras.cornerLamps != CornerLamps.none) paintCornerLamp(page);
  if (extras.lampShow) paintLampShow(page);
  // The interior: its parts from the cabin mount, on their own page; the
  // door cards (a modelled body's) panelled in the seat cover.
  final interior = InteriorSpec.of(r);
  final cabinColors = CabinColors(
    interior: col('interior'),
    seat: col('seat'),
    seat2: col('seat2'),
    seat3: col('seat3'),
    accent: col('accent'),
    body: modelled == null ? greyBody : _coat(r).base,
    curtain: col(Curtains.channel),
  );
  // (Glass in the sides behind the front doors: where curtains hang.)
  final sideGlass =
      modelled == null ||
      built.any(
        (p) =>
            p.name.startsWith('glass.quarter') ||
            p.name.startsWith('glass.door.rear'),
      );
  final inside = buildInterior(
    interior,
    mounts,
    shell: modelled == null,
    clearTint: mix(col('accent'), 0xFFFFFFFF, 0.25),
    sideGlass: sideGlass,
  );
  if (modelled != null) paintDoorCard(page, interior, cabinColors);
  // What fills the back: behind the front seats, or in the bed.
  final backFit = BackFit.of(r);
  final back = buildBack(backFit, mounts, interior);
  // A show truck's add-ons: painted panels on the sides (on a shop
  // box's walls where one is fitted), a sign board, decorations.
  final theatre = TheatreSpec.of(
    r,
    sign: CarKit.text(SignTopper.text)!.valueIn(r),
  );
  final theatrePieces = buildTheatre(
    theatre,
    mounts,
    body: [...shell, ...armourPieces.where((p) => isWholeArmour(p.name))],
    box: back.place != null && backFit == BackFit.shopBox
        ? ShopBoxPlan.of(mounts)
        : null,
  );
  // The engine bay and the underside: from the mounts, on the interior
  // parts' page.
  final cabinPage = paintCabin(interior, cabinColors);
  paintCabinExtras(CabinPage(cabinPage), interior, cabinColors);
  paintBack(CabinPage(cabinPage), lining: col('back'), fit: col('back2'));
  // (Only a car with the box carries its tiles: every other car's page
  // stays as it was.)
  if (back.place != null && backFit.fitted) {
    paintFittedBack(
      CabinPage(cabinPage),
      lining: col('back'),
      fit: col('back2'),
    );
  }
  if (back.place != null && backFit == BackFit.shopBox) {
    paintShopBox(
      CabinPage(cabinPage),
      box: col('back2'),
      panel: col('back'),
      stripe: col('accent'),
    );
  }
  paintEngine(
    cabinPage,
    engine,
    cover: col('camCover'),
    leads: col('plugLeads'),
    accent: col('accent'),
  );
  paintServiceCabin(cabinPage);
  // (Only a car with the sign carries its tile.)
  if (theatre.topper != SignTopper.none ||
      (extras.chin == ChinSpoiler.billboard) ||
      extras.sunVisor == SunVisor.litSign) {
    paintSign(CabinPage(cabinPage), theatre.sign, col('accent'));
  }
  // In the bay: the modelled engine, or a picture of one in its place.
  final view = BayView.of(r);
  final cover = bayCover([...shell, ...kitPieces], mounts);
  final parts = buildEngine(
    engine,
    mounts,
    wheels: wheels,
    kit: kit,
    modelled: modelled != null,
  );
  final under = view.isPicture
      ? [
          for (final p in parts)
            if (!p.bay) p,
          ...buildBayPicture(mounts, under: cover),
        ]
      : seatInBay(parts, mounts, cover);
  final bayPicture = bayPicturePage(
    view,
    paint: modelled == null ? null : _coat(r).base,
  );
  // The underglow and the under-dash glow; the lamps lit, on pages of
  // their own made now, once.
  final glow = buildGlow(
    Underglow.of(r),
    DashGlow.of(r),
    mounts,
    kit: kit,
    exhaust: !engine.engine.isElectric,
    modelled: modelled != null,
  );
  paintGlowTiles(page);
  final guardPieces = buildCabGuard(CabGuard.of(r), mounts);
  // A show exhaust: laid round everything that is on the car.
  final pipes = engine.engine.isElectric
      ? const <CarPiece>[]
      : buildPipes(
          kit,
          PipeFinish.of(r),
          mounts,
          skin,
          shell: shell,
          around: [
            ...kitPieces,
            ...back.pieces,
            ...theatrePieces,
            ...guardPieces,
          ],
        );
  // A box back (a shop box on a body with no bed): what of the body it
  // stands over is cut away, and what opened there (the tail's lid, rear
  // doors, a deck's engine cover) is fixed under it (parts/shop_box.dart).
  final boxBack = back.place == BackPlace.belt ? ShopBoxPlan.of(mounts) : null;
  final taken = <String>{};
  final onBody = [
    for (final p in shell) p.moved(lift),
    for (final p in kitPieces) p.moved(lift),
    for (final p in wipers) p.moved(lift),
    for (final p in pipes) p.moved(lift),
    for (final p in inside.pieces) p.moved(lift),
    for (final p in buildMeter(service, mounts)) p.moved(lift),
    for (final p in guardPieces) p.moved(lift),
    for (final p in under) p.moved(lift),
    for (final p in glow.body) p.moved(lift),
    if (modelled != null)
      for (final p in modelled.windowStickers(livery)) p.moved(lift),
  ];
  final underBox = boxBack == null
      ? onBody
      : () {
          final cut = <CarPiece>[];
          for (final p in onBody) {
            final c = clipPieceCorner(
              p,
              (x, y, z) => boxBack.behind(x),
              (x, y, z) => boxBack.over(y - lift.y),
            );
            if (!identical(c, p) && p.mover != null) taken.add(p.mover!);
            if (c != null) cut.add(c);
          }
          return [for (final p in cut) taken.contains(p.mover) ? p.fixed : p];
        }();
  final placed = [
    ...underBox,
    for (final p in back.pieces) p.moved(lift),
    for (final p in theatrePieces) p.moved(lift),
    ...glow.ground,
    // (Each tyre as the design has it: good, flat or a bare rim.)
    ...buildWheels(wheels, arches, states: tyreStatesOf(r)),
  ];
  // The side windows wind down: each door's glass a part of its own, on
  // its door (windows.dart).
  // (Twin rear doors: everything on the rear lid, kit parts and
  // stickers too, split onto its two doors.)
  final (doored, shellMovers) = twinRearDoors(shellSpec, body.id, placed, [
    for (final m in lidMovers)
      if (!taken.contains(m.id)) m.moved(lift),
  ]);
  final (car, windows) = fitWindows(doored, shellMovers);
  // The weapons stand on the car as it is with everything else on it.
  final weapons = buildWeapons(
    WeaponSpec.of(r),
    mounts,
    car: car,
    movers: [
      for (final m in [
        ...shellMovers,
        for (final m in back.movers) m.moved(lift),
        for (final m in kitMovers(kit, mounts)) m.moved(lift),
        for (final m in bedMovers) m.moved(lift),
        for (final m in wiperMovers) m.moved(lift),
      ])
        // (What a box back stands over no longer opens.)
        if (!taken.contains(m.id)) m,
      for (final w in windows) w.mover,
    ],
    lift: wheels.ride,
    paint: col(WeaponFinish.channel),
  );
  // (The derby parts last: parts/derby.dart.)
  final derby = buildDerby(
    DerbySpec.of(r),
    mounts,
    body: body.id,
    car: [...car, ...weapons.pieces],
    movers: weapons.movers,
    lift: wheels.ride,
    number: livery.numberText,
    colors: livery.numberColors,
  );
  final pieces = [
    ...car,
    ...weapons.pieces,
    ...derby.pieces,
    // (The suspension under a car lifted high: parts/lift_kit.dart.)
    ...buildLiftKit(wheels, mounts, car: car, paint: col(suspensionColour)),
  ];
  final glowColor = col('glow');
  // The damage the design asks for: each part damaged swapped for its
  // stage's pieces, skinned from its stage's page (damage/damage.dart).
  // (Kept clear of the good tyres whatever the tyres' states.)
  final damage = DamageSource(
    pieces,
    body.id,
    wheels: [
      for (final p in buildWheels(wheels, arches))
        if (p.wheel) p,
    ],
  );
  final shown = modelled == null
      ? pieces
      : damagedPieces(pieces, body.id, r.damage, source: damage);
  final stages = {
    for (final p in shown)
      if (p.stage > 0) p.stage,
  };
  // The interior's condition: each of its pieces swapped for the stage's
  // copy (the same name), the door cards laid over (parts/interior_wear.dart).
  final seats = [
    for (final seat in measuredSeats(mounts.cabin, interior, inside.seats))
      seat.copyWith(
        hip: seat.hip + lift,
        pivot: seat.pivot == null ? null : seat.pivot! + lift,
      ),
  ]..sort((a, b) => (b.driver ? 1 : 0) - (a.driver ? 1 : 0));
  // (A box back is outside the cabin, as a bed's load is.)
  final inBed = back.place == BackPlace.bed || back.place == BackPlace.belt;
  final wear = InteriorWearSource(
    pieces: pieces,
    cabinPage: cabinPage,
    bodyPage: modelled == null ? null : page.px,
    spec: interior,
    cabin: mounts.cabin,
    seats: seats,
    backInside: !inBed,
    backFrontX: inBed || back.place == null || back.box == null
        ? null
        : back.box![3],
    lift: wheels.ride,
  );
  final wearStage = InteriorWear.of(r).index;
  final worn = wearStage == 0
      ? shown
      : () {
          final copies = Map<CarPiece, CarPiece>.identity();
          final stage = wear.stagePieces(wearStage);
          for (final (i, p) in wear.wearing.indexed) {
            copies[p] = stage[i];
          }
          return [
            for (final p in shown) copies[p] ?? p,
            ...wear.doorCards(
              shown,
              wearStage,
              name: (door, _) => '$door.card',
            ),
          ];
        }();
  final blood = BloodLevel.of(r);
  final bloodSource = BloodSource(pieces);
  final over = [
    for (final l in carLayers)
      if (l.of(r) case final at when at >= 0)
        (
          l.levels[at].tinted
              ? tintLayer(bloodSource.pages(worn, l)[at], col(l.colour!))
              : bloodSource.pages(worn, l)[at],
          l.texels,
        ),
  ];
  return CarModel(
    design: r,
    body: body,
    pieces: worn,
    undamaged: pieces,
    blood: blood,
    bloodSource: bloodSource,
    layers: {
      for (final l in carLayers)
        if (l.of(r) case final at when at >= 0) l.id: l.levels[at].id,
    },
    overPage: over.isEmpty ? null : stackLayers(over),
    wearStage: wearStage,
    wearPage: wearStage == 0 ? null : wear.page(wearStage),
    wearSource: wear,
    damagePages: {for (final s in stages) s: damagePage(page.px, damage, s)},
    mounts: mounts,
    movers: derby.movers,
    weapons: weapons.weapons,
    derby: derby.fit,
    windows: windows,
    shownWith: {...kitShownWith(kit), ...shellShownWith(pieces)},
    page: page.px,
    pageSize: pageTexels,
    glassTint: CarKit.windowTintOf(r),
    lift: wheels.ride,
    cabinPage: cabinPage,
    cabinPageSize: cabinTexels,
    litPage: () {
      final lit = litService(litPage(page.px, kit), service);
      if (extras.cornerLamps != CornerLamps.none) litCornerLamp(lit);
      if (extras.lampShow) litLampShow(lit);
      return lit;
    }(),
    litCabinPage: () {
      final lit = litServiceCabin(litCabinPage(cabinPage));
      if (extras.sunVisor == SunVisor.litSign) litVisorSign(lit);
      return lit;
    }(),
    livery: livery,
    bayPicture: bayPicture,
    bayPictureSize: bayPicture == null ? 0 : bayPictureTexels,
    glowColor: glowColor,
    lightsData: lightsGameData(
      pieces,
      kit: kit,
      glow: glowColor,
      service: service,
      movers: [for (final m in kitMovers(kit, mounts)) m.moved(lift)],
    ),
    service: service,
    interior: interior,
    upholstery: {
      ...upholsteryGameData(interior, cabinColors),
      ...cabinExtrasGameData(
        interior,
        mounts.cabin,
        cabinColors,
        sideGlass: sideGlass,
      ),
      // (How worn the inside is: EXPORTS.md, Cars: Interior condition.)
      'condition': InteriorWear.values[wearStage].name,
    },
    back: _backData(
      back.place == null ? BackFit.none : backFit,
      mounts,
      wheels.ride,
      place: back.place,
      lining: col('back'),
      fitOut: col('back2'),
      overEngineLid: back.overEngineLid,
      triangles: back.pieces.fold(0, (a, p) => a + p.mesh.triangleCount),
      roomTriangles: back.roomTriangles,
      roomItems: back.roomItems,
      box: back.box == null
          ? null
          : [
              for (var i = 0; i < 6; i++)
                back.box![i] + (i % 3 == 1 ? wheels.ride : 0),
            ],
    ),
    engine: engine,
    engineData: engineGameData(
      engine,
      mounts,
      size: Vector3(body.length, body.height, body.width),
      lift: wheels.ride,
      add: _extraMass(interior) + (back.place == null ? 0 : backFit.kg),
      exhaust: kit.exhaust.name,
      body: body.id,
    ),
    seats: seats,
  );
}

/// [backGameData], and with a shop box its hatch and the room inside
/// (at the ride height [ride]).
Map<String, Object?> _backData(
  BackFit f,
  CarMounts m,
  double ride, {
  required BackPlace? place,
  required int lining,
  required int fitOut,
  required bool overEngineLid,
  required int triangles,
  required int roomTriangles,
  required List<String> roomItems,
  List<double>? box,
}) {
  Object? up(Object? v) => switch (v) {
    {
      'min': [final num a, final num b, final num c],
      'max': [final num d, final num e, final num g],
    } =>
      {
        'min': [a, b + ride, c],
        'max': [d, e + ride, g],
      },
    final Map v => {for (final e in v.entries) e.key: up(e.value)},
    _ => v,
  };
  return {
    ...backGameData(
      f,
      place: place,
      lining: lining,
      fitOut: fitOut,
      overEngineLid: overEngineLid,
      triangles: triangles,
      roomTriangles: roomTriangles,
      roomItems: roomItems,
      box: box,
    ),
    if (f == BackFit.shopBox)
      ...?(up(shopBoxGameData(m)) as Map?)?.cast<String, Object?>(),
    // (The fit marker: each fill this body has no room for even reworked
    // to its space, and why; the creator refuses those.)
    'cannotFit': {
      for (final v in BackFit.values)
        if (v != BackFit.none) v.name: ?fitBack(v, m),
    },
  };
}

/// What the interior's choices weigh over the stock cabin (estimates,
/// kilograms).
double _extraMass(InteriorSpec i) =>
    switch (i.cage) {
      RollCage.none => 0.0,
      RollCage.half => 18.0,
      RollCage.full => 35.0,
    } +
    (i.seats == Seats.racing ? -8 : 0) +
    (i.rear == RearCabin.cargoFloor ? -14 : 0);

Coat _coat(CarDesign d) => Coat(
  PaintFinish.of(d),
  CarKit.channel('paint')!.valueIn(d),
  shift: CarKit.channel('paintShift')!.valueIn(d),
);

/// [d] built and put in a scene in one go (on this thread).
Future<Car> buildCar(CarDesign d, {bool lit = false}) =>
    instantiateCar(buildCarModel(d), lit: lit);

/// How far along the car each of [shell]'s lids reaches (by its mover's
/// id; not the doors): what stands on one rides with it.
Map<String, (double, double)> _lidReach(List<CarPiece> shell) {
  final out = <String, (double, double)>{};
  for (final p in shell) {
    final id = p.mover;
    if (id == null || id.startsWith('door') || p.glass) continue;
    final b = p.mesh.bounds;
    final lo = b[0] + p.position.x, hi = b[3] + p.position.x;
    final (a, z) = out[id] ?? (lo, hi);
    out[id] = (math.min(a, lo), math.max(z, hi));
  }
  return out;
}
