import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monster_kit/monster_kit.dart';

import '../backdrops/backdrop.dart';
import '../frame_cap.dart';
import '../graphics_safety.dart';
import '../pad_core.dart';
import '../settle.dart';
import '../stage.dart' show CharacterStageState, StageBackdrop;
import '../theme.dart';
import '../triangles.dart';
import 'monster_controller.dart';
import 'monster_render.dart';

/// The monster preview's camera: it orbits a point of the monster and
/// glides to the shot each page wants (close on the eyes and jaws, from
/// above on the markings, from the side on the legs), while drag, pinch,
/// scroll and the shoulder buttons move it freely.
class MonsterCam extends OrbitCam {
  double yaw = 0.7, pitch = -0.5, dist = 4;
  final at = Vector3(0, 0.3, 0);
  double _gYaw = 0.7, _gPitch = -0.5, _gDist = 4;
  Vector3 _gAt = Vector3(0, 0.3, 0);

  /// The shot asked for.
  String shot = 'full';
  Map<String, MonsterShot>? _shots;
  double _size = 1;

  static const fov = MonsterShot.fov;

  /// How much more the big preview shows round a shot than a thumbnail.
  static const spanScale = 1.2;

  static double get _k => math.tan(fov / 2 * math.pi / 180);

  MonsterShot? _shotOf(String name) => _shots?[name] ?? _shots?['full'];

  /// The monster's shots, so the camera frames it. A monster whose shot
  /// has moved (another size) is glided to; the turn and tilt chosen are
  /// kept.
  void fit(MonsterModel m) {
    final old = _shotOf(shot);
    final first = _shots == null;
    _shots = monsterShots(m);
    _size = _shots!['full']!.span;
    final now = _shotOf(shot)!;
    if (first) {
      go(shot);
      _snap();
    } else if (old != null &&
        ((old.target - now.target).length > 1e-4 ||
            (old.span - now.span).abs() > 1e-4)) {
      _gAt = _gAt + (now.target - old.target);
      _gDist *= now.span / old.span;
    }
  }

  void _snap() {
    yaw = _gYaw;
    pitch = _gPitch;
    dist = _gDist;
    at.setFrom(_gAt);
  }

  /// Glides to the shot called [name].
  void go(String name) {
    shot = name;
    final s = _shotOf(name);
    if (s == null) return;
    _gAt = s.target.clone();
    _gDist = s.span * spanScale / 2 / _k;
    _gPitch = s.pitch;
    // (The nearest way round to the shot's turn.)
    var target = s.yaw;
    while (target - _gYaw > math.pi) {
      target -= 2 * math.pi;
    }
    while (target - _gYaw < -math.pi) {
      target += 2 * math.pi;
    }
    _gYaw = target;
  }

  /// Back to the shot asked for.
  @override
  void reset() => go(shot);

  @override
  void nudge(double yaw, double pitch) {
    _gYaw += yaw;
    _gPitch = (_gPitch + pitch).clamp(-1.55, 1.55);
  }

  @override
  void drag(double dx, double dy) {
    _gYaw -= dx * 0.01;
    _gPitch = (_gPitch - dy * 0.006).clamp(-1.55, 1.55);
    yaw = _gYaw;
    pitch = _gPitch;
  }

  /// Moves the camera up or down ([dy] in screen pixels).
  void pan(double dy) {
    _gAt = Vector3(
      _gAt.x,
      (_gAt.y + dy * dist * 0.0016).clamp(-0.1 * _size, 1.2 * _size),
      _gAt.z,
    );
    at.setFrom(_gAt);
  }

  @override
  void zoom(double factor) {
    _gDist = (_gDist / factor).clamp(_size * 0.08 / _k, _size * 2 / _k);
  }

  void update(double dt) {
    _gYaw += spin * dt;
    _gPitch = (_gPitch + tilt * dt).clamp(-1.55, 1.55);
    if (zoomRate != 0) zoom(math.exp(zoomRate * dt));
    final a = 1 - math.exp(-dt * 6);
    yaw += (_gYaw - yaw) * a;
    pitch += (_gPitch - pitch) * a;
    dist += (_gDist - dist) * a;
    at.setFrom(at + (_gAt - at) * a);
  }

  /// Width over height of the view (a narrow one moves back to fit).
  double aspect = 1.4;

  Camera get camera {
    final c = Camera(yaw: yaw, pitch: pitch, fov: fov, near: 0.01);
    final d = dist * math.max(1.0, 0.9 / aspect);
    c.position = at - c.forward * d;
    return c;
  }
}

/// The live preview of a monster on a round floor, in the PS1 or clean
/// [look], over a [backdrop], playing [move] (a move played once plays
/// again after a short rest).
class MonsterStage extends StatefulWidget {
  const MonsterStage({
    super.key,
    required this.controller,
    required this.factory,
    required this.cam,
    this.look = FacetLook.ps1,
    this.backdrop = Backdrop.dark,
    this.move = 'idle',
  });
  final MonsterController controller;
  final MonsterFactory factory;
  final MonsterCam cam;
  final FacetLook look;
  final Backdrop backdrop;
  final String move;

