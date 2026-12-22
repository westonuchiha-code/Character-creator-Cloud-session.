// "Coast Road": a car chase, cut to the song's bars. Two Car Creator
// cars (a roadster and a retro coupe) race down a coast road through
// Room Creator outdoor areas, two Character Creator cast members in
// each; a kei truck coming the other way makes the near miss.
//
//   flutter test tool/chase_movie_test.dart --enable-impeller \
//     --enable-flutter-gpu --dart-define=OUT=<dir> \
//     [--dart-define=SONG=<song.wav>] [--dart-define=MAP=<song.songmap.json>] \
//     [--dart-define=SHEET=true]  (only the sheets: a frame a shot, and
//                                  the lowest cameras)
//
// Without a song map it is timed to 158 BPM. Writes coast_road.mp4 (the
// song in it), coast_road_shots.png and coast_road_low.png (the 48
// frames with the camera nearest the ground, lowest first, to check the
// road) to OUT.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart' as ck;
import 'package:clip_studio/src/drive.dart';
import 'package:clip_studio/src/render.dart' show encodeVideo;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

const _out = String.fromEnvironment('OUT');
const _song = String.fromEnvironment('SONG');
const _map = String.fromEnvironment('MAP');
const _sheetOnly = bool.fromEnvironment('SHEET');
const _crf = int.fromEnvironment('CRF', defaultValue: 31);

const fps = 30, renderW = 540, renderH = 960;

/// The song's timing: seconds a bar, the first beat, the length.
late double bar, offset, length;
double b(double bars) => offset + bars * bar;

// --- Slow motion -------------------------------------------------------------

/// Story time runs slower than the film in two places: the near miss and
/// the finish line. [story] maps film seconds to story seconds.
late List<double> _storyAt;
void _buildWarp() {
  final slow = [
    (b(35.15), b(35.85), 0.3), // the squeeze past the truck
    (b(53.8), b(54.6), 0.35), // the finish line
  ];
  double rate(double t) {
    for (final (a, z, r) in slow) {
      const ramp = 0.15;
      if (t > a - ramp && t < z + ramp) {
        if (t < a) return 1 - (1 - r) * (t - a + ramp) / ramp;
        if (t > z) return r + (1 - r) * (t - z) / ramp;
        return r;
      }
    }
    return 1;
  }

  _storyAt = [0];
  var s = 0.0;
  const n = 240;
  for (var i = 0; i < (length + 2) * n; i++) {
    s += rate(i / n) / n;
    _storyAt.add(s);
  }
}

double story(double t) {
  final f = (t * 240).clamp(0.0, _storyAt.length - 2.0);
  final i = f.floor();
  return _storyAt[i] + (_storyAt[i + 1] - _storyAt[i]) * (f - i);
}

/// The story time at film bar [bars].
double tb(double bars) => story(b(bars));

// --- The cast and the cars --------------------------------------------------

ck.CharacterDesign cast(String name) =>
    ck.castDesigns.firstWhere((d) => d.name == name);

FaceCue cue(
  double bars,
  String? mood, [
  double amount = 1,
  bool talk = false,
]) => (time: tb(bars), mood: mood, amount: amount, talk: talk);

Keys keys(List<(double, double)> barValues) =>
    Keys([for (final (k, v) in barValues) (tb(k), v)]);

late ChaseCar hero, rival, truck;

/// Plain plates: no words on the cars.
const _blank = {'plate': ''};

