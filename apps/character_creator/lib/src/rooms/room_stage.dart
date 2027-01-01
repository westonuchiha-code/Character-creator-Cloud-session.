import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:engine3d/flush_check.dart' show visibleBounds;
import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:lighting_kit/lighting_kit.dart';
import 'package:material_ui/material_ui.dart';
import 'package:car_kit/car_kit.dart' show RoomCars, attachRoomCars;
import 'package:room_kit/room_kit.dart';

import '../backdrops/backdrop.dart';
import '../frame_cap.dart';
import '../graphics_safety.dart';
import '../pad_core.dart';
import '../stage.dart' show StageBackdrop;
import '../theme.dart';
import '../triangles.dart';
import 'big_area_view.dart';
import 'room_builder.dart';
import 'room_controller.dart';

/// The room's camera: it orbits the room's middle (the right stick turns
/// and tilts it) and glides to a shot ([shots]). Zoom goes from a third
/// of the room's width out to close up on a corner. Inside ([inside], the
/// 'inside' shot) it stands in the room at eye height and looks round,
/// up at the ceiling too: every wall and the ceiling show. In a big space
/// (over 12 m) it zooms in further, and the closer it is the more it
/// looks at the cursor ([lookAt]) instead of the room's middle.
class RoomCam extends OrbitCam {
  double yaw = 0.75, pitch = -0.6, dist = 10;
  double _gYaw = 0.75, _gPitch = -0.6, _gDist = 10, _zoom = 1;
  final at = Vector3(0, 0.8, 0);
  double _span = 5;
  bool _fitted = false;

  static const fov = 40.0;
  static double get _k => math.tan(fov / 2 * math.pi / 180);

  /// The shots: turn, tilt, how close.
  static const shots = <String, (double, double, double)>{
    'corner': (0.75, -0.6, 1),
    'front': (0, -0.55, 1),
    'above': (0, -1.4, 0.95),
    'low': (0.45, -0.28, 0.85),
    'inside': (2.35, 0.22, 1),
  };
  String shot = 'corner';

  /// Zoom's range (1: the room fills the view).
  static const minZoom = 0.35, maxZoom = 6.0;

  /// Standing in the room (the ceiling and every wall show).
  bool inside = false;

  /// Eye height inside (a little over Juno's 1.54 m).
  static const eye = 1.6;
  double _height = 2.6, _width = 5, _depth = 4;

  /// How far the camera may tilt (inside it looks up too).
  (double, double) get _pitchRange => inside ? (-1.3, 1.2) : (-1.5, -0.08);
  double _clampPitch(double p) => p.clamp(_pitchRange.$1, _pitchRange.$2);

  /// How far back from the middle it stands.
  double get _distFor {
    if (inside) return _span * 0.45 / _zoom;
    final span = focus == null ? _span : math.max(focus!.$3, focus!.$4);
    return (span * 1.1 / 2 / _k + span * 0.25) / _zoom;
  }

  /// Frames a room [span] metres across, [height] tall ([width] ×
  /// [depth] inside: where the inside view may stand).
  void fit(double span, double height, {double? width, double? depth}) {
    _span = span;
    _height = height;
    _width = width ?? span;
    _depth = depth ?? span;
    at.y = height * 0.3;
    if (!_fitted) {
      _fitted = true;
      go(shot);
      yaw = _gYaw;
      pitch = _gPitch;
      dist = _gDist;
    } else {
      _gDist = _distFor;
    }
  }

  /// The room's battle camera (null: it has no battle set-up): the
  /// 'battle' shot looks through it.
  BattleCamera? Function()? battlePose;

  /// Looking through the battle camera (until the camera is moved).
  bool battleView = false;

  void go(String name) {
    if (name == 'battle') {
      final b = battlePose?.call();
      if (b != null) {
        shot = name;
        inside = false;
        battleView = true;
        // (The d-pad's directions as seen from it.)
        final (y, p) = b.yawPitch;
        yaw = _gYaw = y;
        pitch = _gPitch = _clampPitch(p);
        return;
      }
      name = 'corner';
    }
    battleView = false;
    shot = name;
    inside = name == 'inside';
    final (y, p, k) = shots[name] ?? shots['corner']!;
    _zoom = 1 / k;
    _gDist = _distFor;
    _gPitch = p;
    var target = y;
    while (target - _gYaw > math.pi) {
      target -= 2 * math.pi;
    }
    while (target - _gYaw < -math.pi) {
      target += 2 * math.pi;
    }
    _gYaw = target;
  }

  @override
  void reset() => go(shot);

  /// Out of the battle camera's view to the orbit, from where it was.
  void _leaveBattle() {
    if (!battleView) return;
    battleView = false;
    shot = 'corner';
  }

  @override
  void nudge(double yaw, double pitch) {
    _leaveBattle();
    _gYaw += yaw;
    _gPitch = _clampPitch(_gPitch + pitch);
  }

  @override
  void drag(double dx, double dy) {
    _leaveBattle();
    _gYaw -= dx * 0.01;
    // (Inside, dragging down looks down, as in a first-person view.)
    _gPitch = _clampPitch(_gPitch - dy * 0.006 * (inside ? -1 : 1));
    yaw = _gYaw;
    pitch = _gPitch;
  }

  @override
  void zoom(double factor) {
    _leaveBattle();
    _zoom = (_zoom * factor).clamp(minZoom, _maxZoom);
    _gDist = _distFor;
  }

  /// How close it may zoom: [maxZoom], or in a big space as close as
  /// about 2.5 m of floor across.
  double get _maxZoom => math.max(maxZoom, _span / 2.5);

  /// A room wider than this is a big space (the camera follows the
  /// cursor as it zooms in).
  static const bigSpan = 12.0;

  double _fx = 0, _fz = 0;

  /// What it frames instead of the whole room (the Buildings page: the
  /// building or wing being changed): its middle (x, z), how far across
  /// and how tall (m). Null: the room.
  (double, double, double, double)? focus;

  /// Frames [x], [z], [span] across and [height] tall (null: the room
  /// again), keeping the turn.
  void focusOn((double, double, double, double)? f) {
    if (f == focus) return;
    focus = f;
    _zoom = 1;
    _gDist = _distFor;
  }

  /// What a zoomed-in camera in a big space looks at (room space x, z).
  void lookAt(double x, double z) {
    _fx = x;
    _fz = z;
  }

  /// Where it looks now: the room's middle, moving toward [lookAt]'s
  /// point as it zooms in on a big space.
  (double, double) get _target {
    if (focus case (final x, final z, _, _)) return (x, z);
    if (_span <= bigSpan) return (0, 0);
    final k = ((_zoom - 1) / 1.5).clamp(0.0, 1.0);
    return (_fx * k, _fz * k);
  }

  /// Steps in and out of the room (keeping the turn).
  void setInside(bool on) {
    if (on == inside) return;
    inside = on;
    shot = on ? 'inside' : 'corner';
    _zoom = 1;
    _gPitch = on ? shots['inside']!.$2 : shots['corner']!.$2;
    _gDist = _distFor;
  }

  void update(double dt) {
    if (battleView && (spin != 0 || tilt != 0 || zoomRate != 0)) {
      _leaveBattle();
    }
    final a = 1 - math.exp(-dt * 6);
    _gYaw += spin * dt;
    _gPitch = _clampPitch(_gPitch + tilt * dt);
    if (zoomRate != 0) zoom(math.exp(zoomRate * dt));
    yaw += (_gYaw - yaw) * a;
    pitch += (_gPitch - pitch) * a;
    dist += (_gDist - dist) * a;
    final (tx, tz) = _target;
    at.x += (tx - at.x) * a;
    at.z += (tz - at.z) * a;
    final ty = focus == null ? _height * 0.3 : focus!.$4 * 0.4;
    at.y += (ty - at.y) * a;
  }

  /// Width over height of the view.
  double aspect = 1.4;

