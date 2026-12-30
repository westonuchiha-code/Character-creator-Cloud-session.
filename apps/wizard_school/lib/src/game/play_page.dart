/// The game's screen: the place and her loading, then played.
library;

import 'dart:async';
import 'dart:io';

import 'package:app_shell/app_shell.dart' show Breadcrumbs;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pad_input/pad_input.dart' show PadKeys, isGameButtonKey;

import '../scene/coins_view.dart';
import '../scene/effects_view.dart';
import '../scene/hero_view.dart';
import '../scene/person_view.dart';
import '../scene/place_view.dart';
import '../sim/pickups.dart';
import 'hud.dart';
import 'input.dart';
import 'panel.dart';
import 'play_session.dart';
import 'sounds.dart';
import 'touch.dart';
import 'yard_story.dart';

/// Everything a place needs, loaded.
Future<(PlaySession, Hud)> loadPlay(
  Future<Uint8List> Function(String path) file,
) async {
  final place = await PlaceView.load(
    await file('yard.glb'),
    await file('yard_platforms.glb'),
  );
  final solids = place.data.solids;
  final coins = Pickups([
    ...yardCoins(solids),
    ...crateCoins(place.data.breakables),
  ]);
  final (hero, coinsView, teacher, effects, hud) = await (
    (
      file('girl.glb'),
      file('wand.glb'),
    ).wait.then((f) => HeroView.load(f.$1, f.$2)),
    (file('coin.glb'), file('coinRare.glb')).wait.then(
      (f) => CoinsView.load({'coin': f.$1, 'coinRare': f.$2}, coins.all),
    ),
    file('teacher.glb').then(
      (f) => PersonView.load(
        f,
        x: teacherX,
        y: solids.floorBelow(teacherX, teacherZ, 50)!.y,
        z: teacherZ,
        facing: teacherFacing,
      ),
    ),
    EffectsView.load(gameEffects, file),
    Hud.load(file),
  ).wait;
  return (
    PlaySession(
      place,
      hero,
      coins,
      coinsView,
      teacher,
      effects,
      goal: classDoor(place.data),
    ),
    hud,
  );
}

Future<Uint8List> _bundled(String path) async =>
    Uint8List.sublistView(await rootBundle.load('assets/exports/$path'));

class PlayPage extends StatefulWidget {
  const PlayPage({super.key, this.load, this.touch, this.android});

  /// Loads the place (default: from the app's own files).
  final Future<(PlaySession, Hud)> Function()? load;
  final Future<TouchControls> Function()? touch;
  final bool? android;

  @override
  State<PlayPage> createState() => PlayPageState();
}

class PlayPageState extends State<PlayPage> {
  PlaySession? session;
  Hud? _hud;
  final _sounds = Sounds();
  final _tick = ValueNotifier(0);
  String? _error;
  final _gpu = GpuRenderer();
  late final bool _android = widget.android ?? Platform.isAndroid;
  late final _pad = PadReader(android: _android);
  final _focus = FocusNode(debugLabel: 'play');
  bool _pauseHeld = false;

  /// The window that is up: paused, or the grade.
  Panel? panel;
  Choice? _tapped;
  bool get paused => panel?.kind == PanelKind.paused;

  /// The thumb stick and buttons (a phone's; null elsewhere).
  TouchControls? touch;

  @override
  void initState() {
    super.initState();
    if (Platform.isAndroid) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    }
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final clock = Stopwatch()..start();
      await GpuRenderer.prepare();
      final (s, hud) = await (widget.load ?? () => loadPlay(_bundled))();
      final t = _android
          ? await (widget.touch ?? () => TouchControls.load(_bundled))()
          : null;
      if (!mounted) return;
      _pad.start();
      s
        ..play = _sounds.play
        ..hush = _sounds.hush;
      setState(() {
        session = s;
        _hud = hud;
        touch = t;
      });
      if (widget.load == null) unawaited(_sounds.load());
      Breadcrumbs.note('yard loaded in ${clock.elapsedMilliseconds} ms');
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    }
  }

  @override
  void dispose() {
    if (Platform.isAndroid) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
    _pad.stop();
    _sounds.dispose();
    _tick.dispose();
    _focus.dispose();
    _gpu.dispose();
    super.dispose();
  }

  void _frame(double dt) {
    final s = session;
    if (s == null) return;
    final (x, y) = s.camera.takeStick();
    var asked = Asked(x: x, y: y)
        .merge(
          askedByKeys(
            HardwareKeyboard.instance.logicalKeysPressed,
            android: _android,
          ),
        )
        .merge(_pad.read());
    if (touch case final TouchControls t) {
      if (asked.any) {
        t
          ..shown = false
          ..letGo();
      }
      t
        ..canTalk = s.canTalk
        ..talking = s.talk != null || panel != null;
      asked = asked.merge(t.ask());
    }
    if (asked.pause && !_pauseHeld) {
      if (paused) {
        panel = null;
      } else if (panel == null) {
        panel = Panel.paused();
        s
          ..hush('magic_charge_loop')
          ..hush('world_push_loop');
      }
    }
    _pauseHeld = asked.pause;
    if (panel case final Panel p) {
      // (A finger's choice comes from the button it is on, not as talk.)
      final by = touch?.shown ?? false ? const Asked() : asked;
      final choice = p.advance(dt, by, s.play) ?? _tapped;
      _tapped = null;
      if (choice != null) panel = null;
      if (choice == Choice.again) {
        Breadcrumbs.note('start again');
        s.again();
      }
      // (The press that chose it is not a jump too.)
      if (choice != null) s.swallowJump();
    }
    if (!paused) {
      s.advance(dt, asked);
      if (s.run.over) panel ??= Panel.graded();
    }
    _hud?.advance(dt);
    _tick.value++;
  }

  /// Keeps the game's keys from doing anything else.
  KeyEventResult _key(FocusNode _, KeyEvent e) {
    final k = e.logicalKey;
    return isGameButtonKey(k) ||
            PadKeys.buttons.containsKey(k) ||
            k == LogicalKeyboardKey.space ||
            k == LogicalKeyboardKey.escape
        ? KeyEventResult.handled
        : KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final s = session;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Focus(
        focusNode: _focus,
        onKeyEvent: _key,
        child: s == null
            ? Center(
                child: _error == null
                    ? const CircularProgressIndicator()
                    : Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'Could not load: $_error',
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
              )
            : Stack(
                fit: StackFit.expand,
                children: [
                  Viewport3D(
                    scene: s.scene,
                    rig: s.camera,
                    options: s.options,
                    renderer: _gpu,
                    onFrame: _frame,
                    joystick: false,
                  ),
                  IgnorePointer(
                    child: CustomPaint(
                      painter: HudPainter(
                        _hud!,
                        s,
                        MediaQuery.devicePixelRatioOf(context),
                        _tick,
                        () => panel,
                      ),
                    ),
                  ),
                  if (touch case final TouchControls t) TouchLayer(t, _tick),
                  Listener(
                    behavior: HitTestBehavior.translucent,
                    onPointerDown: (e) {
                      final p = panel;
                      if (p == null || !p.hears) return;
                      final i = _hud!.buttonAt(e.localPosition);
                      if (i == null) return;
                      s.play('ui_confirm');
                      _tapped = p.choices[i];
                    },
                  ),
                ],
              ),
      ),
    );
  }
}
