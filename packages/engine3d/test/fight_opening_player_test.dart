// The fight openings' player: all it is given is a decoded file.
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

const _file = <String, Object?>{
  'format': 'fight-openings/1',
  'defaults': {'wild_day': 'paper', 'warden': 'record'},
  'openings': [
    {
      'name': 'paper',
      'suits': {
        'foes': ['wild'],
        'times': ['day'],
        'places': ['grass', 'any'],
      },
      'seconds': 1.0,
      'swapAt': 0.5,
      'sheet': {
        'image': 'paper.png',
        'frameWidth': 160,
        'frameHeight': 120,
        'frameCount': 25,
        'columns': 8,
        'rows': 4,
        'fps': 24.0,
        'fit': 'cover',
        'filter': 'nearest',
      },
      'picture': {
        'shake': [
          [0.0, 0.0],
          [0.5, 0.02],
        ],
        'zoom': [
          [0.0, 1.0],
          [1.0, 1.2],
        ],
        'flash': [
          [0.5, 0.0],
          [0.75, 1.0],
        ],
        'flashColour': '#ffd0e6',
        'tint': [
          [0.0, 0.5],
        ],
        'tintColour': '#000000',
      },
    },
    {
      'name': 'cave',
      'suits': {
        'foes': ['wild'],
        'times': ['day', 'night'],
        'places': ['cave'],
      },
      'seconds': 1.2,
      'swapAt': 0.6,
      'sheet': {
        'image': 'cave.png',
        'frameWidth': 160,
        'frameHeight': 120,
        'frameCount': 30,
        'columns': 8,
        'rows': 4,
        'fps': 24.0,
        'fit': 'cover',
      },
      'picture': <String, Object?>{},
    },
    {
      'name': 'record',
      'suits': {
        'foes': ['warden'],
        'times': ['day', 'night'],
        'places': ['any'],
      },
      'seconds': 1.2,
      'swapAt': 0.7,
      'sheet': {
        'image': 'record.png',
        'frameWidth': 160,
        'frameHeight': 120,
        'frameCount': 30,
        'columns': 8,
        'rows': 4,
        'fps': 24.0,
        'fit': 'cover',
      },
    },
  ],
};

void main() {
  final all = FightOpenings(_file);

  test('names, defaults and what suits', () {
    expect(all.names, ['paper', 'cave', 'record']);
    expect(all.defaults['warden'], 'record');
    expect(all['nothing'], isNull);
    String first(String foe, {String? time, String? place}) =>
        all.suiting(foe: foe, time: time, place: place).first.name;
    expect(first('warden'), 'record');
    expect(first('wild', time: 'day', place: 'cave'), 'cave');
    expect(first('wild', time: 'day', place: 'grass'), 'paper');
    // (One for any place also does where no other is made for it.)
    expect(first('wild', time: 'day', place: 'town'), 'paper');
    expect(all.suiting(foe: 'wild', time: 'night', place: 'town'), isEmpty);
    expect(all.suiting(foe: 'rare'), isEmpty);
  });

  test('the frame, the swap and the end', () {
    final o = all['paper']!;
    expect(o.image, 'paper.png');
    expect(o.nearest, isTrue);
    expect(o.at(0).frame, 0);
    expect(o.at(0).swapped, isFalse);
    expect(o.at(0.49).swapped, isFalse);
    expect(o.at(0.5).swapped, isTrue);
    expect(o.at(0.5).frame, 12);
    expect(o.at(0.99).frame, 23);
    expect(o.at(0.99).done, isFalse);
    final end = o.at(1.0);
    expect(end.done, isTrue);
    expect(end.swapped, isTrue);
    expect(end.frame, -1);
    expect(end.zoom, 1);
    expect(end.multiply, (1.0, 1.0, 1.0));
  });

  test('what the picture underneath does', () {
    final o = all['paper']!;
    expect(o.at(0.5).zoom, closeTo(1.1, 1e-9));
    expect(o.at(0.25).flash, 0);
    expect(o.at(0.625).flash, closeTo(0.5, 1e-9));
    expect(o.at(0.625).flashColour, 0xffd0e6);
    expect(o.at(0.3).multiply, (0.5, 0.5, 0.5));
    final n = o.at(0.25);
    expect(n.shakeX.abs(), lessThanOrEqualTo(0.01 + 1e-9));
    expect(n.shakeY.abs(), lessThanOrEqualTo(0.01 + 1e-9));
    expect(n.shakeX != 0 || n.shakeY != 0, isTrue);
    // One with no tracks leaves the picture alone.
    final plain = all['record']!.at(0.3);
    expect(plain.zoom, 1);
    expect(plain.flash, 0);
    expect(plain.shakeX, 0);
    expect(plain.multiply, (1.0, 1.0, 1.0));
  });

  test('a frame is cut to the shape of the screen', () {
    final o = all['paper']!;
    // As it is on a 4:3 screen.
    expect(o.source(0, 640, 480), (0.0, 0.0, 160.0, 120.0));
    // Frame 9: second row, second column.
    expect(o.source(9, 640, 480), (160.0, 120.0, 160.0, 120.0));
    // A wide screen loses top and bottom.
    final (l, t, w, h) = o.source(9, 1600, 900);
    expect((l, w), (160.0, 160.0));
    expect(h, closeTo(90, 1e-9));
    expect(t, closeTo(135, 1e-9));
    // A phone's upper half loses the sides.
    final (pl, pt, pw, ph) = o.source(0, 540, 540);
    expect((pt, ph), (0.0, 120.0));
    expect(pw, closeTo(120, 1e-9));
    expect(pl, closeTo(20, 1e-9));
  });
}
