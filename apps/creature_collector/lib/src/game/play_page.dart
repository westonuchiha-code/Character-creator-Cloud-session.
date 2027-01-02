/// The game's screen.
library;

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:app_shell/app_shell.dart' show Shell;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pad_input/pad_input.dart' show PadKeys, isGameButtonKey;

import '../scene/battle_view.dart';
import '../scene/world_view.dart';
import '../world/boxes.dart';
import 'fight_opening_view.dart';
import 'hud.dart';
import 'save_file.dart';
import 'input.dart';
import 'session.dart';
import 'touch.dart';

Future<Uint8List> _bundled(String path) async =>
    Uint8List.sublistView(await rootBundle.load('assets/exports/$path'));

const worldOptions = RenderOptions.clean;

/// The camera goes where the view puts it.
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

/// Colours a picture by (red, green, blue).
ColorFilter tinted((double, double, double) by) => ColorFilter.matrix([
  by.$1, 0, 0, 0, 0, //
  0, by.$2, 0, 0, 0,
  0, 0, by.$3, 0, 0,
  0, 0, 0, 1, 0,
]);

class PlayPage extends StatefulWidget {
  const PlayPage({super.key, this.file = _bundled, this.android});
  final ReadFile file;
  final bool? android;

  @override
  State<PlayPage> createState() => PlayPageState();
}

class PlayPageState extends State<PlayPage> {
  Session? session;
  late Hud _hud;

  /// (For tests: where the choices are.)
  Hud get hud => _hud;
  TouchControls? touch;
  String? _error;
  int? _tapped;
  bool _next = false, _back = false;

  /// Whether the controls were shown as the words were last laid out.
  bool? _laidShown;

  /// How far the mouse was dragged over the picture.
  Offset _dragged = Offset.zero;

  final _tick = ValueNotifier(0);
  final _gpu = GpuRenderer();
  final _focus = FocusNode(debugLabel: 'play');
  late final bool _android = widget.android ?? Platform.isAndroid;
  late final _pad = PadReader(android: _android);

