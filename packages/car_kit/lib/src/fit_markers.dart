/// Fit markers: what works with what, written into the exports so a
/// game (or the AI writing it) can read it from the files alone
/// (EXPORTS.md, Fit markers). Nothing is ever refused: a seat too small
/// for a character still sits them; the marker only says how well it
/// works.
///
/// A marker belongs to a profile, one per kind of game. Each file keeps
/// its markers under `extras.fitMarkers.<profile>`, and the profile file
/// (`fit_profiles/<profile>.json` in a game pack) says what the words
/// mean. Only the racing (driving) profile is made here.
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart'
    show
        BodyTweaks,
        FacetLook,
        FacetModel,
        Proportions,
        boDesign,
        facetBaseDesigns,
        keiDesign;
import 'package:engine3d/engine3d.dart' show Vector3;

import 'model.dart';
import 'parts/interior.dart' show CarSeat;
import 'seated_export.dart';
import 'seating.dart';

/// The markers' format, in every marker block and profile file.
const fitMarkerVersion = 'fit-profile/1';

/// The racing (driving) profile's id: its key under `fitMarkers` and its
/// file's name.
const racingProfile = 'racing';

/// How well something works, the same three levels in every profile
/// (owner, 2026-12-23: graded by how much it shows). Every yellow and red
/// comes with its conflicts: what clips into what, by how much, where,
/// in words.
enum FitMarker {
  /// No conflicts at all: works best.
  green,

  /// Technically works, with something small and barely visible: a
  /// slight clip (a knee grazing the wheel by a few millimetres, the
  /// head just touching the roof lining) or a small change (the hat
  /// moved to the seat, the hair pressed flat). Not a reason not to use
  /// it: something small that might bother you if you knew about it.
  yellow,

  /// Clearly looks bad: the knees through the wheel, the head through
  /// the roof, the hands nowhere near the wheel. Still possible, never
  /// refused.
  red,
}

/// The most a clip goes in and is still yellow (metres): more is red.
const fitYellowClip = 0.01;

/// What each conflict means (racing): its `code`.
const racingConflicts = {
  'headInRoof':
      'the top of the head (or a hat that stays on) is at or into the '
      'roof lining: mm into it (0 or less: that close to it, nearer than '
      'the 20 mm a head keeps clear)',
  'legInto':
      'a leg (thigh, knee or shin) is into the steering wheel, its column '
      'or the dash: mm into it',
  'handsShort':
      'the hands do not reach the steering wheel rim (they rest on the '
      'knees): mm short of it',
  'hairFlattened':
      'the hair is pressed flat against the roof lining, the back glass '
      'or the side windows (the character file has the flattened hair: '
      'carSeats hairMesh): mm, the most any of it moves',
  'hatOff':
      'the hat is too tall for the roof: it comes off and lies on the '
      'empty front seat beside the driver (carSeats hatOff)',
};

/// What a note means (racing): changed to seat them, not a conflict (a
/// green can have notes).
const racingNotes = {
  'seatLowered': 'the seat is set down below where it is built',
  'seatReclined': 'the backrest leans back further than it is built',
  'holdsLow':
      'the hands hold the wheel lower than ten to two (short arms for '
      'the top of the rim)',
};

/// One conflict: [code] ([racingConflicts]), its [level], what of the
/// character ([part]) goes into what of the car ([into], the car file's
/// node [node] or extras), by [mm] millimetres, and [says] in words.
class FitConflict {
  const FitConflict(
    this.code,
    this.level,
    this.part,
    this.into,
    this.mm,
    this.says, {
    this.node,
  });
  final String code, part, into, says;
  final FitMarker level;
  final int? mm;
  final String? node;

  Map<String, Object?> toJson() => {
    'code': code,
    'level': level.name,
    'part': part,
    'into': into,
    'node': ?node,
    'mm': ?mm,
    'says': says,
  };
}

