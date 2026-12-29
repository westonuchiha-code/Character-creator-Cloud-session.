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

import '../scene/hero_view.dart';
import '../scene/place_view.dart';
import 'input.dart';
import 'play_session.dart';

/// Everything a place needs, loaded.
Future<PlaySession> loadPlay(Future<Uint8List> Function(String id) file) async {
  final (yard, girl, wand) = await (
    file('yard'),
    file('girl'),
    file('wand'),
  ).wait;
  final (place, hero) = await (
    PlaceView.load(yard),
    HeroView.load(girl, wand),
  ).wait;
  return PlaySession(place, hero);
}

Future<Uint8List> _bundled(String id) async =>
    Uint8List.sublistView(await rootBundle.load('assets/exports/$id.glb'));

class PlayPage extends StatefulWidget {
  const PlayPage({super.key, this.load, this.android});

  /// Loads the place (default: from the app's own files).
  final Future<PlaySession> Function()? load;
  final bool? android;

  @override
  State<PlayPage> createState() => PlayPageState();
}

class PlayPageState extends State<PlayPage> {
  PlaySession? session;
  String? _error;
  final _gpu = GpuRenderer();
  late final bool _android = widget.android ?? Platform.isAndroid;
  late final _pad = PadReader(android: _android);
  final _focus = FocusNode(debugLabel: 'play');
  bool paused = false, _pauseHeld = false;

  /// A tap on the screen jumps, until the Game UI's own thumb stick and
  /// buttons are there (GAP: Gunner's touch controls). Held this long.
  double _tapJump = 0;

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
      final s = await (widget.load ?? () => loadPlay(_bundled))();
      if (!mounted) return;
      _pad.start();
      setState(() => session = s);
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
    _focus.dispose();
    _gpu.dispose();
    super.dispose();
  }

  void _frame(double dt) {
    final s = session;
    if (s == null) return;
    final (x, y) = s.camera.takeStick();
    final asked = Asked(x: x, y: y, jump: _tapJump > 0)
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
    if (!paused) s.advance(dt, asked);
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
            : Viewport3D(
                scene: s.scene,
                rig: s.camera,
                options: s.options,
                renderer: _gpu,
                onFrame: _frame,
                onTap: _android ? (_, _) => _tapJump = 0.6 : null,
              ),
      ),
    );
  }
}
