/// The pure builder: a design in, a model out. No Flutter, no images:
/// run it off the UI thread (`runInBackground(buildCarModel, design)`).
library;

import 'bodies/bodies.dart';
import 'body_mounts.dart';
import 'design.dart';
import 'greybox.dart';
import 'model.dart';
import 'paint/page.dart';
import 'registry.dart';

/// Builds [d]'s model. A design that does not validate is built as
/// [CarKit.repair] makes it. (Until a body's panels are modelled it is
/// built as its grey box.)
CarModel buildCarModel(CarDesign d) {
  final r = CarKit.repair(d);
  final body = CarKit.bodyOf(r);
  final mounts = mountsFor(body, r.drive);
  final modelled = modelledBodies[body.id];
  if (modelled == null) {
    return CarModel(
      design: r,
      body: body,
      pieces: greyBox(body),
      mounts: mounts,
    );
  }
  final (pieces, movers) = modelled.build(r.drive);
  return CarModel(
    design: r,
    body: body,
    pieces: pieces,
    mounts: mounts,
    movers: movers,
    page: modelled.paint(r),
    pageSize: pageTexels,
  );
}

/// [d] built and put in a scene in one go (on this thread).
Future<Car> buildCar(CarDesign d, {bool lit = false}) =>
    instantiateCar(buildCarModel(d), lit: lit);