/// The level of a clip [into] metres deep (to the millimetre, as the
/// file gives it).
FitMarker _clip(double into) =>
    _mm(into) <= _mm(fitYellowClip) ? FitMarker.yellow : FitMarker.red;

int _mm(double v) => (v * 1000).round();

/// The conflicts of a seat set as [f] ([racingConflicts]): only what a
/// player sees (the feet and the pedals are not judged).
List<FitConflict> _conflicts(
  SeatFit f,
  CarSeat seat, {
  double hairPressed = 0,
  String? hatOnto,
  bool hat = false,
}) {
  final out = <FitConflict>[];
  if (!f.headroom) {
    final into = f.overRoof - headClearance;
    final what = hat ? 'the hat' : 'the top of the head';
    out.add(
      FitConflict(
        'headInRoof',
        _clip(into),
        hat ? 'hat' : 'head',
        'roof lining',
        _mm(into),
        into > 0
            ? '$what is ${_mm(into)} mm into the roof lining'
            : '$what is ${-_mm(into)} mm under the roof lining (a head '
                  'keeps ${_mm(headClearance)} mm clear)',
        node: 'cabin.lining',
      ),
    );
  }
  final leg = f.legHit;
  if (!f.knees && leg != null) {
    final what = '${leg.side} ${leg.part}';
    out.add(
      FitConflict(
        'legInto',
        _clip(leg.into),
        what,
        leg.what,
        _mm(leg.into),
        'the $what is ${_mm(leg.into)} mm into the ${leg.what}',
        node: leg.what == 'dash' ? 'dash' : 'steering',
      ),
    );
  }
  if (!f.grips) {
    out.add(
      FitConflict(
        'handsShort',
        FitMarker.red,
        'hands',
        'steering wheel',
        _mm(f.handsShort),
        'the hands are ${_mm(f.handsShort)} mm short of the steering wheel '
            'rim${f.kneesFirst ? ' (the seat stays back so the knees clear it)' : ''}: '
            'they rest on the knees',
        node: 'steering',
      ),
    );
  }
  if (hairPressed > 1e-9) {
    out.add(
      FitConflict(
        'hairFlattened',
        FitMarker.yellow,
        'hair',
        'roof lining, back glass or side windows',
        _mm(hairPressed),
        'the hair is pressed flat (up to ${_mm(hairPressed)} mm) against the '
            'roof lining, the back glass or the side windows',
        node: 'cabin',
      ),
    );
  }
  if (hatOnto != null) {
    out.add(
      FitConflict(
        'hatOff',
        FitMarker.yellow,
        'hat',
        'roof lining',
        null,
        'the hat is too tall for the roof: it is taken off and put on '
            '$hatOnto',
        node: hatOnto,
      ),
    );
  }
  return out;
}

/// What was changed to seat them ([racingNotes]).
List<String> _notes(SeatFit f, CarSeat seat) => [
  if (f.drop > 1e-4) 'seatLowered',
  if (f.recline - seat.recline > 1e-4) 'seatReclined',
  if (seat.driver && f.grips && f.hold < holdHigh - 1e-4) 'holdsLow',
];

/// The level of [conflicts]: the worst of them (none: green).
FitMarker _marker(List<FitConflict> conflicts) => conflicts.fold(
  FitMarker.green,
  (m, c) => c.level.index > m.index ? c.level : m,
);

double _cm(double v) => (v * 100).round() / 100;

/// The heights the Character Creator's sliders make (metres, standing,
/// to the centimetre): the smallest body with every slider down to the
/// tallest with every slider up.
final (double, double) creatorHeights = () {
  final small = boDesign.copyWith(
    proportions: const Proportions(
      height: Proportions.min,
      legs: Proportions.min,
      head: Proportions.min,
    ),
    tweaks: const BodyTweaks(torsoLength: -1, neckLength: -1),
  );
  final tall = keiDesign.copyWith(
    proportions: const Proportions(
      height: Proportions.max,
      legs: Proportions.max,
      head: Proportions.max,
    ),
    tweaks: const BodyTweaks(torsoLength: 1, neckLength: 1),
  );
  return (_cm(small.toSpec().height), _cm(tall.toSpec().height));
}();

