// The export test drive, step 2: plays the pack export_pack_test.dart
// wrote, from its files alone, and draws every step.
//   flutter test --enable-impeller --enable-flutter-gpu
//     tool/test_drive/play_test.dart --dart-define=OUT=<dir>
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';

import 'game.dart';

const _out = String.fromEnvironment('OUT', defaultValue: 'build/test_drive');
final _dir = packDir(_out);

void _say(Object o) {
  // ignore: avoid_print
  print(o);
}

final _pack = asJson(jsonDecode(File('$_dir/pack.json').readAsStringSync()));
final _things = [for (final t in _pack['things']! as List) asJson(t)];
Json _thing(String kind, String name) => _things.firstWhere(
  (t) =>
      t['name'] == name &&
      (t['kind'] == kind || (t['file'] as String).startsWith('${kind}s/')),
  orElse: () => throw StateError('no $kind "$name" in pack.json'),
);

Future<Place> _room(String name) async =>
    Place(await Glb.load('$_dir/${_thing('room', name)['file']}'));

/// A party member or monster with the gear pack.json says it carries.
Future<Actor> _actor(String kind, String name) async {
  final t = _thing(kind, name);
  final a = Actor(name, await Glb.load('$_dir/${t['file']}'));
  a.loadout =
      (asJson(a.glb.extras['clipSet'])['carried'] as String?) ?? 'unarmed';
  for (final c in (t['carried'] as List?) ?? const []) {
    final x = asJson(c);
    await a.hold(
      '$_dir/${x['file']}',
      node: switch (x['slot']) {
        'rightHand' => 'grip_R',
        'leftHand' => 'grip_L',
        _ => 'shield_L',
      },
    );
  }
  return a;
}

const _party = ['Juno', 'Kei', 'Bo', 'Hana'];
const _foes = ['Plague King', 'Blue Blob', 'Red Bat'];

Camera _behind(
  Actor a, {
  double back = 3.2,
  double up = 1.9,
  double side = 0.8,
}) {
  final f = a.ahead, r = Vector3(f.z, 0, -f.x);
  return lookAt(
    a.at - f * back + Vector3(0, up, 0) + r * side,
    a.at + Vector3(0, 1.0, 0) + f * 1.0,
    fov: 50,
  );
}

