// What the Car Creator's "every option" tests share: its pages opened on
// cars, and the cars its options are tried on. (every_option_common.dart
// does the comparing.) The files compared carry only the car's own
// damage stage (the Save menu's "Damage in .glb" off: a quarter of the
// time); every_option_car_test.dart checks that the usual file, with
// every stage, holds all the same meshes and pictures. EVERY_STAGE=1
// compares the usual files themselves.
import 'dart:io';
import 'dart:typed_data';

import 'package:car_kit/acts.dart' show carActs;
import 'package:car_kit/car_kit.dart';
import 'package:character_creator/src/cars/car_controller.dart';
import 'package:character_creator/src/cars/car_render.dart';
import 'package:character_creator/src/cars/car_tabs.dart';
import 'package:character_creator/src/rows.dart';
import 'package:character_kit/facet.dart' show FacetLook;
import 'package:flutter_test/flutter_test.dart';

import 'every_option_common.dart';

final bool _everyStage = Platform.environment['EVERY_STAGE'] == '1';

Uint8List carOneStage(Map<String, Object?> design) =>
    carGlbDamageJob((design, FacetLook.ps1.index, false));
Uint8List carAllStages(Map<String, Object?> design) =>
    carGlbJob((design, FacetLook.ps1.index));

/// A made-up picture for the wrap, in [colour].
CarPicture _picture(int colour) => CarPicture(
  24,
  32,
  Uint32List.fromList([
    for (var i = 0; i < 24 * 32; i++)
      (i % 24 - 12).abs() + (i ~/ 24 - 16).abs() > 18
          ? 0
          : (i ~/ 48).isEven
          ? colour
          : 0xFF202028,
  ]),
);

List<Map> _nodes(Map file) => (file['nodes'] as List).cast<Map>();

/// Whether every lamp of [kinds] (null: all) in [file] has its lit look
/// beside it.
bool _litLamps(Map file, [Set<String>? kinds]) {
  final byName = {for (final n in _nodes(file)) n['name']: n};
  final lamps = [
    for (final n in _nodes(file))
      if (n['extras'] case {'lamp': final String k, 'litNode': final lit})
        if (kinds?.contains(k) ?? true) lit,
  ];
  return lamps.isNotEmpty &&
      lamps.every((lit) => byName[lit]?.containsKey('mesh') ?? false);
}

Map _gameData(Map file) => (file['extras'] as Map)['gameData'] as Map;

class Cars extends EveryOption<CarDesign> {
  @override
  final bench = ExportBench(_everyStage ? carAllStages : carOneStage);

  final _thumbs = CarThumbs(CarFactory(inline: true), enabled: false);

  final _pages = [
    for (final c in carCategories)
      for (final p in c.pages) (c, p),
  ];

  /// Page [page]'s category.
  String categoryOf(int page) => _pages[page].$1.id;

  @override
  late final pages = [for (final (c, p) in _pages) '${c.label} / ${p.label}'];

  @override
  OpenPage<CarDesign> open(
    int page,
    CarDesign d, {
    String? typed,
    CarPicture? picture,
  }) {
    final ctl = CarController(d);
    var showed = false;
    return (
      rows: _pages[page].$2.rows(
        CarCtx(
          ctl,
          FacetLook.ps1,
          _thumbs,
          onNight: (_) => showed = true,
          onService: (_) => showed = true,
          onWindows: (_) => showed = true,
          onAct: (_) => showed = true,
          typeText: (_, t) async => typed,
          pickPicture: (_, {required character}) async => picture,
        ),
      ),
      design: () => ctl.design,
      showed: () => showed,
    );
  }

  @override
  List<(String, Future<CarDesign> Function())>? asked(
    int page,
    CarDesign d,
    ActionRow row,
  ) {
    Future<CarDesign> run({String? typed, CarPicture? picture}) async {
      final p = open(page, d, typed: typed, picture: picture);
      final r = p.rows.firstWhere((r) => r.id == row.id) as ActionRow;
      await r.run(rowContext);
      return p.design();
    }

    if (row.id.startsWith('text:')) {
      return [
        for (final words in ['MOON 42', 'STAR 17'])
          (words, () => run(typed: words)),
      ];
    }
    if (row.id == 'wrap:character' || row.id == 'wrap:picture') {
      return [
        for (final (name, c) in [('pink', 0xFFF04090), ('teal', 0xFF20B0A0)])
          (name, () => run(picture: _picture(c))),
      ];
    }
    return null;
  }