  @override
  void initState() {
    super.initState();
    if (Platform.isAndroid) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_begun) return;
    _begun = true;
    unawaited(_load(SaveFile(Shell.of(context).storage)));
  }

  bool _begun = false;

  Future<void> _load(SaveFile file) async {
    try {
      await GpuRenderer.prepare();
      // (What is let go is gone as soon as nothing can still be drawing it.)
      ImageReleaser.instance.budgetBytes = 0;
      _hud = await Hud.load(widget.file);
      if (_android) touch = await TouchControls.load(widget.file);
      final view = await WorldView.open(widget.file)
        ..settles = _settle;
      final last = await file.read(view.world.places.keys);
      await view.fetch(last.saved?.you.place ?? view.world.place.id);
      final arena = await BattleView.load(widget.file, const []);
      if (!mounted) return;
      _pad.start();
      view.world
        ..keeps = file.write
        ..open(last.saved, broken: last.broken);
      final opening = await FightOpeningView.load(widget.file);
      if (!mounted) return;
      setState(() => session = Session(view, arena)..opening = opening);
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    }
  }

  /// Has all [surfaces] are painted with made ready, as sharp as it gets: a
  /// picture of them nobody sees, which waits for that.
  Future<void> _settle(List<Surface> surfaces, {required bool afresh}) async {
    if (afresh) _gpu.clearCache();
    final speck = Mesh(
      positions: Float32List.fromList(const [0, 0, 0, 1e-3, 0, 0, 0, 1e-3, 0]),
      normals: Float32List(9),
      uvs: Float32List(6),
      indices: Uint32List.fromList(const [0, 1, 2]),
    );
    final scene = Scene();
    for (final s in surfaces) {
      if (s.texture != null) scene.root.add(Node(mesh: speck, material: s));
    }
    final picture = await _gpu.renderImage(
      scene,
      Camera(position: Vector3(0, 0, 5)),
      worldOptions,
      width: 8,
      height: 8,
    );
    releaseImage(picture);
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
    final s = session;
    if (s == null) return;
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
      asked = asked.merge(t.ask());
    }
    // A tap on the picture: the choice under it, or the next words.
    if (s.battle case final b? when _tapped != null && b.choosing) {
      b.chosen = _tapped!;
      asked = asked.merge(const Asked(use: true));
    } else if (s.asked case final Choosing b when _tapped != null) {
      b.chosen = _tapped!;
      asked = asked.merge(const Asked(use: true));
    } else if (s.asked case final Spelling b when _tapped != null) {
      b.chosen = _tapped!;
      asked = asked.merge(const Asked(use: true));
    } else if (_next &&
        (s.asked is Saying || s.asked is Paged || (touch?.aside ?? false))) {
      asked = asked.merge(const Asked(use: true));
    }
    if (_dragged != Offset.zero) {
      asked = asked.merge(Asked(dragX: _dragged.dx, dragY: _dragged.dy));
      _dragged = Offset.zero;
    }
    if (_back) asked = asked.merge(const Asked(back: true));
    _tapped = null;
    _next = _back = false;
    final before = s.scene;
    s.advance(dt, asked);
    touch?.aside = _reads;
    // (Another scene to draw, or other room for the words.)
    if (!identical(before, s.scene) || touch?.shown != _laidShown) {
      setState(() {});
    }
    _tick.value++;
  }

  /// Whether there is something to read or to pick.
  bool get _reads => session!.battle != null || session!.world.box != null;

  /// A tap at [at] of the boxes while the controls are aside: the choice
  /// there; beside a list: out of it; else on.
  void _tap(Offset at) {
    final s = session!;
    _tapped = _hud.choiceAt(at);
    if (_tapped != null) return;
    if (s.asked is Spelling) return;
    if (s.asked is Choosing ||
        (s.asked == null && (s.battle?.choosing ?? false))) {
      _back = true;
    } else {
      _next = true;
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
    final s = session;
    if (s == null) {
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
            // On an upright phone the picture stands over the controls.
            final band = touch == null
                ? 0.0
                : TouchControls.bandOf(box.biggest);
            final picture = Size(box.maxWidth, box.maxHeight - band);
            final dot = Hud.dotOn(picture, ratio);
            var area = Offset.zero & picture;
            if (touch case final t?) {
              if (_laidShown == null) t.begin(box.biggest, ratio, dot);
              t
                ..lay(box.biggest, ratio)
                ..aside = _reads;
              area = t.clearOn(picture, dot);
              _laidShown = t.shown;
            }
            s.shape(
              picture,
              () => [
                ...Hud.inside(
                  picture,
                  area,
                  Hud.battleBoxes(_hud, area.size, ratio),
                ),
                ...?touch?.over(picture),
              ],
              (p) => Hud.inside(
                picture,
                area,
                Hud.pageBoxes(_hud, area.size, ratio, p),
              ),
            );
            return Stack(
              fit: StackFit.expand,
              children: [
                Positioned.fromRect(
                  rect: Offset.zero & picture,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ValueListenableBuilder(
                        valueListenable: _tick,
                        builder: (_, _, child) => Transform(
                          transform:
                              s.opening?.moved(picture) ?? Matrix4.identity(),
                          child: ColorFiltered(
                            colorFilter: tinted(s.tint),
                            child: child,
                          ),
                        ),
                        child: Viewport3D(
                          scene: s.scene,
                          rig: _StillRig(s.camera),
                          options: worldOptions.copyWith(
                            drawDistance: 200,
                            fog: s.scene.fogNear < 100,
                          ),
                          renderer: _gpu,
                          joystick: false,
                          onFrame: _frame,
                        ),
                      ),
                      Listener(
                        behavior: HitTestBehavior.opaque,
                        onPointerUp: (e) {
                          final t = touch;
                          if (t == null || !t.aside || !t.tapped) return;
                          _tap(e.localPosition - area.topLeft);
                        },
                        onPointerDown: (e) {
                          if (touch?.aside ?? false) return;
                          _tapped = _hud.choiceAt(
                            e.localPosition - area.topLeft,
                          );
                          _next = touch?.at(e.position) == null;
                        },
                        onPointerMove: (e) {
                          if (touch == null) _dragged += e.localDelta;
                        },
                        child: CustomPaint(
                          painter: HudPainter(
                            _hud,
                            () => s.world.box,
                            () => s.battle,
                            () => s.black,
                            () => s.time,
                            ratio,
                            area,
                            _tick,
                          ),
                        ),
                      ),
                      IgnorePointer(
                        child: CustomPaint(
                          painter: FightOpeningPainter(() => s.opening, _tick),
                        ),
                      ),
                    ],
                  ),
                ),
                if (touch case final t?) TouchLayer(t, _tick),
              ],
            );
          },
        ),
      ),
    );
  }
}