Future<void> _cars() async {
  hero = await ChaseCar.build(
    'hero',
    const CarDesign(
      name: 'Roadster',
      parts: {'body': 'roadster'},
      colors: {'paint': 0xFFF2C230, 'paint2': 0xFF1E1E22},
      texts: _blank,
    ),
    [cast('Redline'), cast('Cola')],
  );
  rival = await ChaseCar.build(
    'rival',
    const CarDesign(
      name: 'Retro coupe',
      parts: {'body': 'retroCoupe'},
      colors: {'paint': 0xFF3A2C5E, 'paint2': 0xFF141418},
      texts: _blank,
    ),
    [cast('Midnight'), cast('Volt')],
  );
  truck = await ChaseCar.build(
    'truck',
    const CarDesign(
      name: 'Kei truck',
      parts: {'body': 'keiTruck'},
      colors: {'paint': 0xFFE6E4DC},
      texts: _blank,
    ),
    [cast('Doc')],
  );

  // How they move. The rival's speed (m/s), the roadster's gap to it
  // (metres, + ahead), the lanes (+ right of the middle; they drive on
  // the left, so +1.9 is the other way's lane).
  final rivalSpeed = SpeedKeys([
    (tb(8), 0),
    (tb(9.5), 22),
    (tb(12), 33),
    (tb(16), 40),
    (tb(32), 42),
    (tb(40), 42),
    (tb(52), 44),
    (tb(54.6), 44),
    (tb(58.7), 9),
  ], start: -2.6);
  final gap = keys([
    (8, 0),
    (9.2, -1.5),
    (11, -5),
    (12.5, -7),
    (16, -7),
    (18.5, -4.5),
    (21, -5.5),
    (24.5, -5.5),
    (25.5, -4.5),
    (27, -4.5),
    (28.5, -2),
    (31, 0),
    (32, 0.3),
    (35.3, 0.6),
    (36.6, 4),
    (39, 5.5),
    (40, 5),
    (41.5, 3),
    (43.5, 1),
    (45, 0),
    (46.7, -0.6),
    (48.7, -1.0),
    (50.3, -0.2),
    (52.3, 0.8),
    (54.0, 2.2),
    (55.4, 3),
    (58.7, 3.5),
  ]);
  hero.along = (t) => rivalSpeed.at(t) + gap.at(t);
  rival.along = rivalSpeed.at;
  hero.lane = keys([
    (0, -1.9),
    (22, -1.9),
    (22.8, 1.0),
    (23.4, 1.0),
    (24.1, -1.6),
    (24.8, -1.9),
    (26.3, -1.9),
    (27.3, 1.9),
    (34.0, 1.9),
    (35.45, 0.05),
    (35.9, 0.05),
    (36.5, -1.9),
  ]);
  rival.lane = keys([
    (0, 1.9),
    (11, 1.9),
    (12.1, -1.9),
    (22.4, -1.9),
    (23.1, 0.6),
    (24.0, 0.6),
    (24.9, -1.9),
    (33.6, -1.9),
    (34.6, -2.35),
    (36.2, -2.35),
    (37.0, -1.9),
    (41.0, -1.9),
    (42.0, 1.9),
  ]);
  hero.launch = rival.launch = tb(8);
  // The truck: towards them in the other lane at 18 m/s, level with the
  // roadster at the squeeze; it shies to its verge as they come.
  final meet = tb(35.5);
  final at = hero.along(meet);
  truck
    ..reverse = true
    ..along = ((t) => at + 1.2 - 18 * (t - meet))
    ..lane = keys([(0, 2.05), (34.9, 2.05), (35.4, 2.6), (37, 2.6)]);

  // Faces, on the beats of the story.
  hero.rider('Redline')
    ..faces = [
      cue(0, 'determination', 0.6),
      cue(7, 'determination'),
      cue(12.1, 'annoyance', 0.9),
      cue(16, 'determination'),
      cue(23.2, 'frustration', 0.9),
      cue(25, 'determination'),
      cue(33.3, 'shock', 0.7),
      cue(34.1, 'strain'),
      cue(36.2, 'smug', 0.8),
      cue(40, 'determination'),
      cue(46.5, 'strain'),
      cue(52.4, 'resolve'),
      cue(54.3, 'triumph', 1, true),
      cue(55.2, 'triumph'),
    ]
    ..looks = keys([
      (2.6, 0),
      (3.0, -35),
      (3.7, -35),
      (4.1, 0),
      (54.6, 0),
      (55.2, -30),
    ]);
  hero.rider('Cola')
    ..faces = [
      cue(0, 'excitement', 0.7),
      cue(4, 'tease', 1, true),
      cue(5, 'smug', 0.8),
      cue(8.05, 'excitement', 1, true),
      cue(9.5, 'excitement', 0.8),
      cue(12.1, 'aghast', 0.8),
      cue(16, 'excitement'),
      cue(23.4, 'anger', 0.8, true),
      cue(25.2, 'determination', 0.6),
      cue(33.4, 'worry', 0.8),
      cue(34.0, 'terror', 1, true),
      cue(36.2, 'relief'),
      cue(37.4, 'laughter', 1, true),
      cue(38.6, 'excitement', 0.8),
      cue(46.3, 'anxiety', 0.8),
      cue(52.6, 'excitement'),
      cue(54.3, 'triumph', 1, true),
    ]
    ..looks = keys([
      (3.6, 0),
      (4.0, -60),
      (5.4, -40),
      (6.6, 0),
      (45.6, 0),
      (46.0, -70),
      (47.4, -70),
      (47.8, 0),
      (54.5, 0),
      (55.0, -60),
    ]);
  rival.rider('Midnight')
    ..faces = [
      cue(0, 'smug', 0.9),
      cue(3, 'smug'),
      cue(12.3, 'smug', 0.7),
      cue(23.2, 'mischief'),
      cue(27.5, 'annoyance', 0.5),
      cue(33.5, 'surprise', 0.8),
      cue(34.6, 'shock'),
      cue(36.0, 'stunned', 0.8),
      cue(38.0, 'anger'),
      cue(41.4, 'determination'),
      cue(46.6, 'smug'),
      cue(50.2, 'strain'),
      cue(54.4, 'annoyance'),
    ]
    ..looks = keys([
      (2.9, 0),
      (3.3, 40),
      (4.6, 15),
      (5.9, 0),
      (33.6, 0),
      (34.0, -25),
      (36.0, -25),
      (36.4, 0),
      (46.2, 0),
      (46.6, 35),
      (47.6, 35),
      (48.0, 0),
    ]);
  rival.rider('Volt')
    ..faces = [
      cue(0, 'manicGrin'),
      cue(5, 'manicGrin', 1, true),
      cue(6, 'mischief', 0.8),
      cue(14, 'laughter', 1, true),
      cue(15.2, 'tease'),
      cue(27.4, 'worry', 0.5),
      cue(33.6, 'terror', 1, true),
      cue(36.0, 'dizzy'),
      cue(38.2, 'anger', 0.8, true),
      cue(41.5, 'excitement', 1, true),
      cue(46.8, 'laughter', 1, true),
      cue(50.0, 'anxiety', 0.9),
      cue(54.4, 'sulk'),
    ]
    ..looks = keys([
      (4.6, 0),
      (5.0, 60),
      (6.4, 0),
      (13.6, 0),
      (14.0, 75),
      (15.5, 75),
      (15.9, 0),
      (33.5, 0),
      (33.9, -40),
      (36.0, -40),
      (36.4, 0),
      (54.8, 0),
      (55.3, 45),
    ]);
  truck.rider('Doc').faces = [
    cue(0, 'contentment', 0.6),
    cue(34.3, 'aghast'),
    cue(35.4, 'shock', 1, true),
    cue(36.2, 'stunned'),
  ];
}

