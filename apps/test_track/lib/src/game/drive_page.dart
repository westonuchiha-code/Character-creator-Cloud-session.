/// The driving screen: the area and the car loading, then a
/// [DriveSession] shown with its controls and its numbers.
library;

import 'dart:async';
import 'dart:io';

import 'package:app_shell/app_shell.dart' show Breadcrumbs;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pad_input/pad_input.dart' show PadKeys, isGameButtonKey;

import '../scene/area_view.dart';
import '../scene/car_view.dart';
import '../scene/tyre_smoke.dart';
import 'drive_place.dart';
import 'drive_session.dart';
import 'input.dart';
import 'lap_timer.dart';
import 'pause_menu.dart';
import 'touch_controls.dart';

class DrivePage extends StatefulWidget {
  const DrivePage({
    super.key,
    required this.carName,
    required this.areaName,
    this.loadArea,
    this.loadPlace,
    required this.loadCar,
    this.loadSmoke,
    this.touch,
    this.android,
  });

  /// What is loading, for the loading screen.
  final String carName, areaName;

  /// The area belongs to whoever loads it (it is kept for the next
  /// drive); the car is this page's.
  final Future<AreaView> Function()? loadArea;

  /// Instead of [loadArea]: any place to drive (the big world), told
  /// whether a graphics card draws it. It is this page's: let go when
  /// the page closes.
  final Future<DrivePlace> Function(bool gpu)? loadPlace;
  final Future<CarView> Function() loadCar;

  /// The tyres' smoke, kept by whoever loads it (null: none).
  final Future<SmokeKit> Function()? loadSmoke;

  /// Show the touch controls (default: on Android, or once the screen is
  /// touched).
  final bool? touch;

  /// Read controllers as Android sends them (default: on Android).
  final bool? android;

  @override
  State<DrivePage> createState() => DrivePageState();
}

class DrivePageState extends State<DrivePage> {
  /// The drive, once it has loaded.
  DriveSession? session;
  String? _error;

  final _gpu = GpuRenderer();
  late final _pad = PadReader(android: widget.android);
  final _touch = TouchInput();
  final _smooth = SteerSmoother();
  late bool _touchUi = widget.touch ?? Platform.isAndroid;

  /// A controller is being used: the touch buttons make room until the
  /// screen is touched.
  bool _padUsed = false;

  /// The pause menu is up and the drive stands still.
  bool paused = false;

  /// Buttons still held from before (a press counts once; what closed
  /// the menu is not a press on the road).
  bool _resetHeld = false, _pauseHeld = false, _driftHeld = false;
  final _focus = FocusNode(debugLabel: 'drive');
  double _aspect = 2;

  /// The numbers on screen, updated each frame.
  final _hud = ValueNotifier<int>(0);