  Camera get camera {
    if (battleView) {
      final b = battlePose?.call();
      if (b != null) {
        final (y, p) = b.yawPitch;
        return Camera(
          position: Vector3(b.position.$1, b.position.$2, b.position.$3),
          yaw: y,
          pitch: p,
          fov: b.fov,
          near: 0.05,
        );
      }
    }
    if (inside) {
      // (A wider lens, standing back from the middle along the view,
      // never through a wall or the ceiling.)
      final c = Camera(yaw: yaw, pitch: pitch, fov: 62, near: 0.05);
      final f = c.forward;
      final p = Vector3(0, eye, 0) - Vector3(f.x, 0, f.z) * dist;
      p.x = p.x.clamp(-_width / 2 + 0.2, _width / 2 - 0.2);
      p.z = p.z.clamp(-_depth / 2 + 0.2, _depth / 2 - 0.2);
      p.y = p.y.clamp(0.3, _height - 0.2);
      c.position = p;
      return c;
    }
    final c = Camera(yaw: yaw, pitch: pitch, fov: fov, near: 0.05);
    c.position = at - c.forward * dist * math.max(1.0, 1.1 / aspect);
    return c;
  }

  /// The d-pad's up and right on the floor grid as seen from here: the
  /// grid step (dx, dz) that goes most nearly away from the camera, and
  /// the one most nearly to its right.
  ((int, int), (int, int)) get gridAxes {
    final fx = -math.sin(yaw), fz = -math.cos(yaw);
    (int, int) snap(double x, double z) =>
        x.abs() > z.abs() ? (x.sign.toInt(), 0) : (0, z.sign.toInt());
    return (snap(fx, fz), snap(-fz, fx));
  }
}

/// The scene's light for a room: a soft daylight and fair ambient.
Scene roomScene() => Scene(
  sky: 0x00000000,
  ambient: roomAmbient,
  sunDirection: roomSunDirection.clone(),
  sunColor: roomSunColour,
  fogNear: 60,
  fogFar: 90,
);

/// The live room, cut away toward the camera, with the cursor and what
/// is in hand while [placing]. On the Logic page ([logic]) the links show
/// as arcs from each object to its targets, coloured by what they do
/// (the picked thing's thick), the picked thing framed amber and its targets lime;
/// while targets are being pointed at ([pointing]) the cursor shows.
/// While the floor plan is shaped ([shaping]) the cursor shows on the
/// whole grid and the cells that are not floor are outlined.
/// [onTapCell]: a click or tap on the floor (its cell). Outdoors the sky
/// is the room's own colour; a big space's fog stands back.
class RoomStage extends StatefulWidget {
  const RoomStage({
    super.key,
    required this.controller,
    required this.cam,
    this.look = FacetLook.ps1,
    this.backdrop = Backdrop.dark,
    this.placing = false,
    this.logic = false,
    this.platforms = false,
    this.pointing = false,
    this.shaping = false,
    this.sculpting = false,
    this.battle = false,
    this.marking = false,
    this.spotting = false,
    this.building,
    this.onTapCell,
    this.onStroke,
    this.onStrokeEnd,
  });
  final RoomController controller;
  final RoomCam cam;
  final FacetLook look;
  final Backdrop backdrop;

  /// The Platforms page: moving platforms move, their ways drawn.
  final bool platforms;

  final bool placing, logic, pointing, shaping;

  /// Sculpting the terrain: the brush shows round the cursor, following
  /// the ground; a drag with the left button or a finger brushes
  /// ([onStroke]: room-space x, z, and whether it is a new stroke;
  /// [onStrokeEnd] when it lets go), the right button turns the camera.
  final bool sculpting;

  /// The Battle page: the party's spots (blue) and the enemies' (red)
  /// show on the ground, each with a tick the way it faces; while the
  /// spots are moved ([spotting]) the cursor shows and the spot in hand
  /// (amber) rides it.
  final bool battle, spotting;

  /// The Spots page: the marked spots show on the ground, coloured by
  /// kind, each with a tick the way it faces; while they are moved
  /// ([spotting]) the one in hand rides the cursor.
  final bool marking;

  /// The Buildings page: the building being changed (its id) and the
  /// wing whose rows the cursor is on (null: the whole building): the
  /// camera frames it, an amber box shows it.
  final (String, int?)? building;
  final void Function(int x, int z)? onTapCell;
  final void Function(double x, double z, bool first)? onStroke;
  final VoidCallback? onStrokeEnd;

  @override
  State<RoomStage> createState() => RoomStageState();
}