Camera _front(
  Actor a, {
  double back = 3,
  double y = 1.0,
  double side = 0.7,
  double fov = 40,
}) {
  final f = a.ahead, r = Vector3(f.z, 0, -f.x);
  return lookAt(
    a.at + f * back + Vector3(0, y + 0.2, 0) + r * side,
    a.at + Vector3(0, y, 0),
    fov: fov,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    _say(
      'gpu: ${await GpuRenderer.prepare()} ${GpuRenderer.unavailableReason ?? ''}',
    );
  });

  test('line-up: sizes beside a door', () async {
    final s = Stage('$_out/shots/1_lineup');
    var x = -3.0;
    for (final n in _party) {
      final a = await _actor('character', n)
        ..place(Vector3(x, 0, 0), 0)
        ..pose('battleIdle', 0.4);
      s.actors.add(a);
      final b = boxOf(a.root);
      _say(
        '$n ${a.loadout}: ${b.min.y.toStringAsFixed(3)}..${b.max.y.toStringAsFixed(3)}',
      );
      x += 1.1;
    }
    for (final n in _foes) {
      final a = await _actor('monster', n)
        ..place(Vector3(x, 0, 0), 0)
        ..pose('battleIdle', 0.4);
      s.actors.add(a);
      final b = boxOf(a.root);
      _say('$n: ${b.min.y.toStringAsFixed(3)}..${b.max.y.toStringAsFixed(3)}');
      x += 1.3;
    }
    final items = [
      for (final t in _things)
        if (t['kind'] == 'item') t,
    ];
    x = -3;
    for (final t in items) {
      final g = await Glb.load('$_dir/${t['file']}');
      s.extra.add(Node(position: Vector3(x, 0, 1.2), children: [g.node]));
      x += 0.55;
    }
    await s.shot(
      'front',
      lookAt(Vector3(0.6, 1.5, 7.5), Vector3(0.6, 0.7, 0), fov: 42),
      w: 1400,
      h: 700,
      ps1: false,
    );
    await s.shot(
      'items',
      lookAt(Vector3(0, 0.8, 4.2), Vector3(0, 0.15, 1.2), fov: 60),
      w: 1400,
      h: 500,
      ps1: false,
    );
  });

  test('the town: walk to the house', () async {
    final s = Stage('$_out/shots/2_town');
    final town = s.place = await _room('Town streets');
    final juno = await _actor('character', 'Juno');
    s.actors.add(juno);
    final (start, deg) = town.mark('start_0');
    juno
      ..place(start, deg)
      ..pose('idle', 0.5);
    _say('start ground ${town.ground(start.x, start.z)} mark ${start.y}');
    await s.shot('start', _behind(juno));
    // The house's front door, by its building's doors list.
    final house = asJson(town.glb.nodeExtras['building_b3']);
    final door = asJson(
      (house['doors']! as List).firstWhere((d) => asJson(d)['room'] != null),
    );
    _say('door $door');
    final to = vec(door['position']);
    // Walk: straight there, stopped by what the files say is solid.
    var p = start.clone(), t = 0.0, shots = 0, reached = false;
    final speed = num_(juno.glb.clipExtras('walk')['rootSpeed']);
    final r = num_(juno.glb.extras['capsuleRadius']);
    _say('walk $speed m/s, radius $r');
    while (t < 60) {
      final d = Vector3(to.x - p.x, 0, to.z - p.z);
      if (d.length < 0.5) {
        reached = true;
        break;
      }
      final dir = d.normalized();
      final q = p + dir * (speed / 30);
      final hit = town.hits(q.x, q.z, r);
      if (hit != null) {
        _say(
          'at (${p.x.toStringAsFixed(2)}, ${p.z.toStringAsFixed(2)}) stopped by $hit, ${d.length.toStringAsFixed(2)} m from the door',
        );
        break;
      }
      p = q..y = town.ground(q.x, q.z, under: p.y + 0.4) ?? p.y;
      t += 1 / 30;
      juno
        ..place(p, math.atan2(dir.x, dir.z) * 180 / math.pi)
        ..pose('walk', t);
      if ((t * 30).round() % 60 == 0 && shots++ < 3) {
        await s.shot('walk', _behind(juno));
      }
    }
    expect(reached, isTrue, reason: 'she gets to the door');
    // On past the door, into the wall beside it: the building must stop her.
    final wall = town.hits(to.x + 1.5, to.z + 0.3, r);
    _say('the wall beside the door: $wall');
    expect(wall, isNotNull, reason: 'a building is solid');
    juno.pose('doorOpen', 0.6);
    await s.shot('door', _behind(juno, back: 4, side: 1.6));
    await s.shot(
      'street',
      lookAt(p + Vector3(9, 5, -9), p + Vector3(0, 1, 0), fov: 50),
    );
  });

  test('the rooms: in by the door, chest, talk', () async {
    final s = Stage('$_out/shots/3_room');
    final room = s.place = await _room('Living room');
    // (Cut away the walls whose inside faces away from the camera.)
    void cut(Camera c) {
      final f = c.forward;
      for (final e in room.glb.nodeExtras.entries) {
        final w = e.value['inward'];
        if (w is! List) continue;
        final v = w.length == 3 ? vec(w) : Vector3(num_(w[0]), 0, num_(w[1]));
        room.glb.byName[e.key]!.visible = v.dot(f) < 0.2;
      }
    }

    final juno = await _actor('character', 'Juno'),
        kei = await _actor('character', 'Kei');
    s.actors.addAll([juno, kei]);
    final (start, deg) = room.mark('start_0');
    final (npc, ndeg) = room.mark('npc_0');
    juno
      ..place(start, deg)
      ..pose('walk', 0.3);
    kei
      ..place(npc, ndeg)
      ..pose('idle', 0.2);
    // The door swings open on its hinge.
    final dn = room.glb.nodeExtras.entries.firstWhere(
      (e) => e.value['door'] != null,
    );
    final dx = asJson(dn.value['door']);
    _say('door ${dn.key} $dx');
    final hinge = room.glb.byName[dn.key]!;
    final ax = dx['axis'];
    hinge.rotation =
        Quaternion.axisAngle(
          ax is List ? vec(ax) : Vector3(0, 1, 0),
          num_(dx['openAngle']) *
              (num_(dx['openAngle']).abs() > 3.2 ? math.pi / 180 : 1),
        ) *
        hinge.rotation;
    var cam = lookAt(Vector3(4.5, 4.2, 5.5), Vector3(-0.3, 0.7, 0), fov: 45);
    cut(cam);
    await s.shot('enter', cam);
    // The chest, on its mark.
    final (cp, cdeg) = room.mark('chest_0');
    final chest = await Glb.load(
      '$_dir/${_thing('item', 'Pirate Chest')['file']}',
    );
    s.extra.add(
      Node(position: cp, rotation: yawOf(cdeg), children: [chest.node]),
    );
    final f = turned(Vector3(0, 0, 1), cdeg);
    juno.place(cp + f * 0.75, cdeg + 180);
    final lid = asJson(chest.extras['lid']);
    _say('chest lid $lid size ${chest.extras['size']}');
    final fx = await Flipbook.load('$_dir/effects/chest_open_sparkle.png');
    final d = juno.glb.model.animations['openChest']!.duration;
    cam = lookAt(
      cp + Vector3(1.4, 1.6, 2.6),
      cp + Vector3(0, 0.6, 0.1),
      fov: 45,
    );
    cut(cam);
    for (final k in [0.25, 0.5, 0.75]) {
      juno.pose('openChest', d * k);
      final open = ((k - 0.35) / 0.3).clamp(0.0, 1.0);
      chest.byName[lid['node']]!.rotation = Quaternion.axisAngle(
        vec(lid['axis']),
        num_(lid['openAngleDeg']) * open * math.pi / 180,
      );
      await s.shot(
        'chest',
        cam,
        fx: [
          if (k > 0.6)
            fx.card(
              0.25,
              cp + turned(vec(asJson(chest.extras['loot'])['point']), cdeg),
              cam,
            ),
        ],
      );
    }
    s.extra.clear();
    // Talking.
    juno
      ..place(npc + turned(Vector3(0, 0, 1.1), ndeg), ndeg + 180)
      ..pose('talk', 0.6);
    final faces = asJson(kei.glb.extras['faces']);
    cam = _front(kei, back: 1.5, y: 1.35, side: -0.6, fov: 32);
    cut(cam);
    for (final face in [
      'face_neutral',
      'mood_joy',
      asJson(faces['moodTalk'])['mood_joy']! as String,
      'mood_anger',
    ]) {
      await kei.face(face);
      kei.pose('talk', 0.8);
      await s.shot('talk_$face', cam);
    }
    s.actors.clear();
    for (final n in [
      'Corner shop stock room',
      'Echo Cave: Mouth',
      'Echo Cave: Hoard',
    ]) {
      s.place = await _room(n);
      final a = await _actor('character', 'Bo');
      final marks = asJson(s.place!.glb.extras['marks']);
      final at = marks['start'] ?? marks['exit'];
      if (at is List) {
        final (p, y) = s.place!.mark(at.first as String);
        a.place(p, marks['start'] != null ? y : y + 180);
      }
      a.pose('idle', 0.4);
      s.actors
        ..clear()
        ..add(a);
      final w = num_(s.place!.glb.extras['width']),
          dp = num_(s.place!.glb.extras['depth']);
      await s.shot('look', _behind(a, back: 1.6, up: 1.8, side: 0.4));
      await s.shot(
        'top',
        lookAt(
          Vector3(0, math.max(w, dp) * 1.6, dp * 0.7),
          Vector3(0, 0, 0),
          fov: 45,
        ),
      );
    }
  });

  test('equip: another jacket and weapon', () async {
    final s = Stage('$_out/shots/4_equip');
    final set_ = _thing('equip_set', 'Juno');
    final dir =
        '$_dir/${(set_['file']! as String).replaceAll('/equip.json', '')}';
    final list = asJson(jsonDecode(File('$dir/equip.json').readAsStringSync()));
    final items = {
      for (final i in list['items']! as List)
        asJson(i)['id']! as String: asJson(i),
    };
    for (final o in list['outfits']! as List) {
      _say('${asJson(o)['name']}: ${asJson(o)['items']}');
    }
    _say('skipped ${list['skipped']}');
    var x = 0.0;
    for (final o in [null, ...list['outfits']! as List]) {
      final body = Actor(
        'body',
        await Glb.load('$dir/${asJson(list['body'])['file']}'),
      );
      final wear = o == null
          ? const <String>[]
          : (asJson(o)['items']! as List).cast<String>();
      await wearAll(body, dir, items, wear);
      body
        ..place(Vector3(x, 0, 0), 0)
        ..pose('battleIdle', 0.4);
      await body.hold(
        '$_dir/${_thing('weapon', o == null ? 'Kopis' : 'Katana')['file']}',
      );
      s.actors.add(body);
      x += 1.0;
    }
    await s.shot(
      'outfits',
      lookAt(Vector3(2, 1.3, 6), Vector3(2, 0.85, 0), fov: 40),
      w: 1400,
      h: 700,
      ps1: false,
    );
    for (final a in s.actors) {
      a
        ..place(a.at, 180)
        ..pose('walk', 0.35);
    }
    await s.shot(
      'outfits_back_walking',
      lookAt(Vector3(2, 1.3, 6), Vector3(2, 0.85, 0), fov: 40),
      w: 1400,
      h: 700,
      ps1: false,
    );
  });

  test('the battle', () async {
    final s = Stage('$_out/shots/5_battle');
    final cave = s.place = await _room('Echo Cave: Deep Chamber');
    final b = asJson(cave.glb.extras['battle']);
    _say('battle $b');
    final party = <Actor>[], foes = <Actor>[];
    for (final (i, n) in _party.indexed) {
      final (p, y) = cave.mark((b['party']! as List)[i] as String);
      party.add(
        await _actor('character', n)
          ..place(p, y),
      );
    }
    for (final (i, n) in _foes.indexed) {
      final (p, y) = cave.mark((b['enemies']! as List)[i] as String);
      foes.add(
        await _actor('monster', n)
          ..place(p, y),
      );
    }
    s.actors
      ..addAll(party)
      ..addAll(foes);
    void idle(double t) {
      for (final a in s.actors) {
        a.pose('battleIdle', t);
      }
    }

    final cn = cave.glb.byName[b['camera']]!,
        cx = cave.glb.nodeExtras[b['camera']]!;
    final cam = lookAt(
      worldsOf(cave.glb.node)[cn]!.getTranslation(),
      vec(cx['aim']),
      fov: num_(cx['fov']),
    );
    idle(0.3);
    await s.shot('idle', cam, w: 1067);
    Future<Flipbook> fx(String n) => Flipbook.load('$_dir/effects/$n.png');
    Vector3 mid(Actor a) =>
        a.glb.byName.containsKey('core') ? a.joint('core') : a.joint('chest');
    // Juno steps in and hits the rat.
    final juno = party[0], rat = foes[0];
    final home = juno.at.clone(), hy = juno.yaw;
    final to = rat.at - juno.at;
    juno.place(
      rat.at - to.normalized() * 1.0,
      math.atan2(to.x, to.z) * 180 / math.pi,
    );
    final hit = await fx('sword_slash');
    final ad = juno.glb.model.animations[juno.clipFor('attack')]!.duration;
    for (final k in [0.3, 0.45, 0.6]) {
      juno.pose('attack', ad * k);
      rat.pose(k > 0.4 ? 'hit' : 'battleIdle', 0.15);
      await s.shot(
        'attack',
        cam,
        w: 1067,
        fx: [if (k > 0.4) hit.card((k - 0.42) * 1.2, mid(rat), cam)],
      );
    }
    await s.shot(
      'attack_side',
      lookAt(rat.at + Vector3(1.5, 1.6, 3.4), rat.at + Vector3(0.6, 0.7, 0)),
    );
    juno.place(home, hy);
    idle(0.6);
    // Bo's vape spell on the bat: the cue in the clip.
    final bo = party[2], bat = foes[2];
    bo.pose('castMagic', 0);
    final cues = [
      for (final e in (bo.clipInfo['events'] as List?) ?? const []) asJson(e),
    ];
    _say('Bo casts ${bo.clip}: $cues');
    final cast = await fx('vape_fire_cast'), burn = await fx('vape_fire');
    final cue = cues.first, ct = num_(cue['t']);
    bo.pose('castMagic', ct + 0.25);
    final head = worldsOf(bo.root)[bo.glb.byName['head']!]!;
    final from = head.transform3(vec(cue['offset']));
    final aim = turned(vec(cue['dir']), bo.yaw);
    await s.shot(
      'cast',
      cam,
      w: 1067,
      fx: [cast.card(0.3, from, cam, aim: aim)],
    );
    await s.shot(
      'cast_close',
      lookAt(bo.at + Vector3(-1.2, 1.7, 2.6), bo.at + Vector3(-0.5, 1.1, 0)),
      fx: [
        cast.card(
          0.3,
          from,
          lookAt(
            bo.at + Vector3(-1.2, 1.7, 2.6),
            bo.at + Vector3(-0.5, 1.1, 0),
          ),
          aim: aim,
        ),
      ],
    );
    bat.pose('hit', 0.2);
    await s.shot('impact', cam, w: 1067, fx: [burn.card(0.4, bat.at, cam)]);
    // Status effects.
    idle(0.2);
    final poison = await fx('poison_bubbles'),
        sleep = await fx('sleep_zzz'),
        stun = await fx('stun_stars');
    party[0].pose('poisoned', 0.5);
    party[1].pose('dozing', 0.5);
    party[3].pose('stunned', 0.5);
    await s.shot(
      'status',
      cam,
      w: 1067,
      fx: [
        poison.card(0.4, party[0].joint('hips'), cam),
        sleep.card(0.6, party[1].joint('head_top') + Vector3(0, 0.1, 0), cam),
        stun.card(0.3, party[3].joint('head'), cam),
      ],
    );
    idle(0.2);
    final heal = await fx('heal_sparkles');
    party[0].pose('useItem', 0.8);
    await s.shot('item', cam, w: 1067, fx: [heal.card(0.5, party[1].at, cam)]);
    // Down, and won.
    foes[0].pose(
      'ko',
      9e9.clamp(0, foes[0].glb.model.animations['ko']!.duration).toDouble(),
    );
    party[1].pose('koLying', 0.1);
    await s.shot('ko', cam, w: 1067);
    s.actors.removeWhere(foes.contains);
    for (final a in party) {
      a.pose('victory', 1.0);
    }
    await s.shot('victory', cam, w: 1067);
  }, timeout: const Timeout(Duration(minutes: 20)));
}

