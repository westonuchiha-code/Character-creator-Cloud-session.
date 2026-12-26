// The export test drive's numbers (after export_pack_test.dart): every
// file of the pack against what EXPORTS.md says a game can count on.
//   flutter test tool/test_drive/audit_test.dart --dart-define=OUT=<dir>
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'game.dart';

const _out = String.fromEnvironment('OUT', defaultValue: 'build/test_drive');

/// The fight table's and the field walk's clips (EXPORTS.md, "A fight,
/// clip by clip"): the ones every party member needs.
const _needs = [
  'battleEnter', 'battleIdle', 'lowHealth', 'stepForward', 'stepBack', //
  'attack', 'castChant', 'castMagic', 'heal', 'useItem', 'throwItem', 'guard',
  'dodgeStep', 'hit', 'hitHeavy', 'poisoned', 'dozing', 'stunned', 'ko',
  'koLying', 'revive', 'victory', 'flee', 'fleeRun', 'idle', 'walk', 'run',
  'talk', 'openChest', 'pickUp', 'doorOpen', 'turnLeft',
];

double _apart(Map<Node, Matrix4> a, Map<Node, Matrix4> b) {
  var m = 0.0;
  for (final n in a.keys) {
    m = math.max(m, (a[n]!.getTranslation() - b[n]!.getTranslation()).length);
  }
  return m;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final root = packDir(_out);
  final pack = asJson(jsonDecode(File('$root/pack.json').readAsStringSync()));
  final things = [for (final t in pack['things']! as List) asJson(t)];

  test('sizes', () {
    for (final t in things) {
      // ignore: avoid_print
      print(
        '${t['kind']} ${t['name']}: ${((t['bytes']! as num) / 1e6).toStringAsFixed(2)} MB'
        ' size ${t['size']} type ${t['type'] ?? t['weaponKind'] ?? t['family'] ?? ''}',
      );
    }
    var all = 0;
    for (final f in Directory(
      root,
    ).listSync(recursive: true).whereType<File>()) {
      all += f.lengthSync();
    }
    // ignore: avoid_print
    print('the pack: ${(all / 1e6).toStringAsFixed(1)} MB');
  });

  for (final t in things.where(
    (t) => t['kind'] == 'character' || t['kind'] == 'monster',
  )) {
    test('clips of ${t['name']}', () async {
      final a = Actor('${t['name']}', await Glb.load('$root/${t['file']}'));
      final lines = <String>[];
      if (t['kind'] == 'character') {
        for (final c in _needs) {
          if (!a.has(c)) lines.add('missing $c');
        }
      }
      for (final c in a.glb.model.animations.keys) {
        if (c.startsWith('car') || c.startsWith('ride')) continue;
        final x = a.glb.clipExtras(c);
        if (x.isEmpty) lines.add('$c: no extras');
        final d = a.glb.model.animations[c]!.duration;
        if ((d - num_(x['duration'])).abs() > 0.05) {
          lines.add('$c: lasts $d, says ${x['duration']}');
        }
        var lo = 1e9, loAt = 0.0, step = 0.0;
        Map<Node, Matrix4>? prev, first;
        for (var i = 0; i <= 24; i++) {
          final time = d * i / 24;
          final clip = a.glb.model.animations[c]!..loop = false;
          clip.apply(time);
          final y = boxOf(a.root).min.y;
          if (y < lo) (lo, loAt) = (y, time);
        }
        for (var time = 0.0; time < d + 1e-6; time += 1 / 30) {
          a.glb.model.animations[c]!.apply(math.min(time, d));
          final w = worldsOf(a.root);
          if (prev != null) step = math.max(step, _apart(prev, w));
          first ??= w;
          prev = w;
        }
        a.glb.model.animations[c]!.apply(d);
        final wrap = _apart(first!, worldsOf(a.root));
        if (lo < -0.03) {
          lines.add(
            '$c: ${(lo * 100).toStringAsFixed(1)} cm under the floor at ${loAt.toStringAsFixed(2)}s',
          );
        }
        if (lo > 0.03 && t['type'] != 'bat') {
          lines.add(
            '$c: never nearer the floor than ${(lo * 100).toStringAsFixed(1)} cm',
          );
        }
        if (x['loop'] == true && wrap > step * 1.5 + 0.005) {
          lines.add(
            '$c: loop jumps ${(wrap * 100).toStringAsFixed(1)} cm (its steps ${(step * 100).toStringAsFixed(1)})',
          );
        }
        if (step > 0.35) {
          lines.add(
            '$c: a joint moves ${(step * 100).toStringAsFixed(0)} cm in a frame',
          );
        }
        for (final e in (x['events'] as List?) ?? const []) {
          final fx = asJson(e)['effect'];
          final at = asJson(e)['at'];
          if (fx != null && !File('$root/effects/$fx.png').existsSync()) {
            lines.add('$c: cue "$fx" at $at is not in this pack');
          }
        }
      }
      // ignore: avoid_print
      print(
        '${t['name']}: ${a.glb.model.animations.length} clips\n  ${lines.join('\n  ')}',
      );
    });
  }

  test('rooms', () async {
    final names = {
      for (final t in things.where((t) => t['kind'] == 'room')) t['name'],
    };
    for (final t in things.where((t) => t['kind'] == 'room')) {
      final g = await Glb.load('$root/${t['file']}');
      final p = Place(g);
      final lines = <String>[];
      if (!names.contains(g.extras['room'])) {
        lines.add('room "${g.extras['room']}" is not its pack name');
      }
      for (final e in g.nodeExtras.entries) {
        final to = e.value['to'] ?? e.value['room'];
        if (to is String && !names.contains(to)) {
          lines.add('${e.key} leads to "$to": not in the pack');
        }
        if (e.value['mark'] != null ||
            e.value['battle'] == 'party' ||
            e.value['battle'] == 'enemy') {
          final (at, deg) = p.mark(e.key.replaceFirst('mark_', ''));
          final y = p.ground(at.x, at.z);
          final hit = p.hits(at.x, at.z, 0.2);
          lines.add(
            '${e.key} (${at.x.toStringAsFixed(2)}, ${at.y.toStringAsFixed(2)}, ${at.z.toStringAsFixed(2)}) '
            'faces ${deg.toStringAsFixed(0)}, ground ${y?.toStringAsFixed(2)}'
            '${hit == null ? '' : ', inside $hit'}',
          );
        }
        if (e.value['opening'] != null) {
          lines.add('${e.key}: ${jsonEncode(e.value['door'])}');
        }
      }
      // ignore: avoid_print
      print('${t['name']}: ${lines.join('\n  ')}');
    }
  });
}
