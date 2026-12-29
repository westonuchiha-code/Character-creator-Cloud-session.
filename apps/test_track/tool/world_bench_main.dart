// How the big world runs in the real app on the machine it runs on:
// the first load, then a drive along its streets at 1.5 times the
// fastest car's top speed while the clock runs from afternoon into
// night, and what a frame cost.
//
//   flutter build linux --profile -t tool/world_bench_main.dart
//   (or flutter run --profile -t tool/world_bench_main.dart on a phone)
//
// WORLD_BENCH_DRAW=0 in the environment leaves the 3D picture out and
// runs the frames off a 60 Hz timer: the game's own work alone, for a
// machine with no graphics card (where the software renderer would
// take a second a frame).
//
// WORLD_BENCH_LAPS=<n> drives the rectangle n times (1) and prints the
// memory in use after each: a long drive. WORLD_BENCH_JOBS=<n> sets how
// many tiles are made ready at once in the background (3), to see what
// the background work costs the frames on a machine with few cores.
//
// "game" is the session's own work in a frame (the tiles' loading and
// dropping, the colours, the physics, the camera), "show" hiding what
// is out of view and handing new meshes over, "UI" all of the frame on
// the UI thread, "raster" the drawing.
import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:test_track/src/game/drive_session.dart';
import 'package:test_track/src/game/game_assets.dart';
import 'package:test_track/src/exports/world_source.dart';
import 'package:test_track/src/game/world_place.dart';
import 'package:test_track/src/scene/world/world_streamer.dart';
import 'package:test_track/src/sim/car_setup.dart';
import 'package:test_track/src/sim/controls.dart';
import 'package:test_track/src/sim/tuning.dart';
import 'package:test_track/src/sim/vec.dart';

void main() => runApp(const MaterialApp(home: _Bench()));

class _Bench extends StatefulWidget {
  const _Bench();
  @override
  State<_Bench> createState() => _BenchState();
}

class _BenchState extends State<_Bench> {
  final _gpu = GpuRenderer();
  final _draw = Platform.environment['WORLD_BENCH_DRAW'] != '0';
  final _laps =
      int.tryParse(Platform.environment['WORLD_BENCH_LAPS'] ?? '') ?? 1;
  final _jobs = int.tryParse(Platform.environment['WORLD_BENCH_JOBS'] ?? '');
  int _lap = 0;
  final _rss = <int>[];
  final _assets = GameAssets();
  DriveSession? _s;
  WorldPlace? _place;
  final _game = <double>[], _show = <double>[], _paint = <double>[];
  final _build = <double>[], _raster = <double>[];
  int _calls = 0, _triangles = 0, _frames = 0;
  double _speed = 0;

  /// The drive: corner to corner of a rectangle of streets.
  late List<Vec3> _route;
  int _leg = 0;
  double _along = 0;

  @override
  void initState() {
    super.initState();
    SchedulerBinding.instance.addTimingsCallback((t) {
      for (final f in t) {
        _build.add(f.buildDuration.inMicroseconds / 1000);
        _raster.add(f.rasterDuration.inMicroseconds / 1000);
      }
    });
    _go();
  }

  Future<void> _go() async {
    await GpuRenderer.prepare();
    if (!mounted) return;
    final size = View.of(context).physicalSize;
    // ignore: avoid_print
    print(
      'BENCH ${Platform.operatingSystem} ${size.width}x${size.height}, '
      '${Platform.numberOfProcessors} cores',
    );
    final catalog = await _assets.catalog();
    final clock = Stopwatch()..start();
    final jobs = _jobs;
    final gpu = GpuRenderer.enabled && GpuRenderer.available;
    final place = jobs == null
        ? await _assets.worldPlace(gpu: gpu)
        : await WorldPlace.open(
            (await _assets.worldSource(tiledWorlds[0]))!,
            tiledWorlds[0].mapFile,
            gpu: gpu,
            budgets: WorldBudgets(tileJobs: jobs),
          );
    final car = await _assets.car(catalog.cars.first);
    final loaded = clock.elapsedMilliseconds;
    final s = DriveSession.inPlace(place, car);
    var top = 0.0;
    for (final e in catalog.cars) {
      final c = await _assets.car(e);
      top = math.max(top, CarSetup(c.spec, const DrivingTuning()).topSpeed);
      c.dispose();
    }
    _speed = top * 1.5;
    final m = place.streamer.map;
    final w = m.width / 2 - 55, d = m.depth / 2 - 55;
    _route = [
      Vec3(-w, 0, -d + 100),
      Vec3(w, 0, -d + 100),
      Vec3(w, 0, d - 100),
      Vec3(-w, 0, d - 100),
      Vec3(-w, 0, -d + 100),
    ];
    await place.streamer.settle(_route[0].x, _route[0].z);
    // From mid afternoon to night while it drives: 9 game hours.
    place.streamer.clock
      ..hour = 14
      ..hoursPerSecond = 9 / 25;
    place.streamer.stats.clearWork();
    // ignore: avoid_print
    print(
      'BENCH world: ${m.columns} x ${m.rows} tiles of ${m.tileSize} m; '
      'loaded in $loaded ms; ${place.streamer.measure()}; '
      '${ProcessInfo.currentRss >> 20} MB',
    );
    setState(() {
      _s = s;
      _place = place;
    });
    if (!_draw) {
      // (Frames still come, empty: pictures let go are only disposed
      // of some frames later.)
      Timer.periodic(const Duration(microseconds: 16667), (_) {
        _frame(1 / 60);
        SchedulerBinding.instance.scheduleFrame();
      });
    }
  }

