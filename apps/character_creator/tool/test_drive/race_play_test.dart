// The racing test drive, step 2: plays the pack race_pack_test.dart
// wrote, from its files alone, checks the track's data against its
// ground, and draws every step.
//   flutter test --enable-impeller --enable-flutter-gpu
//     tool/test_drive/race_play_test.dart --dart-define=OUT=<dir>
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';

import 'game.dart';
import 'race_game.dart';

const _out = String.fromEnvironment('OUT', defaultValue: 'build/race_drive');
final _dir = packDir(_out);
final _pack = asJson(jsonDecode(File('$_dir/pack.json').readAsStringSync()));
final _things = [for (final t in _pack['things']! as List) asJson(t)];

void _say(Object o) {
  // ignore: avoid_print
  print(o);
}

String _file(String kind, String name) =>
    _things.firstWhere((t) => t['kind'] == kind && t['name'] == name)['file']!
        as String;

final _cars = [
  for (final t in _things)
    if (t['kind'] == 'car') t['name']! as String,
];
Future<Car> _car(String name) => Car.load('$_dir/${_file('car', name)}');
Future<Actor> _actor(String name) async =>
    Actor(name, await Glb.load('$_dir/${_file('character', name)}'));
Future<Place> _room(String name, [String time = '']) async => Place(
  await Glb.load(
    '$_dir/${_file('room', name)}'.replaceAll(
      RegExp(r'\.glb$'),
      time.isEmpty ? '.glb' : time,
    ),
  ),
);

/// Stands [c] on [p]'s ground: its wheels' middle at (x, z).
void _stand(Car c, Place p, double x, double z, double yaw, {double y = 1e9}) {
  final f = turned(Vector3(0, 0, 1), yaw), r = turned(Vector3(1, 0, 0), yaw);
  double at(double a, double b) =>
      p.ground(x + f.x * a + r.x * b, z + f.z * a + r.z * b, under: y) ?? 0;
  const l = 1.05, w = 0.6;
  final front = (at(l, w) + at(l, -w)) / 2, back = (at(-l, w) + at(-l, -w)) / 2;
  final left = (at(l, w) + at(-l, w)) / 2, right = (at(l, -w) + at(-l, -w)) / 2;
  c.place(
    Vector3(x, (front + back) / 2, z),
    yaw,
    pitch: -math.atan2(front - back, 2 * l),
    roll: math.atan2(left - right, 2 * w),
  );
}