class RoomStageState extends State<RoomStage>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final _repaint = ValueNotifier<int>(0);

  /// The triangles of the model on show.
  final triangles = TriangleTally();
  final _renderer = GpuRenderer();
  final _scene = roomScene();
  RoomView? _view;

  /// A big area's tiles on show, in place of [_view] (null: a room, or an
  /// area shown whole).
  BigAreaView? _big;
  List<PointLight> _bigLights = const [];
  RoomCars? _cars;

  /// The lighting look the design names, on the scene (lighting_kit).
  late final _preview = LookPreview(_scene);

  /// The look's picture grade (null: none), for the live picture.
  final _grade = ValueNotifier<LookGrade?>(null);

  /// [d] without its look and name, as text: what the room is built
  /// from.
  static String _bodyOf(RoomDesign d) =>
      jsonEncode(d.copyWith(name: '', lighting: () => null).toJson());

  /// The middle of the room, at a person's chest: what a look's own
  /// lights stand round.
  Vector3 _middle(RoomDesign d) {
    final (x, z) = d.cellCentre((d.width - 1) / 2, (d.depth - 1) / 2);
    return Vector3(x, 1.1, z);
  }

  /// Where the camera stands round the room's middle (a shot set-up's
  /// lights go round with it).
  double _cameraTurn(RoomDesign d) =>
      turnOf(widget.cam.camera.position, _middle(d));

  /// Puts the look the room on show names on the scene, its own lamps
  /// under it (none: takes the last one off: the room's own light).
  void _lookOn() {
    final lamps = _big != null ? _bigLights : _view?.lights, d = _built;
    final look = lamps == null || d?.lighting == null
        ? null
        : lightingLookById(d!.lighting!);
    _grade.value = look?.grade;
    if (look == null || lamps == null || d == null) {
      _preview.clear();
    } else {
      _preview.show(
        look,
        subject: LightSubject(_middle(d), 1.1),
        cameraTurn: _cameraTurn(d),
        time: _time,
        lamps: lamps,
        ground: _scene.root,
      );
    }
    _renderer.clearCache();
  }

  RoomDesign? _built;
  bool _building = false;
  Future<void> _work = Future.value();

  /// Done when the room on show is the controller's as it is now (or
  /// could not be built).
  Future<void> get settled async {
    while (_building || (_big?.busy ?? false)) {
      await _work;
      if (!_building) await _big?.settled;
    }
  }

  Node? _cursor;
  String _cursorKey = '';
  Node? _logic;
  String _logicKey = '';
  Node? _battle;
  String _battleKey = '';
  Node? _marks;
  String _marksKey = '';
  double _time = 0;
  Duration _last = Duration.zero;

  /// The room on show (null until the first is built).
  RoomView? get shown => _view ?? _big?.base;

  /// The big area on show (null: a room, or an area shown whole).
  BigAreaView? get bigArea => _big;

  /// The lighting look on show (null: none).
  LightingLook? get lightingLook => _preview.look;

  /// The design the room on show was built from.
  RoomDesign? get built => _built;
  bool get busy =>
      _building ||
      (_big?.busy ?? false) ||
      widget.controller.shownDesign != _built;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_changed);
    _ticker = createTicker(_tick)..start();
    _rebuild();
  }

  @override
  void didUpdateWidget(RoomStage oldWidget) {
    final old = oldWidget;
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller.removeListener(_changed);
      widget.controller.addListener(_changed);
    }
    if (old.look != widget.look) _renderer.clearCache();
    _changed();
  }

  @override
  void dispose() {
    widget.controller.removeListener(_changed);
    _ticker.dispose();
    _preview.clear();
    _grade.dispose();
    _repaint.dispose();
    if (_ghost case (_, final page)) releaseImage(page);
    triangles.dispose();
    _view?.dispose();
    _big?.dispose();
    _cars?.dispose();
    super.dispose();
  }

  void _changed() {
    if (widget.controller.shownDesign != _built) _rebuild();
    _syncCursor();
    _syncLogic();
    _syncPlatforms();
    _syncBattle();
    _syncMarks();
    _syncBuilding();
  }

  Node? _buildingBox;
  String _buildingKey = '';

  /// The building being changed: framed by the camera, boxed in amber.
  void _syncBuilding() {
    final d = widget.controller.design;
    final f = widget.building;
    final b = f == null
        ? null
        : d.buildings.where((x) => x.id == f.$1).firstOrNull;
    final key = b == null ? '' : '${identityHashCode(d)},${f!.$1},${f.$2}';
    if (key == _buildingKey) return;
    _buildingKey = key;
    if (_buildingBox != null) _scene.root.children.remove(_buildingBox);
    _buildingBox = null;
    if (b == null) {
      widget.cam.focusOn(null);
      return;
    }
    final pieces = buildingPieces(b);
    final main = pieces.first.body;
    final mainBase = buildingBase(d, main).$1;
    final wallTop = BuildingPlan(main).wallTop;
    final wing = f!.$2;
    final shown = wing != null && wing < b.wings.length
        ? [pieces[pieces.length - b.wings.length + wing]]
        : pieces;
    var x0 = double.infinity, z0 = double.infinity;
    var x1 = -double.infinity, z1 = -double.infinity;
    var y0 = double.infinity, y1 = -double.infinity;
    for (final pc in shown) {
      final (ax, az, bx, bz) = buildingRect(d, pc.body);
      final base = pc.onTop
          ? mainBase + wallTop
          : pc.joined
          ? mainBase
          : buildingBase(d, pc.body).$1;
      x0 = math.min(x0, ax);
      z0 = math.min(z0, az);
      x1 = math.max(x1, bx);
      z1 = math.max(z1, bz);
      y0 = math.min(y0, base);
      y1 = math.max(y1, base + BuildingPlan(pc.body).wallTop + 2);
    }
    widget.cam.focusOn((
      (x0 + x1) / 2,
      (z0 + z1) / 2,
      (math.max(x1 - x0, z1 - z0) + 4) * 1.2,
      y1,
    ));
    // (A wire box round it: thin strips, seen from either side.)
    final m = MeshBuilder();
    const e = 0.14;
    void strip(List<double> o, List<double> u, List<double> v) {
      m.grid(o, u, v, 1, 1);
      m.grid(o, v, u, 1, 1);
    }

    for (final y in [y0 + 0.05, y1]) {
      strip([x0, y, z0], [x1 - x0, 0, 0], [0, 0, e]);
      strip([x0, y, z1 - e], [x1 - x0, 0, 0], [0, 0, e]);
      strip([x0, y, z0], [0, 0, z1 - z0], [e, 0, 0]);
      strip([x1 - e, y, z0], [0, 0, z1 - z0], [e, 0, 0]);
    }
    for (final (x, z) in [(x0, z0), (x1, z0), (x0, z1), (x1, z1)]) {
      strip([x - e / 2, y0, z], [e, 0, 0], [0, y1 - y0, 0]);
      strip([x, y0, z - e / 2], [0, 0, e], [0, y1 - y0, 0]);
    }
    _buildingBox = Node(
      name: 'buildingBox',
      mesh: m.build(),
      material: Surface(color: 0xFFFFB02A, lit: false, fogged: false),
      layer: 1,
    );
    _scene.root.add(_buildingBox!);
  }

  void _rebuild() {
    if (!_building) _work = _buildNow();
  }

  Future<void> _buildNow() async {
    _building = true;
    try {
      while (mounted && widget.controller.shownDesign != _built) {
        final d = widget.controller.shownDesign;
        // (Only its lighting look or its name changed: the look alone is
        // changed.)
        final was = _built;
        if (shown != null &&
            was != null &&
            (d.lighting != was.lighting || d.name != was.name) &&
            _bodyOf(d) == _bodyOf(was)) {
          _built = d;
          _lookOn();
          continue;
        }
        if (shownByTiles(d)) {
          await _showBig(d);
          continue;
        }
        // (Built in the worker, off the UI thread; only the pictures
        // are made here.)
        final model = await RoomBuilder.instance.build(d);
        if (!mounted) return;
        final v = await GraphicsSafety.gpuWork(() => instantiateRoom(model));
        if (!mounted) {
          v.dispose();
          return;
        }
        // (The cars standing in it as scenery, on their nodes.)
        final cars = await GraphicsSafety.gpuWork(() => attachRoomCars(v, d));
        if (!mounted) {
          cars.dispose();
          v.dispose();
          return;
        }
        final oldCars = _cars;
        _cars = cars;
        // (Counted whole, before any wall is cut away for the camera.)
        triangles.count(v.root, TriangleBudget.room);
        final old = _view;
        // (The look comes off before the room's own light is set and
        // goes back on over it.)
        _preview.clear();
        if (old != null) _scene.root.children.remove(old.root);
        _dropBig();
        _scene.root.children.insert(0, v.root);
        v.light(_scene, previous: old?.lights ?? const []);
        _view = v;
        _built = d;
        old?.dispose();
        oldCars?.dispose();
        _onShow(d);
      }
    } catch (e, st) {
      FlutterError.reportError(FlutterErrorDetails(exception: e, stack: st));
    } finally {
      _building = false;
    }
  }

  /// After [d]'s model is on the scene: its air, its look, the camera's
  /// frame, and the editor's marks over it.
  void _onShow(RoomDesign d) {
    final (near, far) = roomFogRange(d);
    // (Indoors: no sky, the stage's own fog; read before an outdoor
    // sky changes it.)
    final fog = _fog;
    _scene
      ..fogNear = near
      ..fogFar = far;
    if (d.hasSky) {
      roomSkyOn(_scene, d);
    } else {
      final (ambient, sun) = outdoorLight(d);
      _scene
        ..sky = 0x00000000
        ..ambient = ambient
        ..sunColor = sun
        ..skyHorizon = null
        ..skyGlow = null
        ..fogColor = fog;
    }
    _lookOn();
    _renderer.clearCache();
    widget.cam.fit(
      math.max(d.widthM, d.depthM),
      d.height,
      width: d.widthM,
      depth: d.depthM,
    );
    _cursorKey = '';
    _syncCursor();
    _logicKey = '';
    _syncLogic();
    _platformsKey = '';
    _syncPlatforms();
    _battleKey = '';
    _syncBattle();
    _marksKey = '';
    _syncMarks();
    _buildingKey = '';
    _syncBuilding();
    if (mounted) setState(() {});
  }

  /// Shows [d] by its tiles: done when there is something of it to see
  /// (what is near follows, [BigAreaView.settled]).
  Future<void> _showBig(RoomDesign d) async {
    final big = _big ??= BigAreaView(onChanged: _bigChanged)
      ..onFar = _renderer.clearCache;
    _lookAtCursor();
    big.show(d);
    if (big.base == null) await big.somethingShown;
    if (!mounted) return;
    if (!_scene.root.children.contains(big.root)) {
      _preview.clear();
      if (_view case final old?) {
        _scene.root.children.remove(old.root);
        _scene.lights.removeWhere(old.lights.contains);
        old.dispose();
        _cars?.dispose();
        _view = null;
        _cars = null;
      }
      _scene.root.children.insert(0, big.root);
    }
    _built = d;
    _bigChanged();
    _onShow(d);
  }

  /// Other tiles of the big area came or went: their lights and the count.
  void _bigChanged() {
    final big = _big;
    if (!mounted || big == null || _built == null) return;
    _preview.clear();
    _scene.lights.removeWhere(_bigLights.contains);
    _bigLights = big.lights;
    _scene.lights.addAll(_bigLights);
    _lookOn();
    triangles.count(big.root, TriangleBudget.room);
    _renderer.clearCache();
  }

  void _dropBig() {
    final big = _big;
    if (big == null) return;
    _scene.root.children.remove(big.root);
    _scene.lights.removeWhere(_bigLights.contains);
    _bigLights = const [];
    _big = null;
    big.dispose();
  }

  /// The cursor's place is what the camera follows, and what a big area
  /// is built close to round (or the building being changed).
  void _lookAtCursor() {
    final c = widget.controller, d = c.design;
    final (w, dd) = c.cursorSize;
    final (x, z) = d.cellCentre(
      c.cursorX + (w - 1) / 2,
      c.cursorZ + (dd - 1) / 2,
    );
    widget.cam.lookAt(x, z);
    final (fx, fz, _, _) = widget.cam.focus ?? (x, z, 0.0, 0.0);
    _big?.lookAt(fx, fz);
  }

  /// The scene's own fog colour indoors (kept from [roomScene]).
  late final int _fog = _scene.fogColor;

  /// The cursor's footprint on the floor (cyan: it fits; red: it does
  /// not) and the object in hand standing on it; while shaping, the cell
  /// (amber) and the grid's cells that are not floor (faint).
  void _syncCursor() {
    final c = widget.controller, d = c.design;
    final h = c.held;
    final spot = c.openingSpot;
    final key = widget.placing || widget.shaping || widget.sculpting
        ? '${c.cursorX},${c.cursorZ},${h?.type},${h?.turn},$spot,'
              '${identityHashCode(h?.item)},'
              '${c.level},${widget.shaping},${identityHashCode(d)},'
              '${widget.sculpting},${c.brushSize},${c.terrainTool}'
        : '';
    if (key == _cursorKey) return;
    _cursorKey = key;
    if (_cursor != null) _scene.root.children.remove(_cursor);
    _cursor = null;
    if (widget.sculpting) {
      final root = Node(name: 'cursor')..add(_brushRing(c, d));
      _cursor = root;
      _scene.root.add(root);
      return;
    }
    if (widget.shaping) {
      final root = Node(name: 'cursor')
        ..add(
          _frame(
            [for (final (x, z) in d.cut) (x, z, 1, 1)],
            d,
            0,
            0xFF8C5CE8,
            0.03,
          ),
        )
        ..add(
          _frame([(c.cursorX, c.cursorZ, 1, 1)], d, 0.01, 0xFFFFB02A, 0.07),
        );
      _cursor = root;
      _scene.root.add(root);
      return;
    }
    if (!widget.placing) return;
    if (spot != null) {
      // (A door or window in hand: the cells along its wall, cyan where
      // it fits, red where not; the room on show has it cut in.)
      final fits = c.openingCheck?.$1 != null;
      final b = MeshBuilder();
      const e = 0.06, cell = RoomDesign.cell;
      for (final (x, z) in openingCells(d, spot)) {
        final (x0, z0) = d.cellCentre(x - 0.5, z - 0.5);
        for (final (ox, oz, sx, sz) in [
          (0.0, 0.0, cell, e),
          (0.0, cell - e, cell, e),
          (0.0, e, e, cell - 2 * e),
          (cell - e, e, e, cell - 2 * e),
        ]) {
          b.grid([x0 + ox, 0, z0 + oz + sz], [sx, 0, 0], [0, 0, -sz], 1, 1);
        }
      }
      final root =
          Node(name: 'cursor', position: Vector3(0, d.floorOf(spot) + 0.015, 0))
            ..add(
              Node(
                name: 'frame',
                mesh: b.build(),
                material: Surface(
                  color: fits ? 0xFF3CE0FF : 0xFFFF4A4A,
                  lit: false,
                  fogged: false,
                ),
                layer: 1,
              ),
            );
      _cursor = root;
      _scene.root.add(root);
      return;
    }
    final (w, dd) = c.cursorSize;
    final check = c.check;
    final fits = check?.fits ?? true;
    final y =
        check?.y ??
        (c.under == null
            ? levelHeight(d, c.level, c.cursorX, c.cursorZ)
            : standHeight(d, c.under!));
    final (x0, z0) = d.cellCentre(c.cursorX - 0.5, c.cursorZ - 0.5);
    final colour = fits ? 0xFF3CE0FF : 0xFFFF4A4A;
    final b = MeshBuilder();
    const e = 0.06;
    final ww = w * RoomDesign.cell, ddm = dd * RoomDesign.cell;
    // (A frame of four strips: the floor shows through the middle.)
    for (final (ox, oz, sx, sz) in [
      (0.0, 0.0, ww, e),
      (0.0, ddm - e, ww, e),
      (0.0, e, e, ddm - 2 * e),
      (ww - e, e, e, ddm - 2 * e),
    ]) {
      b.grid([x0 + ox, 0, z0 + oz + sz], [sx, 0, 0], [0, 0, -sz], 1, 1);
    }
    final root = Node(name: 'cursor', position: Vector3(0, y + 0.015, 0));
    root.add(
      Node(
        name: 'frame',
        mesh: b.build(),
        material: Surface(color: colour, lit: false, fogged: false),
        layer: 1,
      ),
    );
    final t = h == null ? null : roomObjectType(h.type);
    if (t != null) {
      // (Where it would go: a wall thing on its wall, turned to face out,
      // a ceiling thing hanging from the ceiling.)
      final turn = check?.turn ?? h!.turn;
      final (gx, gy, gz, ga) = objectPose(d, t, c.cursorX, c.cursorZ, turn, y);
      final ghost = h!.item != null
          ? _itemGhost(h)
          : objectNode(
              t,
              turn: 0,
              state: h.state,
              value: h.value,
              colourway: h.colourway,
              realistic: d.realistic,
            );
      if (ghost != null) {
        ghost
          ..position = Vector3(gx, gy - y - 0.015, gz)
          ..rotation = Quaternion.axisAngle(Vector3(0, 1, 0), ga);
        root.add(ghost);
      }
    }
    _cursor = root;
    _scene.root.add(root);
  }

  // The Item Creator item in hand, built (its node and page), and the
  // design it was built from.
  (Node, ui.Image)? _ghost;
  String? _ghostKey;
  bool _ghostBuilding = false;

  /// The node of the item in hand [h], once it is built (null until then:
  /// it is built now, and the cursor shows it when it is ready).
  Node? _itemGhost(PlacedObject h) {
    final realistic = widget.controller.design.realistic;
    final key = '$realistic${jsonEncode(h.item)}';
    if (key == _ghostKey) return _ghost?.$1;
    if (_ghostBuilding) return null;
    _ghostBuilding = true;
    itemObjectNode(h, realistic: realistic).then(
      (g) {
        _ghostBuilding = false;
        if (!mounted) {
          if (g != null) releaseImage(g.$2);
          return;
        }
        final old = _ghost;
        _ghost = g;
        _ghostKey = key;
        if (old != null) releaseImage(old.$2);
        _cursorKey = '-';
        _syncCursor();
      },
      onError: (Object e, StackTrace st) {
        // (No ghost: the frame alone shows where it goes, and the next
        // item in hand is built as ever.)
        FlutterError.reportError(FlutterErrorDetails(exception: e, stack: st));
        _ghostBuilding = false;
        final old = _ghost;
        _ghost = null;
        _ghostKey = key;
        if (old != null) releaseImage(old.$2);
      },
    );
    return null;
  }

  /// The links as arcs, the picked thing and its targets framed, and the
  /// cursor while pointing (the Logic page).
  void _syncLogic() {
    final c = widget.controller, d = c.design;
    final pick = c.picked;
    final key = widget.logic
        ? '${identityHashCode(d)},$pick,${widget.pointing},'
              '${c.cursorX},${c.cursorZ}'
        : '';
    if (key == _logicKey) return;
    _logicKey = key;
    if (_logic != null) _scene.root.children.remove(_logic);
    _logic = null;
    if (!widget.logic) return;
    final root = Node(name: 'logic');
    final mine = pick == null ? null : d.object(pick);
    final targets = {
      for (final l in mine?.links ?? const <RoomLink>[]) l.target,
    };
    for (final o in d.objects) {
      final from = logicAnchor(d, o.id);
      if (from == null) continue;
      for (final l in o.links) {
        final to = logicAnchor(d, l.target);
        if (to == null) continue;
        // (The picked thing's links thick, the rest thin.)
        final thick = o.id == pick ? 0.05 : 0.03;
        root.add(_arc(from, to, _actionColour(l.action), thick));
      }
    }
    if (pick != null) {
      root.add(_thingFrame(d, pick, 0xFFFFB02A, 0.03));
      for (final t in targets) {
        root.add(_thingFrame(d, t, 0xFF9CFF4A, 0.04));
      }
    }
    if (widget.pointing) {
      final under = c.under;
      final y = under == null ? 0.0 : standHeight(d, under);
      root.add(
        _frame([(c.cursorX, c.cursorZ, 1, 1)], d, y + 0.05, 0xFF3CE0FF, 0.07),
      );
    }
    _logic = root;
    _scene.root.add(root);
  }

  Node? _ways;
  String _platformsKey = '';

  /// The moving platforms' ways as lines over their tops (the Platforms
  /// page): the one being changed thick, with its outline at the far end.
  void _syncPlatforms() {
    final c = widget.controller, d = c.design;
    final key = widget.platforms ? '${identityHashCode(d)},${c.platform}' : '';
    if (key == _platformsKey) return;
    _platformsKey = key;
    if (_ways != null) _scene.root.children.remove(_ways);
    _ways = null;
    if (!widget.platforms) {
      _view?.restPlatforms();
      _big?.restPlatforms();
      return;
    }
    final root = Node(name: 'ways');
    final all = [
      for (final o in d.objects)
        if (o.platform != null) o,
    ];
    final pick =
        all.where((o) => o.id == c.platform).firstOrNull ?? all.firstOrNull;
    for (final o in all) {
      final mine = identical(o, pick);
      final m = platformMotionIn(d, o)!, p = o.platform!;
      final (x, y, z, turn) = objectPlacement(d, o);
      final at = Node(
        name: 'way',
        position: Vector3(x, y + p.top + 0.04, z),
        rotation: Quaternion.axisAngle(Vector3(0, 1, 0), turn),
      );
      // (A spring's: as high as it throws.)
      final way = m.kind == PlatformKind.spring
          ? [const (0.0, 0.0, 0.0), (0.0, m.launch, 0.0)]
          : m.kind == PlatformKind.turn
          ? _swept(p, m)
          : m.way;
      final points = [for (final (x, y, z) in way) Vector3(x, y, z)];
      final colour = mine ? 0xFFFFB02A : 0xFF3CE0FF;
      final thick = mine ? 0.06 : 0.03;
      _beams(
        at,
        [...points, if (m.closed && m.kind != PlatformKind.turn) points.first],
        colour,
        thick,
      );
      if (mine) {
        final (w, _, dd) = p.size;
        for (final e in {
          if (m.kind != PlatformKind.turn) ...[points.first, points.last],
        }) {
          _beams(
            at,
            [
              for (final (sx, sz) in const [
                (-1, -1),
                (1, -1),
                (1, 1),
                (-1, 1),
                (-1, -1),
              ])
                e + Vector3(sx * w / 2, 0, sz * dd / 2),
            ],
            colour,
            0.03,
          );
        }
      }
      root.add(at);
    }
    _ways = root;
    _scene.root.add(root);
  }

  /// The battle spots on the ground (the Battle page), and the cursor
  /// with the spot in hand while they are moved.
  void _syncBattle() {
    final c = widget.controller, d = c.design;
    final b = d.battle;
    final key = widget.battle && b != null
        ? '${identityHashCode(d)},${widget.spotting},${c.heldSpot},'
              '${c.cursorX},${c.cursorZ}'
        : '';
    if (key == _battleKey) return;
    _battleKey = key;
    if (_battle != null) _scene.root.children.remove(_battle);
    _battle = null;
    if (key.isEmpty) return;
    final root = Node(name: 'battle');
    final held = widget.spotting ? c.heldSpot : null;
    for (final side in BattleSide.values) {
      for (final (i, s) in b!.spotsOf(side).indexed) {
        var spot = s;
        if (held == (side, i)) {
          final (x, z) = d.cellCentre(c.cursorX, c.cursorZ);
          spot = s.movedTo(x, z);
        }
        root.add(
          _spotMark(
            d,
            spot,
            battleSideFacing(b, s, side),
            held == (side, i)
                ? 0xFFFFB02A
                : switch (side) {
                    BattleSide.party => 0xFF3CA0FF,
                    BattleSide.enemies => 0xFFFF4A4A,
                    BattleSide.huge => 0xFFC04AFF,
                    BattleSide.vehicles => 0xFF30D0C8,
                  },
          ),
        );
      }
    }
    if (widget.spotting && held == null) {
      final (x, z) = d.cellCentre(c.cursorX, c.cursorZ);
      root.add(
        _frame(
          [(c.cursorX, c.cursorZ, 1, 1)],
          d,
          groundHeight(d, x, z) + 0.05,
          0xFF3CE0FF,
          0.07,
        ),
      );
    }
    _battle = root;
    _scene.root.add(root);
  }

  /// The marked spots on the ground (the Spots page), and the cursor
  /// with the spot in hand while they are moved.
  void _syncMarks() {
    final c = widget.controller, d = c.design;
    final key = widget.marking
        ? '${identityHashCode(d)},${widget.spotting},${c.heldMark},'
              '${c.chosenMark},${c.cursorX},${c.cursorZ}'
        : '';
    if (key == _marksKey) return;
    _marksKey = key;
    if (_marks != null) _scene.root.children.remove(_marks);
    _marks = null;
    if (key.isEmpty) return;
    final root = Node(name: 'marks');
    final held = widget.spotting ? c.heldMark : null;
    for (final (i, m) in d.marks.indexed) {
      var spot = BattleSpot(m.x, m.z);
      if (held == i) {
        final (x, z) = d.cellCentre(c.cursorX, c.cursorZ);
        spot = BattleSpot(x, z);
      }
      final colour = held == i
          ? 0xFFFFFFFF
          : switch (m.kind) {
              MarkKind.start => 0xFF40E070,
              MarkKind.exit => 0xFFFFA030,
              MarkKind.npc => 0xFF3CA0FF,
              MarkKind.chest => 0xFFFFD84A,
              MarkKind.shop => 0xFFE060D0,
              MarkKind.bed => 0xFF9A7CFF,
              MarkKind.vehicle => 0xFF30D0C8,
            };
      // (On a deck: its top, not the ground under it.)
      final (_, y, _) = markAt(d, m.copyWith(x: spot.x, z: spot.z));
      final lift = y - groundHeight(d, spot.x, spot.z);
      final n = _spotMark(d, spot, m.facing * math.pi / 180, colour);
      if (lift.abs() > 1e-3) n.position.y += lift;
      root.add(n);
      if (c.chosenMark == i && held == null) {
        root.add(
          _spotMark(d, spot, m.facing * math.pi / 180, 0xFFFFFFFF, radius: 0.58)
            ..position.y += lift,
        );
      }
    }
    if (widget.spotting && held == null) {
      final (x, z) = d.cellCentre(c.cursorX, c.cursorZ);
      root.add(
        _frame(
          [(c.cursorX, c.cursorZ, 1, 1)],
          d,
          groundHeight(d, x, z) + 0.05,
          0xFF3CE0FF,
          0.07,
        ),
      );
    }
    _marks = root;
    _scene.root.add(root);
  }

  /// A spot's mark: a ring lying on the ground and a tick out of it the
  /// way it faces ([turn] about y: 0 faces +z).
  static Node _spotMark(
    RoomDesign d,
    BattleSpot s,
    double turn,
    int colour, {
    double radius = 0.42,
  }) {
    final b = MeshBuilder();
    const e = 0.13, lift = 0.08;
    final r = radius;
    void strip(double x0, double z0, double x1, double z1) {
      final dx = x1 - x0, dz = z1 - z0;
      final l = math.max(1e-6, math.sqrt(dx * dx + dz * dz));
      final ox = -dz / l * e / 2, oz = dx / l * e / 2;
      final y0 = groundHeight(d, x0, z0) + lift;
      final y1 = groundHeight(d, x1, z1) + lift;
      final a = b.vertex(x0 - ox, y0, z0 - oz, 0, 1, 0, 0, 0);
      final bb = b.vertex(x1 - ox, y1, z1 - oz, 0, 1, 0, 0, 0);
      final cc = b.vertex(x0 + ox, y0, z0 + oz, 0, 1, 0, 0, 0);
      final dd = b.vertex(x1 + ox, y1, z1 + oz, 0, 1, 0, 0, 0);
      b
        ..triangle(a, bb, cc)
        ..triangle(bb, dd, cc);
    }

    const n = 24;
    for (var i = 0; i < n; i++) {
      final a0 = i / n * 2 * math.pi, a1 = (i + 1) / n * 2 * math.pi;
      strip(
        s.x + math.cos(a0) * r,
        s.z + math.sin(a0) * r,
        s.x + math.cos(a1) * r,
        s.z + math.sin(a1) * r,
      );
    }
    strip(
      s.x + math.sin(turn) * r,
      s.z + math.cos(turn) * r,
      s.x + math.sin(turn) * (r + 0.35),
      s.z + math.cos(turn) * (r + 0.35),
    );
    return Node(
      name: 'spot',
      mesh: b.build(),
      material: Surface(
        color: colour,
        lit: false,
        fogged: false,
        doubleSided: true,
      ),
      layer: 1,
      depthBias: 0.3,
    );
  }

  static int _actionColour(String action) => switch (action) {
    'unlock' || 'lock' => 0xFFFF8A2A,
    'open' || 'close' => 0xFFFF5AA8,
    _ => 0xFFFFD84A,
  };

  /// The brush: a ring as wide as it round the cursor's cell, lying on
  /// the ground, in its tool's colour (raise amber, lower blue, smooth
  /// green, flatten white, paint the ground's own colour), a dot in the
  /// middle.
  static Node _brushRing(RoomController c, RoomDesign d) {
    final (cx, cz) = d.cellCentre(c.cursorX, c.cursorZ);
    final r = c.brushSize;
    final b = MeshBuilder();
    const e = 0.1, lift = 0.12;
    void strip(double x0, double z0, double x1, double z1) {
      final dx = x1 - x0, dz = z1 - z0;
      final l = math.max(1e-6, math.sqrt(dx * dx + dz * dz));
      final ox = -dz / l * e / 2, oz = dx / l * e / 2;
      final y0 = groundHeight(d, x0, z0) + lift;
      final y1 = groundHeight(d, x1, z1) + lift;
      final a = b.vertex(x0 - ox, y0, z0 - oz, 0, 1, 0, 0, 0);
      final bb = b.vertex(x1 - ox, y1, z1 - oz, 0, 1, 0, 0, 0);
      final cc = b.vertex(x0 + ox, y0, z0 + oz, 0, 1, 0, 0, 0);
      final dd = b.vertex(x1 + ox, y1, z1 + oz, 0, 1, 0, 0, 0);
      b
        ..triangle(a, bb, cc)
        ..triangle(bb, dd, cc);
    }

    final n = math.max(48, (r * 16).round());
    for (var i = 0; i < n; i++) {
      final a0 = i / n * 2 * math.pi, a1 = (i + 1) / n * 2 * math.pi;
      strip(
        cx + math.cos(a0) * r,
        cz + math.sin(a0) * r,
        cx + math.cos(a1) * r,
        cz + math.sin(a1) * r,
      );
    }
    strip(cx - 0.15, cz, cx + 0.15, cz);
    strip(cx, cz - 0.15, cx, cz + 0.15);
    final colour = switch (c.terrainTool) {
      TerrainTool.raise => 0xFFFFB02A,
      TerrainTool.lower => 0xFF3CA0FF,
      TerrainTool.smooth => 0xFF7CE05A,
      TerrainTool.flatten => 0xFFF2F2F2,
      TerrainTool.paint =>
        roomFinish(c.paintGround, FinishUse.floor).colour | 0xFF000000,
    };
    return Node(
      name: 'brush',
      mesh: b.build(),
      material: Surface(
        color: colour,
        lit: false,
        fogged: false,
        doubleSided: true,
      ),
      layer: 1,
      // (Drawn over the ground it lies on, where a slope comes up
      // between its corners.)
      depthBias: 0.3,
    );
  }

  /// A frame of strips round cell rectangles ([cells]: x, z, w, d) at
  /// height [y].
  static Node _frame(
    List<(int, int, int, int)> cells,
    RoomDesign d,
    double y,
    int colour,
    double e,
  ) {
    final b = MeshBuilder();
    for (final (x, z, w, dd) in cells) {
      final (x0, z0) = d.cellCentre(x - 0.5, z - 0.5);
      final ww = w * RoomDesign.cell, ddm = dd * RoomDesign.cell;
      for (final (ox, oz, sx, sz) in [
        (0.0, 0.0, ww, e),
        (0.0, ddm - e, ww, e),
        (0.0, e, e, ddm - 2 * e),
        (ww - e, e, e, ddm - 2 * e),
      ]) {
        b.grid([x0 + ox, 0, z0 + oz + sz], [sx, 0, 0], [0, 0, -sz], 1, 1);
      }
    }
    return Node(
      name: 'frame',
      mesh: b.build(),
      position: Vector3(0, y + 0.015, 0),
      material: Surface(color: colour, lit: false, fogged: false),
      layer: 1,
    );
  }

  /// A frame round thing [id]: an object's footprint where it stands, a
  /// door's cells.
  static Node _thingFrame(RoomDesign d, String id, int colour, double e) {
    final o = d.object(id);
    if (o != null) {
      final t = roomObjectType(o.type);
      final (w, dd) = t?.footprint(o.turn) ?? (1, 1);
      return _frame([(o.x, o.z, w, dd)], d, standHeight(d, o), colour, e);
    }
    final w = d.opening(id);
    return _frame(
      [
        if (w != null)
          for (final (x, z) in openingCells(d, w)) (x, z, 1, 1),
      ],
      d,
      w == null ? 0 : d.floorOf(w),
      colour,
      e,
    );
  }

  /// How far out a platform that turns sweeps: a ring round its axis.
  static List<PlatformPoint> _swept(RoomPlatform p, PlatformMotion m) {
    final (w, _, d) = p.size;
    final (ax, _, az) = m.about;
    final far =
        math.sqrt(ax * ax + az * az) +
        (p.round ? w / 2 : math.sqrt(w * w + d * d) / 2);
    return [
      for (var i = 0; i <= 32; i++)
        (
          ax + far * math.cos(i / 16 * math.pi),
          0,
          az - far * math.sin(i / 16 * math.pi),
        ),
    ];
  }

  /// Thin beams from each of [points] to the next, under [root].
  static void _beams(
    Node root,
    List<Vector3> points,
    int colour,
    double thick,
  ) {
    final surface = Surface(color: colour, lit: false, fogged: false);
    for (var i = 0; i + 1 < points.length; i++) {
      final p = points[i], q = points[i + 1];
      final dir = q - p;
      final len = dir.length;
      if (len < 1e-4) continue;
      root.add(
        Node(
          name: 'beam',
          mesh: boxMesh(thick, thick, len + 0.01, split: 1),
          material: surface,
          position: (p + q) * 0.5,
          rotation: Quaternion.fromTwoVectors(
            Vector3(0, 0, 1),
            dir.normalized(),
          ),
          layer: 1,
        ),
      );
    }
  }

  /// An arc of thin beams from [a] up and over to [b], a block at its
  /// end.
  static Node _arc(Vector3 a, Vector3 b, int colour, double thick) {
    final root = Node(name: 'link');
    final surface = Surface(color: colour, lit: false, fogged: false);
    final rise = 0.25 + 0.12 * (b - a).length;
    Vector3 at(double t) =>
        a + (b - a) * t + Vector3(0, rise * 4 * t * (1 - t), 0);
    const n = 12;
    _beams(root, [for (var i = 0; i <= n; i++) at(i / n)], colour, thick);
    root.add(
      Node(
        name: 'tip',
        mesh: boxMesh(thick * 2.6, thick * 2.6, thick * 2.6, split: 1),
        material: surface,
        position: b.clone(),
        rotation: Quaternion.axisAngle(Vector3(0, 1, 0), math.pi / 4),
        layer: 1,
      ),
    );
    return root;
  }

  void _tick(Duration now) {
    if (skipFrame(now, _last)) return;
    final dt = _last == Duration.zero
        ? 1 / 60
        : math.min(0.1, (now - _last).inMicroseconds / 1e6);
    _last = now;
    _time += dt;
    // (Running rides turn: carousels, planes, wheels.)
    _view?.animateRides(_time);
    _big?.animateRides(_time);
    if (widget.platforms) {
      _view?.animatePlatforms(_time, riders: true);
      _big?.animatePlatforms(_time, riders: true);
    }
    if (_built case final b? when _preview.look != null) {
      _preview.update(_time, cameraTurn: _cameraTurn(b));
    }
    if (shown != null) {
      _lookAtCursor();
      widget.cam.update(dt);
    }
    _repaint.value++;
  }

  void _paint(ui.Canvas canvas, ui.Size size, {double pixelRatio = 1}) {
    final camera = _ready(), options = _options;
    // (The sky round the camera, inside how far the view draws.)
    _view?.skyAt(camera.position, options.drawDistance);
    _big?.ready(camera.position, options.drawDistance);
    _renderer.paint(
      canvas,
      size,
      _scene,
      camera,
      options,
      pixelRatio: pixelRatio,
    );
  }

  /// The look's options, seeing as far as the room's fog (a big hall or
  /// park stands farther away than the PS1 look's draw distance).
  RenderOptions get _options {
    final o = GraphicsSafety.stage(widget.look);
    return o.drawDistance >= _scene.fogFar
        ? o
        : o.copyWith(drawDistance: _scene.fogFar);
  }

  /// The camera, with the room cut away toward it.
  Camera _ready() {
    final cam = widget.cam.camera;
    if (widget.cam.inside) {
      _view?.cutawayAt(cam.position);
    } else {
      _view?.cutaway(cam.forward);
    }
    return cam;
  }

  /// The current frame as a picture ([size] in pixels): the room alone,
  /// none of the editor's marks (the cursor, the links, the battle's and
  /// the marked spots' rings, the box round a building).
  Future<ui.Image> snapshot(ui.Size size) async {
    final lines = Backdrop.linesFor(widget.look);
    await BackdropCache.instance.ensure(widget.backdrop, size, lines);
    final marks = [_cursor, _logic, _battle, _marks, _buildingBox];
    for (final n in marks) {
      n?.visible = false;
    }
    try {
      final was = widget.cam.aspect;
      widget.cam.aspect = size.width / size.height;
      final cam = _ready();
      widget.cam.aspect = was;
      _big?.ready(cam.position, _options.drawDistance);
      final img = await snapshotOver(
        _renderer,
        size,
        (canvas) => paintBackdrop(
          canvas,
          size,
          widget.backdrop,
          t: _time,
          lines: lines,
        ),
        _scene,
        cam,
        _options,
      );
      _renderer.clearCache();
      return await gradedImage(img, _preview.grade);
    } finally {
      for (final n in marks) {
        n?.visible = true;
      }
    }
  }

  double _pixelRatio = 1;
  Offset? _down;

  /// The ground under the screen point [at] (room space; null: the sky):
  /// on a terrain, found by stepping to the ground's height there and
  /// looking again.
  Vector3? groundAt(Offset at) {
    final size = context.size;
    if (size == null || size.isEmpty) return null;
    final d = widget.controller.design;
    final cam = widget.cam.camera;
    Vector3? hit(double y) =>
        groundPoint(cam, size.width, size.height, at.dx, at.dy, floorY: y);
    var p = hit(0);
    if (d.terrain == null || p == null) return p;
    var y = groundHeight(d, p.x, p.z);
    for (var i = 0; i < 12; i++) {
      final q = hit(y);
      if (q == null) return p;
      p = q;
      final next = groundHeight(d, p.x, p.z);
      if ((next - y).abs() < 0.01) break;
      y = (y + next) / 2;
    }
    return p;
  }

  // (A brush stroke under way: where the last dab went, and when.)
  bool _stroking = false;
  Vector3? _lastDab;
  final _dabClock = Stopwatch()..start();

  void _dab(Offset at, {required bool first}) {
    final on = widget.onStroke;
    final p = groundAt(at);
    if (on == null || p == null) return;
    final d = widget.controller.design;
    if (p.x.abs() > d.widthM / 2 || p.z.abs() > d.depthM / 2) return;
    // (Along a drag: a dab every quarter of the brush, or a tenth of a
    // second where it holds still.)
    final last = _lastDab;
    final gap = widget.controller.brushSize / 4;
    if (!first &&
        last != null &&
        (p - last).length < gap &&
        _dabClock.elapsedMilliseconds < 100) {
      return;
    }
    _lastDab = p;
    _dabClock.reset();
    on(p.x, p.z, first);
  }

  /// A click that did not drag: the floor cell under it, to [onTapCell].
  void _tap(Offset at) {
    final on = widget.onTapCell;
    final size = context.size;
    if (on == null || size == null || size.isEmpty) return;
    final d = widget.controller.design;
    final p = groundAt(at);
    if (p == null) return;
    final x = ((p.x + d.widthM / 2) / RoomDesign.cell).floor();
    final z = ((p.z + d.depthM / 2) / RoomDesign.cell).floor();
    on(x.clamp(0, d.width - 1), z.clamp(0, d.depth - 1));
  }

  @override
  Widget build(BuildContext context) {
    _pixelRatio = MediaQuery.maybeDevicePixelRatioOf(context) ?? 1;
    _syncCursor();
    _syncLogic();
    _syncPlatforms();
    _syncBattle();
    _syncMarks();
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (e) {
        _down = e.localPosition;
        if (widget.sculpting &&
            widget.onStroke != null &&
            e.buttons & kSecondaryMouseButton == 0) {
          _stroking = true;
          _lastDab = null;
          _dab(e.localPosition, first: true);
        }
      },
      onPointerUp: (e) {
        final at = _down;
        _down = null;
        if (_stroking) {
          _stroking = false;
          widget.onStrokeEnd?.call();
          return;
        }
        if (at != null && (e.localPosition - at).distance < 6) {
          _tap(e.localPosition);
        }
      },
      onPointerCancel: (_) {
        if (_stroking) {
          _stroking = false;
          widget.onStrokeEnd?.call();
        }
      },
      onPointerMove: (e) => _stroking
          ? _dab(e.localPosition, first: false)
          : widget.cam.drag(e.delta.dx, e.delta.dy),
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
                CustomPaint(painter: _RoomPainter(this, _repaint)),
              ],
            ),
          ),
          TriangleReadout(triangles),
          if (shown == null)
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