  void _done() {
    final s = _place!.streamer;
    String of(List<double> v) {
      if (v.isEmpty) return '-';
      final sorted = [...v]..sort();
      return '${(v.reduce((a, b) => a + b) / v.length).toStringAsFixed(2)} '
          '(99%: ${sorted[(sorted.length * 0.99).floor()].toStringAsFixed(2)}, '
          'most ${sorted.last.toStringAsFixed(2)})';
    }

    final st = s.stats;
    // ignore: avoid_print
    print(
      'BENCH drive: $_frames frames at ${_speed.toStringAsFixed(1)} m/s, '
      'held ${_s!.held}; game ${of(_game)} ms, show ${of(_show)} ms, scene '
      '${of(_paint)} ms; UI ${of(_build)} ms, raster ${of(_raster)} ms; '
      '$_calls draw calls, $_triangles triangles; '
      '${!_draw ? 'not drawn' : (_gpu.onGpu ? 'GPU' : 'Classic')}\n'
      'BENCH tiles: ${st.loads} loads, ${st.drops} drops, a job '
      '${(st.jobMsTotal / math.max(1, st.jobs)).round()} ms on average, '
      '${st.jobMsMost.round()} at most; most in a frame: wanted tiles '
      '${st.evaluateMsMost.toStringAsFixed(2)} ms, nodes '
      '${st.buildMsMost.toStringAsFixed(2)} ms, colours '
      '${st.blendMsMost.toStringAsFixed(2)} ms for '
      '${st.blendVerticesMost} vertices; ${s.warmer.mostSent} vertices to '
      'the card at most; ${st.tableLoads} colour tables read; now '
      '${s.measure()}; ${ProcessInfo.currentRss >> 20} MB; hour '
      '${s.clock.hour.toStringAsFixed(1)}\n'
      'BENCH memory after each of $_laps laps, MB: $_rss; pictures read '
      '${s.pictures.loads.values.fold(0, (a, b) => a + b)} times, let go '
      '${s.pictures.released}, ${ImageReleaser.instance.pending} still '
      'waiting to be disposed of (${ImageReleaser.instance.bytes >> 20} '
      'MB); frames over '
      '16.7 ms of the game\'s own work: '
      '${_game.where((g) => g > 16.7).length}, over 8 ms: '
      '${_game.where((g) => g > 8).length}',
    );
    exit(0);
  }

  void _frame(double dt) {
    final s = _s;
    if (s == null) return;
    _paint.add(_gpu.stats.ms);
    _calls = _gpu.stats.drawCalls;
    _triangles = _gpu.stats.triangles;
    if (_draw) s.place.drew(_gpu.stats.drawCalls);
    if (_leg >= _route.length - 1) {
      _rss.add(ProcessInfo.currentRss >> 20);
      if (++_lap >= _laps) return _done();
      _leg = 0;
      _along = 0;
    }
    final a = _route[_leg], b = _route[_leg + 1];
    final length = a.distanceTo(b);
    final way = (b - a) / length;
    final w = Stopwatch()..start();
    // The car is carried along the route at the speed, on the ground
    // (a scripted drive: no car goes this fast by itself).
    final at = a + way * _along;
    final held = s.held;
    s.car
      ..placeOn(s.place.ground, at.x, at.z, math.atan2(way.x, way.z), below: 60)
      ..velocity = way * _speed;
    s.advance(dt, CarControls.none);
    if (s.held == held) _along += _speed * dt;
    if (_along >= length) {
      _along = 0;
      _leg++;
    }
    _game.add(w.elapsedMicroseconds / 1000);
    w.reset();
    final size = MediaQuery.sizeOf(context);
    s.cull(size.width / size.height);
    _show.add(w.elapsedMicroseconds / 1000);
    _frames++;
  }

  @override
  Widget build(BuildContext context) {
    final s = _s;
    return s == null || !_draw
        ? const SizedBox()
        : Viewport3D(
            key: ObjectKey(s),
            scene: s.scene,
            rig: s.camera,
            options: s.options,
            renderer: _gpu,
            joystick: false,
            onFrame: _frame,
          );
  }
}