/// [seat] of [car] as its body has it (not raised by the ride height).
CarSeat _asBuilt(CarModel car, CarSeat seat) =>
    seat.copyWith(hip: seat.hip - Vector3(0, car.lift, 0), pivot: seat.pivot);

/// How far apart the height slider is stepped for the bands.
const _sliderStep = 0.005;

/// Each base body of the Character Creator ([facetBaseDesigns], by its
/// body id) measured at every step of its height slider, the other
/// sliders as they start: (standing height, its measures, the head's own
/// shape as built, bare-headed, grown with the slider).
final Map<String, List<(double, Sitter)>> _bodySitters = {
  for (final d in facetBaseDesigns)
    d.body: () {
      final base = d.toSpec();
      final head = headwearProfile(
        FacetModel.build(base, FacetLook.ps1),
        hat: false,
      );
      return [
        for (
          var k = Proportions.min;
          k <= Proportions.max + 1e-9;
          k += _sliderStep
        )
          () {
            final spec = d
                .copyWith(
                  proportions: Proportions(
                    height: k,
                    head: d.proportions.head,
                    legs: d.proportions.legs,
                    shoulders: d.proportions.shoulders,
                    build: d.proportions.build,
                  ),
                )
                .toSpec();
            final g = spec.height / base.height;
            return (
              spec.height,
              Sitter.of(
                spec,
                headwear: [for (final (a, u) in head) (a * g, u * g)],
              ),
            );
          }(),
      ];
    }(),
};

/// The base bodies' ids, in the order the creator offers them.
List<String> get fitBodies => _bodySitters.keys.toList();

/// One run of heights that a seat takes the same way: the same level,
/// the same conflicts (code, part, into: their [mm] from the least to
/// the most over the run) and notes.
class SizeBand {
  SizeBand(this.from, this.to, this.marker, this.conflicts, this.notes)
    : mm = [for (final c in conflicts) (c.mm ?? 0, c.mm ?? 0)];

  /// Standing heights (metres, to the centimetre, both included).
  double from, to;
  final FitMarker marker;
  final List<FitConflict> conflicts;
  final List<String> notes;

  /// Each conflict's millimetres over the run (least, most).
  final List<(int, int)> mm;

  /// What makes two heights the same run.
  String get key => [
    marker.name,
    for (final c in conflicts) '${c.code}/${c.level.name}/${c.part}/${c.into}',
    ...notes,
  ].join('|');

  Map<String, Object?> toJson() => {
    'from': _cm(from),
    'to': _cm(to),
    'marker': marker.name,
    if (conflicts.isNotEmpty)
      'conflicts': [
        for (final (i, c) in conflicts.indexed)
          {
            'code': c.code,
            'level': c.level.name,
            'part': c.part,
            'into': c.into,
            'node': ?c.node,
            if (c.mm != null) 'mm': [mm[i].$1, mm[i].$2],
          },
      ],
    if (notes.isNotEmpty) 'notes': notes,
  };
}

/// How [seat] of [car] takes the base body [body] ([fitBodies]) at every
/// height its height slider makes, as runs of the same level, conflicts
/// and notes. Bare-headed, in its own body (a character's own file has
/// its exact markers, hair, hat, clothes and every slider:
/// [characterFitMarkers]).
List<SizeBand> seatSizeBands(CarModel car, CarSeat seat, String body) {
  final built = _asBuilt(car, seat);
  final out = <SizeBand>[];
  for (final (h, sitter) in _bodySitters[body]!) {
    final f = fitSeat(car.mounts.cabin, car.interior, built, sitter);
    final conflicts = _conflicts(f, built);
    final band = SizeBand(
      h,
      h,
      _marker(conflicts),
      conflicts,
      _notes(f, built),
    );
    final last = out.lastOrNull;
    if (last != null && last.key == band.key) {
      last.to = h;
      for (var i = 0; i < last.mm.length; i++) {
        final m = band.mm[i].$1;
        last.mm[i] = (math.min(last.mm[i].$1, m), math.max(last.mm[i].$2, m));
      }
    } else {
      out.add(band);
    }
  }
  return out;
}