class _RoomPainter extends CustomPainter {
  _RoomPainter(this.stage, Listenable repaint) : super(repaint: repaint);
  final RoomStageState stage;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    stage.widget.cam.aspect = size.width / size.height;
    stage._paint(canvas, size, pixelRatio: stage._pixelRatio);
  }

  @override
  bool shouldRepaint(_RoomPainter old) => true;
}

/// A picture of an object of the catalogue (the Objects grid).
///
/// In [colourway] (null: its own look): the Place page's Colour grid.
class ObjectPicture extends StatelessWidget {
  const ObjectPicture(
    this.type, {
    super.key,
    this.colourway,
    this.look = 0,
    this.realistic = false,
  });
  final RoomObjectType type;
  final String? colourway;

  /// Which of its looks ([lookFlags]).
  final int look;

  /// In the realistic look ([RoomStyle]), as the room in hand is.
  final bool realistic;

  @override
  Widget build(BuildContext context) => TilePicture(
    'object:${type.id}:${colourway ?? ''}:$look'
    '${realistic ? ':realistic' : ''}',
    _shot,
  );

  (Scene, Camera) _shot() {
    final t = type;
    final node = objectNode(
      t,
      colourway: colourway,
      state: look == 0 ? null : {'on': true, ...lookFlags(look)},
      realistic: realistic,
    );
    // (A road sign: close on its plate, from the front.)
    if (t.tags.sign?.signs[look] case final sign?) {
      final w = sign['width']! as double, h = sign['height']! as double;
      final cam = Camera(yaw: 0.12, pitch: 0, fov: 30, near: 0.02);
      cam.position =
          Vector3(0, t.height - h / 2, 0) -
          cam.forward *
              (math.max(w, h) * 1.2 / 2 / math.tan(15 * math.pi / 180));
      return (roomScene()..root.add(node), cam);
    }
    // (Framed on what it is: a wall thing hangs high, a ceiling one below
    // y = 0.)
    final b = visibleBounds(node) ?? [0, 0, 0, 1, t.height, 1];
    final span =
        math.max(
          math.max(b[3] - b[0], b[5] - b[2]),
          math.max(b[4] - b[1], 0.1),
        ) *
        1.15;
    final cam = Camera(yaw: 0.6, pitch: -0.45, fov: 30, near: 0.02);
    cam.position =
        Vector3((b[0] + b[3]) / 2, (b[1] + b[4]) / 2, (b[2] + b[5]) / 2) -
        cam.forward * (span / 2 / math.tan(15 * math.pi / 180));
    return (roomScene()..root.add(node), cam);
  }
}

