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
import 'play_session.dart';
import 'sounds.dart';
import 'yard_story.dart';

/// Everything a place needs, loaded.
Future<(PlaySession, Hud)> loadPlay(
  Future<Uint8List> Function(String path) file,
) async {
  final place = await PlaceView.load(await file('yard.glb'));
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
  return (PlaySession(place, hero, coins, coinsView, teacher, effects), hud);
}

Future<Uint8List> _bundled(String path) async =>
    Uint8List.sublistView(await rootBundle.load('assets/exports/$path'));

class PlayPage extends StatefulWidget {
  const PlayPage({super.key, this.load, this.android});

  /// Loads the place (default: from the app's own files).
  final Future<(PlaySession, Hud)> Function()? load;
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
  bool paused = false, _pauseHeld = false;

  /// A tap on the screen jumps, until the Game UI's own thumb stick and
  /// buttons are there (GAP: Gunner's touch controls). Held this long.
  double _tapJump = 0;

  /// (A tap beside the teacher talks.)
  bool _tapTalk = false;

  void _tapped() {
    final s = session;
    _tapTalk = s != null && s.canTalk;
    _tapJump = _tapTalk || s?.talk != null ? 0.1 : 0.6;
  }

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
      if (!mounted) return;
      _pad.start();
      s
        ..play = _sounds.play
        ..hush = _sounds.hush;
      setState(() {
        session = s;
        _hud = hud;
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
    final asked =
        Asked(
              x: x,
              y: y,
              jump: _tapJump > 0 && !_tapTalk,
              talk: _tapJump > 0 && _tapTalk,
            )
            .merge(
              askedByKeys(
                HardwareKeyboard.instance.logicalKeysPressed,
                android: _android,
              ),
            )
            .merge(_pad.read());
    _tapJump -= dt;
    if (asked.pause && !_pauseHeld) paused = !paused;
    _pauseHeld = asked.pause;
    if (paused) return;
    s.advance(dt, asked);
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
                    onTap: _android ? (_, _) => _tapped() : null,
                  ),
                  IgnorePointer(
                    child: CustomPaint(
                      painter: HudPainter(
                        _hud!,
                        s,
                        MediaQuery.devicePixelRatioOf(context),
                        _tick,
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
