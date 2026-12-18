/// The clip's choreography and camera: dances laid on the song's bars, and
/// vertical shots that cut on the beat (the first person in the cast is
/// the star and gets most of them).
library;

import 'dart:math' as math;

import 'package:puppet_stage/clip_api.dart';

import 'export_figure.dart';
import 'recipe.dart';

/// Puppet Stage's own grooves (made at 86 BPM).
const grooves = [
  'twoStep', 'headbang', 'robot', 'armWave', 'fistPump', 'sway', 'stomp', //
  'shimmy', 'lean', 'clapHigh', 'bounce', 'squatLow', 'stance', 'rap', 'rap2',
];

/// The hip hop steps (made at 100 BPM, on the beat).
List<String> get hipHopSteps => danceOrder;

/// Someone on the set, with how tall they stand (metres).
typedef Dancer = ({Actor actor, double height, Object? dances});

/// How fast [id] plays to fit [beat] seconds a beat (as the music video
/// director fits them).
/// [duration]: the move's own length (null: Puppet Stage's).
double rateFor(String id, double beat, {double? duration}) {
  final d = duration ?? moveById(id)?.duration ?? 0;
  if (d <= 0) return 1;
  final beats = danceBeats[id] ?? math.max(1, (d / beat).round());
  return d / (beats * beat);
}

/// Every move a recipe may name.
bool isMove(String id) => moveById(id) != null;

class ClipPlanner {
  ClipPlanner(this.map, this.recipe) : _r = math.Random(recipe.seed);
  final SongMap map;
  final Recipe recipe;
  final math.Random _r;

  double get beat => map.barSeconds / 4;

  /// The people's figures: a character export's own clips are moves too
  /// (by their names, or `own:<clip>`), at their own lengths.
  Map<Actor, Figure> figures = const {};

  /// The length of [id] as [a]'s figure plays it (null: not its clip).
  double? _ownLength(Actor a, String id) {
    final f = figures[a];
    if (f is! ExportFigure) return null;
    final c = f.clipFor(id);
    return c == null ? null : f.clipLength(c)?.$1;
  }

  bool _isMove(Actor a, String id) =>
      _ownLength(a, id) != null || (!id.startsWith(ownPrefix) && isMove(id));

  /// The dances that fit this tempo from [pool] (played at 0.7..1.4 times
  /// their own speed), or all of them if none do.
  List<String> _fitting(List<String> pool) {
    final ok = [
      for (final id in pool)
        if (isMove(id) && (rateFor(id, beat) - 1).abs() < 0.4) id,
    ];
    return ok.isEmpty
        ? [
            for (final id in pool)
              if (isMove(id)) id,
          ]
        : ok;
  }

  /// The move list a "dances" value means.
  List<String> _named(Object? d, Actor a) {
    if (d is List) {
      final ids = [for (final x in d) '$x'];
      final bad = ids.where((id) => !_isMove(a, id)).toList();
      if (bad.isNotEmpty) {
        throw FormatException('dances: no move called ${bad.join(', ')}');
      }
      return ids;
    }
    return switch (d) {
      'grooves' => _fitting(grooves),
      'hiphop' => _fitting(hipHopSteps),
      null || 'auto' => const [],
      _ =>
        _isMove(a, '$d')
            ? ['$d']
            : throw FormatException('dances: no move or group called "$d"'),
    };
  }