/// Where the cars cross the finish line, and the start.
late double finishX;
const startX = 0.0;

// --- Shots -------------------------------------------------------------------

/// A shot: from film bar [at], the camera for film time t (story time s,
/// u through the shot 0..1).
typedef CamFn = void Function(Camera cam, double t, double s, double u);

class Shot {
  Shot(this.at, this.name, this.fn);
  final double at;
  final String name;
  final CamFn fn;
}

/// [local] (ahead +X, up +Y, right +Z) round [c], turned only with its
/// heading (the camera does not roll with the body).
Vector3 rel(ChaseCar c, double ahead, double up, double right) {
  final h = c.heading;
  return Vector3(
    c.position.x + ahead * math.cos(h) + right * math.sin(h),
    up,
    c.position.z - ahead * math.sin(h) + right * math.cos(h),
  );
}

/// A small hand-held shake, more at speed.
Vector3 shake(double t, ChaseCar c, double s, [double amount = 1]) {
  final k = 0.012 * amount * (0.3 + c.speed(s) / 30);
  return Vector3(
    k * math.sin(t * 37.1) * math.cos(t * 13.3),
    k * math.sin(t * 29.7 + 1),
    k * math.cos(t * 41.3) * math.sin(t * 7.9),
  );
}

void place(double s) {
  hero.place(s);
  rival.place(s);
  truck.place(s);
}

