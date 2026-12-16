import 'dart:async';
import 'dart:io';

import 'package:car_kit/car_kit.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pad_input/pad_input.dart' show PadKeys, isGameButtonKey;

import 'chase.dart';
import 'controls.dart';
import 'driving.dart';
import 'laps.dart';
import 'race_car.dart';
import 'track.dart';
import 'track_scene.dart';

/// Driving [design] round the test circuit: the chase camera, the lap
/// timer and the controls.
class RacePage extends StatefulWidget {
  const RacePage({
    super.key,
    required this.design,
    this.track,
    this.car,
    this.touch,
  });

  final CarDesign design;

  /// For tests: the scene and the car, ready made.
  final TrackScene? track;
  final RaceCar? car;

  /// Show the touch controls (default: on Android, or once the screen is
  /// touched).
  final bool? touch;

  @override
  State<RacePage> createState() => _RacePageState();
}

class _RacePageState extends State<RacePage> {
  TrackScene? _track;
  RaceCar? _car;
  String? _error;

  final _gpu = GpuRenderer();
  final _rig = ChaseRig();
  final _pad = PadReader();
  final _touch = TouchInput();
  late bool _touchUi = widget.touch ?? Platform.isAndroid;

  late DriveState _state;
  late LapTimer _laps;
  int? _near;
  double _shownSteer = 0;

  /// The ground's height under the car (lower on the grass).
  double _groundY = 0;

  /// The numbers on screen, updated each frame.
  final _hud = ValueNotifier<int>(0);

  /// The clean look: full screen resolution, steady vertices, smooth
  /// textures (owner's choice over the PS1 low-res look).
  static final _options = RenderOptions.clean.copyWith(drawDistance: 150);