  @override
  State<MonsterStage> createState() => MonsterStageState();
}

class MonsterStageState extends State<MonsterStage>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final _repaint = ValueNotifier<int>(0);

  /// The triangles of the model on show.
  final triangles = TriangleTally();
  final _renderer = Renderer();
  final _scene = Scene(sky: 0x00000000, fogNear: 200, fogFar: 400);
  late final Node _floor;
  Monster? _monster;
  MonsterDesign? _built;
  FacetLook? _builtLook;
  bool _building = false;
  double _time = 0;
  Duration _last = Duration.zero;

  /// How far into the move on show it is (seconds).
  double _moveTime = 0;

  /// The design the monster on show was built from.
  MonsterDesign? get built => _built;

  /// True while a new monster is on its way (or waiting for input to
  /// stop).
  bool get busy => _building || _settle.pending;

  /// The monster on show (null until the first is built).
  Monster? get monster => _monster;

  @override
  void initState() {
    super.initState();
    _floor = _makeFloor();
    _scene.root.add(_floor);
    widget.controller.addListener(_changed);
    _ticker = createTicker(_tick)..start();
    _rebuild();
  }

  Node _makeFloor() {
    Surface flat(int c) => Surface(color: c, lit: false, fogged: false);
    final top = Node(
      name: 'floor',
      mesh: cylinderMesh(1, 0.02, segments: 32),
      material: flat(0xFF2B2A40),
      position: Vector3(0, -0.02, 0),
    )..layer = -2;
    final rim = Node(
      name: 'rim',
      mesh: cylinderMesh(1.06, 0.015, segments: 32),
      material: flat(0xFF7A5CFF),
      position: Vector3(0, -0.03, 0),
    )..layer = -3;
    return Node(name: 'floor', children: [rim, top]);
  }

  @override
  void didUpdateWidget(MonsterStage oldWidget) {
    final old = oldWidget;
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller.removeListener(_changed);
      widget.controller.addListener(_changed);
    }
    if (old.look != widget.look) _renderer.clearCache();
    if (old.move != widget.move) _play();
    _changed();
  }

  @override
  void dispose() {
    widget.controller.removeListener(_changed);
    _ticker.dispose();
    _repaint.dispose();
    triangles.dispose();
    _monster?.dispose();
    super.dispose();
  }

  bool get _stale =>
      !identical(widget.controller.shown, _built) || widget.look != _builtLook;

  final _settle = Settle();

  void _changed() {
    if (!_stale) return;
    _settle.quiet = CharacterStageState.settle;
    if (_monster == null || _settle.quiet <= Duration.zero) {
      _rebuild();
    } else {
      _settle.poke();
    }
  }

  /// Builds what is waiting for quiet now (tests).
  void flushRebuild() {
    _settle.clear();
    _rebuild();
  }

  Future<void> _rebuild() async {
    if (_building) return;
    _building = true;
    GraphicsSafety.stageBusy(true);
    try {
      while (mounted && _stale && !_settle.pending) {
        final d = widget.controller.shown, look = widget.look;
        final model = await widget.factory.build(d, look);
        if (!mounted) return;
        // (Something newer was asked for while this was built: skip it.
        // What is on show is still what it was built from.)
        if (!identical(widget.controller.shown, d) && _monster != null) {
          continue;
        }
        final m = await GraphicsSafety.gpuWork(() => instantiateMonster(model));
        if (!mounted) {
          m.dispose();
          return;
        }
        _swap(m);
        _built = d;
        _builtLook = look;
        // (One new monster a frame at most; Gentle: a few a second.)
        if (mounted && _stale) {
          await SchedulerBinding.instance.endOfFrame;
          if (GraphicsSafety.gentle) {
            await Future<void>.delayed(const Duration(milliseconds: 100));
          }
        }
      }
    } catch (e, st) {
      FlutterError.reportError(FlutterErrorDetails(exception: e, stack: st));
    } finally {
      _building = false;
      GraphicsSafety.stageBusy(false);
    }
  }

  void _swap(Monster m) {
    final old = _monster;
    if (old != null) {
      _scene.root.children.remove(old.root);
      // (Its pictures may be in a frame the driver is still drawing:
      // dispose() and clearCache() let go late, through ImageReleaser.)
      old.dispose();
      _renderer.clearCache();
    }
    _scene.root.add(m.root);
    final first = _monster == null;
    _monster = m;
    // (A new monster carries on with the move where the last one was.)
    m.pose(_moveId, _moveTime.clamp(0, _clip?.duration ?? 0));
    triangles.count(m.root, monsterTriangleBudget);
    widget.cam.fit(m.model);
    final (lo, hi) = m.model.bounds;
    final r = math.max(
      math.max(hi.x.abs(), lo.x.abs()),
      math.max(hi.z.abs(), lo.z.abs()),
    );
    _floor.scale = Vector3(r * 1.15, 1, r * 1.15);
    _renderer.clearCache();
    if (first && mounted) setState(() {});
  }

  String get _moveId => widget.move;
  MonsterClip? get _clip => _monster?.model.clip(_moveId);

  void _play() {
    _moveTime = 0;
    _monster?.pose(_moveId, 0);
  }

  void _tick(Duration now) {
    if (skipFrame(now, _last)) return;
    final dt = _last == Duration.zero
        ? 1 / 60
        : math.min(0.1, (now - _last).inMicroseconds / 1e6);
    _last = now;
    _time += dt;
    _settle.time(now);
    if (!_building && _settle.due()) _rebuild();
    widget.cam.update(dt);
    final c = _clip;
    if (c != null) {
      _moveTime += dt;
      // (A loop goes round; a move played once rests, then plays again.)
      final rest = c.loop ? 0.0 : 0.8;
      if (_moveTime > c.duration + rest) _moveTime -= c.duration + rest;
      final t = c.loop
          ? _moveTime % c.duration
          : math.min(_moveTime, c.duration);
      _monster!.pose(_moveId, t);
    }
    _monster?.playEffects(_time);
    _repaint.value++;
  }

  /// Device pixels per logical pixel on screen (set as it is built).
  double _pixelRatio = 1;

  void _paint(ui.Canvas canvas, ui.Size size, {double pixelRatio = 1}) {
    final cam = widget.cam.camera;
    _monster?.faceEffects(cam);
    _floor.visible = cam.position.y > 0.005 && widget.cam.pitch > -1.4;
    _renderer.paint(
      canvas,
      size,
      _scene,
      cam,
      // (A boss is seen from further off than a look's own draw distance:
      // nothing on the stage may be cut away.)
      GraphicsSafety.stage(widget.look)
          .copyWith(drawDistance: monsterDrawDistance),
      pixelRatio: pixelRatio,
    );
  }

  /// The current frame as a picture ([size] in pixels).
  Future<ui.Image> snapshot(ui.Size size) async {
    final lines = Backdrop.linesFor(widget.look);
    await BackdropCache.instance.ensure(widget.backdrop, size, lines);
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    paintBackdrop(canvas, size, widget.backdrop, t: _time, lines: lines);
    final was = widget.cam.aspect;
    widget.cam.aspect = size.width / size.height;
    _paint(canvas, size);
    widget.cam.aspect = was;
    _renderer.clearCache();
    return rec.endRecording().toImage(size.width.round(), size.height.round());
  }

  // ---- gestures
  final _pointers = <int, Offset>{};
  double? _pinch;

  double _spread() {
    final p = _pointers.values.toList();
    return (p[0] - p[1]).distance;
  }

  @override
  Widget build(BuildContext context) {
    _pixelRatio = MediaQuery.maybeDevicePixelRatioOf(context) ?? 1;
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (e) {
        _pointers[e.pointer] = e.localPosition;
        if (_pointers.length == 2) _pinch = _spread();
      },
      onPointerMove: (e) {
        if (!_pointers.containsKey(e.pointer)) return;
        _pointers[e.pointer] = e.localPosition;
        if (_pointers.length >= 2) {
          final s = _spread();
          if (_pinch != null && _pinch! > 0) widget.cam.zoom(s / _pinch!);
          _pinch = s;
          widget.cam.pan(e.delta.dy / _pointers.length);
        } else if (e.buttons & (kSecondaryMouseButton | kMiddleMouseButton) !=
            0) {
          widget.cam.pan(e.delta.dy);
        } else {
          widget.cam.drag(e.delta.dx, e.delta.dy);
        }
      },
      onPointerUp: (e) {
        _pointers.remove(e.pointer);
        if (_pointers.length < 2) _pinch = null;
      },
      onPointerCancel: (e) {
        _pointers.remove(e.pointer);
        if (_pointers.length < 2) _pinch = null;
      },
      onPointerSignal: (e) {
        if (e is PointerScrollEvent) {
          widget.cam.zoom(math.exp(-e.scrollDelta.dy / 500));
        }
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          StageBackdrop(
            backdrop: widget.backdrop,
            lines: Backdrop.linesFor(widget.look),
            phase: () => _time,
            repaint: _repaint,
          ),
          CustomPaint(painter: _MonsterPainter(this, _repaint)),
          TriangleReadout(triangles),
          if (_monster == null)
            Center(
              child: Text(
                'LOADING…',
                style: Cc.head(
                  22,
                  color: widget.backdrop.pale ? Cc.night : Cc.dim,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MonsterPainter extends CustomPainter {
  _MonsterPainter(this.stage, Listenable repaint) : super(repaint: repaint);
  final MonsterStageState stage;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    stage.widget.cam.aspect = size.width / size.height;
    stage._paint(canvas, size, pixelRatio: stage._pixelRatio);
  }

  @override
  bool shouldRepaint(_MonsterPainter old) => true;
}