  @override
  void initState() {
    super.initState();
    // (Nothing of the phone's own over the controls while driving.)
    if (Platform.isAndroid) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    }
    unawaited(_load());
  }

  Future<void> _load() async {
    CarView? car;
    Future<DrivePlace>? own;
    try {
      final clock = Stopwatch()..start();
      await GpuRenderer.prepare();
      final place = widget.loadPlace != null
          ? widget.loadPlace!(GpuRenderer.enabled && GpuRenderer.available)
          : widget.loadArea!().then<DrivePlace>(AreaPlace.new);
      // (Its own place is let go if anything else fails.)
      own = widget.loadPlace == null ? null : place;
      final (area, view) = await (place, widget.loadCar()).wait;
      car = view;
      final smoke = await widget.loadSmoke?.call();
      if (!mounted) {
        car.dispose();
        if (own != null) area.leave();
        return;
      }
      _pad.start();
      setState(() => session = DriveSession.inPlace(area, view, smoke: smoke));
      Breadcrumbs.note(
        '${widget.carName} in ${widget.areaName}: loaded in '
        '${clock.elapsedMilliseconds} ms',
      );
    } catch (e) {
      car?.dispose();
      unawaited(own?.then((p) => p.leave(), onError: (Object _) {}));
      if (mounted) setState(() => _error = '$e');
    }
  }

  @override
  void dispose() {
    if (Platform.isAndroid) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
    _pad.stop();
    _focus.dispose();
    _hud.dispose();
    _gpu.dispose();
    session?.view.dispose();
    if (widget.loadPlace != null) session?.place.leave();
    super.dispose();
  }

  void _frame(double dt) {
    final s = session;
    if (s == null) return;
    s.place.drew(_gpu.stats.drawCalls);
    if (paused) {
      s.cull(_aspect);
      return;
    }
    final hands = keyboardInput(
      null,
      widget.android,
      _pad.phone.analogTriggers,
    ).merge(_pad.read());
    if (hands.pad && !_padUsed) {
      setState(() => _padUsed = true);
      // (So a menu shows where the controller is.)
      FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.alwaysTraditional;
    }
    final asked = hands.merge(_touch.read());
    if (asked.reset && !_resetHeld) _backOnRoad();
    _resetHeld = asked.reset;
    if (asked.pause && !_pauseHeld) pause();
    _pauseHeld = asked.pause;
    var c = asked.car;
    if (c.handbrake == 0) _driftHeld = false;
    if (_driftHeld) c = c.copyWith(handbrake: 0);
    s.camera
      ..lookX = asked.lookX
      ..lookY = asked.lookY
      ..lookBehind = asked.lookBehind;
    s
      ..advance(
        dt,
        c.copyWith(steer: _smooth.step(c.steer, dt, smooth: asked.smooth)),
      )
      ..cull(_aspect);
    _hud.value++;
  }

  void pause() {
    if (session == null || paused) return;
    // (The menu reads the controller its own way.)
    _pad.stop();
    setState(() => paused = true);
  }

  void resume() {
    if (!paused) return;
    _pad.start();
    _resetHeld = _pauseHeld = _driftHeld = true;
    setState(() => paused = false);
    _focus.requestFocus();
  }

  /// Back to the picker.
  void _leave() {
    _pad.stop();
    Navigator.maybePop(context);
  }

  void _backOnRoad() {
    _smooth.reset();
    session?.backOnRoad();
  }

  /// Keeps a controller's keys from doing anything else (Android turns
  /// an unused B button into Back).
  KeyEventResult _key(FocusNode _, KeyEvent e) {
    final k = e.logicalKey;
    if (paused) return KeyEventResult.ignored;
    if (k == LogicalKeyboardKey.escape) {
      // (While driving it pauses: read with the other keys.)
      if (e is KeyDownEvent && session == null) _leave();
      return KeyEventResult.handled;
    }
    final game =
        isGameButtonKey(k) ||
        PadKeys.buttons.containsKey(k) ||
        k == LogicalKeyboardKey.space ||
        k == LogicalKeyboardKey.arrowUp ||
        k == LogicalKeyboardKey.arrowDown ||
        k == LogicalKeyboardKey.arrowLeft ||
        k == LogicalKeyboardKey.arrowRight;
    return game ? KeyEventResult.handled : KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final s = session;
    final size = MediaQuery.sizeOf(context);
    _aspect = size.height == 0 ? 2 : size.width / size.height;
    return Scaffold(
      backgroundColor: const Color(0xFF10151C),
      body: Focus(
        focusNode: _focus,
        autofocus: true,
        onKeyEvent: _key,
        child: Listener(
          onPointerDown: (e) {
            final touch = e.kind == PointerDeviceKind.touch;
            if (_padUsed || touch && !_touchUi) {
              FocusManager.instance.highlightStrategy =
                  FocusHighlightStrategy.automatic;
              setState(() {
                _padUsed = false;
                _touchUi |= touch;
              });
            }
          },
          onPointerHover: (e) {
            // (A mouse picked up.)
            if (_padUsed && e.delta.distance > 1) {
              setState(() => _padUsed = false);
            }
          },
          child: Stack(
            children: [
              if (s != null)
                Positioned.fill(
                  child: Viewport3D(
                    scene: s.scene,
                    rig: s.camera,
                    options: s.options,
                    renderer: _gpu,
                    joystick: false,
                    onFrame: _frame,
                  ),
                )
              else
                Positioned.fill(child: _loading()),
              if (s != null)
                // (Positioned: a child that is not would decide the
                // stack's size.)
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  child: IgnorePointer(
                    child: ValueListenableBuilder(
                      valueListenable: _hud,
                      builder: (context, _, _) => s.place.problem == null
                          ? const SizedBox.shrink()
                          : Padding(
                              padding: const EdgeInsets.all(12),
                              child: Text(
                                s.place.problem!,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.white,
                                  backgroundColor: Colors.black54,
                                ),
                              ),
                            ),
                    ),
                  ),
                ),
              if (s != null && _touchUi && !_padUsed && !paused)
                Positioned.fill(child: TouchControls(input: _touch)),
              if (s != null)
                Positioned(
                  left: 14,
                  top: 8,
                  child: IgnorePointer(
                    child: SafeArea(child: _Numbers(s, _gpu, _hud)),
                  ),
                ),
              if (!paused && !(_padUsed && s != null))
                Positioned(
                  right: 12,
                  top: 8,
                  child: SafeArea(
                    child: Row(
                      children: [
                        if (s != null)
                          _TopButton(
                            tip: 'Back on the road',
                            icon: Icons.replay,
                            onTap: _backOnRoad,
                          ),
                        const SizedBox(width: 10),
                        _TopButton(
                          tip: 'Pick another car or area',
                          icon: Icons.directions_car_filled,
                          onTap: _leave,
                        ),
                      ],
                    ),
                  ),
                ),
              if (paused)
                Positioned.fill(
                  child: PauseMenu(
                    onResume: resume,
                    onRoad: () {
                      _backOnRoad();
                      resume();
                    },
                    onChange: _leave,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _loading() => Center(
    child: _error != null
        ? Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'Could not load: $_error',
              style: const TextStyle(color: Colors.white),
            ),
          )
        : Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 18),
              Text(
                'Loading ${widget.carName}, ${widget.areaName}',
                style: const TextStyle(color: Colors.white70),
              ),
            ],
          ),
  );
}