  @override
  void initState() {
    super.initState();
    unawaited(
      GpuRenderer.prepare().then((_) => mounted ? setState(() {}) : null),
    );
    _pad.start();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final track = widget.track ?? await TrackScene.build(Track.circuit());
      final car = widget.car ?? await loadRaceCar(widget.design);
      if (!mounted) {
        if (widget.car == null) car.dispose();
        return;
      }
      track.scene.root.add(car.car.root);
      setState(() {
        _track = track;
        _car = car;
        _reset();
      });
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    }
  }

  /// The car on the grid: a few metres behind the start line, pointing
  /// along the road; the clock waits for the line.
  void _reset() {
    final t = _track!.track;
    final (x, z) = t.at(-8);
    final spot = t.locate(x, z);
    _state = DriveState(x: x, z: z, heading: t.heading(spot.index));
    _near = spot.index;
    _laps = LapTimer(t.length);
    _place(0);
  }

  @override
  void dispose() {
    _pad.stop();
    _hud.dispose();
    _gpu.dispose();
    if (widget.car == null) _car?.dispose();
    super.dispose();
  }

  void _frame(double dt) {
    final track = _track, car = _car;
    if (track == null || car == null) return;
    final input = keyboardInput().merge(_pad.read()).merge(_touch.read());
    final t = track.track;
    final before = t.locate(_state.x, _state.z, near: _near);
    _state.step(dt, input, car.handling, onRoad: t.onRoad(before.offset));
    final spot = t.locate(_state.x, _state.z, near: before.index);
    _near = spot.index;
    _laps.update(spot.distance, dt);
    _groundY = track.groundY(spot.offset);
    _place(dt);
    _hud.value++;
  }

  /// Puts the car, its wheels and the camera where the state says.
  void _place(double dt) {
    final c = _car!.car;
    c.root
      ..position = Vector3(_state.x, _groundY, _state.z)
      ..rotation = Quaternion.axisAngle(Vector3(0, 1, 0), _state.heading);
    c.roll(_state.roll);
    if ((_state.steer - _shownSteer).abs() > 0.002) {
      _shownSteer = _state.steer;
      c.steer(_shownSteer);
    }
    _rig.follow(_state, dt);
    _track!.follow(_state.x, _state.z);
  }

  /// Keeps a controller's keys from doing anything else (Android turns
  /// an unused B button into Back).
  KeyEventResult _key(FocusNode _, KeyEvent e) {
    final k = e.logicalKey;
    final game =
        isGameButtonKey(k) ||
        PadKeys.buttons.containsKey(k) ||
        k == LogicalKeyboardKey.arrowUp ||
        k == LogicalKeyboardKey.arrowDown ||
        k == LogicalKeyboardKey.arrowLeft ||
        k == LogicalKeyboardKey.arrowRight;
    return game ? KeyEventResult.handled : KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final track = _track;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Focus(
        onKeyEvent: _key,
        child: Listener(
          onPointerDown: (e) {
            if (e.kind == PointerDeviceKind.touch && !_touchUi) {
              setState(() => _touchUi = true);
            }
          },
          child: Stack(
            children: [
              if (track != null && _car != null)
                Positioned.fill(
                  child: Viewport3D(
                    scene: track.scene,
                    rig: _rig,
                    options: _options,
                    renderer: _gpu,
                    joystick: false,
                    onFrame: _frame,
                  ),
                )
              else
                Center(
                  child: _error != null
                      ? Text(
                          'Could not load: $_error',
                          style: const TextStyle(color: Colors.white),
                        )
                      : const CircularProgressIndicator(),
                ),
              if (track != null && _car != null) ...[
                Positioned(left: 8, top: 8, right: 8, child: _Hud(this)),
                if (_touchUi) ..._touchButtons(),
              ],
              Positioned(
                right: 4,
                top: 4,
                child: SafeArea(
                  child: IconButton.filledTonal(
                    tooltip: 'Pick another car',
                    onPressed: () => Navigator.maybePop(context),
                    icon: const Icon(Icons.directions_car_filled),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _touchButtons() {
    Widget pedal(IconData icon, void Function(bool) set, {double size = 76}) =>
        Listener(
          onPointerDown: (_) => set(true),
          onPointerUp: (_) => set(false),
          onPointerCancel: (_) => set(false),
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.4),
                width: 2,
              ),
            ),
            child: Icon(icon, color: Colors.white70, size: size * 0.5),
          ),
        );
    return [
      Positioned(
        left: 16,
        bottom: 16,
        child: SafeArea(
          child: Row(
            children: [
              pedal(Icons.arrow_left, (v) => _touch.left = v),
              const SizedBox(width: 12),
              pedal(Icons.arrow_right, (v) => _touch.right = v),
            ],
          ),
        ),
      ),
      Positioned(
        right: 16,
        bottom: 16,
        child: SafeArea(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              pedal(Icons.keyboard_double_arrow_down, (v) => _touch.brake = v),
              const SizedBox(width: 12),
              pedal(
                Icons.keyboard_double_arrow_up,
                (v) => _touch.gas = v,
                size: 92,
              ),
            ],
          ),
        ),
      ),
    ];
  }
}

/// The lap, the lap time, the best and last laps and the speed.
class _Hud extends StatelessWidget {
  const _Hud(this.s);
  final _RacePageState s;

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(
      color: Colors.white,
      fontSize: 15,
      fontWeight: FontWeight.w600,
      fontFeatures: [FontFeature.tabularFigures()],
      shadows: [Shadow(blurRadius: 3), Shadow(blurRadius: 1)],
    );
    final small = style.copyWith(fontSize: 11, fontWeight: FontWeight.w400);
    return SafeArea(
      child: ValueListenableBuilder(
        valueListenable: s._hud,
        builder: (context, _, _) {
          final l = s._laps;
          final onGpu = s._gpu.onGpu;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Lap ${l.laps + 1}   ${lapText(l.current)}', style: style),
              Text('Best ${lapText(l.best)}', style: style),
              Text('Last ${lapText(l.last)}', style: small),
              const SizedBox(height: 4),
              Text('${s._state.kmh.abs().round()} km/h', style: style),
              Text(
                onGpu ? 'GPU renderer' : 'Classic renderer',
                style: small.copyWith(color: Colors.white60),
              ),
            ],
          );
        },
      ),
    );
  }
}