Vector3 mid(ChaseCar a, ChaseCar c) => (a.position + c.position) * 0.5;

CamFn chase(
  ChaseCar c, {
  double back = 6.5,
  double up = 1.5,
  double fov = 58,
  double right = 0,
  double ahead = 8,
}) => (cam, t, s, u) {
  aimCamera(
    cam,
    rel(c, -back, up, right) + shake(t, c, s),
    rel(c, ahead, 0.7, right * 0.3),
    fov,
  );
};

CamFn front(
  ChaseCar c, {
  double dist = 6,
  double up = 0.45,
  double fov = 50,
  double right = 0,
  double push = 0,
}) => (cam, t, s, u) {
  final d = dist - push * u;
  aimCamera(cam, rel(c, d, up, right) + shake(t, c, s), rel(c, 0, 0.7, 0), fov);
};

CamFn side(
  ChaseCar c, {
  double dist = 6,
  double up = 0.9,
  double fov = 42,
  double ahead = 0,
  double look = 0,
}) => (cam, t, s, u) {
  aimCamera(
    cam,
    rel(c, ahead, up, dist) + shake(t, c, s, 0.7),
    rel(c, look, 0.75, 0),
    fov,
  );
};

/// [who]'s head and shoulders from outside the car, [dist] metres off
/// their face, [angle] degrees round towards their own door (- towards
/// the middle of the car): the car round them in the picture.
CamFn face(
  ChaseCar c,
  String who, {
  double dist = 1.6,
  double angle = 12,
  double fov = 30,
  double dy = 0.4,
  double push = 0.15,
}) => (cam, t, s, u) {
  final r = c.rider(who);
  final head = c.head(r) - Vector3(0, 0.1, 0);
  final out = r.seat.hip.z > 0 ? 1.0 : -1.0;
  // (The coupe's driver: straight on through the windscreen, higher and
  // further off, between the pillars and over the wheel.)
  final overWheel = c == rival && r.seat.driver;
  final a = c.heading - out * (overWheel ? 0 : angle) * math.pi / 180;
  final d = (overWheel ? dist + 0.2 : dist) - push * u;
  final eye =
      head + Vector3(d * math.cos(a), overWheel ? 0.6 : dy, -d * math.sin(a));
  aimCamera(cam, eye + shake(t, c, s, 0.5), head - Vector3(0, 0.08, 0), fov);
};

/// Through [who]'s eyes, looking down the road.
CamFn pov(ChaseCar c, String who) => (cam, t, s, u) {
  final head = c.head(c.rider(who));
  final h = c.heading;
  final eye = head + Vector3(0.45 * math.cos(h), 0.1, -0.45 * math.sin(h));
  aimCamera(
    cam,
    eye + shake(t, c, s, 0.6),
    eye + Vector3(30 * math.cos(h), -0.8, -30 * math.sin(h)),
    62,
  );
};

