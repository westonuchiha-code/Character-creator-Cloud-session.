import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:car_kit/acts.dart' show ActView;
import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:lighting_kit/lighting_kit.dart';
import 'package:material_ui/material_ui.dart';

import '../backdrops/backdrop.dart';
import '../frame_cap.dart';
import '../graphics_safety.dart';
import '../pad_core.dart';
import '../settle.dart';
import '../stage.dart' show CharacterStageState, StageBackdrop;
import '../theme.dart';
import '../triangles.dart';
import 'car_act.dart';
import 'car_controller.dart';
import 'car_render.dart';

/// The car preview's camera: it orbits a point of the car and glides to
/// the shot each page wants (the wheel close up, down into the engine
/// bay, in at the driver's door), while drag, pinch, scroll and the
/// shoulder buttons move it freely.
class CarCam extends OrbitCam {
  double yaw = math.pi / 4, pitch = -0.25, dist = 9;
  final at = Vector3(0, 0.7, 0);
  double _gYaw = math.pi / 4, _gPitch = -0.25, _gDist = 9;
  Vector3 _gAt = Vector3(0, 0.7, 0);

  /// The shot asked for.
  String shot = 'full';
  Map<String, CarShot>? _shots;
  double _length = 3.4;

  static const fov = 30.0;

  /// How much more the big preview shows round a shot than a thumbnail.
  static const spanScale = 1.25;

  /// The close shots, further back on the big preview: the open bonnet
  /// and the whole front round the engine bay, the open door round the
  /// cabin, the arch round the wheel.
  static const _room = {'engine': 1.5, 'cabin': 1.7, 'wheel': 1.5};

  /// Shots tilted otherwise on the big preview: the engine bay looked
  /// down into from the front, less steeply than straight down.
  static const _tilt = {'engine': -0.62};

  /// Shots turned otherwise on the big preview (radians): the engine bay
  /// from nearly straight ahead.
  static const _turn = {'engine': math.pi / 2 - 0.2};
  static double get _k => math.tan(fov / 2 * math.pi / 180);

  CarShot? _shotOf(String name) => _shots?[name] ?? _shots?['full'];

  /// The car's shots, so the camera frames it. A car whose shot has moved
  /// (another body) is glided to; the turn and tilt chosen are kept.
  void fit(CarModel m) {
    final old = _shotOf(shot);
    final first = _shots == null;
    _shots = m.shots;
    _length = m.body.length;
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
    _gDist = s.span * (_room[name] ?? spanScale) / 2 / _k;
    _gPitch = _tilt[name] ?? s.pitch;
    // (The nearest way round to the shot's turn.)
    var target = _turn[name] ?? s.yaw;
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
      (_gAt.y + dy * dist * 0.0016).clamp(-0.2, 2.4),
      _gAt.z,
    );
    at.setFrom(_gAt);
  }

  @override
  void zoom(double factor) {
    _gDist = (_gDist / factor).clamp(_length * 0.06 / _k, _length * 1.6 / _k);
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
    final c = Camera(yaw: yaw, pitch: pitch, fov: fov, near: 0.02);
    final d = dist * math.max(1.0, 0.9 / aspect);
    c.position = at - c.forward * d;
    return c;
  }
}

/// The live preview of a car on a turntable, in the PS1 or clean [look],
/// over a [backdrop]. The page's [view] opens what it shows (the bonnet
/// on Engine, the doors on Interior) and switches the lights on (Lights);
/// [night] darkens the scene and lights it with the car's own lamps;
/// [service] lights the taxi sign, the meter and the beacons (flashing
/// them in their pattern); [windows] winds the side windows down; [act]
/// plays a feeling or status effect, over and over.
class CarStage extends StatefulWidget {
  const CarStage({
    super.key,
    required this.controller,
    required this.factory,
    required this.cam,
    this.look = FacetLook.ps1,
    this.backdrop = Backdrop.dark,
    this.view = 'full',
    this.night = false,
    this.service = const CarServiceShow(),
    this.windows = const {},
    this.act,
  });
  final CarController controller;
  final CarFactory factory;
  final CarCam cam;
  final FacetLook look;
  final Backdrop backdrop;
  final String view;
  final bool night;
  final CarServiceShow service;