/// Dresses [body] in [wear] as EXPORTS.md's "How a game puts an item on".
Future<void> wearAll(
  Actor body,
  String dir,
  Map<String, Json> items,
  List<String> wear,
) async {
  var hem = 'over';
  for (final id in wear) {
    if (items[id]!['hem'] is String) hem = items[id]!['hem']! as String;
  }
  if (!wear.any((id) => items[id]!['slot'] == 'feet')) hem = 'bare';
  final off = {
    if (wear.any((id) => items[id]!['replacesTop'] == true))
      for (final id in wear)
        if (items[id]!['slot'] == 'top') id,
  };
  final hooded = wear.any((id) => items[id]!['slot'] == 'outer');
  for (final id in wear) {
    if (off.contains(id)) continue;
    final item = items[id]!;
    for (final z in item['hides']! as List) {
      body.glb.byName['body_$z']!.visible = false;
    }
    final files = [
      item['hemEnds'] == null
          ? item['file']! as String
          : asJson(asJson(item['hemEnds'])[hem])['file']! as String,
      if (item['hair'] != null) asJson(item['hair'])['file']! as String,
    ];
    if (item['hair'] != null) body.glb.byName['mesh_hair']!.visible = false;
    for (final file in files) {
      final p = await Glb.load('$dir/$file');
      if (item['mount'] == 'attach' && file == files.first) {
        for (final a in item['attach']! as List) {
          body.glb.byName[a]!.add(p.byName['piece_$a']!);
        }
        continue;
      }
      // Its cloth bones onto the body's skeleton.
      for (final b in (item['clothBones'] as List?) ?? const []) {
        final x = asJson(b);
        body.glb.byName[x['name']! as String] = body.glb.byName[x['parent']]!
            .add(
              Node(name: x['name']! as String, position: vec(x['translation'])),
            );
      }
      void bind(Node n) {
        if (n.skin case final sk?) {
          n.skin = Skin(
            joints: [for (final j in sk.joints) body.glb.byName[j.name]!],
            inverseBind: sk.inverseBind,
            jointIndices: sk.jointIndices,
            weights: sk.weights,
            mesh: n.mesh!,
          );
        }
        n.children.forEach(bind);
      }

      p.node.children.forEach(bind);
      for (final n in ['piece', 'hood']) {
        final m = p.byName[n];
        if (m == null || (n == 'hood' && hooded && item['slot'] == 'top')) {
          continue;
        }
        body.glb.node.children.first.add(m);
      }
      if (item['clothBones'] != null) {
        body.wornClips[id] = {
          for (final e in p.model.animations.entries)
            e.key: e.value.retarget(body.glb.byName),
        };
      }
    }
  }
}