/// A grid tile's 3D picture: [shot] (built when the picture is wanted)
/// drawn off screen in the clean look ([Renderer.renderImage]) once per
/// [id] and size, then kept for the grids.
class TilePicture extends StatefulWidget {
  const TilePicture(this.id, this.shot, {super.key});
  final String id;
  final (Scene, Camera) Function() shot;

  @override
  State<TilePicture> createState() => _TilePictureState();
}

class _TilePictureState extends State<TilePicture> {
  static final _renderer = GpuRenderer();
  static final _done = <String, ui.Image>{};
  static final _making = <String, Future<ui.Image>>{};

  /// Pictures kept (the oldest go first; not disposed: one may still be
  /// on screen).
  static const keep = 240;

  String? _want;
  ui.Image? _image;

  static Future<ui.Image> _make(
    String key,
    (Scene, Camera) Function() shot,
    int w,
    int h,
  ) => _making[key] ??= () async {
    try {
      // (Built after the frame that asked for it.)
      await Future<void>.delayed(Duration.zero);
      final (scene, cam) = shot();
      final img = await _renderer.renderImage(
        scene,
        cam,
        RenderOptions.clean,
        width: w,
        height: h,
      );
      _renderer.clearCache();
      _done[key] = img;
      while (_done.length > keep) {
        _done.remove(_done.keys.first);
      }
      return img;
    } finally {
      _making.remove(key);
    }
  }();