  /// Lays every dancer's moves on the bars: a new dance every two bars
  /// (every bar when it hits hard). Named lists play in turn; "auto"
  /// picks grooves on quiet bars and hip hop steps on loud ones.
  void choreograph(List<Dancer> cast) {
    final soft = _fitting(grooves), hard = _fitting(hipHopSteps);
    final shared = <int, String>{};
    for (final (i, d) in cast.indexed) {
      final a = d.actor..actions.clear();
      final mine = _named(d.dances ?? recipe.dances, a);
      if (map.offset > 0.01) {
        a.actions.add(
          Action(ActionType.move, move: 'bounce', seconds: map.offset),
        );
      }
      var b = 0, turn = 0;
      String? last;
      while (b < map.bars.length) {
        final e = map.bars[b].energy;
        final len = math.min(e > 0.8 ? 1 : 2, map.bars.length - b);
        String move;
        if (recipe.sync && i > 0 && shared[b] != null) {
          move = shared[b]!;
        } else if (mine.isNotEmpty) {
          move = mine[turn++ % mine.length];
        } else {
          final pool = e > 0.55 || _r.nextDouble() < 0.3 ? hard : soft;
          move = pool[_r.nextInt(pool.length)];
          if (move == last && pool.length > 1) {
            move = pool[_r.nextInt(pool.length)];
          }
        }
        shared[b] ??= move;
        a.actions.add(
          Action(
            ActionType.move,
            move: move,
            seconds: len * map.barSeconds,
            rate: rateFor(move, beat, duration: _ownLength(a, move)),
          ),
        );
        last = move;
        b += len;
      }
    }
  }

  /// Shots for a [width]x[height] picture, cutting every
  /// [CameraStyle.cutBeats] beats (twice as fast on loud bars).
  List<Shot> shoot(List<Dancer> cast, double width, double height) {
    final aspect = width / height;
    final shots = <Shot>[];
    final cam = recipe.camera;
    var t = 0.0;
    var lastKind = '';
    final group = cast.length > 1;
    const kinds = ['full', 'medium', 'close', 'low', 'side', 'high'];
    final end = map.seconds;
    while (t < end - 0.05) {
      final bar = ((t - map.offset) / map.barSeconds).floor().clamp(
        0,
        map.bars.length - 1,
      );
      final e = map.bars.isEmpty ? 0.5 : map.bars[bar].energy;
      final beats = e > 0.8 && cam.cutBeats > 1
          ? cam.cutBeats ~/ 2
          : cam.cutBeats;
      // The first shot runs until the first beat after the song's offset.
      final len = shots.isEmpty && map.offset > 0.05
          ? map.offset + beats * beat
          : beats * beat;
      var kind = shots.isEmpty
          ? (group ? 'wide' : 'full')
          : [
              ...kinds,
              if (group) ...['wide', 'wide'],
            ][_r.nextInt(kinds.length + (group ? 2 : 0))];
      if (kind == lastKind) kind = group && kind != 'wide' ? 'wide' : 'medium';
      lastKind = kind;
      // The star (first in the cast) gets most of the singles.
      final who = kind == 'wide'
          ? null
          : cast[!group || _r.nextDouble() < 0.6
                ? 0
                : 1 + _r.nextInt(cast.length - 1)];
      shots.add(_frame(t, kind, who, cast, aspect, top, bottom));
      subjects.add([
        if (who == null) ...cast.map((d) => d.actor) else who.actor,
      ]);
      // Close shots follow the head (it sways most), medium ones the chest.
      anchors.add(switch (kind) {
        'close' => 'head',
        'medium' => 'chest',
        _ => 'hips',
      });
      t += len;
    }
    return shots;
  }

  /// Who each shot of [shoot] films (the camera follows them).
  final subjects = <List<Actor>>[];

  /// The joint each shot keeps centred.
  final anchors = <String>[];

  /// Room to keep clear for a caption at the top and the bottom of the
  /// picture (0..1 of its height), set before [shoot].
  double top = 0, bottom = 0;

