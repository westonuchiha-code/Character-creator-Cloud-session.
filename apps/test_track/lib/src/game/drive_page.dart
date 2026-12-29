/// The driving screen: the area and the car loading, then a
/// [DriveSession] shown with its controls and its numbers.
library;

import 'dart:async';
import 'dart:io';

import 'package:app_shell/app_shell.dart' show Breadcrumbs;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pad_input/pad_input.dart' show PadKeys, isGameButtonKey;

import '../scene/area_view.dart';
import '../scene/car_view.dart';
import '../scene/tyre_smoke.dart';
import '../ui/hud_view.dart';
import '../ui/kit_widgets.dart';
import '../ui/last_device.dart';
import '../ui/ui_kit.dart';
import 'drive_place.dart';
import 'drive_session.dart';
import 'input.dart';
import 'pause_menu.dart';
import 'touch_controls.dart';

class DrivePage extends StatefulWidget {
  const DrivePage({
    super.key,
    required this.kit,
    required this.carName,
    required this.areaName,
    this.loadArea,
    this.loadPlace,
    required this.loadCar,
    this.loadSmoke,
    this.touch,
    this.android,
  });

  /// The look of everything over the drive.
  final UiKit kit;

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

  /// What the racing HUD shows, filled in each frame.
  final _hud = ValueNotifier<int>(0);
  final hudValues = HudValues();
  HudCourse? _course;

  /// What of the screen the HUD keeps clear of: the touch controls and
  /// the buttons, wherever they are.
  List<Rect> _taken = const [];
  final _stackKey = GlobalKey(), _cornerKey = GlobalKey();
  final _touchKey = GlobalKey(), _noteKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    // (Nothing of the phone's own over the controls while driving.)
    if (Platform.isAndroid) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    }
    LastDevice.instance.watch();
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
      setState(() {
        final s = session = DriveSession.inPlace(area, view, smoke: smoke);
        if (s.track case final t? when t.centreLine.length > 2) {
          _course = HudCourse(t.centreLine, closed: t.closed);
        }
        _tellHud(s);
      });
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
    LastDevice.instance.unwatch();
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
      LastDevice.instance.used(InputKind.pad);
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
    _tellHud(s);
  }

  void _tellHud(DriveSession s) {
    final v = hudValues..speedKmh = s.car.speedKmh.abs();
    final drift = s.car.drift;
    v
      ..boosting = drift.pushLeft > 0
      ..boost = drift.pushLeft > 0
          ? drift.pushLevel * drift.pushLeft
          : drift.built;
    if (s.laps case final l?) {
      final (at, turned) = s.car.drawn(s.sim.alpha);
      v
        ..lap = l.laps + 1
        ..now = l.current
        ..best = l.best
        ..last = l.last
        ..at = at
        ..yaw = turned.yaw
        ..round = s.trackDistance / s.track!.length;
    }
    _hud.value++;
  }

  /// Finds where the touch controls (by their keys) and the buttons are,
  /// once a frame is laid out.
  void _measure() {
    if (!mounted) return;
    final stack = _stackKey.currentContext?.findRenderObject();
    if (stack is! RenderBox || !stack.hasSize) return;
    final found = <Rect>[];
    void take(Element e, [double less = 0]) {
      final box = e.renderObject;
      if (box is! RenderBox || !box.hasSize) return;
      found.add(
        (box.localToGlobal(Offset.zero, ancestor: stack) & box.size).deflate(
          less,
        ),
      );
    }

    void look(Element e) {
      final key = e.widget.key;
      if (key == const Key('steer')) {
        // (It answers a little outside its picture.)
        take(e, 12);
      } else if (const [
        Key('gas'),
        Key('brake'),
        Key('handbrake'),
      ].contains(key)) {
        take(e);
      } else {
        e.visitChildren(look);
      }
    }

    (_touchKey.currentContext as Element?)?.visitChildren(look);
    // (The pedals are one place: nothing goes between them.)
    if (found.length > 2) {
      final pedals = found.skip(1).reduce((a, b) => a.expandToInclude(b));
      found
        ..length = 1
        ..add(pedals);
    }
    for (final k in [_cornerKey, _noteKey]) {
      if (k.currentContext case final Element e) take(e);
    }
    if (!listEquals(found, _taken)) setState(() => _taken = found);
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
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
    return Scaffold(
      backgroundColor: Color(widget.kit.panel),
      body: KitScope.fit(kit: widget.kit, child: _body(context, s)),
    );
  }

  Widget _body(BuildContext context, DriveSession? s) => Focus(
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
        key: _stackKey,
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
            Positioned.fill(
              child: HudView(
                kit: widget.kit,
                values: hudValues,
                tick: _hud,
                course: _course,
                taken: _taken,
              ),
            ),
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
                      : KitSlice(
                          'panel_inset',
                          pad: const EdgeInsets.all(8),
                          child: KitText(
                            s.place.problem!,
                            lines: 6,
                            align: TextAlign.center,
                            ground: widget.kit.piece('panel_inset').middles[0],
                          ),
                        ),
                ),
              ),
            ),
          if (s != null && _touchUi && !_padUsed && !paused)
            Positioned.fill(
              key: _touchKey,
              child: TouchControls(input: _touch),
            ),
          if (s != null && !_gpu.onGpu)
            Positioned(
              left: 4,
              bottom: 2,
              child: IgnorePointer(
                child: KitText('Classic renderer', key: _noteKey),
              ),
            ),
          if (!paused && !(_padUsed && s != null))
            Positioned(
              right: 12,
              top: 8,
              child: SafeArea(
                child: Row(
                  key: _cornerKey,
                  children: [
                    if (s != null)
                      KitRoundButton(
                        tip: 'Back on the road',
                        icon: 'icon_back',
                        size: 3,
                        // (Never the target of the keys that drive.)
                        focusable: false,
                        onTap: _backOnRoad,
                      ),
                    const SizedBox(width: 10),
                    KitRoundButton(
                      tip: 'Pick another car or area',
                      icon: 'icon_drive',
                      size: 3,
                      focusable: false,
                      onTap: _leave,
                    ),
                  ],
                ),
              ),
            ),
          if (paused)
            Positioned.fill(
              child: PauseMenu(
                kit: widget.kit,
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
  );

  Widget _loading() => Center(
    child: _error != null
        ? Padding(
            padding: const EdgeInsets.all(24),
            child: KitText('Could not load: $_error', lines: 8),
          )
        : Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const KitAnimation('loading_arrow'),
              const SizedBox(height: 18),
              KitText(
                'Loading ${widget.carName}, ${widget.areaName}',
                lines: 2,
                align: TextAlign.center,
              ),
            ],
          ),
  );
}