/// Straight down from [height] over [over], the road running up the
/// picture.
CamFn top(Vector3 Function() over, ChaseCar heading, {double height = 16}) =>
    (cam, t, s, u) {
      final at = over();
      final h = heading.heading;
      final eye = at + Vector3(-0.6 * math.cos(h), height, 0.6 * math.sin(h));
      aimCamera(cam, eye, at, 50);
    };

/// A camera standing still at [eye] following [target].
CamFn fixed(Vector3 eye, Vector3 Function() target, {double fov = 50}) =>
    (cam, t, s, u) => aimCamera(cam, eye, target(), fov);

/// A wheel-height camera beside [c]'s front wheel.
CamFn wheel(ChaseCar c, {double sideSign = -1}) => (cam, t, s, u) {
  final len = c.car.model.body.length;
  aimCamera(
    cam,
    rel(c, -0.2 * len, 0.4, sideSign * 1.25) + shake(t, c, s, 0.5),
    rel(c, len * 0.6, 0.25, sideSign * 0.5),
    68,
  );
};

/// A road point [lane] across at the place [c] is at at film time [t].
Vector3 roadside(
  ChaseCar c,
  double t,
  double lane,
  double y, {
  double ahead = 0,
}) => ChaseRoad.at(c.along(story(t)) + ahead, lane, y);

/// From outside [c], looking at its cabin (its people through the glass):
/// [ahead] and [right] of its middle, [up] high.
CamFn cabin(
  ChaseCar c, {
  double ahead = 3,
  double right = 1.8,
  double up = 1.5,
  double fov = 40,
}) => (cam, t, s, u) {
  aimCamera(
    cam,
    rel(c, ahead, up, right) + shake(t, c, s, 0.6),
    rel(c, -0.1, 0.95, 0),
    fov,
  );
};

late List<Shot> shots;

