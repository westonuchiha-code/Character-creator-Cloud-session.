import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:clip_studio/clip_studio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

/// A click on every beat at [bpm] (louder on the bar), [seconds] long,
/// starting [lead] seconds in.
Int16List clicks(double bpm, double seconds, {double lead = 0.25}) {
  final n = (seconds * 44100).round();
  final pcm = Int16List(n * 2);
  final beat = 60 / bpm;
  for (var b = 0; lead + b * beat < seconds; b++) {
    final s = ((lead + b * beat) * 44100).round();
    final loud = b % 4 == 0 ? 20000 : 11000;
    for (var k = 0; k < 2000 && s + k < n; k++) {
      final v = (math.sin(k * 0.3) * loud * math.exp(-k / 400)).round();
      pcm[(s + k) * 2] = v;
      pcm[(s + k) * 2 + 1] = v;
    }
  }
  return pcm;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory dir;
  setUpAll(() {
    dir = Directory.systemTemp.createTempSync('clip_test');
    writeWav(p.join(dir.path, 'clicks.wav'), clicks(120, 6), fadeOut: 0);
  });
  tearDownAll(() => dir.deleteSync(recursive: true));

  test('finds the tempo and first beat of a click track', () {
    final (bpm, offset) = findBeat(clicks(120, 6));
    expect(bpm, closeTo(120, 1.5));
    expect(offset % 0.5, closeTo(0.25, 0.03));
  });

  test('the song is optional: a bpm alone is enough', () {
    final r = Recipe.fromJson({
      'song': {'bpm': 100},
      'cast': ['Yaba'],
    }, 'n.json');
    expect(r.song, isNull);
    expect(r.bpm, 100);
    expect(r.length, 15);
    expect(
      Recipe.fromJson({
        'cast': ['Yaba'],
      }, 'n.json').song,
      isNull,
    );
  });

  test('a recipe parses, with sensible defaults', () {
    final r = Recipe.fromJson({
      'song': {'file': 'clicks.wav', 'length': 4},
      'cast': [
        {'kind': 'girl'},
        'Yaba',
      ],
      'camera': {'style': 'hype', 'sway': 0.2},
      'caption': 'hello',
    }, p.join(dir.path, 'x.json'));
    expect(r.cast[1].preset, 'Yaba');
    expect(r.camera.cutBeats, 1);
    expect(r.camera.sway, 0.2);
    expect(r.look, 'ps1');
    expect(r.audio, isFalse, reason: 'clips are silent unless asked');
    final timed = Recipe.fromJson({
      'song': {'file': 'a.wav', 'start': 10, 'songOffset': 10.5},
      'cast': ['Yaba'],
    }, 'z.json');
    expect(timed.offset, closeTo(0.5, 1e-9));
    expect(timed.caption, isNull);
    expect(r.resolve(r.out), p.join(dir.path, 'x.mp4'));
    expect(
      () => Recipe.fromJson({'song': 'a.wav', 'cast': []}, 'y.json'),
      throwsFormatException,
    );
    expect(
      () => Recipe.fromJson({
        'song': 'a.wav',
        'cast': [
          {'kind': 'girl', 'glb': 'Lucy'},
        ],
      }, 'y.json'),
      throwsFormatException,
    );
  });

  test('a recipe renders frames on the beat', () async {
    final file = p.join(dir.path, 'duo.json');
    final r = Recipe.fromJson({
      'song': {'file': 'clicks.wav', 'length': 4},
      'cast': [
        {
          'kind': 'girl',
          'dances': ['runningMan', 'twoStep'],
        },
        {'kind': 'robot'},
      ],
      'set': 'street',
      'size': [108, 192],
      'caption': 'test',
    }, file);
    final job = await ClipJob.prepare(r);
    expect(job.map.bpm, closeTo(120, 1.5));
    expect(job.movie.shots.length, greaterThan(1));
    final star = job.dancers.first.actor;
    expect(star.actions.map((a) => a.move), contains('runningMan'));
    final total = star.actions.fold<double>(0, (s, a) => s + a.seconds);
    expect(total, greaterThanOrEqualTo(4 - 1e-6));
    for (final i in [0, 30, 90]) {
      final px = await job.frame(i);
      expect(px.length, 108 * 192 * 4);
      expect(px.toSet().length, greaterThan(8), reason: 'frame $i is flat');
    }
  });

  test('a scene: spots, timed actions, a locked door and its shots', () async {
    final file = p.join(Directory.systemTemp.path, 'scene_test.json');
    final j = {
      'kind': 'scene',
      'set': 'street',
      'size': [108, 192],
      'props': [
        {
          'prop': 'officeFront',
          'at': [0, -7.08],
        },
      ],
      'spots': {
        'handle': [0.16, -6.3, 180],
        'curb': [0, -4.03, 0],
      },
      'cast': [
        {
          'name': 'Ann',
          'kind': 'woman',
          'at': [-0.6, -5.6],
          'holds': 'cup',
        },
        {
          'name': 'Bob',
          'kind': 'man',
          'at': [0.8, -5.4],
          'facing': 'Ann',
        },
      ],
      'actions': {
        'Ann': [
          {'walk': 'handle'},
          {'at': 2, 'move': 'tryDoor', 'mood': 'shock'},
          {'face': 'Bob'},
          {'walk': 'curb'},
          {'move': 'sitCurb'},
        ],
        'Bob': [
          {'at': 1, 'move': 'shrug', 'talk': true},
        ],
        'officeFront0': [
          {'at': 5, 'door': 'open', 'seconds': 0.6},
        ],
      },
      'shots': [
        {'length': 2, 'subject': 'group', 'framing': 'wide', 'push': 0.1},
        {'length': 1.5, 'subject': 'Ann', 'framing': 'close'},
        {'length': 1.5, 'subject': 'Ann', 'framing': 'ots', 'from': 'Bob'},
        {'length': 3, 'subject': 'Bob', 'framing': 'medium'},
        {'length': 1, 'subject': 'Ann', 'hold': true, 'push': 0.3},
      ],
    };
    expect(SceneRecipe.isScene(j), isTrue);
    expect(SceneRecipe.isScene({'cast': []}), isFalse);
    final r = SceneRecipe.fromJson(j, file);
    expect(r.length, 9);
    expect(r.shots.last.framing, 'face');
    expect(r.shots.last.push, 0);
    expect(
      () => SceneRecipe.fromJson({
        ...j,
        'shots': [
          {'length': 1, 'framing': 'sideways'},
        ],
      }, file),
      throwsFormatException,
    );
    final job = await SceneJob.prepare(r);
    final ann = job.actors['Ann']!, bob = job.actors['Bob']!;
    // Bob starts facing Ann (to his left, -X).
    expect(bob.facing, lessThan(-45));
    final tries = ann.actions.where((a) => a.move == 'tryDoor').single;
    expect(tries.mood, 'shock');
    // The 'at' put a wait in, and the door rattles while she tugs.
    final door = job.actors.values.firstWhere((a) => a.prop != null);
    expect(door.actions.map((a) => a.move), contains('rattle'));
    // ...and swings open at 5 s, staying open.
    expect(door.actions.map((a) => a.move), contains('doorOpening'));
    expect(door.actions.last.move, 'doorOpen');
    expect(job.cameras.length, 5);
    expect(job.cameras[0].$2, isNotNull, reason: 'the push in');
    for (final i in [0, 75, 200]) {
      final px = await job.frame(i);
      expect(px.length, 108 * 192 * 4);
      expect(px.toSet().length, greaterThan(8), reason: 'frame $i is flat');
    }
    job.dispose();
  });
}