  void _ask(String key, int w, int h) {
    if (key == _want) return;
    _want = key;
    final have = _done.remove(key);
    if (have != null) {
      _done[key] = have;
      _image = have;
      return;
    }
    _make(key, widget.shot, w, h).then((img) {
      if (mounted && _want == key) setState(() => _image = img);
    }, onError: (Object _) {});
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final size = box.biggest;
      final ok = size.isFinite && !size.isEmpty;
      final w = ok ? size.width : 96.0, h = ok ? size.height : 96.0;
      final dpr = MediaQuery.devicePixelRatioOf(context);
      final pw = math.max(1, (w * dpr).round()),
          ph = math.max(1, (h * dpr).round());
      _ask('${widget.id}@${pw}x$ph', pw, ph);
      final img = _image;
      return SizedBox(
        width: w,
        height: h,
        child: img == null
            ? null
            : RawImage(image: img, width: w, height: h, fit: BoxFit.fill),
      );
    },
  );
}

/// A finish's texture, tiled 2×2 (the Room page's grids).
class FinishPicture extends StatelessWidget {
  const FinishPicture(this.finish, {super.key});
  final RoomFinish finish;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _FinishPainter(finish), size: Size.infinite);
}

class _FinishPainter extends CustomPainter {
  _FinishPainter(this.finish);
  final RoomFinish finish;
  static final _pixels = <String, Uint32List>{};

