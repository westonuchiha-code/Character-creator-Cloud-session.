/// Motorised vehicles for the Vehicle Creator, built with engine3d: any
/// body on any chassis (kart, car, monster truck, boat hull), parts,
/// world-palette paint with our own pixel-art stripes and decals, and
/// exports for games (.glb plus a `.vehicle.json` sidecar).
library;

export 'src/body.dart' show BodySpec, BodyShape, Cabin, bodySpecs;
export 'src/design.dart';
export 'src/glb_export.dart';
export 'src/layout.dart'
    show ChassisSpec, Gear, Mount, chassisSpecs, chassisOf, mountFor, seatsOf;
export 'src/model.dart';
export 'src/registry.dart';
export 'src/vehicle_json.dart';
