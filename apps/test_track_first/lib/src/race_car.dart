/// The cars to drive: the nine stock bodies (car_kit's ready-made cars)
/// or one saved by the Car Creator in the Asset Locker (a preset of
/// kind 'car'), built off the UI thread and put in the scene.
library;

import 'dart:convert';

import 'package:app_shell/app_shell.dart';
import 'package:car_kit/car_kit.dart';

import 'driving.dart';

/// A car in the scene and how it drives.
class RaceCar {
  RaceCar(this.car, this.handling);
  final Car car;
  final CarHandling handling;

  void dispose() => car.dispose();
}

/// How [d] drives: its wheelbase, its tyres' size and the steering lock
/// its wheels are checked to clear the arches at.
CarHandling handlingOf(CarDesign d) {
  final r = CarKit.repair(d);
  final body = CarKit.bodyOf(r);
  return CarHandling(
    wheelbase: body.wheelbase,
    wheelRadius: CarKit.wheelsOf(r).radius,
    steerLock: steerLock,
  );
}

/// [design]'s model (a top-level function: it runs in the background).
CarModel buildCarJob(Map<String, Object?> design) =>
    buildCarModel(CarDesign.fromJson(design));

/// Builds [d] ([inline]: on this thread, for tests) and puts it in a
/// scene.
Future<RaceCar> loadRaceCar(CarDesign d, {bool inline = false}) async {
  final job = d.toJson();
  final model = inline
      ? buildCarJob(job)
      : await runInBackground(buildCarJob, job);
  return RaceCar(await instantiateCar(model), handlingOf(d));
}

/// A Car Creator car from a Locker file's [bytes] (null: not a car).
CarDesign? carFromLocker(List<int> bytes) {
  try {
    final j = jsonDecode(utf8.decode(bytes));
    if (j is! Map || j['kind'] != CarDesign.kind) return null;
    return CarKit.repair(CarDesign.fromJson(j));
  } on FormatException {
    return null;
  }
}