  @override
  void paint(Canvas canvas, Size size) {
    final px = _pixels.putIfAbsent(finish.id, finish.pixels);
    final n = finish.size;
    final s = math.min(size.width, size.height) / (n * 2);
    final ox = (size.width - s * n * 2) / 2, oy = (size.height - s * n * 2) / 2;
    final paint = Paint();
    for (var y = 0; y < n * 2; y++) {
      for (var x = 0; x < n * 2; x++) {
        paint.color = Color(px[(y % n) * n + (x % n)]);
        canvas.drawRect(
          Rect.fromLTWH(ox + x * s, oy + y * s, s + 0.5, s + 0.5),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_FinishPainter old) => old.finish != finish;
}

/// A window's glass ([pattern] in [tint]), in a window of [shape].
class GlassPicture extends StatelessWidget {
  const GlassPicture(this.pattern, this.tint, this.shape, {super.key});
  final String pattern, tint;
  final TallShape shape;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _GlassPainter(
      windowGlassId(
        pattern,
        tint,
        shape,
        1.5,
        shape == TallShape.round ? 1.5 : 2.2,
      ),
    ),
    size: Size.infinite,
  );
}

class _GlassPainter extends CustomPainter {
  _GlassPainter(this.id);
  final String id;

  @override
  void paint(Canvas canvas, Size size) {
    final t = windowGlassTexture(id)!, px = t.pixels;
    final s = math.min(size.width / t.w, size.height / t.h);
    final ox = (size.width - s * t.w) / 2, oy = (size.height - s * t.h) / 2;
    final paint = Paint();
    for (var y = 0; y < t.h; y++) {
      for (var x = 0; x < t.w; x++) {
        paint.color = Color(px[y * t.w + x]);
        canvas.drawRect(
          Rect.fromLTWH(ox + x * s, oy + y * s, s + 0.5, s + 0.5),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_GlassPainter old) => old.id != id;
}

/// A picture of a door or window style ([style]: a style id, or
/// 'plain:door' / 'plain:window'), in a piece of wall.
class OpeningPicture extends StatelessWidget {
  const OpeningPicture(this.style, {super.key});
  final String style;

  @override
  Widget build(BuildContext context) => TilePicture('opening:$style', _shot);

  (Scene, Camera) _shot() {
    final node = style.startsWith('plain:')
        ? openingPreviewNode(
            null,
            kind: style == 'plain:window'
                ? OpeningKind.window
                : OpeningKind.door,
          )
        : openingPreviewNode(style);
    final b = visibleBounds(node) ?? [0, 0, 0, 1, 2, 1];
    final span = math.max(b[3] - b[0], b[4] - b[1]) * 0.8;
    final cam = Camera(yaw: 0.35, pitch: -0.12, fov: 30, near: 0.02);
    cam.position =
        Vector3((b[0] + b[3]) / 2, (b[1] + b[4]) / 2, (b[2] + b[5]) / 2) -
        cam.forward * (span / 2 / math.tan(15 * math.pi / 180));
    return (roomScene()..root.add(node), cam);
  }
}