void _shots() {
  Vector3 both() => mid(hero, rival);
  shots = [
    // Intro: on the line.
    Shot(0, 'crane in behind the line', (cam, t, s, u) {
      final e = u * u * (3 - 2 * u);
      aimCamera(
        cam,
        Vector3(-24 + 14 * e, 9 - 6.6 * e, 0),
        Vector3(10, 1, 0),
        50,
      );
    }),
    Shot(2, 'Redline', face(hero, 'Redline')),
    Shot(3, 'Midnight', face(rival, 'Midnight', angle: -12)),
    Shot(4, 'Cola taunts', face(hero, 'Cola', angle: -12)),
    Shot(5, 'Volt answers', face(rival, 'Volt')),
    Shot(6, 'both on the line, low', (cam, t, s, u) {
      aimCamera(cam, Vector3(9 - 2 * u, 0.4, 0), Vector3(-2.6, 0.6, 0), 52);
    }),
    Shot(7, 'Redline, tight', face(hero, 'Redline', dist: 1.25, fov: 26)),
    Shot(7.5, 'Midnight, tight', face(rival, 'Midnight', dist: 1.25, fov: 26)),
    // Build: away.
    Shot(8, 'launch from behind', fixed(Vector3(-13, 0.45, 0), both, fov: 48)),
    Shot(9, 'roadside whoosh', (cam, t, s, u) {
      final eye = ChaseRoad.at(hero.along(tb(9.6)) + 6, -7, 0.6);
      aimCamera(cam, eye, both() + Vector3(0, 0.6, 0), 52);
    }),
    Shot(10, 'Cola whoops', face(hero, 'Cola')),
    Shot(11, 'from above: the cut-in', top(both, rival, height: 15)),
    Shot(12, 'Redline, cut up', face(hero, 'Redline')),
    Shot(13, 'chase behind the roadster', chase(hero)),
    Shot(
      14,
      'Volt laughs back',
      side(rival, dist: -4.2, up: 1.2, ahead: -0.6, fov: 34),
    ),
    Shot(15, 'over the bonnet', front(hero, dist: 3.0, up: 1.35, fov: 60)),
    Shot(15.5, 'front wheel', wheel(hero)),
    // Drop: flat out.
    Shot(16, 'low chase', chase(hero, back: 5.5, up: 0.6, fov: 64)),
    Shot(17, 'side, low', side(hero, dist: -5, up: 0.5, fov: 46)),
    Shot(18, 'roadster crew', cabin(hero, ahead: 3.2, right: -1.9)),
    Shot(19, 'Redline', face(hero, 'Redline')),
    Shot(19.5, 'Midnight', face(rival, 'Midnight')),
    Shot(20, 'coupe leading', front(rival, dist: 8, up: 0.8, fov: 46)),
    Shot(21, 'coupe crew', cabin(rival, ahead: 2.6, right: -2.0)),
    Shot(22, 'the dive, blocked', chase(hero, back: 7, up: 1.9, fov: 56)),
    Shot(23, 'Redline', face(hero, 'Redline')),
    Shot(23.5, 'Midnight', face(rival, 'Midnight')),
    Shot(24, 'Cola yells', face(hero, 'Cola')),
    Shot(25, 'coupe crew, side', side(rival, dist: 3.6, up: 1.3, fov: 40)),
    Shot(26, 'low chase: out', chase(hero, back: 5.5, up: 0.6, fov: 64)),
    Shot(27, 'roadster gaining', front(hero, dist: 7, up: 0.6, push: 1.5)),
    Shot(28, 'alongside', side(hero, dist: 6, up: 0.9, fov: 46, look: -1)),
    Shot(29, 'roadster crew', cabin(hero, ahead: 2.8, right: 2.0)),
    Shot(30, 'Redline', face(hero, 'Redline')),
    Shot(30.5, 'Midnight', face(rival, 'Midnight')),
    Shot(31, 'Cola', face(hero, 'Cola')),
    Shot(31.5, 'Volt', face(rival, 'Volt')),
    // Break: the truck.
    Shot(32, 'side by side', side(hero, dist: 6, up: 1.3, fov: 40, look: -1.5)),
    Shot(33, 'Redline sees it', face(hero, 'Redline')),
    Shot(33.5, "Redline's eyes", pov(hero, 'Redline')),
    Shot(34.5, 'Cola screams', face(hero, 'Cola')),
    Shot(34.75, 'Doc', face(truck, 'Doc')),
    Shot(
      35,
      'the squeeze, from above',
      top(() => hero.position, hero, height: 13),
    ),
    Shot(35.75, 'clear', chase(hero, back: 7, up: 2.2, right: 1.5)),
    Shot(36.5, 'Midnight', face(rival, 'Midnight')),
    Shot(37, 'Volt', face(rival, 'Volt')),
    Shot(37.5, 'Cola laughs', face(hero, 'Cola')),
    Shot(38, 'Redline', face(hero, 'Redline')),
    Shot(39, 'behind the coupe', chase(rival, back: 6, up: 1.3)),
    // Final drop.
    Shot(
      40,
      'coupe in the slipstream',
      front(hero, dist: 6.5, up: 0.5, fov: 52),
    ),
    Shot(41, 'coupe pulls out', chase(rival, back: 6, up: 1.2, fov: 60)),
    Shot(42, 'Midnight', face(rival, 'Midnight')),
    Shot(42.5, 'Volt', face(rival, 'Volt')),
    Shot(43, 'Redline', face(hero, 'Redline')),
    Shot(43.5, 'Cola', face(hero, 'Cola')),
    Shot(44, 'coupe crew', cabin(rival, ahead: 3.0, right: 1.9)),
    Shot(45, 'between them', (cam, t, s, u) {
      final m = both();
      final h = hero.heading;
      final eye = m + Vector3(-5 * math.cos(h), 0.8, 5 * math.sin(h));
      aimCamera(
        cam,
        eye + shake(t, hero, s),
        m + Vector3(12 * math.cos(h), 0.5, -12 * math.sin(h)),
        60,
      );
    }),
    Shot(46, 'Cola stares', face(hero, 'Cola', angle: -12)),
    Shot(46.5, 'Midnight stares', face(rival, 'Midnight', angle: -12)),
    Shot(47, 'side, low', side(hero, dist: -5.5, up: 0.6, fov: 46, look: 1)),
    Shot(
      48,
      'Cola, the coupe beyond',
      side(hero, dist: -3.4, up: 1.25, fov: 42),
    ),
    Shot(49, 'coupe ahead', front(rival, dist: 7, up: 0.7, fov: 50)),
    Shot(50, 'Redline', face(hero, 'Redline', dist: 1.25, fov: 26)),
    Shot(50.5, 'Midnight', face(rival, 'Midnight', dist: 1.25, fov: 26)),
    Shot(51, 'Cola', face(hero, 'Cola')),
    Shot(51.5, 'Volt', face(rival, 'Volt')),
    Shot(52, 'both crews, from ahead', (cam, t, s, u) {
      final m = both();
      final h = hero.heading;
      aimCamera(
        cam,
        m + Vector3(7 * math.cos(h), 1.5, -7 * math.sin(h)) + shake(t, hero, s),
        m + Vector3(0, 0.9, 0),
        44,
      );
    }),
    Shot(53, 'front wheel', wheel(hero)),
    Shot(53.5, 'Redline', face(hero, 'Redline', dist: 1.25, fov: 26)),
    Shot(53.75, 'the line', (cam, t, s, u) {
      aimCamera(
        cam,
        ChaseRoad.at(finishX + 2, -6.5, 0.35),
        ChaseRoad.at(finishX, 0, 0.7),
        56,
      );
    }),
    Shot(55, 'Cola', face(hero, 'Cola', angle: -12)),
    Shot(55.5, 'Midnight', face(rival, 'Midnight')),
    Shot(56, 'crane up', (cam, t, s, u) {
      final e = u * u * (3 - 2 * u);
      final m = both();
      final h = hero.heading;
      aimCamera(
        cam,
        m + Vector3(-9 * math.cos(h), 1.2 + 9 * e, 9 * math.sin(h)),
        m + Vector3(14 * math.cos(h), 1 + 6 * e, -14 * math.sin(h)),
        52,
      );
    }),
  ];
}

