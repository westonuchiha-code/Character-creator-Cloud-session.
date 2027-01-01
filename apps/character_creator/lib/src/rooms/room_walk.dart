import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:lighting_kit/lighting_kit.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pad_input/pad_input.dart' show PadButton;
import 'package:car_kit/car_kit.dart' show RoomCars, attachRoomCars;
import 'package:room_kit/room_kit.dart';

import '../backdrops/backdrop.dart';
import '../frame_cap.dart';
import '../glb_moves.dart' show facetRig, floorSpeed;
import '../graphics_safety.dart';
import '../moves/moves.dart' show buildClip, moveById, restPose;
import '../moves/rig.dart';
import '../stage.dart' show StageBackdrop;
import '../theme.dart';
import 'big_area_view.dart';
import 'room_stage.dart' show roomScene;

/// What the walker is doing.
enum WalkPose { standing, approaching, sittingDown, seated, standingUp }

/// Walk mode: a character from the Character Creator in the room, walked
/// round with the left stick (the run when it is pushed all the way),
/// kept on the floor plan, off the walls and furniture, up stairs and
/// ramps onto decks; a third-person camera behind them (the right stick
/// turns and tilts it; the walls it stands behind cut away); the thing in
/// reach and what A does to it (doors, drawers, lamps, TVs, switches and
/// their links, notes, seats, rides; X starts or stops a ride). Seated on
/// a running ride they go round with its seat. The room is a copy: only
/// the things' states change ([design]); the editor takes them back at
/// the end.
///
/// The character draws in the room's sort group ([joinRoomSort]): where
/// it and the room overlap on screen the nearer is drawn over the
/// farther, from any side.
class RoomWalk {
  RoomWalk(RoomDesign room, this.who) : design = room, map = WalkMap(room);

  /// Who walks (read only: nothing of theirs is saved or changed).
  final CharacterDesign who;

  /// The room as walked: the editor's, with the states changed here.
  RoomDesign design;
  WalkMap map;

  final scene = roomScene();
  final renderer = GpuRenderer();
  RoomView? _view;

  /// A big area's tiles round the walker, in place of [_view].
  BigAreaView? _big;
  List<PointLight> _bigLights = const [];
  RoomCars? _cars;
  RoomDesign? _built;
  bool _building = false;
  FacetCharacter? char;
  final _anim = Animator({});

  /// The lighting look the room names, on the scene (lighting_kit): the
  /// walker takes its light and has its shadow, and the look's own
  /// lights go with them.
  late final _preview = LookPreview(scene);
  ui.Image? _blots;
  double _lookX = 0, _lookZ = 0, _lookFacing = 0;

  /// The look on show (null: none), and its picture grade.
  LightingLook? get lightingLook => _preview.look;
  LookGrade? get grade => _preview.grade;

  LightingLook? get _lightLook => switch (design.lighting) {
    null => null,
    final id => lightingLookById(id),
  };

  double get _cameraTurn =>
      turnOf(camera(1.2).position, Vector3(x, _shownY + height * 0.5, z));

  /// Puts the room's look on the scene round where the walker stands
  /// (none: the room's own light).
  void _lookOn() {
    final lamps = _big != null ? _bigLights : _view?.lights, look = _lightLook;
    if (lamps == null || look == null) {
      _preview.clear();
      return;
    }
    final c = char;
    _lookX = x;
    _lookZ = z;
    _lookFacing = facing;
    _preview.show(
      look,
      subject: LightSubject.standing(
        Vector3(x, _shownY, z),
        width: 0.6,
        height: height,
        depth: 0.4,
      ),
      cameraTurn: _cameraTurn,
      time: time,
      lamps: lamps,
      ground: scene.root,
      groundY: _shownY,
      under: c == null || _blots == null
          ? null
          : ShadowUnder(
              c.root,
              width: 0.6,
              height: height,
              depth: 0.4,
              // (Facing counts the other way round.)
              turn: -facing * 180 / math.pi,
            ),
      blots: _blots,
    );
  }

  bool _disposed = false;

  /// Whether they went through to another of a building's rooms: the one
  /// they are in ([design]) is not the one the walk began in.
  bool wentOn = false;

  /// Ready to walk: the room and the character are built.
  bool get ready => (_view ?? _big?.base) != null && char != null;

  /// Where they stand (room space, metres), the height they stand at
  /// (the floor, a deck, a stair) and the way they face (radians about
  /// +y, 0 is +z).
  double x = 0, z = 0, y = 0, facing = 0;
  double _shownY = 0;

  /// Their speeds walking and running (from the clips' feet: no sliding).
  double walkSpeed = 1.3, runSpeed = 3.2;

  /// Where the hips end up sitting, from the feet's spot (the sit move's
  /// end; room metres, facing +z).
  Vector3 _sitHips = Vector3(0, 0.55, -0.25);