  Shot _frame(
    double time,
    String kind,
    Dancer? who,
    List<Dancer> cast,
    double aspect,
    double top,
    double bottom,
  ) {
    final people = who == null ? cast : [who];
    final xs = people.map((d) => d.actor.x);
    final sx = (xs.reduce(math.min) + xs.reduce(math.max)) / 2;
    final sz =
        people.map((d) => d.actor.z).reduce((a, b) => a + b) / people.length;
    final h = people.map((d) => d.height).reduce(math.max);
    // (Room for arms out and steps to the side.)
    final span = xs.reduce(math.max) - xs.reduce(math.min) + 1.4;
    // (camera height, look-at height, picture height to fill, fov, angle)
    final side = (_r.nextBool() ? 1 : -1) * (5 + _r.nextDouble() * 15);
    var (cy, ty, fill, fov, ang) = switch (kind) {
      'medium' => (h * 0.8, h * 0.72, h * 0.62, 42.0, side),
      'close' => (h * 0.9, h * 0.86, h * 0.36, 38.0, side * 0.4),
      'low' => (0.3, h * 0.58, h * 1.3, 68.0, side),
      'high' => (h * 1.7, h * 0.4, h * 1.35, 50.0, side * 1.5),
      'side' => (h * 0.6, h * 0.52, h * 1.15, 44.0, side.sign * 42.0),
      _ => (h * 0.6, h * 0.5, h * 1.22, 44.0, side * 0.5),
    };
    // Keep the caption's strip clear: the picture grows to leave room, and
    // the dancers sit in the part of it below (or above) the words.
    final free = (1 - top - bottom).clamp(0.4, 1.0);
    if (free < 1) {
      final view = fill / free;
      final upper = ty + fill / 2 + top * view;
      ty = upper - view / 2;
      fill = view;
    }
    final tanV = math.tan(fov * math.pi / 360);
    var dist = (fill / 2) / tanV;
    if (kind == 'wide' || kind == 'full') {
      dist = math.max(dist, (span / 2) / (tanV * aspect));
    }
    final a = ang * math.pi / 180;
    final x = sx + math.sin(a) * dist, z = sz + math.cos(a) * dist;
    final (yaw, pitch) = aim((
      x: x,
      y: cy,
      z: z,
      tx: sx,
      ty: ty,
      tz: sz,
      fov: fov,
    ));
    // A slow push in or a slide round the dancers until the next cut.
    List<double>? endAt;
    final drift = _r.nextInt(3);
    if (drift > 0 && kind != 'close') {
      final double ex, ez;
      if (drift == 1) {
        ex = sx + (x - sx) * 0.85;
        ez = sz + (z - sz) * 0.85;
      } else {
        final b = a + (_r.nextBool() ? 1 : -1) * 0.22;
        ex = sx + math.sin(b) * dist;
        ez = sz + math.cos(b) * dist;
      }
      final (y2, p2) = aim((
        x: ex,
        y: cy,
        z: ez,
        tx: sx,
        ty: ty,
        tz: sz,
        fov: fov,
      ));
      endAt = [ex, cy, ez, y2, p2];
    }
    return Shot(time, x, cy, z, yaw, pitch, fov: fov, end: endAt);
  }
}

/// Where the dancers stand: side by side, a little apart, facing front
/// (the star in the middle when there are three or more).
List<(double, double)> lineUp(int n) => [
  for (var i = 0; i < n; i++)
    (
      (n >= 3 ? _middleOut(i) : i - (n - 1) / 2) * 0.85,
      i == 0 || n < 3 ? 0.0 : -0.4,
    ),
];

double _middleOut(int i) =>
    i == 0 ? 0 : (i.isOdd ? -(i + 1) ~/ 2 : i ~/ 2).toDouble();

/// The camera's beat-driven extras at [t]: a zoom punch on each beat
/// (stronger on the bar) and a hand-held sway.
({double fov, double yaw, double pitch, double dy}) cameraFx(
  SongMap map,
  CameraStyle style,
  double t,
) {
  final beat = map.barSeconds / 4;
  var fov = 1.0;
  if (style.punch > 0 && t >= map.offset) {
    final n = ((t - map.offset) / beat).floor();
    final since = t - map.offset - n * beat;
    final k = math.exp(-since / 0.11);
    final down = n % 4 == 0;
    fov = 1 - style.punch * (down ? 0.16 : 0.07) * k;
  }
  final s = style.sway;
  final phase = (t - map.offset) / beat * 2 * math.pi;
  return (
    fov: fov,
    yaw: s * 0.014 * (math.sin(t * 1.3) + 0.5 * math.sin(t * 2.9 + 1)),
    pitch: s * 0.011 * (math.sin(t * 1.7 + 2) + 0.4 * math.sin(t * 3.7)),
    dy: s * 0.012 * math.sin(phase),
  );
}