// --- Rendering ---------------------------------------------------------------

late ChaseWorld world;
final _renderer = GpuRenderer();
final _cam = Camera(near: 0.05);

int shotAt(double t) {
  var k = 0;
  for (var i = 0; i < shots.length; i++) {
    if (b(shots[i].at) <= t + 1e-6) k = i;
  }
  return k;
}

Future<Uint8List> frame(int i) async {
  final t = i / fps;
  final s = story(t);
  place(s);
  final k = shotAt(t);
  final start = b(shots[k].at);
  final end = k + 1 < shots.length ? b(shots[k + 1].at) : length;
  shots[k].fn(_cam, t, s, ((t - start) / (end - start)).clamp(0.0, 1.0));
  world.follow(_cam.position);
  await GpuRenderer.prepare();
  final img = await _renderer.renderImage(
    world.scene,
    _cam,
    RenderOptions(lowRes: 480, drawDistance: 400),
    width: renderW,
    height: renderH,
  );
  final px = await imageBytes(img);
  img.dispose();
  return px;
}

/// The frame in the middle of each shot.
List<int> shotFrames() => [
  for (final (k, s) in shots.indexed)
    (((b(s.at) + (k + 1 < shots.length ? b(shots[k + 1].at) : length)) / 2) *
            fps)
        .floor(),
];