class _TopButton extends StatelessWidget {
  const _TopButton({
    required this.tip,
    required this.icon,
    required this.onTap,
  });
  final String tip;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tip,
    onPressed: onTap,
    // (Never the target of the keys that drive.)
    focusNode: FocusNode(skipTraversal: true, canRequestFocus: false),
    iconSize: 26,
    padding: const EdgeInsets.all(11),
    style: IconButton.styleFrom(
      backgroundColor: const Color(0x50101820),
      foregroundColor: Colors.white,
      side: const BorderSide(color: Color(0xB0FFFFFF), width: 2),
    ),
    icon: Icon(icon),
  );
}

/// The speed and, on a track, the lap times.
class _Numbers extends StatelessWidget {
  const _Numbers(this.s, this.gpu, this.tick);
  final DriveSession s;
  final GpuRenderer gpu;
  final Listenable tick;

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(
      color: Colors.white,
      fontSize: 15,
      fontWeight: FontWeight.w600,
      fontFeatures: [FontFeature.tabularFigures()],
      shadows: [Shadow(blurRadius: 3), Shadow(blurRadius: 1)],
    );
    return ListenableBuilder(
      listenable: tick,
      builder: (context, _) {
        final l = s.laps;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '${s.car.speedKmh.abs().round()}',
                    style: style.copyWith(fontSize: 34, height: 1.1),
                  ),
                  const TextSpan(text: ' km/h', style: style),
                ],
              ),
            ),
            if (l != null) ...[
              Text('Lap ${l.laps + 1}   ${lapText(l.current)}', style: style),
              Text(
                'Best ${lapText(l.best)}   Last ${lapText(l.last)}',
                style: style.copyWith(fontSize: 13),
              ),
            ],
            if (!gpu.onGpu)
              Text(
                'Classic renderer',
                style: style.copyWith(fontSize: 11, color: Colors.white70),
              ),
          ],
        );
      },
    );
  }
}