/// The span of [bands] at one of [take] (null: none).
List<double>? _span(List<SizeBand> bands, Set<FitMarker> take) {
  final b = bands.where((b) => take.contains(b.marker)).toList();
  return b.isEmpty ? null : [_cm(b.first.from), _cm(b.last.to)];
}

/// [bands] for the file: the heights the body makes, the green and the
/// green-or-yellow heights, every band, and what goes wrong just shorter
/// and just taller than the green-or-yellow heights.
Map<String, Object?> _bandsJson(List<SizeBand> bands) {
  final works = _span(bands, {FitMarker.green, FitMarker.yellow});
  final i0 = bands.indexWhere((b) => b.marker != FitMarker.red);
  final i1 = bands.lastIndexWhere((b) => b.marker != FitMarker.red);
  Map<String, Object?>? side(int i) =>
      i < 0 || i >= bands.length ? null : bands[i].toJson();
  return {
    'heights': [_cm(bands.first.from), _cm(bands.last.to)],
    'green': _span(bands, {FitMarker.green}),
    'works': works,
    'bands': [for (final b in bands) b.toJson()],
    // (Outside the heights that work: the red band just past them; they
    // are still sat as the creator sits them.)
    'shorter': works == null ? null : side(i0 - 1),
    'taller': works == null ? null : side(i1 + 1),
  };
}

/// The racing markers of [car] (its .glb's `extras.fitMarkers.racing`):
/// for each seat and each base body, the heights it takes and how
/// ([seatSizeBands]), and what happens to hair and a hat too tall for
/// the roof. (Worked out once a design: the same design gives the same
/// markers.)
Map<String, Object?> carFitMarkers(CarModel car) {
  final key = jsonEncode(car.design.toJson());
  final had = _carMarkers.remove(key);
  if (had != null) return _carMarkers[key] = had;
  if (_carMarkers.length >= 32) _carMarkers.remove(_carMarkers.keys.first);
  return _carMarkers[key] = _carFitMarkers(car);
}

/// [carFitMarkers] by design, the latest last.
final _carMarkers = <String, Map<String, Object?>>{};

Map<String, Object?> _carFitMarkers(CarModel car) => {
  'profile': racingProfile,
  'version': fitMarkerVersion,
  'blocks': false,
  'body': car.body.id,
  'measuredOn':
      'each base body of the Character Creator at every step of its '
      'height slider, bare-headed; each character file has its own exact '
      'markers',
  'heights': [creatorHeights.$1, creatorHeights.$2],
  'seats': {
    for (final seat in car.seats)
      seat.id: () {
        final beside = car.seats
            .where((s) => s.row == seat.row && !s.driver)
            .firstOrNull;
        return {
          'node': 'seat_${seat.id}',
          'driver': seat.driver,
          'bodies': {
            for (final body in fitBodies)
              body: _bandsJson(seatSizeBands(car, seat, body)),
          },
          // (A hat too tall for the roof: a driver takes it off and puts
          // it on the empty seat beside them; anyone else keeps it on,
          // through the roof.)
          'hatTooTall': seat.driver && beside != null
              ? {'what': 'off', 'onto': 'seat_${beside.id}', 'level': 'yellow'}
              : {'what': 'staysOn', 'conflict': 'headInRoof'},
          'hairTooTall': {'what': 'flattened', 'level': 'yellow'},
        };
      }(),
  },
};