  static CarDesign _plain(String body) => CarKit.repair(
    CarKit.colorwaysFor(body).first.applyTo(CarDesign(parts: {'body': body})),
  );

  /// [d] with [o] of [s], and what it needs, and what that needs.
  static CarDesign _needing(CarDesign d, CarSlot s, CarOption o) {
    for (final (slot, option) in [
      for (final e in o.requires.entries) (e.key, e.value),
      for (final e in o.requiresAny.entries) (e.key, e.value.first),
    ]) {
      final other = CarKit.slot(slot)!;
      d = _needing(d, other, other.option(option)!);
    }
    return s.setIn(d, o.id);
  }

  /// [o] of [s] chosen, on the first body that takes it, with what it
  /// needs (null: none does).
  static CarDesign? _with(CarSlot s, CarOption o) {
    for (final b in carBodies) {
      final d = CarKit.repair(_needing(_plain(b.id), s, o));
      if (s.valueIn(d) == o.id) return d;
    }
    return null;
  }

  static const _name = 'Car';
  final _statePages = <int>[];

  @override
  int get plain => carBodies.length;

  @override
  int statePage(int i) => _statePages[i];

  @override
  late final List<CarDesign> states = () {
    final out = [for (final b in carBodies) _plain(b.id)];
    _statePages.addAll([for (final _ in out) -1]);
    // (Which page each slot is on.)
    final on = <String, int>{
      for (var p = 0; p < pages.length; p++)
        for (final r in open(p, out.first).rows) r.id: p,
    };
    for (final s in CarKit.slots) {
      for (final o in s.options) {
        if (o.id == s.start) continue;
        if (_with(s, o) case final d?) {
          out.add(d);
          _statePages.add(on['part:${s.id}'] ?? -1);
        }
      }
    }
    // (Each whole armour set, all of one material: on the mixes every
    // piece has its own, so the one for them all shows nothing there.)
    for (final (i, v) in armourSets.indexed) {
      out.add(
        CarKit.repair(v.applyTo(_plain(carBodies[i % carBodies.length].id))),
      );
      _statePages.add(-1);
    }
    // (Mixes: every area picked at random, those a shuffle of everything
    // keeps too; a picture for the wrap on every other one.)
    for (var i = 0; i < 45; i++) {
      var d = _plain(carBodies[i % carBodies.length].id);
      for (final a in CarKit.areas) {
        if (a.id != 'body') d = CarKit.shuffle(d, a.id, i);
      }
      if (i.isOdd) {
        d = d.withPicture(WrapStyle.pictureId, _picture(0xFFF0C020));
      }
      out.add(d);
      _statePages.add(-1);
    }
    return [for (final d in out) d.copyWith(name: _name)];
  }();

  /// Few cars that between them have every part's every option on (and a
  /// beat-up, a damaged and a wrecked one, their tyres good, flat, gone).
  List<CarDesign> get covering {
    final left = {
      for (final s in CarKit.slots)
        for (final o in s.options) (s.id, o.id),
    };
    void has(CarDesign d) =>
        left.removeAll({for (final e in d.parts.entries) (e.key, e.value)});
    final out = <CarDesign>[];
    // (As many options not seen yet on each as go together.)
    for (var i = 0, idle = 0; idle < plain && left.isNotEmpty; i++) {
      final before = left.length;
      var d = states[i % plain].withPicture(
        WrapStyle.pictureId,
        _picture(0xFFF0C020),
      );
      for (final s in CarKit.slots) {
        for (final o in s.options) {
          if (!left.contains((s.id, o.id))) continue;
          if (carOptionProblem(d, s, o) != null) continue;
          final next = s.setIn(d, o.id);
          if (CarKit.repair(next) != next) continue;
          d = next;
          break;
        }
      }
      has(d);
      idle = left.length < before ? 0 : idle + 1;
      if (idle == 0) out.add(d);
    }
    // (Those that need something of their own.)
    for (final d in states) {
      if (!d.parts.entries.any((e) => left.contains((e.key, e.value)))) {
        continue;
      }
      has(d);
      out.add(d);
    }
    expect(left, isEmpty, reason: 'on no car');
    return [
      ...out,
      for (final (i, s) in DamageStage.values.skip(1).indexed)
        CarKit.repair(
          withAllTyres(
            damageAll(states[plain + i], s),
            TyreState.values[i % TyreState.values.length],
          ),
        ),
    ];
  }