  double get _size => (char?.hipsY ?? 0.9) / FacetCharacter.liftRef;

  /// The camera: turned ([camYaw]), tilted, how far back.
  double camYaw = math.pi, camPitch = -0.32, camDist = 3.4;
  double _camIdle = 0;

  /// Seconds walked (the rides turn by it).
  double time = 0;

  WalkPose pose = WalkPose.standing;

  /// The seat sat on (object id, seat index).
  (String, int)? seat;
  double _poseT = 0;
  double _fromX = 0, _fromZ = 0, _fromY = 0, _fromFacing = 0;
  (double, double, double)? _standTo;

  /// A line to show (a note's words, "It is locked."), for a few seconds.
  String? say;
  double _sayLeft = 0;

  /// The thing in reach (null: none) and what A and X do now.
  String? focus;
  List<WalkAction> actions = const [];

  /// Doors and lids swinging, lamps switching: (thing, from, to, done).
  final _swings = <(String, bool, double, double)>[];
  double _swingT = 0;

  /// Builds the room and puts [model] in it, at the room's start.
  Future<void> load(FacetModel model) async {
    await _rebuild();
    if (_disposed) return;
    // (Under a look the walker takes the scene's light.)
    final c = await GraphicsSafety.gpuWork(
      () => instantiateFacet(model, lit: _lightLook != null),
    );
    final blots = _lightLook == null ? null : await shadowImage();
    // (Left while they were being built: let go of.)
    if (_disposed) {
      c.dispose();
      if (blots != null) releaseImage(blots);
      return;
    }
    _blots = blots;
    joinRoomSort(c.root);
    scene.root.add(c.root);
    char = c;
    _lookOn();
    final rig = Character(
      'human',
      c.root,
      c.joints,
      c.rest,
      c.hipsY,
      liftRef: FacetCharacter.liftRef,
    );
    for (final id in const [
      'idle',
      'walk',
      'run',
      'sitChair',
      'standFromChair',
    ]) {
      final m = moveById(id);
      if (m != null) _anim.clips[id] = buildClip(m, rig);
    }
    _measure(model);
    final (sx, sz, sy) = map.start();
    x = sx;
    z = sz;
    y = sy;
    _shownY = sy;
    // (Facing into the room from the door: toward its middle.)
    facing = math.atan2(-sx, -sz);
    if (sx.abs() + sz.abs() < 0.01) facing = math.pi;
    camYaw = facing + math.pi;
    _anim.play('idle', fade: 0);
    _place();
    _look();
  }

  /// The walk's and the run's speed, and where the hips sit, measured on
  /// [model]'s skeleton.
  void _measure(FacetModel model) {
    final rig = facetRig(model);
    double speed(String id) {
      final m = moveById(id);
      if (m == null) return 0;
      final clip = buildClip(m, rig);
      final times = <double>[];
      final feet = <String, List<Vector3>>{};
      for (var k = 0; k <= 30 * m.duration; k++) {
        final t = math.min(k / 30, m.duration - 1e-6);
        times.add(t);
        restPose(rig);
        clip.apply(t);
        rig.root.visit(Matrix4.identity(), (n, w) {
          if (n.name == 'footL' || n.name == 'footR') {
            (feet[n.name] ??= []).add(w.getTranslation());
          }
        });
      }
      return floorSpeed(feet, times).abs();
    }

    final w = speed('walk'), r = speed('run');
    if (w > 0.2) walkSpeed = w;
    if (r > 0.5) runSpeed = r;
    final sit = moveById('sitChair');
    if (sit != null) {
      restPose(rig);
      buildClip(sit, rig).apply(sit.duration);
      rig.root.visit(Matrix4.identity(), (n, w) {
        if (n.name == 'hips') _sitHips = w.getTranslation();
      });
      restPose(rig);
    }
  }

  /// The room as [design] is (again, after a change it cannot show by
  /// itself), the character kept in it.
  Future<void> _rebuild() async {
    if (_building) return;
    _building = true;
    try {
      while (!_disposed && _built != design) {
        final d = design;
        if (shownByTiles(d)) {
          await _rebuildBig(d);
          continue;
        }
        final v = await GraphicsSafety.gpuWork(
          // (Without the battle set-up: its far backdrop stands past the
          // walk's fog.)
          () => instantiateRoom(buildRoomModel(d.copyWith(battle: () => null))),
        );
        if (_disposed) {
          v.dispose();
          return;
        }
        // (The cars standing in it as scenery, on their nodes.)
        final cars = await GraphicsSafety.gpuWork(() => attachRoomCars(v, d));
        if (_disposed) {
          cars.dispose();
          v.dispose();
          return;
        }
        final old = _view;
        // (The look comes off before the room's own light is set and
        // goes back on over it.)
        _preview.clear();
        if (old != null) scene.root.children.remove(old.root);
        _dropBig();
        scene.root.children.insert(0, v.root);
        v.light(scene, previous: old?.lights ?? const []);
        _view = v;
        _built = d;
        old?.dispose();
        _cars?.dispose();
        _cars = cars;
        _airOn(d);
      }
    } finally {
      _building = false;
    }
  }

