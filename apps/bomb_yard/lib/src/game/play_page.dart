/// The game's screen: loads everything, then plays the levels in turn.
library;

import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:app_shell/app_shell.dart' show Breadcrumbs;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pad_input/pad_input.dart' show PadKeys, isGameButtonKey;

import '../scene/game_view.dart';
import '../sim/game.dart' hide State;
import '../sim/game.dart' as sim show State;
import '../sim/level.dart';
import 'hud.dart';
import 'input.dart';
import 'touch.dart';
import 'ui_piece.dart';

Future<Uint8List> _bundled(String path) async =>
    Uint8List.sublistView(await rootBundle.load('assets/exports/$path'));

/// The camera stays where the level is seen whole.
class _StillRig extends CameraRig {
  _StillRig(this.camera);
  @override
  final Camera camera;
  @override
  void drag(double dx, double dy) {}
  @override
  void zoom(double factor) {}
  @override
  void move(double forward, double strafe, double dt) {}
}

class PlayPage extends StatefulWidget {
  const PlayPage({super.key, this.file = _bundled, this.android, this.seed});
  final ReadFile file;
  final bool? android;

  /// The first shuffle (default: another every time).
  final int? seed;

  @override
  State<PlayPage> createState() => PlayPageState();
}

class PlayPageState extends State<PlayPage> {
  GameView? _view;
  late Game game;
  late Hud _hud;
  TouchControls? touch;
  Panel? panel;
  int level = 0;
  String? _error;

  /// The next level is being put up: nothing moves meanwhile.
  bool _busy = false;
  Asked _was = const Asked(bomb: true, pause: true);
  double _afterWin = 0;
  int? _tapped;

  final _tick = ValueNotifier(0);
  final _gpu = GpuRenderer();
  final _focus = FocusNode(debugLabel: 'play');
  late final bool _android = widget.android ?? Platform.isAndroid;
  late final _pad = PadReader(android: _android);
  late int _seed = widget.seed ?? math.Random().nextInt(1 << 30);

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
      await GpuRenderer.prepare();
      _hud = await Hud.load(widget.file);
      if (_android) touch = await TouchControls.load(widget.file);
      final view = await GameView.load(widget.file);
      await _start(0, view);
      if (!mounted) return;
      _pad.start();
      setState(() => _view = view);
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    }
  }

  /// Puts up level [n], shuffled anew.
  Future<void> _start(int n, GameView view) async {
    _busy = true;
    level = n;
    game = Game(Level.shuffled(levels[n], _seed++));
    await view.show(game);
    _afterWin = 0;
    panel = Panel(levels[n].name, [goalOf(levels[n])], ['Start']);
    _busy = false;
    Breadcrumbs.note('level ${n + 1}, layout ${_seed - 1}');
  }

  @override
  void dispose() {
    if (Platform.isAndroid) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
    _pad.stop();
    _tick.dispose();
    _focus.dispose();
    _gpu.dispose();
    super.dispose();
  }

  void _frame(double dt) {
    final view = _view;
    if (view == null || _busy) return;
    var asked = askedByKeys(
      HardwareKeyboard.instance.logicalKeysPressed,
      android: _android,
    ).merge(_pad.read());
    if (touch case final t?) {
      if (asked.any) {
        t
          ..shown = false
          ..letGo();
      }
      t.windowUp = panel != null;
      asked = asked.merge(t.ask());
    }
    final bomb = asked.bomb && !_was.bomb;
    final pause = asked.pause && !_was.pause;
    if (panel case final p?) {
      final down = asked.z > 0.5 && _was.z <= 0.5;
      final up = asked.z < -0.5 && _was.z >= -0.5;
      if (down) p.chosen = (p.chosen + 1) % p.choices.length;
      if (up) p.chosen = (p.chosen - 1) % p.choices.length;
      final choice = _tapped ?? (bomb ? p.chosen : null);
      if (choice != null) {
        _choose(p.choices[choice], view);
      } else if (pause && p.title == 'Paused') {
        panel = null;
      }
    } else if (pause) {
      panel = Panel('Paused', const [], ['Go on', 'New layout']);
    } else {
      game.advance(dt, x: asked.x, z: asked.z, bomb: bomb);
      view.advance(math.min(dt, 0.25));
      if (game.state == sim.State.lost) {
        panel = Panel('Out of lives', const [], ['Try again']);
      } else if (game.state == sim.State.won && (_afterWin += dt) > 1.6) {
        panel = level + 1 < levels.length
            ? Panel('Level done!', const [], ['Next level'])
            : Panel(
                'You did it!',
                const ['All five levels done.'],
                ['Play again'],
              );
      }
    }
    _tapped = null;
    _was = asked;
    _tick.value++;
  }

  void _choose(String word, GameView view) {
    panel = null;
    switch (word) {
      case 'New layout' || 'Try again':
        unawaited(_start(level, view));
      case 'Next level':
        unawaited(_start(level + 1, view));
      case 'Play again':
        unawaited(_start(0, view));
    }
  }

  /// Keeps the game's keys from doing anything else.
  KeyEventResult _key(FocusNode _, KeyEvent e) {
    final k = e.logicalKey;
    return isGameButtonKey(k) ||
            PadKeys.buttons.containsKey(k) ||
            k == LogicalKeyboardKey.space ||
            k == LogicalKeyboardKey.enter ||
            k == LogicalKeyboardKey.escape
        ? KeyEventResult.handled
        : KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final view = _view;
    if (view == null) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: _error == null
              ? const CircularProgressIndicator()
              : Text(
                  'Could not load: $_error',
                  style: const TextStyle(color: Colors.white),
                ),
        ),
      );
    }
    final ratio = MediaQuery.devicePixelRatioOf(context);
    return Scaffold(
      backgroundColor: Colors.black,
      body: Focus(
        focusNode: _focus,
        autofocus: true,
        onKeyEvent: _key,
        child: LayoutBuilder(
          builder: (context, box) {
            final size = box.biggest;
            _place = () {
              final bottom = touch?.shown ?? false
                  ? TouchControls.bandOf(size)
                  : 0.0;
              view.frame(
                size.width / size.height,
                top: _hud.heightOn(size, ratio) / size.height,
                bottom: bottom / size.height,
              );
            };
            return Stack(
              fit: StackFit.expand,
              children: [
                Viewport3D(
                  scene: view.scene,
                  rig: _StillRig(view.camera),
                  options: RenderOptions.clean.copyWith(
                    drawDistance: 200,
                    fog: false,
                  ),
                  renderer: _gpu,
                  joystick: false,
                  onFrame: (dt) {
                    _frame(dt);
                    _place?.call();
                  },
                ),
                IgnorePointer(
                  child: CustomPaint(
                    painter: HudPainter(
                      _hud,
                      () => game,
                      ratio,
                      () => panel,
                      _tick,
                    ),
                  ),
                ),
                if (touch case final t?) TouchLayer(t, _tick),
                Listener(
                  behavior: HitTestBehavior.translucent,
                  onPointerDown: (e) {
                    if (panel == null) return;
                    _tapped = _hud.buttonAt(e.localPosition);
                  },
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  void Function()? _place;
}