  @override
  Map<String, Object?> json(CarDesign d) => d.toJson();

  @override
  CarDesign? alone(CarDesign from, CarDesign picked, String id) {
    // (The body brings its own fit with it.)
    if (!id.startsWith('part:') || id == 'part:body') return picked;
    final slot = id.substring('part:'.length);
    final only = from.withPart(slot, picked.parts[slot]!);
    return only == picked ? picked : null;
  }

  @override
  Uint8List file(CarDesign d) => carAllStages(d.toJson());

  @override
  Map<String, (String, bool Function(Map<String, Object?>))> get previews => {
    'night': (
      'a look at the lamps lit; the file has each lamp\'s lit node',
      _litLamps,
    ),
    'lamp:sign': (
      'a game lights the sign; the file has its lit node',
      (f) => _litLamps(f, {'sign'}),
    ),
    'lamp:meter': (
      'a game switches the meter; the file has its lit node',
      (f) => _litLamps(f, {'meter'}),
    ),
    'lamp:beacons': (
      'a game switches the beacons; the file has their lit nodes',
      (f) => _litLamps(f, {'beacon'}),
    ),
    'lamp:pattern': (
      'a game picks the pattern; the file lists every one',
      (f) {
        final beacon = (_gameData(f)['service'] as Map)['beacon'] as Map;
        final listed = beacon['patterns'] as Map;
        return BeaconPattern.all.every((p) => listed.containsKey(p.id));
      },
    ),
    'window:*': (
      'a game winds the windows; the file has each as a part that goes down',
      (f) {
        final nodes = {for (final n in _nodes(f)) n['name']: n['extras']};
        final windows = _gameData(f)['windows'] as List;
        return windows.isNotEmpty &&
            windows.every((w) {
              final e = nodes[(w as Map)['node']] as Map?;
              return e?['window'] == true && (e!['drop'] as num) > 0;
            });
      },
    ),
    'window.*': (
      'as window:all, one window',
      (f) => (_gameData(f)['windows'] as List).isNotEmpty,
    ),
    'act:*': (
      'a game plays them; the file saved with feelings has each as a clip',
      (_) => carActs.every((a) => _actClips.contains(a.name)),
    ),
  };

  /// The clips in the file of a car saved with its feelings.
  late final Set<String> _actClips = {
    for (final a
        in glbHead(
              carGlbActsJob((
                states.first.toJson(),
                FacetLook.ps1.index,
                false,
                true,
              )),
            )['animations']!
            as List)
      (a as Map)['name'] as String,
  };

  @override
  Map<String, String> get dataOnly => const {};

  @override
  Map<String, String> get missing => const {};
}

/// The categories checked in every_option_car_test.dart; any other (a new
/// one too) is every_option_car_2_test.dart's.
const carsFirstHalf = {
  'body',
  'wheels',
  'paint',
  'front',
  'rear',
  'aero',
  'special',
  'service',
  'lights',
};

/// A test for each page of the categories in the first half, or of the
/// rest.
void checkCarPages(Cars cars, {required bool first}) {
  tearDownAll(() {
    // ignore: avoid_print
    print('${cars.bench.files} files compared');
    cars.bench.close();
  });
  for (var p = 0; p < cars.pages.length; p++) {
    if (carsFirstHalf.contains(cars.categoryOf(p)) != first) continue;
    test(
      cars.pages[p],
      () => cars.check(p),
      timeout: const Timeout(Duration(minutes: 20)),
    );
  }
}