  /// How far down each side window is (by its part; none: shut).
  final Map<String, double> windows;

  /// The act playing, by its name (null: none).
  final String? act;

  @override
  State<CarStage> createState() => CarStageState();
}

class CarStageState extends State<CarStage>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final _repaint = ValueNotifier<int>(0);

  /// The triangles of the model on show.
  final triangles = TriangleTally();
  final _renderer = GpuRenderer();
  final _scene = Scene(sky: 0x00000000, fogNear: 60, fogFar: 90);
  late final Node _floor;
  List<Node> _rings = const [];
  Car? _car;
  CarDesign? _built;
  bool? _builtNight;
  bool _building = false;

  /// The lighting look the design names, on the scene (lighting_kit).
  late final _preview = LookPreview(_scene);

  /// The ground under a look (the turntable is put away: it takes no
  /// light).
  late final Node _lookGround = Node(
    name: 'look ground',
    mesh: planeMesh(40, 40, split: 40),
    material: Surface(color: 0xFF55585C),
  )..layer = -1;
  ui.Image? _blots;

  /// The look's picture grade (null: none), for the live picture.
  final _grade = ValueNotifier<LookGrade?>(null);
  double _time = 0;
  Duration _last = Duration.zero;

  /// How far each moving part is open now (it glides to the view's).
  final _open = <String, double>{};

  /// What plays an act on the car on show (made when one is first asked
  /// for).
  CarActor? _actor;

  /// The act playing now (null: none, or its pictures are not made yet).
  CarActor? get actor => (_actor?.playing ?? false)
      ? (_actor!..light = widget.night ? _nightOnThings : 0xFFFFFFFF)
      : null;

  /// Starts, changes or stops the act the page asks for.
  void _setAct() {
    final c = _car;
    if (c == null) return;
    final was = actor != null;
    if (widget.act != null) {
      (_actor ??= CarActor(c, _scene.root)).play(widget.act);
    } else {
      _actor?.play(null);
    }
    if (was && actor == null) c.pose = CarPose(Map.of(_open), _lights);
  }

  /// The design the car on show was built from.
  CarDesign? get built => _built;

  /// The lighting look on show (null: none).
  LightingLook? get lightingLook => _preview.look;

  /// True while a new car is on its way (or waiting for input to stop).
  bool get busy => _building || _settle.pending;

  /// The car on show (null until the first is built).
  Car? get car => _car;

  @override
  void initState() {
    super.initState();
    _floor = _makeFloor();
    _scene.root.add(_floor);
    widget.controller.addListener(_changed);
    _ticker = createTicker(_tick)..start();
    shadowImage().then((i) {
      if (!mounted) return releaseImage(i);
      _blots = i;
      _lookOn();
    });
    _rebuild();
  }

  /// Where the camera stands round the car (a shot set-up's lights go
  /// round with it).
  double get _cameraTurn => turnOf(widget.cam.camera.position, widget.cam.at);

  /// Puts the look the car on show names on the scene (none: takes the
  /// last one off: the turntable as it always was).
  void _lookOn() {
    final c = _car;
    final look = c == null || !_litFor(_built)
        ? null
        : lightingLookById(_built!.lighting!);
    _scene.root.children.remove(_lookGround);
    _grade.value = look?.grade;
    if (look == null || c == null) {
      _preview.clear();
      return;
    }
    final b = c.model.body;
    _scene.root.add(_lookGround);
    _preview.show(
      look,
      subject: LightSubject.standing(
        Vector3.zero(),
        width: b.length,
        height: b.height,
        depth: b.width,
      ),
      cameraTurn: _cameraTurn,
      time: _time,
      ground: _scene.root,
      // (The cars' own space runs nose to +x.)
      under: ShadowUnder(
        c.root,
        width: b.length,
        height: b.height,
        depth: b.width,
        box: true,
      ),
      blots: _blots,
    );
    _renderer.clearCache();
  }

  /// True if [d] names a look this set knows: the car takes the scene's
  /// light then.
  static bool _litFor(CarDesign? d) =>
      d?.lighting != null && lightingLookById(d!.lighting!) != null;

  /// The turntable's floor nodes, each with its day and night look.
  final _floorLooks = <(Node, Surface, Surface)>[];

  static const _ringLooks = [
    (2.8, 0xFF3CE6FF),
    (3.4, 0xFF2A9CD8),
    (4.1, 0xFF1C5C9C),
  ];

  Node _makeFloor() {
    Surface flat(int c) => Surface(color: c, lit: false, fogged: false);
    // (Under layer -1, where the car's glow on the ground is drawn.)
    final top = Node(
      name: 'podium',
      mesh: cylinderMesh(2.25, 0.05, segments: 28),
      material: flat(0xFF2B2A70),
      position: Vector3(0, -0.05, 0),
    )..layer = -2;
    final rim = Node(
      name: 'rim',
      mesh: cylinderMesh(2.4, 0.03, segments: 28),
      material: flat(0xFFFF7A1A),
      position: Vector3(0, -0.075, 0),
    )..layer = -3;
    _floorLooks
      ..add((top, top.material!, flat(0xFF111228)))
      ..add((rim, rim.material!, flat(0xFF4A2A14)));
    _rings = [
      for (final (r, c) in _ringLooks)
        Node(
          name: 'ring',
          mesh: _ringMesh(r, r + 0.04),
          material: flat(c),
          position: Vector3(0, -0.06, 0),
        )..layer = -4,
    ];
    return Node(name: 'turntable', children: [..._rings, rim, top]);
  }

  /// A flat ring on the floor from radius [r0] to [r1].
  static Mesh _ringMesh(double r0, double r1, {int segments = 48}) {
    final b = MeshBuilder();
    for (var i = 0; i <= segments; i++) {
      final t = i / segments * 2 * math.pi;
      final x = math.cos(t), z = math.sin(t);
      b.vertex(x * r0, 0, z * r0, 0, 1, 0, i / segments, 0);
      b.vertex(x * r1, 0, z * r1, 0, 1, 0, i / segments, 1);
    }
    for (var i = 0; i < segments; i++) {
      final a = i * 2;
      b.triangle(a, a + 2, a + 1);
      b.triangle(a + 1, a + 2, a + 3);
    }
    return b.build();
  }

  @override
  void didUpdateWidget(CarStage oldWidget) {
    final old = oldWidget;
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller.removeListener(_changed);
      widget.controller.addListener(_changed);
    }
    if (old.look != widget.look) _renderer.clearCache();
    if (old.act != widget.act) _setAct();
    if (old.night != widget.night ||
        old.view != widget.view ||
        old.service != widget.service) {
      _lightScene();
    }
    _changed();
  }

  @override
  void dispose() {
    widget.controller.removeListener(_changed);
    _ticker.dispose();
    _repaint.dispose();
    triangles.dispose();
    _preview.clear();
    _grade.dispose();
    if (_blots case final i?) releaseImage(i);
    _actor?.dispose();
    _car?.dispose();
    super.dispose();
  }

  bool get _stale =>
      !identical(widget.controller.shown, _built) ||
      widget.night != _builtNight;

  final _settle = Settle();

  void _changed() {
    if (!_stale) return;
    // (Only its lighting look changed, and the car on show takes the
    // scene's light as the new one would: the look alone is changed.)
    final d = widget.controller.shown, was = _built;
    if (_car != null &&
        !_building &&
        was != null &&
        widget.night == _builtNight &&
        d.lighting != was.lighting &&
        _litFor(d) == _litFor(was) &&
        d.withLighting(null) == was.withLighting(null)) {
      _built = d;
      _lightScene();
      return;
    }
    _settle.quiet = CharacterStageState.settle;
    if (_car == null || _settle.quiet <= Duration.zero) {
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
        final d = widget.controller.shown, night = widget.night;
        final model = await widget.factory.build(d);
        if (!mounted) return;
        // (Something newer was asked for while this was built: skip it.
        // What is on show is still what it was built from.)
        if (!identical(widget.controller.shown, d) && _car != null) {
          continue;
        }
        final c = await GraphicsSafety.gpuWork(
          () => instantiateCar(model, lit: night || _litFor(d)),
        );
        if (!mounted) {
          c.dispose();
          return;
        }
        _built = d;
        _builtNight = night;
        _swap(c);
        // (One new car a frame at most; Gentle: a few a second.)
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

  void _swap(Car c) {
    final old = _car;
    if (old != null) {
      _actor?.dispose();
      _actor = null;
      _scene.root.children.remove(old.root);
      // (Its pictures may be in a frame the driver is still drawing:
      // dispose() and clearCache() let go late, through ImageReleaser.)
      old.dispose();
      _renderer.clearCache();
    }
    _scene.root.add(c.root);
    final first = _car == null;
    _car = c;
    // (A new car stands as the last one did: what was open stays open.)
    for (final k in _open.keys.toList()) {
      if (!c.model.movers.any((m) => m.id == k) && k != CarPose.engineCover) {
        _open.remove(k);
      }
    }
    c.pose = CarPose(Map.of(_open), _lights);
    _countTriangles(c);
    widget.cam.fit(c.model);
    _lightScene();
    _renderer.clearCache();
    _setAct();
    if (first && mounted) setState(() {});
  }

  CarLights get _lights => widget.service.apply(
    widget.night || carLitFor(widget.view) ? carShowLights : CarLights.off,
    _car?.model.design ?? widget.controller.shown,
    (_time * 1000).round(),
  );

  /// The lamps on show (a flashing beacon changes them as it goes).
  CarLights? _lit;

  /// Steps a flashing beacon on (the lamps' looks are swapped only when
  /// the pattern's step changes).
  void _flash() {
    final c = _car;
    if (c == null || !widget.service.flashing) return;
    final l = _lights;
    if (l == _lit) return;
    _lit = l;
    // (Only the lamps' materials change: what is open stays as it is.)
    c.lights = l;
  }

  /// The stage's light by day and at night: from all round, and its sun
  /// (or moon).
  static const _day = (0xFF505868, 0xFFE8E0D0);
  static const _moon = (0xFF262C3C, 0xFF46506A);

  /// The night's light on things, over the day's (as an area's
  /// `onThings.multiply`): on what of the effects takes it.
  static final int _nightOnThings = () {
    int ch(int s) {
      double at((int, int) l) => (l.$1 >> s & 255) + (l.$2 >> s & 255) / 2;
      return (at(_moon) / at(_day) * 255).round() << s;
    }

    return 0xFF000000 | ch(16) | ch(8) | ch(0);
  }();

  /// The scene's light: day, or a dim moon with a pool before each lit
  /// lamp and the glow under the car (from the car's game data).
  void _lightScene() {
    final c = _car;
    // (The look comes off before the scene's own light is set and goes
    // back on over it.)
    _preview.clear();
    _scene.lights.clear();
    for (final (n, day, night) in _floorLooks) {
      n.material = widget.night ? night : day;
    }
    if (!widget.night || c == null) {
      _scene
        ..ambient = _day.$1
        ..sunColor = _day.$2;
    } else {
      _scene
        ..ambient = _moon.$1
        ..sunColor = _moon.$2;
      final m = c.model;
      for (final l in m.lightsData) {
        final kind = l['kind'];
        if (kind != 'head' && kind != 'fog') continue;
        final p = (l['position']! as List).cast<double>();
        final d = (l['direction']! as List).cast<double>();
        _scene.lights.add(
          PointLight(
            position:
                Vector3(p[0], 0.25, p[2] * 1.4) + Vector3(d[0], 0, d[2]) * 3,
            color: l['color']! as int,
            range: kind == 'fog' ? 1.6 : 2.4,
            intensity: kind == 'fog' ? 0.45 : 0.6,
          ),
        );
      }
      if (Underglow.of(m.design) != Underglow.none) {
        for (final dx in [-0.8, 0.0, 0.8]) {
          for (final z in [-0.85, 0.85]) {
            _scene.lights.add(
              PointLight(
                position: Vector3(dx, 0.12, z),
                color: m.glowColor,
                range: 0.9,
                intensity: 0.55,
              ),
            );
          }
        }
      }
    }
    _lit = _lights;
    c?.lights = _lit!;
    _lookOn();
    _renderer.clearCache();
  }

  /// Glides what is open towards what the view wants (two a second).
  void _glide(double dt) {
    final c = _car;
    if (c == null) return;
    final want = {
      ...carOpenFor(widget.view, c.model),
      // (The windows the car has, as far down as the page says.)
      for (final w in c.model.windows)
        if (widget.windows[w.id] case final by? when by > 0) w.id: by,
    };
    var moved = false;
    for (final k in {..._open.keys, ...want.keys}) {
      final now = _open[k] ?? 0, to = want[k] ?? 0;
      if (now == to) continue;
      final step = dt * 2;
      final next = (to - now).abs() <= step ? to : now + step * (to - now).sign;
      if (next == 0) {
        _open.remove(k);
      } else {
        _open[k] = next;
      }
      moved = true;
    }
    if (moved) {
      c.pose = CarPose(Map.of(_open), _lights);
      // (An open bonnet shows the engine bay: more to draw.)
      _countTriangles(c);
    }
  }

  void _countTriangles(Car c) => triangles.count(c.root, TriangleBudget.car);

  /// Opens and shuts at once (tests and screenshots).
  void settlePose() => _glide(10);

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
    if (actor case final a?) {
      a.step(dt);
    } else {
      _glide(dt);
      _flash();
    }
    _preview.update(_time, cameraTurn: _cameraTurn);
    for (final (i, r) in _rings.indexed) {
      final k = 1 + 0.06 * math.sin(_time * 1.6 - i * 0.9);
      r.scale = Vector3(k, 1, k);
    }
    _repaint.value++;
  }

  /// Device pixels per logical pixel on screen (set as it is built).
  double _pixelRatio = 1;

  void _paint(ui.Canvas canvas, ui.Size size, {double pixelRatio = 1}) {
    final cam = _ready(), a = actor;
    if (a != null) _under(canvas, size, cam, a);
    final tone = a?.tone;
    if (tone != null) canvas.saveLayer(null, Paint()..colorFilter = tone);
    _renderer.paint(
      canvas,
      size,
      _scene,
      cam,
      GraphicsSafety.stage(widget.look),
      pixelRatio: pixelRatio,
    );
    if (tone != null) canvas.restore();
    a?.over(canvas, ActView(cam, size.width, size.height));
  }

  /// What the car stands in front of while it acts: the turntable, flat
  /// (so that what is behind the car can be drawn between them), and the
  /// effects behind it.
  void _under(ui.Canvas canvas, ui.Size size, Camera cam, CarActor a) {
    final view = ActView(cam, size.width, size.height);
    if (_floorShown(cam)) {
      for (final (r0, r1, y, c) in [
        for (final (i, (r, c)) in _ringLooks.reversed.indexed)
          (
            r * _rings[_rings.length - 1 - i].scale.x,
            (r + 0.04) * _rings[_rings.length - 1 - i].scale.x,
            -0.06,
            c,
          ),
        (0.0, 2.4, -0.05, _floorColour(1)),
        (0.0, 2.25, 0.0, _floorColour(0)),
      ]) {
        final disc = ui.Path()..fillType = ui.PathFillType.evenOdd;
        for (final r in [r1, if (r0 > 0) r0]) {
          disc.addPolygon([
            for (var i = 0; i < 48; i++)
              view.at(
                Vector3(
                  r * math.cos(i / 24 * math.pi),
                  y,
                  r * math.sin(i / 24 * math.pi),
                ),
              ),
          ], true);
        }
        canvas.drawPath(disc, Paint()..color = Color(c));
      }
    }
    a.under(canvas, view);
  }

  /// The podium's ([i] 0) or its rim's colour now.
  int _floorColour(int i) => _floorLooks[i].$1.material!.color;

  bool _floorShown(Camera cam) =>
      _preview.look == null &&
      cam.position.y > 0.01 &&
      widget.cam.pitch > -1.15;

  /// The camera, with what is shown from it set.
  Camera _ready() {
    final cam = widget.cam.camera;
    if (actor case final a? when a.act!.group == 'stunt') {
      // (It drives all over the place: the camera steps back, and goes
      // along with it, so that it is always in the picture.)
      cam.position +=
          a.where * 0.8 -
          cam.forward * (0.35 * (widget.cam.at - cam.position).length);
    }
    // (From underneath the turntable would hide the car, and from
    // straight above it is only a loud ring round it.)
    // (While it acts it is drawn flat, under the car: [_under].)
    _floor.visible = _floorShown(cam) && actor == null;
    return cam;
  }

  /// The camera the car is shown by now.
  @visibleForTesting
  Camera get shownBy => _ready();

  /// The current frame as a picture ([size] in pixels).
  Future<ui.Image> snapshot(ui.Size size) async {
    final lines = Backdrop.linesFor(widget.look);
    await BackdropCache.instance.ensure(widget.backdrop, size, lines);
    final was = widget.cam.aspect;
    widget.cam.aspect = size.width / size.height;
    final cam = _ready();
    widget.cam.aspect = was;
    var img = await snapshotOver(
      _renderer,
      size,
      (canvas) {
        paintBackdrop(canvas, size, widget.backdrop, t: _time, lines: lines);
        if (widget.night) {
          canvas.drawRect(
            Offset.zero & size,
            Paint()..color = const Color(0xB0050814),
          );
        }
        if (actor case final a?) _under(canvas, size, cam, a);
      },
      _scene,
      cam,
      GraphicsSafety.stage(widget.look),
      tone: actor?.tone,
    );
    if (actor case final a?) {
      final rec = ui.PictureRecorder();
      final canvas = ui.Canvas(rec)..drawImage(img, Offset.zero, Paint());
      a.over(canvas, ActView(cam, size.width, size.height));
      img = await rec.endRecording().toImage(img.width, img.height);
    }
    _renderer.clearCache();
    return gradedImage(img, _preview.grade);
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
          // (Seen through the look's grade, when it has one.)
          ValueListenableBuilder(
            valueListenable: _grade,
            builder: (context, grade, child) =>
                Graded(grade: grade, child: child!),
            child: Stack(
              fit: StackFit.expand,
              children: [
                StageBackdrop(
                  backdrop: widget.backdrop,
                  lines: Backdrop.linesFor(widget.look),
                  phase: () => _time,
                  repaint: _repaint,
                ),
                // (Night: the backdrop dimmed under the car.)
                if (widget.night) const ColoredBox(color: Color(0xB0050814)),
                CustomPaint(painter: _CarPainter(this, _repaint)),
              ],
            ),
          ),
          TriangleReadout(triangles),
          if (_car == null)
            Center(
              child: Text(
                'LOADING…',
                style: Cc.head(
                  22,
                  color: widget.backdrop.pale && !widget.night
                      ? Cc.night
                      : Cc.dim,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CarPainter extends CustomPainter {
  _CarPainter(this.stage, Listenable repaint) : super(repaint: repaint);
  final CarStageState stage;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    stage.widget.cam.aspect = size.width / size.height;
    stage._paint(canvas, size, pixelRatio: stage._pixelRatio);
  }

  @override
  bool shouldRepaint(_CarPainter old) => true;
}