  /// The air round [d] once it is on the scene, and its look.
  void _showPlatforms() {
    _view?.showPlatforms(map.platforms);
    _big?.showPlatforms(map.platforms);
  }

  void _airOn(RoomDesign d) {
    final (near, far) = roomWalkFogRange(d);
    scene
      ..fogNear = near
      ..fogFar = far;
    if (d.hasSky) {
      roomSkyOn(scene, d);
    } else {
      final (ambient, sun) = outdoorLight(d);
      scene
        ..sky = 0x00000000
        ..ambient = ambient
        ..sunColor = sun
        ..skyHorizon = null
        ..skyGlow = null;
    }
    _lookOn();
    renderer.clearCache();
    _swings.clear();
  }

  /// Shows the big area [d] by its tiles round the walker, those near
  /// them built.
  Future<void> _rebuildBig(RoomDesign d) async {
    if (_big == null) {
      final (x0, z0, _) = map.start();
      final fog = roomWalkFogRange(d).$2;
      final big = _big = BigAreaView(
        onChanged: _bigChanged,
        close: math.min(fog + 5, 65),
        farToo: fog > 100,
      )..onFar = renderer.clearCache;
      big.lookAt(char == null ? x0 : x, char == null ? z0 : z);
    }
    // (Without the battle set-up, as a room's.)
    final big = _big!..show(d.copyWith(battle: () => null));
    await big.settled;
    if (_disposed) return;
    if (!scene.root.children.contains(big.root)) {
      // (Out of a room of one of its buildings.)
      if (_view case final old?) {
        _preview.clear();
        scene.root.children.remove(old.root);
        scene.lights.removeWhere(old.lights.contains);
        old.dispose();
        _cars?.dispose();
        _view = null;
        _cars = null;
      }
      scene.root.children.insert(0, big.root);
    }
    _built = d;
    _bigChanged();
    _airOn(d);
  }

  /// Other tiles of the big area came or went: their lights.
  void _bigChanged() {
    final big = _big;
    if (_disposed || big == null || _built == null) return;
    _preview.clear();
    scene.lights.removeWhere(_bigLights.contains);
    _bigLights = big.lights;
    scene.lights.addAll(_bigLights);
    _lookOn();
    renderer.clearCache();
  }

  void _dropBig() {
    final big = _big;
    if (big == null) return;
    scene.root.children.remove(big.root);
    scene.lights.removeWhere(_bigLights.contains);
    _bigLights = const [];
    _big = null;
    big.dispose();
  }

  bool _setLight(String id, bool on) =>
      _big?.setLight(id, on) ?? _view!.setLight(id, on);

  // ------------------------------------------------------------ each frame

  /// One frame: [dt] seconds; the walk stick ([mx] right, [my] away from
  /// the camera, -1..1); [run] held; the camera turned and tilted at
  /// [turn] and [tilt] (radians a second).
  void step(
    double dt, {
    double mx = 0,
    double my = 0,
    bool run = false,
    double turn = 0,
    double tilt = 0,
  }) {
    time += dt;
    if (_sayLeft > 0) {
      _sayLeft -= dt;
      if (_sayLeft <= 0) say = null;
    }
    _view?.animateRides(time);
    _big
      ?..animateRides(time)
      ..lookAt(x, z);
    _swing(dt);
    final c = char;
    if (c == null) return;
    _underfoot(dt);
    // The camera: turned by hand, else it swings in behind a walker.
    camYaw += turn * dt;
    camPitch = (camPitch + tilt * dt).clamp(-1.1, 0.25);
    _camIdle = turn != 0 || tilt != 0 ? 0 : _camIdle + dt;
    final push = math.min(1.0, math.sqrt(mx * mx + my * my));
    if (pose == WalkPose.standing && push > 0.12 && _drop == null) {
      // (Up on the stick is away from the camera.)
      final fx = -math.sin(camYaw), fz = -math.cos(camYaw);
      final rx = math.cos(camYaw), rz = -math.sin(camYaw);
      final dx = fx * my + rx * mx, dz = fz * my + rz * mx;
      final want = math.atan2(dx, dz);
      facing = _turnToward(facing, want, 12 * dt);
      final fast = run || push > 0.92;
      final speed =
          (fast ? runSpeed : walkSpeed) * (fast ? 1 : push.clamp(0.45, 1));
      final l = math.sqrt(dx * dx + dz * dz);
      final (nx, nz, ny) = map.move(
        x,
        z,
        y,
        dx / l * speed * dt,
        dz / l * speed * dt,
      );
      x = nx;
      z = nz;
      y = ny;
      final clip = fast ? 'run' : 'walk';
      if (_anim.playing != clip) _anim.play(clip, fade: 0.18);
      final base = fast ? runSpeed : walkSpeed;
      _anim.update(dt * speed / base);
      if (_camIdle > 0.8) {
        // (Behind them, gently: only what is ahead swings it.)
        final behind = facing + math.pi;
        camYaw = _turnToward(camYaw, behind, 1.1 * dt * push);
      }
    } else if (pose == WalkPose.standing) {
      if (_anim.playing != 'idle') _anim.play('idle', fade: 0.25);
      _anim.update(dt);
    } else {
      _sitting(dt);
      _rideCamera(dt);
    }
    _shownY += (y - _shownY) * (1 - math.exp(-dt * 14));
    if (pose != WalkPose.standing || _drop != null) _shownY = y;
    if (_hop > 0) _shownY = y + _hop;
    _place();
    c.animate(time);
    final f = c.faceAt(time);
    if (f != c.face) c.setFace(f);
    _look();
  }