/// The [count] frames with the camera nearest the ground (every fifth
/// frame looked at), lowest first.
List<int> lowFrames(int count) {
  final h = <(double, int)>[];
  for (var i = 0; i < length * fps; i += 5) {
    final t = i / fps;
    final s = story(t);
    place(s);
    final k = shotAt(t);
    final start = b(shots[k].at);
    final end = k + 1 < shots.length ? b(shots[k + 1].at) : length;
    shots[k].fn(_cam, t, s, ((t - start) / (end - start)).clamp(0.0, 1.0));
    h.add((_cam.position.y, i));
  }
  h.sort((x, y) => x.$1.compareTo(y.$1));
  return [for (final (_, i) in h.take(count)) i];
}

Future<void> sheet(String file, List<int> frames) async {
  const cw = 135, ch = 240, cols = 12;
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec);
  for (final (k, f) in frames.indexed) {
    final px = await frame(f);
    final buf = await ui.ImmutableBuffer.fromUint8List(px);
    final desc = ui.ImageDescriptor.raw(
      buf,
      width: renderW,
      height: renderH,
      pixelFormat: ui.PixelFormat.rgba8888,
    );
    final img = (await (await desc.instantiateCodec()).getNextFrame()).image;
    canvas.drawImageRect(
      img,
      ui.Rect.fromLTWH(0, 0, renderW * 1.0, renderH * 1.0),
      ui.Rect.fromLTWH(
        (k % cols) * cw * 1.0,
        (k ~/ cols) * ch * 1.0,
        cw - 2.0,
        ch - 2.0,
      ),
      ui.Paint()..filterQuality = ui.FilterQuality.medium,
    );
  }
  final rows = (frames.length / cols).ceil();
  final out = await rec.endRecording().toImage(cw * cols, ch * rows);
  final png = await out.toByteData(format: ui.ImageByteFormat.png);
  File(file).writeAsBytesSync(png!.buffer.asUint8List());
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('coast road', () async {
    if (_out.isEmpty) fail('Give --dart-define=OUT=<dir>');
    Directory(_out).createSync(recursive: true);
    // The song's timing (158 BPM until a song map is given).
    bar = 240 / 158;
    offset = 0;
    length = 89.2;
    if (_map.isNotEmpty) {
      final j = jsonDecode(File(_map).readAsStringSync()) as Map;
      bar = 240 / (j['bpm'] as num);
      offset = ((j['offset'] as num?) ?? 0).toDouble();
      length = ((j['length'] as num?) ?? length).toDouble();
    }
    _buildWarp();
    final watch = Stopwatch()..start();
    await _cars();
    finishX = hero.along(tb(54.15)) + hero.car.model.body.length / 2;
    world = await ChaseWorld.build(lines: [startX, finishX]);
    for (final c in [hero, rival, truck]) {
      world.scene.root.add(c.car.root);
      await c.prepareFaces();
    }
    _shots();
    stdout.writeln(
      'ready in ${watch.elapsedMilliseconds} ms; '
      '${shots.length} shots, finish at ${finishX.round()} m',
    );
    // The near miss: the gaps either side of the roadster.
    final m = tb(35.5);
    place(m);
    stdout.writeln(
      'squeeze: roadster lane ${hero.lane.at(m).toStringAsFixed(2)}'
      ', coupe ${rival.lane.at(m).toStringAsFixed(2)}, truck '
      '${truck.lane.at(m).toStringAsFixed(2)}',
    );
    await sheet(p.join(_out, 'coast_road_shots.png'), shotFrames());
    await sheet(p.join(_out, 'coast_road_low.png'), lowFrames(48));
    stdout.writeln('sheet in ${watch.elapsedMilliseconds} ms');
    if (_sheetOnly) return;
    await encodeVideo(
      out: p.join(_out, 'coast_road.mp4'),
      count: (length * fps).floor(),
      frame: frame,
      width: renderW,
      height: renderH,
      outWidth: 1080,
      outHeight: 1920,
      fps: fps,
      wav: _song.isEmpty ? null : _song,
      crf: _crf,
      log: stdout.writeln,
    );
    stdout.writeln('done in ${watch.elapsedMilliseconds} ms');
  }, timeout: const Timeout(Duration(hours: 3)));
}
