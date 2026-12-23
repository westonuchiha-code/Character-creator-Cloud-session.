// How long the areas take to load and a frame takes while driving in
// each, in the real app on the machine it runs on: loads every area as
// the game does, follows a road (or laps the track) for some seconds and
// prints the numbers, then closes.
//
//   flutter build linux --profile -t tool/bench_main.dart
//   (or flutter run --profile -t tool/bench_main.dart on a phone)
//
// "UI" is the game's own work (physics, camera, marks, handing the scene
// to the graphics card); "raster" is the drawing.
import 'dart:io';

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:test_track/src/game/drive_session.dart';
import 'package:test_track/src/game/game_assets.dart';
import 'package:test_track/src/sim/controls.dart';

import '../test/support/driver.dart';

void main() => runApp(const MaterialApp(home: _Bench()));

class _Bench extends StatefulWidget {
  const _Bench();
  @override
  State<_Bench> createState() => _BenchState();
}

class _BenchState extends State<_Bench> {
  final _gpu = GpuRenderer();
  final _assets = GameAssets();
  DriveSession? _s;
  LineDriver? _driver;
  final _work = <double>[], _paint = <double>[];
  final _build = <double>[], _raster = <double>[];
  int _calls = 0, _triangles = 0;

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
    print('BENCH ${Platform.operatingSystem} ${size.width}x${size.height}');
    final catalog = await _assets.catalog();
    for (final a in catalog.areas) {
      final clock = Stopwatch()..start();
      final (area, car) = await (
        _assets.area(a),
        _assets.car(catalog.cars.first),
      ).wait;
      final loaded = clock.elapsedMilliseconds;
      final s = DriveSession(area, car);
      final line = s.track?.racingLine ?? area.area.roads.first.lanes[0].points;
      final d = LineDriver(line, loop: s.track != null, speed: 14);
      var near = double.infinity;
      for (final (i, p) in line.indexed) {
        final far = p.distanceTo(s.car.origin);
        if (far < near) {
          near = far;
          d.index = i;
        }
      }
      setState(() {
        _s = s;
        _driver = d;
      });
      await SchedulerBinding.instance.endOfFrame;
      await SchedulerBinding.instance.endOfFrame;
      final first = clock.elapsedMilliseconds;
      await Future<void>.delayed(const Duration(seconds: 2));
      for (final l in [_work, _paint, _build, _raster]) {
        l.clear();
      }
      await Future<void>.delayed(const Duration(seconds: 8));
      String of(List<double> v) {
        final x = [...v]..sort();
        if (x.isEmpty) return '-';
        String at(double p) =>
            x[((x.length - 1) * p).round()].toStringAsFixed(1);
        return '${at(0.5)} (95%: ${at(0.95)})';
      }

      // ignore: avoid_print
      print(
        'BENCH ${a.name}: loaded in $loaded ms, on screen in $first ms; '
        '${_build.length / 8} fps; UI ${of(_build)} ms (game ${of(_work)}, '
        'scene ${of(_paint)}), raster ${of(_raster)} ms; $_calls draw calls, '
        '$_triangles triangles; ${_gpu.onGpu ? 'GPU' : 'Classic'} renderer',
      );
    }
    exit(0);
  }

  void _frame(double dt) {
    final s = _s, d = _driver;
    if (s == null || d == null) return;
    _paint.add(_gpu.stats.ms);
    _calls = _gpu.stats.drawCalls;
    _triangles = _gpu.stats.triangles;
    final w = Stopwatch()..start();
    if (d.done) {
      s.toStart();
      d.index = 0;
    }
    final size = MediaQuery.sizeOf(context);
    s
      ..advance(dt, d.done ? CarControls.none : d.drive(s.car))
      ..cull(size.width / size.height);
    _work.add(w.elapsedMicroseconds / 1000);
  }

  @override
  Widget build(BuildContext context) {
    final s = _s;
    return s == null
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