  /// Falling off a platform that went from under them: how fast, and how
  /// long so far (null: not falling). And how far up a spring has them
  /// over it, and how fast they rise.
  double? _drop;
  double _dropT = 0, _hop = 0, _hopV = 0;

  /// The last place they stood on the room's own floor.
  (double, double, double)? _firm;

  static const _gravity = 9.8;

  /// The platforms moved on, and the walker with the one they stand on:
  /// thrown up by a spring, dropped by one that goes from under them (and
  /// then back where they last stood on the floor).
  void _underfoot(double dt) {
    if (map.platforms.isEmpty) return;
    final fall = _drop;
    if (fall != null) {
      map.unridden(dt);
      _showPlatforms();
      _dropT += dt;
      _drop = fall + _gravity * dt;
      y -= _drop! * dt;
      final pit = map.pitUnder(x, z);
      if (_dropT > 1.2 || (pit != null && y < -pit)) {
        final (bx, bz, by) = _firm ?? map.start();
        x = bx;
        z = bz;
        y = by;
        _drop = null;
        _anim.play('idle', fade: 0);
      }
      return;
    }
    // (Seated, or in the air over a spring: nobody is on it.)
    if (pose != WalkPose.standing || _hop > 0) {
      map.unridden(dt);
      _showPlatforms();
      if (_hop == 0) return;
      _hopV -= _gravity * dt;
      _hop = math.max(0, _hop + _hopV * dt);
      return;
    }
    final c = map.carried(dt, x, z, y);
    _showPlatforms();
    x = c.x;
    z = c.z;
    // (Its own height at once: feet do not lag behind it.)
    _shownY += c.y - y;
    y = c.y;
    facing += c.turned;
    camYaw += c.turned;
    if (c.launch > 0) {
      _hopV = math.sqrt(2 * _gravity * c.launch);
      _hop = 1e-3;
    } else if (c.fell) {
      _drop = 0;
      _dropT = 0;
    } else if (map.firm(x, z, y)) {
      _firm = (x, z, y);
    }
  }

  static double _turnToward(double a, double b, double most) {
    var d = b - a;
    while (d > math.pi) {
      d -= 2 * math.pi;
    }
    while (d < -math.pi) {
      d += 2 * math.pi;
    }
    return a + d.clamp(-most, most);
  }

  void _place() {
    final c = char;
    if (c == null) return;
    c.root
      ..position = Vector3(x, _shownY, z)
      ..rotation = Quaternion.axisAngle(Vector3(0, 1, 0), facing);
  }

  /// What is in reach and what can be done to it.
  void _look() {
    if (pose == WalkPose.seated) {
      final (id, _) = seat!;
      actions = [
        WalkAction(id, 'stand', 'Stand up'),
        ...walkActions(design, id).where((a) => a.verb == 'run'),
      ];
      focus = id;
      return;
    }
    if (pose != WalkPose.standing) {
      actions = const [];
      return;
    }
    focus = thingInReach(design, x, z, y, facing);
    actions = focus == null ? const [] : walkActions(design, focus!);
    // A building's room: a linked door leads on (A goes through), and
    // the top of the stairs up to the next floor.
    final trip = focus == null ? null : buildingTrip(design, focus!);
    if (trip != null) {
      actions = [WalkAction(focus!, 'go', trip.label), ...actions];
    } else if (focus == null) {
      final deck = deckUnder(design, x, z, y);
      final up = deck == null ? null : buildingTrip(design, deck);
      if (up != null) {
        focus = deck;
        actions = [WalkAction(deck!, 'go', up.label)];
      }
    }
  }

