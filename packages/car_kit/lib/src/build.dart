/// The pure builder: a design in, a model out. No Flutter, no images:
/// run it off the UI thread (`runInBackground(buildCarModel, design)`).
library;

import 'dart:typed_data';

import 'package:engine3d/engine3d.dart' show Vector3;

import 'bodies/bodies.dart';
import 'body_mounts.dart';
import 'design.dart';
import 'greybox.dart';
import 'model.dart';
import 'paint/finish.dart';
import 'paint/cabin_page.dart';
import 'paint/page.dart';
import 'paint/tiles.dart' show mix;
import 'parts/aero.dart';
import 'parts/aero_build.dart';
import 'parts/aero_paint.dart';
import 'parts/interior.dart';
import 'parts/interior_build.dart';
import 'parts/interior_paint.dart';
import 'parts/kit.dart';
import 'parts/kit_build.dart';
import 'parts/kit_paint.dart';
import 'parts/wheel_paint.dart';
import 'parts/wheels.dart';
import 'registry.dart';
import 'seating.dart';

/// Builds [d]'s model. A design that does not validate is built as
/// [CarKit.repair] makes it. (Until a body's panels are modelled it is
/// built as its grey box, on real wheels.)
CarModel buildCarModel(CarDesign d) => _build(d, true);

/// [d]'s model on the wheels it asks for, even where they do not fit
/// its arches (to show why: [CarKit.wheelFit]); the rest as
/// [buildCarModel] builds it.
CarModel buildCarModelAsAsked(CarDesign d) => _build(d, false);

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
  final mounts = mountsFor(body, r.drive);
  final wheels = WheelSpec.of(r, body);
  final modelled = modelledBodies[body.id];
  // The front and rear kits, from the body's mounts.
  final kit = KitSpec.of(r);
  final (shell, movers) = modelled == null
      ? (greyBox(body), const <CarMover>[])
      : modelled.build(r.drive, kit);
  final skin = modelled?.skin() ?? KitSkin.grey;
  final aero = AeroSpec.of(r);
  final kitPieces = [
    ...buildKit(kit, mounts, skin),
    // The sides and aero: what stands on a panel that opens moves with
    // it.
    ...buildAero(aero, mounts, skin, movers: {for (final m in movers) m.id}),
  ];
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
  int col(String id) => CarKit.channel(id)!.valueIn(r);
  paintWheels(page, wheels, rim: col('rim'), caliper: col('caliper'));
  paintKit(page, kit, accent: col('accent'), greyBox: modelled == null);
  paintAero(page, aero, coat: modelled == null ? null : _coat(r));
  // The interior: its parts from the cabin mount, on their own page; the
  // door cards (a modelled body's) panelled in the seat cover.
  final interior = InteriorSpec.of(r);
  final cabinColors = CabinColors(
    interior: col('interior'),
    seat: col('seat'),
    seat2: col('seat2'),
    accent: col('accent'),
    body: modelled == null ? greyBody : _coat(r).base,
  );
  final inside = buildInterior(
    interior,
    mounts,
    shell: modelled == null,
    clearTint: mix(col('accent'), 0xFFFFFFFF, 0.25),
  );
  if (modelled != null) paintDoorCard(page, interior, cabinColors);
  return CarModel(
    design: r,
    body: body,
    pieces: [
      for (final p in shell) p.moved(lift),
      for (final p in kitPieces) p.moved(lift),
      for (final p in inside.pieces) p.moved(lift),
      ...buildWheels(wheels, mounts.arches),
    ],
    mounts: mounts,
    movers: [for (final m in movers) m.moved(lift)],
    page: page.px,
    pageSize: pageTexels,
    lift: wheels.ride,
    cabinPage: paintCabin(interior, cabinColors),
    cabinPageSize: cabinTexels,
    interior: interior,
    seats: [
      for (final seat in measuredSeats(mounts.cabin, interior, inside.seats))
        seat.copyWith(
          hip: seat.hip + lift,
          pivot: seat.pivot == null ? null : seat.pivot! + lift,
        ),
    ]..sort((a, b) => (b.driver ? 1 : 0) - (a.driver ? 1 : 0)),
  );
}

Coat _coat(CarDesign d) =>
    Coat(PaintFinish.of(d), CarKit.channel('paint')!.valueIn(d));

/// [d] built and put in a scene in one go (on this thread).
Future<Car> buildCar(CarDesign d, {bool lit = false}) =>
    instantiateCar(buildCarModel(d), lit: lit);
