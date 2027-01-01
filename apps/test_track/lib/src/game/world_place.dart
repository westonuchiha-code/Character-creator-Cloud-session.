/// A big world as a place to drive: its tiles kept round the car by a
/// [WorldStreamer], the time of day on its clock.
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:app_shell/app_shell.dart' show runInBackground;
import 'package:engine3d/engine3d.dart';

import '../exports/glb.dart' show Json;
import '../exports/world_source.dart';
import '../scene/car_view.dart';
import '../scene/rail_breaks.dart';
import '../scene/world/world_streamer.dart';
import '../sim/car_body.dart';
import '../sim/ground.dart';
import '../sim/vec.dart';
import '../world/rails.dart';
import '../world/tracks.dart';
import 'drive_place.dart';

class WorldPlace extends DrivePlace {
  WorldPlace._(
    this.streamer,
    this._skidFiles,
    this.skidPictures,
    this._start,
    this._heading,
    this.track,
  );

  /// Where a drive starts, and the way to face there (null: as the
  /// road runs).
  final Vec3 _start;
  final double? _heading;

  /// Opens the world whose map file is [mapFile] in [source] and loads
  /// what stands round its middle (the first load: as long as it
  /// takes). [gpu]: it is drawn by a graphics card. Throws a
  /// [FormatException] naming the file when one cannot be read or is
  /// not what the format says. A world with a race has it beside its map
  /// (`<id>.track.json`: [track]), and a drive starts on its grid.
  static Future<WorldPlace> open(
    WorldSource source,
    String mapFile, {
    WorldBudgets budgets = const WorldBudgets(),
    required bool gpu,
    double? hour,
    double startX = 0,
    double startZ = 0,
    double? heading,
  }) async {
    final streamer = await WorldStreamer.open(
      source,
      mapFile,
      budgets: budgets,
      gpu: gpu,
      hour: hour,
    );
    try {
      final track = await _race(source, mapFile);
      if (track?.grid.firstOrNull?.position case final Vec3 at) {
        startX = at.x;
        startZ = at.z;
      }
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
      final broken = await _railPieces(source, streamer);
      await streamer.settle(startX, startZ);
      if (streamer.error case final String e) throw FormatException(e);
      return WorldPlace._(
        streamer,
        [...files.values, ...broken],
        {for (final e in files.entries) e.key: held[e.value]!},
        Vec3(startX, 0, startZ),
        heading,
        track,
      );
    } on Object {
      streamer.dispose();
      rethrow;
    }
  }

  /// Reads what its guardrails leave broken (the map's `pieces`), when it
  /// has any that break; answers the pictures held for it.
  static Future<List<String>> _railPieces(
    WorldSource source,
    WorldStreamer streamer,
  ) async {
    final runs = streamer.map.raw['railRuns'], ref = streamer.map.raw['pieces'];
    final file = ref is Json ? ref['file'] : null;
    if (runs is! Json || file is! String) return const [];
    final m = await runInBackground(prepareRailPieces, (source, file));
    final names = <int, String>{
      for (final e in m.pictureFiles.entries)
        e.key: worldFileOf(e.value, from: file),
    };
    final held = await streamer.pictures.hold(names.values);
    for (final (i, s) in m.surfaces.indexed) {
      s
        ..texture = held[names[m.pictureOf[i]]]
        ..crisp = false;
    }
    streamer.railPieces = RailPieces([
      for (final p in m.meshes) (p.group, p.mesh, m.surfaces[p.surface]),
    ], runs['pieces'] as Json?);
    return held.keys.toList();
  }

  /// The race of the world whose map file is [mapFile] (null: it has
  /// none).
  static Future<Track?> _race(WorldSource source, String mapFile) async {
    final file = raceFileOf(mapFile);
    final Uint8List bytes;
    try {
      bytes = await source.read(file);
    } on Object {
      return null;
    }
    try {
      return readTracks({
        'tracks': [jsonDecode(utf8.decode(bytes))],
      }).first;
    } on Object catch (e) {
      throw FormatException('$file: $e');
    }
  }

  final WorldStreamer streamer;
  final List<String> _skidFiles;

  @override
  final Map<String, ui.Image> skidPictures;

  @override
  DriveGround get ground => streamer.world;
  @override
  RailBook get rails => streamer.world.rails;
  @override
  RailPieces? get railPieces => streamer.railPieces;
  @override
  Node get root => streamer.root;
  @override
  Json? get skidInfo => streamer.map.skidMarks;
  @override
  final Track? track;
  @override
  double get drawDistance => streamer.budgets.drawDistance;

  PlaceSpot? _spot(Vec3 near, Vec3? facing, double within) {
    final s = streamer.world.resetSpot(near, facing: facing, within: within);
    if (s != null) return (position: s.position, yaw: s.yaw);
    return _onTrack(near, within);
  }

  /// A world without streets (a dirt track is none): the race's own
  /// put-back places, facing the way it is driven, where the ground is
  /// here and is the track's.
  PlaceSpot? _onTrack(Vec3 near, double within) {
    PlaceSpot? best;
    var least = double.infinity;
    for (final r in track?.respawns ?? const <TrackSpot>[]) {
      final d = r.position - near;
      if (d.x * d.x + d.z * d.z > within * within) continue;
      final far = Vec3(d.x, d.y * 3, d.z).length;
      if (far >= least) continue;
      final p = r.position;
      if (!ground.surfaceBelow(p.x, p.z, p.y + 0.5, _under)) continue;
      if ((_under.y - p.y).abs() > 0.5 || !_under.surface.road) continue;
      least = far;
      best = (position: p, yaw: math.atan2(r.forward.x, r.forward.z));
    }
    return best;
  }

  final _under = GroundHit();

  @override
  PlaceSpot? startSpot() {
    final h = _heading;
    // (The height of the ground there, so that the road nearest in
    // height too is found: a deck or the road under it.)
    final heights = streamer.world.heightsAt(_start.x, _start.z);
    final at = Vec3(_start.x, heights.isEmpty ? 0 : heights.last, _start.z);
    return _spot(at, h == null ? null : Vec3(math.sin(h), 0, math.cos(h)), 400);
  }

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
  void drew(int drawCalls) => streamer.drew(drawCalls);

  @override
  void leave() {
    streamer.pictures.letGo(_skidFiles);
    streamer.dispose();
  }
}