  /// Goes through thing [thing] to the building room it leads to: that
  /// room is built and they stand where they come in.
  Future<void> _go(String thing) async {
    final trip = buildingTrip(design, thing);
    if (trip == null) return;
    design = trip.to.design;
    wentOn = true;
    map = WalkMap(design);
    _firm = null;
    _drop = null;
    _hop = 0;
    final (ax, az, ay, af) = arrivalSpot(map, trip.arrive);
    x = ax;
    z = az;
    y = ay;
    _shownY = ay;
    facing = af;
    camYaw = af + math.pi;
    say = design.name;
    _sayLeft = 2.5;
    _swings.clear();
    _place();
    await _rebuild();
    _look();
  }

  // ------------------------------------------------------------ doing

  /// Does what A ([which] 0) or X (1) does now.
  void act(int which) {
    if (which >= actions.length) return;
    final a = actions[which];
    switch (a.verb) {
      case 'stand':
        standUp();
      case 'go':
        _go(a.id);
      case 'sit' || 'ride':
        final i = nearestSeat(design, a.id, x, z, time);
        if (i >= 0) sitOn(a.id, i);
      default:
        final u = useThing(design, a.id, verb: a.verb);
        _apply(u);
        if (u.say != null) {
          say = u.say;
          _sayLeft = 3.5;
        }
    }
    _look();
  }

  /// The room after a use: what the room on show can do by itself (a
  /// door swinging, a lid or drawer, a lamp switching) it does; anything
  /// else is built again.
  void _apply(WalkUse u) {
    final before = design;
    design = u.design;
    if (map.platforms.isNotEmpty) map = WalkMap(design, from: map);
    final v = _view ?? _big?.base;
    final relook = u.changed.isNotEmpty && _preview.look != null;
    if (relook) _preview.clear();
    var rebuild = v == null;
    for (final id in u.changed) {
      final was = valueOf(before, id), now = valueOf(design, id);
      final w = design.opening(id);
      final o = design.object(id);
      final t = o == null ? null : roomObjectType(o.type);
      if (v == null) break;
      if (w != null && w.hinged) {
        _swings.add((id, true, was == 'open' ? 1 : 0, now == 'open' ? 1 : 0));
      } else if (t != null &&
          t.tags.container != null &&
          t.tags.light == null &&
          t.tags.ride == null) {
        _swings.add((
          id,
          false,
          PlacedObject.opens(was) ? 1 : 0,
          PlacedObject.opens(now) ? 1 : 0,
        ));
      } else if (t != null &&
          t.tags.light != null &&
          t.tags.ride == null &&
          t.tags.container == null &&
          (now == 'on' || now == 'off') &&
          _setLight(id, now == 'on')) {
        // (Switched in place: its glow, and its parts of other states
        // hidden, a broken cabinet's cracked screen.)
        _big?.setState(id, now) ?? v.setState(id, now);
      } else {
        rebuild = true;
      }
    }
    _swingT = 0;
    // (The look holds the lamps' own light while it is on: taken off
    // while one is switched, or it would put the old light back.)
    if (relook) _lookOn();
    if (rebuild) _rebuild();
  }

  void _swing(double dt) {
    final v = _view, big = _big;
    if (_swings.isEmpty || (v == null && big == null)) return;
    _swingT = math.min(1, _swingT + dt / 0.45);
    final k = 0.5 - 0.5 * math.cos(math.pi * _swingT);
    for (final (id, door, from, to) in _swings) {
      final at = from + (to - from) * k;
      if (door) {
        big?.setDoor(id, at) ?? v!.setDoor(id, at);
      } else {
        big?.setOpen(id, at) ?? v!.setOpen(id, at);
      }
    }
    if (_swingT >= 1) _swings.clear();
  }

  /// Sits on seat [index] of [id]: a step to it, turned to its way, then
  /// down onto it.
  void sitOn(String id, int index) {
    seat = (id, index);
    pose = WalkPose.approaching;
    _poseT = 0;
    _fromX = x;
    _fromZ = z;
    _fromY = y;
    _fromFacing = facing;
    _anim.play('walk', fade: 0.15);
  }

  /// Turns the camera round them by [eighths] of a turn (+ to the left).
  void turnCamera(int eighths) => camYaw += eighths * math.pi / 4;

  /// Puts the camera behind them again.
  void cameraBehind() {
    camYaw = facing + math.pi;
    camPitch = -0.32;
  }

  /// Gets up off the seat, back onto the floor beside it.
  void standUp() {
    if (pose != WalkPose.seated && pose != WalkPose.sittingDown) return;
    pose = WalkPose.standingUp;
    _poseT = 0;
    _fromX = x;
    _fromZ = z;
    _fromY = y;
    // (Where the feet are now, on the floor of the level they sat on,
    // else the nearest place a person fits.)
    final ground = map.standAt(x, z, y - 0.4) ?? map.standAt(x, z, 0);
    final fit = ground != null && map.fits(x, z, ground)
        ? (x, z, ground)
        : map.nearestFit(x, z, ground ?? y, reach: 8);
    _standTo = fit ?? (x, z, ground ?? 0);
    _anim.play('standFromChair', fade: 0.1);
  }

