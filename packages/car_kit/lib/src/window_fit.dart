/// What a game needs of the side windows that wind down: each one's
/// part, the opening it leaves, and whether someone sitting beside it
/// can put an arm and their head out through it (a marker, for the game
/// to read: nothing is refused). Pure: no Flutter.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart' show Vector3;

import 'fit_markers.dart' show creatorHeights;
import 'model.dart';
import 'parts/interior.dart' show CarSeat;
import 'seating.dart' show Sitter;
import 'windows.dart';

/// How much room an arm takes through an opening, and round a head (its
/// hair pressed flat), over their own size.
const windowArmRoom = 0.11, windowHeadGap = 0.03;

/// A head's height and width, of the person's height (chin to crown,
/// ear to ear).
const _headTall = 0.135, _headWide = 0.095;

/// How far someone leaning out of a window can duck their head, of
/// their height; how far ahead of or behind their hips they can lean.
const _duck = 0.07, _reach = 0.22;

/// How far over their shoulder someone can lift an elbow to put it on a
/// window's edge, of their height.
const _lift = 0.06;

double _mm(double v) => (v * 1000).round() / 1000;
List<double> _v(Vector3 v) => [_mm(v.x), _mm(v.y), _mm(v.z)];

/// The seat beside [w] in [seats]: on its side of the car, the nearest
/// along it to the opening's middle (null: none on that side within
/// reach of it).
CarSeat? windowSeat(CarWindow w, List<CarSeat> seats) {
  final o = w.opening;
  final x0 = math.min(o[1].x, o[2].x), x1 = math.max(o[0].x, o[3].x);
  final mid = (x0 + x1) / 2;
  CarSeat? best;
  for (final s in seats) {
    if (s.hip.z * w.out.z <= 0) continue;
    if (s.hip.x < x0 - 0.25 || s.hip.x > x1 + 0.25) continue;
    if (best == null || (s.hip.x - mid).abs() < (best.hip.x - mid).abs()) {
      best = s;
    }
  }
  return best;
}

/// Whether someone [height] tall in [seat] (as it is built: not set
/// down or back) can put an arm, and their head, out through [w] fully
/// open, and what is in the way if not.
({bool arm, bool head, List<String> conflicts}) windowLeanOut(
  CarWindow w,
  CarSeat seat,
  double height,
) {
  final p = Sitter.ofHeight(height);
  final o = w.opening;
  final (wide, tall) = w.openingSize;
  final foot = math.max(o[0].y, o[1].y), top = math.min(o[2].y, o[3].y);
  final x0 = math.max(o[1].x, o[2].x), x1 = math.min(o[0].x, o[3].x);
  final up = math.cos(seat.recline);
  final shoulder = seat.hip.y + (p.shoulderY - p.hipsY) * up;
  final crown = seat.hip.y + (p.neckY - p.hipsY) * up + (height - p.neckY);
  final chin = crown - _headTall * height;
  final conflicts = <String>[];
  // An arm: over the glass's edge no higher than an elbow lifts, under
  // the frame's top no lower than the elbow hangs.
  final elbow = shoulder - p.upperArm;
  var arm = true;
  if (tall < windowArmRoom || wide < windowArmRoom * 2) {
    arm = false;
    conflicts.add('openingTooSmallForArm');
  } else if (foot > shoulder + _lift * height) {
    arm = false;
    conflicts.add('glassEdgeAboveShoulder');
  } else if (top < elbow + windowArmRoom) {
    arm = false;
    conflicts.add('frameBelowElbow');
  }
  // A head: it fits the opening, the glass's edge is not over the chin
  // (no one rises out of a seat), the frame's top is not so low that
  // ducking does not get under it, and a pillar is not beside it.
  var head = true;
  final needTall = _headTall * height + windowHeadGap;
  final needWide = _headWide * height + windowHeadGap * 2;
  if (tall < needTall || wide < needWide) {
    head = false;
    conflicts.add('openingTooSmallForHead');
  } else if (foot > chin) {
    head = false;
    conflicts.add('glassEdgeAboveChin');
  } else if (top < crown - _duck * height + windowHeadGap) {
    head = false;
    conflicts.add('frameBelowHead');
  } else if (seat.hip.x + _reach * height < x0 + needWide / 2 ||
      seat.hip.x - _reach * height > x1 - needWide / 2) {
    head = false;
    conflicts.add('pillarBesideHead');
  }
  return (arm: arm, head: head, conflicts: conflicts);
}

/// [car]'s windows for a game (`CarModel.gameData['windows']`): each
/// one's part and door, how tall its pane is and how far down it goes,
/// the opening it leaves fully open (car space), and who, of the heights
/// the Character Creator makes, can put an arm and their head out of it
/// from the seat beside it.
List<Map<String, Object?>> windowsGameData(CarModel car) => [
  for (final w in car.windows)
    () {
      final (wide, tall) = w.openingSize;
      final seat = windowSeat(w, car.seats);
      final (small, big) = creatorHeights;
      return <String, Object?>{
        'id': w.id,
        'door': w.door,
        'side': w.out.z > 0 ? 'right' : 'left',
        'paneHeight': _mm(w.height),
        'drop': _mm(w.drop),
        'full': w.full,
        // (On its way down the pane's foot passes this far in front of
        // the door's card, inside the cabin: 0 on most bodies.)
        'inCabin': _mm(w.inCabin),
        'opening': {
          'corners': [for (final c in w.opening) _v(c)],
          'width': _mm(wide),
          'height': _mm(tall),
          'out': _v(w.out),
        },
        'leanOut': seat == null
            ? {
                'level': 'red',
                'conflicts': ['noSeatBeside'],
              }
            : () {
                final a = windowLeanOut(w, seat, small);
                final b = windowLeanOut(w, seat, big);
                // (Every centimetre of height between them: who can.)
                final arm = <double>[], head = <double>[];
                final steps = ((big - small) * 100).round();
                for (var i = 0; i <= steps; i++) {
                  final h = small + (big - small) * i / math.max(steps, 1);
                  final r = windowLeanOut(w, seat, h);
                  if (r.arm) arm.add(h);
                  if (r.head) head.add(h);
                }
                List<double>? span(List<double> hs) => hs.isEmpty
                    ? null
                    : [
                        (hs.first * 100).round() / 100,
                        (hs.last * 100).round() / 100,
                      ];
                return {
                  'seat': seat.id,
                  // (Green: an arm and the head out, at every height.
                  // Yellow: at some heights ('arm', 'head': from which
                  // to which). Red: no one's head, or no one's arm.)
                  'level': arm.length == steps + 1 && head.length == steps + 1
                      ? 'green'
                      : arm.isNotEmpty && head.isNotEmpty
                      ? 'yellow'
                      : 'red',
                  'heights': [small, big],
                  'arm': span(arm),
                  'head': span(head),
                  // (What is in the way for the smallest and for the
                  // tallest; nothing: empty.)
                  'conflicts': {
                    'smallest': a.conflicts,
                    'tallest': b.conflicts,
                  },
                };
              }(),
      };
    }(),
];