/// A camera off [c]: ahead (+) or behind (-), to its left (+), up.
Camera _off(
  Car c,
  double ahead,
  double left,
  double up, {
  double fov = 45,
  double look = 0.6,
  double lookAhead = 0,
}) {
  final f = c.ahead, l = turned(Vector3(1, 0, 0), c.yaw), o = c.root.position;
  return lookAt(
    o + f * ahead + l * left + Vector3(0, up, 0),
    o + f * lookAhead + Vector3(0, look, 0),
    fov: fov,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(GpuRenderer.prepare);

  final stage = Stage('$_out/shots');
  void clear() {
    stage
      ..actors.clear()
      ..extra.clear()
      ..place = null;
  }

  test('the track data lies on the track', () async {
    final p = await _room('Track kit circuit');
    final t = asJson((p.glb.extras['tracks']! as List).first);
    double off(Object? q) {
      final v = vec(q);
      return ((p.ground(v.x, v.z, under: v.y + 1.2) ?? -9) - v.y).abs();
    }

    final jump = [
      for (final r in t['rampZones']! as List)
        if ((r as Map)['kind'] == 'jump') ...(r['gap']! as List).cast<num>(),
    ];
    for (final (what, points) in [
      ('grid', [for (final g in t['grid']! as List) (g as Map)['position']]),
      (
        'respawns',
        [for (final g in t['respawns']! as List) (g as Map)['position']],
      ),
      ('centre line', asJson(t['centreLine'])['points']! as List),
      ('racing line', asJson(t['racingLine'])['points']! as List),
    ]) {
      final d = [for (final q in points) off(q)]..sort();
      _say(
        '$what: ${points.length} points, '
        'median ${(d[d.length ~/ 2] * 100).toStringAsFixed(1)} cm off the '
        'ground, worst five ${[for (final v in d.reversed.take(5)) (v * 100).toStringAsFixed(1)]}',
      );
    }
    _say('jump gap in s: $jump');
  });

  test('every body: a driver, doors, bonnet, wheels turned', () async {
    for (final (i, name) in _cars.indexed) {
      clear();
      final car = await _car(name);
      final who = await _actor(i.isEven ? 'Juno' : 'Kei');
      final no = car.seat(who, car.driverSeat);
      if (no != null) _say('$name: ${who.name} does not fit: $no');
      car.drive(roll: 0.7, steer: 0.45);
      stage.extra.add(car.root);
      await stage.shot(
        'car_${car.body}_shut',
        _off(car, 3.6, 2.6, 1.5),
        w: 640,
        h: 480,
        ps1: false,
      );
      for (final o in car.opens) {
        if (!o.startsWith('window.')) car.open(o, 1);
      }
      await stage.shot(
        'car_${car.body}_open',
        _off(car, 3.6, 2.9, 2.3),
        w: 640,
        h: 480,
        ps1: false,
      );
      _say('$name opens ${car.opens}');
    }
  }, timeout: const Timeout(Duration(minutes: 8)));

  test('the grid, the corner, the jump, by day and night', () async {
    final track = await _room('Track kit circuit');
    final t = asJson((track.glb.extras['tracks']! as List).first);
    final grid = [for (final g in t['grid']! as List) asJson(g)];
    final hud = await Hud.load('$_dir/ui/racing', 'dash');
    clear();
    stage.place = track;
    final cars = <Car>[];
    for (final (i, g) in grid.indexed) {
      final c = await _car(_cars[i % _cars.length]);
      final p = vec(g['position']);
      _stand(c, track, p.x, p.z, num_(g['yaw']));
      c.seat(await _actor(i.isEven ? 'Juno' : 'Kei'), c.driverSeat);
      cars.add(c);
      stage.extra.add(c.root);
    }
    final last = cars.last;
    void over(ui.Canvas c) => hud.draw(
      c,
      1280,
      720,
      values: {
        'speedo': 62 / 180,
        'tacho': 0.72,
        'fuel': 0.8,
        'temp': 0.45,
        'boost': 0.6,
      },
      words: {
        'position': {'place': '8', 'of': '/8'},
        'lap': {'lap': '1/3'},
        'time.time': {'time': '0:12.34'},
        'time.best': {'time': '1:02.10'},
        'gear': {'gear': '3'},
        'speed_digital': {'speed': '62', 'value': '62'},
      },
      map: (c, h, self) {
        final line = [
          for (final q in asJson(t['centreLine'])['points']! as List) vec(q),
        ];
        final area = asJson(h['mapArea']);
        final m = (area['centre']! as List).cast<num>();
        final r = (area['radii']! as List).cast<num>();
        final x0 = line.map((p) => p.x).reduce(math.min);
        final x1 = line.map((p) => p.x).reduce(math.max);
        final z0 = line.map((p) => p.z).reduce(math.min);
        final z1 = line.map((p) => p.z).reduce(math.max);
        final k = 1.8 * math.min(r[0] / (x1 - x0), r[1] / (z1 - z0));
        ui.Offset at(Vector3 p) => ui.Offset(
          m[0] + (p.x - (x0 + x1) / 2) * k,
          m[1] + (p.z - (z0 + z1) / 2) * k,
        );
        final o = asJson(h['outline']);
        final path = ui.Path()..addPolygon([for (final p in line) at(p)], true);
        for (final (w, col) in [
          ('casingWidth', 'casingColour'),
          ('lineWidth', 'colour'),
        ]) {
          c.drawPath(
            path,
            ui.Paint()
              ..style = ui.PaintingStyle.stroke
              ..strokeWidth = num_(o[w])
              ..color = ui.Color(
                int.parse((o[col]! as String).substring(1), radix: 16),
              ),
          );
        }
        for (final x in cars.reversed) {
          final p = at(x.root.position);
          self.marker(
            c,
            'dash_map_${x == last ? 'player' : 'rival'}',
            p.dx,
            p.dy,
          );
        }
      },
    );
    await stage.shot(
      'grid_day',
      _off(last, -5.5, 0.6, 2.2, fov: 60, lookAhead: 6, look: 0.5),
      w: 1280,
      h: 720,
      ps1: false,
      over: over,
    );
    await stage.shot(
      'grid_front',
      _off(cars.first, 7, 2.5, 1.6, fov: 50, lookAhead: -4),
      w: 1280,
      h: 720,
      ps1: false,
    );
    for (final (time, on) in [
      ('.dusk.glb', const {'head': 'low', 'tail': 'dim'}),
      ('.night.glb', const {'head': 'low', 'tail': 'dim', 'dash': 'full'}),
    ]) {
      stage.place = await _room('Track kit circuit', time);
      final tint = nightTint(stage.place!.glb.extras);
      _say('${time.substring(1)}: things x #${tint.toRadixString(16)}');
      final own = [for (final c in cars) c.colours()];
      for (final c in cars) {
        shade(c.root, tint);
        c.lamps(on);
      }
      // (A spotlight shines through the car in front: only the lamps with
      // an open road ahead light it. The player's, then the front row's.)
      final n = time.split('.')[1];
      stage.lights.addAll(last.beams());
      await stage.shot(
        'grid_$n',
        _off(last, -5.5, 0.6, 2.2, fov: 60, lookAhead: 6, look: 0.5),
        w: 1280,
        h: 720,
        ps1: false,
      );
      stage.lights
        ..clear()
        ..addAll([for (final c in cars.take(2)) ...c.beams()]);
      await stage.shot(
        'grid_${n}_front',
        _off(cars.first, 7, 2.5, 1.6, fov: 50, lookAhead: -4),
        w: 1280,
        h: 720,
        ps1: false,
      );
      stage.lights.clear();
      for (final (i, c) in cars.indexed) {
        c.lamps(const {});
        c.restore(own[i]);
      }
    }

    // One car alone on the track by night: low beam, high beam, braking.
    clear();
    stage.place = await _room('Track kit circuit', '.night.glb');
    final alone = await _car('Roadster');
    alone.seat(await _actor('Juno'), alone.driverSeat);
    shade(alone.root, nightTint(stage.place!.glb.extras));
    stage.extra.add(alone.root);
    // (Where the yard lights reach least.)
    final names = asJson(stage.place!.glb.extras['lightPools'])['lights'];
    final pools = [
      for (final n in names! as List)
        stage.place!.glb.byName[n as String]!.position,
    ];
    double near(Json g) =>
        [for (final l in pools) (l - vec(g['position'])).length]
            .reduce(math.min);
    final dark = [for (final g in t['respawns']! as List) asJson(g)]
        .reduce((a, b) => near(a) > near(b) ? a : b);
    final spot = vec(dark['position']);
    _stand(alone, stage.place!, spot.x, spot.z, num_(dark['yaw']));
    for (final (n, on) in [
      ('off', const <String, String>{}),
      ('low', const {'head': 'low', 'tail': 'dim'}),
      ('high', const {'head': 'full', 'high': 'full', 'tail': 'dim'}),
      ('brake', const {'head': 'low', 'tail': 'full'}),
    ]) {
      alone.lamps(on);
      stage.lights
        ..clear()
        ..addAll(alone.beams());
      await stage.shot(
        'beam_$n',
        n == 'brake'
            ? _off(alone, -6, 2.4, 1.5, fov: 50)
            : _off(alone, -7, -3.4, 3.4, fov: 60, lookAhead: 9),
        w: 1280,
        h: 720,
        ps1: false,
      );
    }
    stage.lights.clear();

    // A burnout's marks across a yard light's pool, by night.
    final night = stage.place!;
    final g = grid[1];
    final marks = <Node>[];
    final f = vec(g['forward']);
    for (final x in [-0.62, 0.62]) {
      final m = await skidMark(
        night.glb,
        'ground:phAsphalt~lit',
        cars[1].extrasOf('wheel.rear.left')['tread']! as String,
        'brake',
        num_(cars[1].extrasOf('wheel.rear.left')['width']),
        vec(asJson(t['start'])['centre']) + Vector3(x - 1, 0, 0) - f * 2,
        f,
        24,
      );
      if (m == null) {
        _say('NO MARKS on lamp-lit asphalt');
      } else {
        marks.add(m);
      }
    }
    clear();
    stage.place = night;
    stage.extra.addAll(marks);
    await stage.shot(
      'skid_marks_night',
      lookAt(
        vec(asJson(t['start'])['centre']) - f * 5 + Vector3(0, 2.2, 0),
        vec(asJson(t['start'])['centre']) + f * 3,
        fov: 55,
      ),
      w: 1280,
      h: 720,
      ps1: false,
    );

    // Round the banked corner, tyres smoking; over the ramps and the jump.
    clear();
    stage.place = track;
    final line = asJson(t['racingLine']);
    final pts = [for (final q in line['points']! as List) vec(q)];
    final step = num_(line['spacing']);
    final car = await _car('Hot Hatch');
    car.seat(await _actor('Kei'), car.driverSeat);
    stage.extra.add(car.root);
    for (final (name, s) in [
      ('corner', 85.0),
      ('ramp', 112.0),
      ('jump_lip', 137.0),
      ('landing', 146.0),
      ('bend', 200.0),
    ]) {
      final i = (s / step).round() % pts.length;
      final a = pts[i], b = pts[(i + 1) % pts.length];
      final yaw = math.atan2(b.x - a.x, b.z - a.z) * 180 / math.pi;
      _stand(car, track, a.x, a.z, yaw, y: a.y + 1.2);
      car.drive(roll: s, steer: name == 'corner' ? 0.3 : 0);
      final cam = _off(car, -5, 2.6, 2, fov: 55, lookAhead: 2);
      final fx = <Node>[];
      if (name == 'corner') {
        final rig = await Rig.load(_dir, 'racing_rig_tyre_smoke_heavy');
        final tyres = asJson(car.racing['tyre']);
        for (final w in ['rear.left', 'rear.right']) {
          fx.addAll(rig.cards(1.2, asJson(tyres[w]), car, cam));
        }
      }
      await stage.shot('track_$name', cam, w: 1280, h: 720, ps1: false, fx: fx);
    }
  }, timeout: const Timeout(Duration(minutes: 8)));

  test('damage, tyres, effects on the car', () async {
    final track = await _room('Track kit circuit');
    clear();
    stage.place = track;
    final car = await _car('Hot Hatch');
    car.seat(await _actor('Juno'), car.driverSeat);
    stage.extra.add(car.root);
    _stand(car, track, -33.75, -8, 180);
    for (final s in ['beatUp', 'damaged', 'wrecked']) {
      for (final p in car.damageParts) {
        car.damage(p, s);
      }
      if (s == 'wrecked') {
        car
          ..tyre('front.left', 'flat')
          ..tyre('rear.left', 'rim');
      }
      await stage.shot('damage_$s', _off(car, 3.4, 2.8, 1.6), ps1: false);
    }
    for (final p in car.damageParts) {
      car.damage(p, 'good');
    }
    for (final w in car.wheels) {
      car.tyre(w, 'good');
    }
    Json seat(String k, [String? w]) =>
        w == null ? asJson(car.racing[k]) : asJson(asJson(car.racing[k])[w]);
    final tip = asJson((seat('pipe')['tips']! as List).first);
    for (final (rig, at, t, cam) in [
      ('racing_rig_pipe_nitro_heavy', [tip], 0.5, _off(car, -3.6, 2.4, 1.2)),
      ('racing_rig_pipe_boost_medium', [tip], 0.5, _off(car, -4, 0.4, 1.2)),
      (
        'racing_rig_scrape_sparks_heavy',
        [seat('scrape', 'sill.left')],
        0.4,
        _off(car, -2.4, 3.6, 1.1),
      ),
      (
        'racing_rig_panel_steam_heavy',
        [seat('panel')],
        1.5,
        _off(car, 4, 2.6, 1.8, look: 1),
      ),
      (
        'racing_rig_panel_black_smoke_heavy_moving',
        [seat('panel')],
        1.5,
        _off(car, 1, 6, 1.8, look: 1),
      ),
      (
        'racing_rig_tyre_burnout',
        [seat('tyre', 'rear.left'), seat('tyre', 'rear.right')],
        1.5,
        _off(car, -4.6, 2.8, 1.4),
      ),
      (
        'racing_rig_tyre_spray_water_heavy',
        [seat('tyre', 'rear.left'), seat('tyre', 'front.left')],
        0.6,
        _off(car, -2.4, 4.4, 1.2),
      ),
      (
        'racing_rig_wreck_explosion',
        [seat('wreck')],
        0.45,
        _off(car, 3, 9, 2.4, look: 1.6),
      ),
      (
        'racing_rig_wreck_explosion',
        [seat('wreck')],
        0.9,
        _off(car, 3, 9, 2.4, look: 1.6),
      ),
    ]) {
      final r = await Rig.load(_dir, rig);
      await stage.shot(
        '${rig.replaceFirst('racing_rig_', 'fx_')}_${(t * 100).round()}',
        cam,
        ps1: false,
        fx: [for (final s in at) ...r.cards(t, s, car, cam)],
      );
    }
    // On fire: the fire seats' rigs.
    final fire = asJson(car.x['fire']);
    final seats = asJson(fire['seats']);
    final cam = _off(car, 4, 2.8, 1.9, look: 1);
    final panel = await Rig.load(_dir, 'fire_rig_panel_engine_medium');
    final sill = await Rig.load(_dir, 'fire_rig_line_wood_medium');
    await stage.shot(
      'fx_engine_fire',
      cam,
      ps1: false,
      fx: [
        ...panel.cards(1, asJson(seats['engine']), car, cam),
        for (final w in asJson(seats['windows']).values.take(2))
          ...sill.cards(1, asJson(w), car, cam),
      ],
    );
    // Thrown apart: each piece along its `out`.
    for (final p in car.damageParts) {
      car.damage(p, 'wrecked');
    }
    final off = asJson(asJson(car.x['racing'])['breakOff']);
    for (final q in off['pieces']! as List) {
      final piece = asJson(q), out = vec(piece['out']);
      if ('${piece['id']}'.startsWith('wheel')) continue;
      for (final n in piece['nodes']! as List) {
        final node = car.node(n as String);
        node
          ..visible = true
          ..position = node.position + out * 0.7;
      }
    }
    await stage.shot('fx_thrown', _off(car, 4.4, 3.4, 2), ps1: false);
  }, timeout: const Timeout(Duration(minutes: 8)));

  test('the garage, the auto shop, the roads', () async {
    clear();
    final garage = await _room('Race garage');
    stage.place = garage;
    final lift = garage.glb.nodeExtras.entries.firstWhere(
      (e) => e.value['pads'] != null,
    );
    final obj = garage.glb.nodeExtras.entries.firstWhere(
      (e) => e.value['object'] == 'gtLift',
    );
    final at = worldsOf(
      garage.glb.node,
    )[garage.glb.byName[obj.key]!]!.getTranslation();
    final up = vec(lift.value['slide']);
    garage.glb.byName[lift.key]!.position += up;
    final car = await _car('Kei 4x4');
    final hubs = [
      for (final w in asJson(asJson(car.x['tyres'])['wheels']).values)
        vec(asJson(w)['hub']).z,
    ];
    final mid = (hubs.reduce(math.max) + hubs.reduce(math.min)) / 2;
    car.place(at + up - Vector3(0, 0, mid), 0);
    stage.extra.add(car.root);
    final who = await _actor('Kei');
    who.place(at + Vector3(0.3, 0, 3.4), 200);
    who.pose('idle', 0.4);
    stage.actors.add(who);
    await stage.shot(
      'garage_lift',
      lookAt(at + Vector3(4.2, 1.9, 4.4), at + Vector3(0, 1.5, 0), fov: 60),
      w: 1280,
      h: 720,
      ps1: false,
    );
    for (final time in ['', '.night.glb']) {
      clear();
      final shop = await _room('Auto shop street', time);
      stage.place = shop;
      final n = shop.glb.nodeExtras;
      final worlds = worldsOf(shop.glb.node);
      for (final (k, name) in [(1, 'Kei Van'), (3, 'Roadster')]) {
        final door = n.entries.firstWhere((e) => e.key == 'shop_door_bay_$k');
        final p = worlds[shop.glb.byName[door.key]!]!.getTranslation();
        final c = await _car(name);
        c.place(Vector3(p.x, p.y, p.z - num_(door.value['depth']) / 2), 0);
        if (time.isNotEmpty) {
          shade(c.root, nightTint(shop.glb.extras));
          c.lamps(const {'head': 'low', 'tail': 'dim'});
          stage.lights.addAll(c.beams());
        }
        stage.extra.add(c.root);
      }
      // The middle bay shut, as a game would.
      final mid = n['shop_door_bay_2']!;
      for (final part in mid['openParts']! as List) {
        shop.glb.byName[part]!.visible = false;
      }
      shop.glb.byName[mid['shutPart']]!.visible = true;
      final p = worlds[shop.glb.byName['shop_door_bay_2']!]!.getTranslation();
      await stage.shot(
        'auto_shop${time.isEmpty ? '' : '_night'}',
        lookAt(p + Vector3(3, 2.6, 11), p + Vector3(0, 1.4, 0), fov: 55),
        w: 1280,
        h: 720,
        ps1: false,
      );
    }
    // Traffic: a car a lane, on its lane's points.
    clear();
    final roads = await _room('Road network');
    stage.place = roads;
    Car? first;
    var i = 0;
    for (final r in roads.glb.extras['roads']! as List) {
      for (final l in asJson(r)['lanes']! as List) {
        final lane = asJson(l), pts = lane['points']! as List;
        for (var k = 6 + i % 3 * 3; k + 1 < pts.length; k += 14) {
          final a = vec(pts[k]), b = vec(pts[k + 1]);
          final c = await _car(_cars[i++ % _cars.length]);
          _stand(
            c,
            roads,
            a.x,
            a.z,
            math.atan2(b.x - a.x, b.z - a.z) * 180 / math.pi,
          );
          first ??= c;
          stage.extra.add(c.root);
        }
      }
    }
    _say('$i cars in traffic');
    await stage.shot(
      'traffic',
      _off(first!, -7, 3, 4, fov: 60, lookAhead: 12),
      w: 1280,
      h: 720,
      ps1: false,
    );
    await stage.shot(
      'traffic_above',
      lookAt(Vector3(0, 45, 40), Vector3(0, 0, 0), fov: 60),
      w: 1280,
      h: 720,
      ps1: false,
    );
  }, timeout: const Timeout(Duration(minutes: 8)));
}