  /// Where the feet go to sit on the seat now (its hips over the seat).
  (double, double, double, double)? _seatFeet() {
    final s = seat;
    if (s == null) return null;
    final p = seatPose(design, s.$1, s.$2, time);
    if (p == null) return null;
    final (hips, f) = p;
    final k = _size;
    final back = Quaternion.axisAngle(
      Vector3(0, 1, 0),
      f,
    ).rotated(Vector3(_sitHips.x, 0, _sitHips.z));
    // (The sit move is made for a seat about 0.48 of the hips' rest
    // height high; the hips' joint sits that much over the seat.)
    return (hips.x - back.x, hips.z - back.z, hips.y - 0.48 * k, f);
  }

  void _sitting(double dt) {
    _poseT += dt;
    switch (pose) {
      case WalkPose.approaching:
        final to = _seatFeet();
        if (to == null) {
          pose = WalkPose.standing;
          return;
        }
        const span = 0.45;
        final k = math.min(1.0, _poseT / span);
        final e = 0.5 - 0.5 * math.cos(math.pi * k);
        x = _fromX + (to.$1 - _fromX) * e;
        z = _fromZ + (to.$2 - _fromZ) * e;
        facing = _fromFacing + _wrap(to.$4 - _fromFacing) * e;
        _anim.update(dt);
        if (k >= 1) {
          pose = WalkPose.sittingDown;
          _poseT = 0;
          _anim.play('sitChair', fade: 0.12);
        }
      case WalkPose.sittingDown || WalkPose.seated:
        final to = _seatFeet();
        if (to == null) {
          pose = WalkPose.standing;
          return;
        }
        final dur = moveById('sitChair')?.duration ?? 1.6;
        final k = math.min(1.0, _poseT / dur);
        final e = 0.5 - 0.5 * math.cos(math.pi * k);
        x = to.$1;
        z = to.$2;
        facing = to.$4;
        y = _fromY + (to.$3 - _fromY) * e;
        _anim.update(dt);
        if (pose == WalkPose.sittingDown && k >= 1) {
          pose = WalkPose.seated;
          _look();
        }
      case WalkPose.standingUp:
        final dur = moveById('standFromChair')?.duration ?? 1.3;
        final k = math.min(1.0, _poseT / dur);
        final e = 0.5 - 0.5 * math.cos(math.pi * k);
        final (tx, tz, ty) = _standTo!;
        x = _fromX + (tx - _fromX) * e;
        z = _fromZ + (tz - _fromZ) * e;
        y = _fromY + (ty - _fromY) * e;
        _anim.update(dt);
        if (k >= 1) {
          pose = WalkPose.standing;
          seat = null;
          y = ty;
          _shownY = ty;
          _anim.play('idle', fade: 0.3);
          _look();
        }
      case WalkPose.standing:
        break;
    }
  }

  /// On a ride the camera stands outside it, looking in at the rider
  /// (behind them it would be under the canopy, among the horses), unless
  /// it is being turned by hand.
  void _rideCamera(double dt) {
    final s = seat;
    final o = s == null ? null : design.object(s.$1);
    final t = o == null ? null : roomObjectType(o.type);
    if (o == null || t?.tags.ride == null || _camIdle < 0.8) return;
    final (cx, _, cz, _) = objectPlacement(design, o);
    final ox = x - cx, oz = z - cz;
    if (ox * ox + oz * oz < 1e-4) return;
    camYaw = _turnToward(camYaw, math.atan2(ox, oz), 3 * dt);
    camPitch += (-0.18 - camPitch) * math.min(1, 3 * dt);
  }

  /// Whether they sit on a ride (the camera stands back further).
  bool get _riding {
    final s = seat;
    final o = s == null ? null : design.object(s.$1);
    return o != null && roomObjectType(o.type)?.tags.ride != null;
  }

  static double _wrap(double d) {
    while (d > math.pi) {
      d -= 2 * math.pi;
    }
    while (d < -math.pi) {
      d += 2 * math.pi;
    }
    return d;
  }

  // ------------------------------------------------------------ the view

  /// Their height (top of the skull).
  double get height => char?.model.spec.height ?? 1.6;

  /// The camera for a view [aspect] wide: behind and over them, looking
  /// at their chest; indoors it stays under the ceiling.
  Camera camera(double aspect) {
    final target = Vector3(x, _shownY + height * 0.78, z);
    var dist =
        camDist * math.max(0.75, height / 1.6) * math.max(1.0, 1.2 / aspect);
    if (_riding) dist = math.max(dist, 4.6);
    final f = Vector3(
      -math.sin(camYaw) * math.cos(camPitch),
      math.sin(camPitch),
      -math.cos(camYaw) * math.cos(camPitch),
    );
    final p = target - f * dist;
    final d = design;
    if (!d.hasSky) {
      final (cx, cz) = map.cellAt(p.x, p.z);
      if (d.isFloor(cx, cz)) p.y = math.min(p.y, d.height - 0.25);
    }
    p.y = math.max(p.y, _shownY + 0.3);
    final look = target - p;
    final h = math.sqrt(look.x * look.x + look.z * look.z);
    final c = Camera(
      yaw: math.atan2(-look.x, -look.z),
      pitch: math.atan2(look.y, h),
      fov: 52,
      near: 0.05,
    );
    c.position = p;
    return c;
  }

