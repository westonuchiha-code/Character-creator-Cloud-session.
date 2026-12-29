/// A big world as a place to drive: its tiles kept round the car by a
/// [WorldStreamer], the time of day on its clock.
library;

import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';

import '../exports/glb.dart' show Json;
import '../exports/world_source.dart';
import '../scene/car_view.dart';
import '../scene/world/world_streamer.dart';
import '../sim/car_body.dart';
import '../sim/ground.dart';
import '../sim/vec.dart';
import '../world/tracks.dart';
import 'drive_place.dart';

class WorldPlace extends DrivePlace {
  WorldPlace._(this.streamer, this._skidFiles, this.skidPictures);

  /// Opens the world whose map file is [mapFile] in [source] and loads
  /// what stands round its middle (the first load: as long as it
  /// takes). [gpu]: it is drawn by a graphics card. Throws a
  /// [FormatException] naming the file when one cannot be read or is
  /// not what the format says.
  static Future<WorldPlace> open(
    WorldSource source,
    String mapFile, {
    WorldBudgets budgets = const WorldBudgets(),
    required bool gpu,
    double? hour,
  }) async {
    final streamer = await WorldStreamer.open(
      source,
      mapFile,
      budgets: budgets,
      gpu: gpu,
      hour: hour,
    );
    try {
      // The skid marks' pictures, by their set.
      final files = <String, String>{};
      final sets = streamer.map.skidMarks?['sets'];
      if (sets is Map) {
        for (final e in sets.entries) {
          final file = e.value is Map ? (e.value as Map)['file'] : null;
          if (file is String) files[e.key as String] = 'pictures/$file';
        }
      }
      final held = await streamer.pictures.hold(files.values);
      await streamer.settle(0, 0);
      if (streamer.error case final String e) throw FormatException(e);
      return WorldPlace._(streamer, files.values.toList(), {
        for (final e in files.entries) e.key: held[e.value]!,
      });
    } on Object {
      streamer.dispose();
      rethrow;
    }
  }

  final WorldStreamer streamer;
  final List<String> _skidFiles;

  @override
  final Map<String, ui.Image> skidPictures;

  @override
  DriveGround get ground => streamer.world;
  @override
  Node get root => streamer.root;
  @override
  Json? get skidInfo => streamer.map.skidMarks;
  @override
  Track? get track => null;
  @override
  double get drawDistance => streamer.budgets.drawDistance;

  PlaceSpot? _spot(Vec3 near, Vec3? facing, double within) {
    final s = streamer.world.resetSpot(near, facing: facing, within: within);
    return s == null ? null : (position: s.position, yaw: s.yaw);
  }

  @override
  PlaceSpot? startSpot() => _spot(Vec3.zero, null, 400);
  @override
  PlaceSpot? resetSpot(Vec3 near, {Vec3? facing}) => _spot(near, facing, 300);
  @override
  bool gone(Vec3 at) => !streamer.world.onMap(at.x, at.z);
  @override
  Vec3 get middle => Vec3.zero;
  @override
  void lightScene(Scene scene) {}

  @override
  String? get problem => streamer.error;

  @override
  bool before(double dt, CarBody car) {
    final at = car.origin, v = car.velocity;
    streamer.update(dt, at.x, at.z, v.x, v.z);
    return streamer.groundReady(at.x, at.z, v.x, v.z);
  }

  @override
  void show(Scene scene, Camera camera, double aspect, CarView car) {
    streamer.show(scene, camera, aspect);
    car.light(streamer.blend.onThings);
  }

  @override
  void leave() {
    streamer.pictures.letGo(_skidFiles);
    streamer.dispose();
  }
}