/// The racing markers of a character sat in every seat of every car
/// ([seats], [seatedExports]): its .glb's `extras.fitMarkers.racing`.
/// One entry a body and seat, and by body how it drives.
Map<String, Object?> characterFitMarkers(
  FacetModel model,
  List<SeatedExport> seats,
) {
  final height = model.spec.height;
  final hat = model.parts.containsKey('hat');
  final hair = model.parts['hair']?.mesh.positions;
  final entries = <Map<String, Object?>>[];
  final drives = <String, String>{};
  for (final s in seats) {
    final f = s.pose.fit;
    final conflicts = _conflicts(
      f,
      s.seat,
      hairPressed: s.hair == null ? 0 : _moved(hair, s.hair!),
      hatOnto: s.hatSeat == null ? null : 'seat_${s.hatSeat!.id}',
      hat: hat && s.hatSeat == null,
    );
    final marker = _marker(conflicts);
    final notes = _notes(f, s.seat);
    entries.add({
      'body': s.car.body.id,
      'seat': s.seat.id,
      'driver': s.seat.driver,
      'marker': marker.name,
      if (conflicts.isNotEmpty)
        'conflicts': [for (final c in conflicts) c.toJson()],
      if (notes.isNotEmpty) 'notes': notes,
    });
    if (s.seat.driver) drives[s.car.body.id] = marker.name;
  }
  return {
    'profile': racingProfile,
    'version': fitMarkerVersion,
    'blocks': false,
    'height': _cm(height),
    'drives': drives,
    'seats': entries,
  };
}

/// The most any corner of [a] moves to [b] (metres; at least a hair's
/// breadth, so a flattened hair always counts).
double _moved(Float32List? a, Float32List b) {
  var most = 0.0;
  if (a != null) {
    for (var i = 0; i + 2 < a.length && i + 2 < b.length; i += 3) {
      final dx = a[i] - b[i],
          dy = a[i + 1] - b[i + 1],
          dz = a[i + 2] - b[i + 2];
      most = math.max(most, math.sqrt(dx * dx + dy * dy + dz * dz));
    }
  }
  return math.max(most, 1e-6);
}

/// The racing profile file (`fit_profiles/racing.json`): what the
/// markers mean, where each file keeps them, and every body's seats as
/// [carFitMarkers] has them for the plainly built body.
Map<String, Object?> racingFitProfileJson({List<CarModel>? cars}) => {
  'kind': 'fit_profile',
  'version': fitMarkerVersion,
  'profile': racingProfile,
  'label': 'Racing and driving',
  'blocks': false,
  'about':
      'Which character sizes look right in which cars. Nothing is '
      'refused: a character who does not fit is still sat in the seat '
      'as the creator sits them; the marker says how well it works, '
      'for the game to decide.',
  'markers': {
    'green': 'no conflicts at all: works best',
    'yellow':
        'technically works, with something small and barely visible (a '
        'slight clip, the hat moved to the seat, the hair pressed flat): '
        'not a reason not to use it, just something small that might '
        'bother you if you knew about it; its conflicts say exactly what',
    'red':
        'clearly looks bad (the knees through the wheel, the head through '
        'the roof, the hands nowhere near the wheel); still possible, '
        'never refused; its conflicts say exactly what',
  },
  'cutoffs': {
    'yellowClipMm': _mm(fitYellowClip),
    'about':
        'a clip up to yellowClipMm deep is yellow, deeper is red; the '
        'hands short of the wheel are always red (they rest on the knees); '
        'every conflict gives its mm, so a game can set its own line',
  },
  'conflicts': racingConflicts,
  'notes': racingNotes,
  'heights': [creatorHeights.$1, creatorHeights.$2],
  'where': {
    'car':
        'the car .glb extras.fitMarkers.racing: by seat and base body, '
        'the green heights, the heights that work (green or yellow), '
        'every band with its conflicts, and what goes wrong shorter and '
        'taller',
    'character':
        'the character .glb extras.fitMarkers.racing: drives '
        '(by car body, the driver\'s seat marker) and seats (every body '
        'and seat, with its conflicts and notes); how it sits: '
        'extras.carSeats',
  },
  'bodies': {
    for (final car in cars ?? plainCars)
      car.body.id: carFitMarkers(car)['seats'],
  },
};