  /// Draws the frame into [size] on [canvas].
  void paint(
    ui.Canvas canvas,
    ui.Size size,
    RenderOptions o, {
    double pixelRatio = 1,
  }) {
    final camera = readyCamera(size);
    // (The sky round the camera, inside how far the view draws.)
    _view?.skyAt(camera.position, o.drawDistance);
    _big?.ready(camera.position, o.drawDistance);
    renderer.paint(canvas, size, scene, camera, o, pixelRatio: pixelRatio);
  }

  /// Keeps the look's changing lights going, round the walker as they
  /// move and turn (after [step]).
  void lightStep() {
    if (_preview.look == null) return;
    if ((x - _lookX).abs() + (z - _lookZ).abs() > 0.25 ||
        (facing - _lookFacing).abs() > 0.15) {
      _lookOn();
    } else {
      _preview.update(time, cameraTurn: _cameraTurn);
    }
  }

  /// The camera for a picture [size] across, with the room cut away
  /// toward it.
  Camera readyCamera(ui.Size size) {
    final cam = camera(size.width / size.height);
    _view?.cutawayAt(cam.position);
    return cam;
  }

  void dispose() {
    _disposed = true;
    _preview.clear();
    if (_blots case final i?) releaseImage(i);
    _blots = null;
    _view?.dispose();
    _view = null;
    _big?.dispose();
    _big = null;
    _cars?.dispose();
    _cars = null;
    char?.dispose();
    char = null;
  }
}

/// Walk mode's screen: the room and the walker, the prompt for what A
/// and X do, and a line said; the stage reads the sticks and keys each
/// frame ([input]).
class RoomWalkStage extends StatefulWidget {
  const RoomWalkStage({
    super.key,
    required this.walk,
    required this.input,
    required this.hint,
    required this.look,
    this.backdrop = Backdrop.dark,
    this.onAct,
    this.onExit,
  });
  final RoomWalk walk;

  /// The prompt's first or second thing, tapped (null: not by touch).
  final void Function(int i)? onAct;

  /// Back to the editor: a button in the corner, for a hand on the
  /// screen (null: the pad's or keyboard's B does it).
  final VoidCallback? onExit;

  /// The walk stick (x right, y away), run held, the camera's turn and
  /// tilt rates: asked each frame.
  final ({double mx, double my, bool run, double turn, double tilt}) Function()
  input;

  /// A button's symbol (or its key), as the legend draws them.
  final Widget Function(PadButton b, String key) hint;
  final FacetLook look;
  final Backdrop backdrop;

  @override
  State<RoomWalkStage> createState() => RoomWalkStageState();
}

class RoomWalkStageState extends State<RoomWalkStage>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final _repaint = ValueNotifier<int>(0);
  Duration _last = Duration.zero;
  double _pixelRatio = 1;
  String _shown = '';

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick)..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _repaint.dispose();
    super.dispose();
  }

  void _tick(Duration now) {
    if (skipFrame(now, _last)) return;
    final dt = _last == Duration.zero
        ? 1 / 60
        : math.min(0.1, (now - _last).inMicroseconds / 1e6);
    _last = now;
    final i = widget.input();
    final w = widget.walk;
    w.step(dt, mx: i.mx, my: i.my, run: i.run, turn: i.turn, tilt: i.tilt);
    w.lightStep();
    // (The prompt and the line said change rarely: rebuilt only then.)
    final key = '${w.ready} ${w.pose} ${w.actions} ${w.say}';
    if (key != _shown && mounted) setState(() => _shown = key);
    _repaint.value++;
  }

  /// The current frame as a picture ([size] in pixels).
  Future<ui.Image> snapshot(ui.Size size) async {
    final lines = Backdrop.linesFor(widget.look);
    await BackdropCache.instance.ensure(widget.backdrop, size, lines);
    final w = widget.walk;
    final img = await snapshotOver(
      w.renderer,
      size,
      (canvas) =>
          paintBackdrop(canvas, size, widget.backdrop, t: w.time, lines: lines),
      w.scene,
      w.readyCamera(size),
      GraphicsSafety.stage(widget.look),
    );
    w.renderer.clearCache();
    return gradedImage(img, w.grade);
  }

  Widget _prompt() {
    final w = widget.walk;
    final items = [
      for (final (i, a) in w.actions.take(2).indexed)
        (
          i == 0 ? PadButton.south : PadButton.west,
          i == 0 ? 'Enter' : 'R',
          a.label,
        ),
    ];
    if (items.isEmpty) return const SizedBox.shrink();
    final act = widget.onAct;
    return Container(
      key: const Key('walkPrompt'),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Cc.night.withValues(alpha: 0.88),
        border: Border.all(color: Cc.bevelHi, width: 2),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (i, (b, k, label)) in items.indexed) ...[
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: act == null ? null : () => act(i),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  widget.hint(b, k),
                  const SizedBox(width: 6),
                  Text(label, style: Cc.label(18, color: Cc.text)),
                ],
              ),
            ),
            const SizedBox(width: 14),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    _pixelRatio = MediaQuery.maybeDevicePixelRatioOf(context) ?? 1;
    final w = widget.walk;
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerMove: (e) {
        w.camYaw -= e.delta.dx * 0.01;
        w.camPitch = (w.camPitch - e.delta.dy * 0.006).clamp(-1.1, 0.25);
      },
      onPointerSignal: (e) {
        if (e is PointerScrollEvent) {
          w.camDist = (w.camDist * math.exp(e.scrollDelta.dy / 500)).clamp(
            1.6,
            9.0,
          );
        }
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          // (Seen through the look's grade, when it has one.)
          Graded(
            grade: w.grade,
            child: Stack(
              fit: StackFit.expand,
              children: [
                StageBackdrop(
                  backdrop: widget.backdrop,
                  lines: Backdrop.linesFor(widget.look),
                  phase: () => w.time,
                  repaint: _repaint,
                ),
                CustomPaint(painter: _WalkPainter(this, _repaint)),
              ],
            ),
          ),
          if (!w.ready)
            Center(
              child: Text(
                'LOADING…',
                style: Cc.head(
                  22,
                  color: widget.backdrop.pale ? Cc.night : Cc.dim,
                ),
              ),
            ),
          Positioned(
            left: 16,
            right: widget.onExit == null ? 16 : 72,
            top: 12,
            child: Text(
              'WALK · ${w.who.name} · ${w.design.name}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Cc.head(16, color: Cc.cyan),
            ),
          ),
          if (widget.onExit case final exit?)
            Positioned(
              right: 12,
              top: 12,
              child: GestureDetector(
                key: const Key('walkExit'),
                onTap: exit,
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Cc.night.withValues(alpha: 0.88),
                    border: Border.all(color: Cc.bevelHi, width: 2),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Icon(Icons.close, color: Cc.text),
                ),
              ),
            ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 18,
            child: Center(child: _prompt()),
          ),
          if (w.say != null)
            Positioned(
              left: 40,
              right: 40,
              top: widget.onExit == null ? 48 : 72,
              child: Center(
                child: Container(
                  key: const Key('walkSay'),
                  constraints: const BoxConstraints(maxWidth: 640),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Cc.panel.withValues(alpha: 0.94),
                    border: Border.all(color: Cc.amber, width: 2),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    w.say!,
                    textAlign: TextAlign.center,
                    style: Cc.label(18, color: Cc.text),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _WalkPainter extends CustomPainter {
  _WalkPainter(this.stage, Listenable repaint) : super(repaint: repaint);
  final RoomWalkStageState stage;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    stage.widget.walk.paint(
      canvas,
      size,
      GraphicsSafety.stage(stage.widget.look),
      pixelRatio: stage._pixelRatio,
    );
  }

  @override
  bool shouldRepaint(_WalkPainter old) => true;
}

/// The keys held for walking: WASD or the arrows walk, Shift runs, Q and
/// E turn the camera.
({double mx, double my, bool run, double turn}) walkKeys() {
  final k = HardwareKeyboard.instance.logicalKeysPressed;
  bool any(List<LogicalKeyboardKey> ks) => ks.any(k.contains);
  var mx = 0.0, my = 0.0;
  if (any([LogicalKeyboardKey.keyW, LogicalKeyboardKey.arrowUp])) my += 1;
  if (any([LogicalKeyboardKey.keyS, LogicalKeyboardKey.arrowDown])) my -= 1;
  if (any([LogicalKeyboardKey.keyD, LogicalKeyboardKey.arrowRight])) mx += 1;
  if (any([LogicalKeyboardKey.keyA, LogicalKeyboardKey.arrowLeft])) mx -= 1;
  final l = math.sqrt(mx * mx + my * my);
  if (l > 1) {
    mx /= l;
    my /= l;
  }
  var turn = 0.0;
  if (k.contains(LogicalKeyboardKey.keyQ)) turn += 2.2;
  if (k.contains(LogicalKeyboardKey.keyE)) turn -= 2.2;
  return (
    mx: mx * 0.8,
    my: my * 0.8,
    run: any([LogicalKeyboardKey.shiftLeft, LogicalKeyboardKey.shiftRight]),
    turn: turn,
  );
}
