// Every option of the Ride Creator reaches the ride's file: each choice,
// colour, sticker and slider of every page's own rows (every kind of
// ride's) is made on a ride it can be made on, exported through the
// app's own job, and the files must differ in what they draw. The
// design's JSON in the file does not count. A new option is covered the
// day it is added. One page alone: --plain-name 'Trucks / Kind'.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_creator/src/paint/paint_deck.dart';
import 'package:character_creator/src/rides/ride_controller.dart';
import 'package:character_creator/src/rides/ride_render.dart';
import 'package:character_creator/src/rides/ride_tabs.dart';
import 'package:character_creator/src/rows.dart';
import 'package:character_kit/facet.dart' show FacetLook;
import 'package:flutter/foundation.dart' show ValueNotifier;
import 'package:flutter_test/flutter_test.dart';
import 'package:pixel_kit/pixel_kit.dart' show PaintedArt;
import 'package:ride_kit/ride_kit.dart';

import 'every_option_common.dart';

Uint8List _glb(Map<String, Object?> design) =>
    rideGlbJob((design, FacetLook.ps1.index, null));

/// A made-up painting for the deck, in [colour].
PaintedArt _art(int colour) => PaintedArt(
  40,
  128,
  Uint32List.fromList([
    for (var i = 0; i < 40 * 128; i++) (i ~/ 200).isEven ? colour : 0,
  ]),
);

class _Rides extends EveryOption<ItemDesign> {
  _Rides(this.type);
  final RideType type;

  @override
  final bench = ExportBench(_glb);

  final _thumbs = RideThumbs(RideFactory(inline: true), enabled: false);

  late final _pages = [
    for (final c in rideCategories(type))
      for (final p in c.pages) (c, p),
  ];

  @override
  late final pages = [for (final (c, p) in _pages) '${c.label} / ${p.label}'];

  @override
  OpenPage<ItemDesign> open(int page, ItemDesign d) {
    final ctl = RideController(d);
    // (The first sticker is the one the rows work on.)
    if (d.decals.isNotEmpty) ctl.selectDecal(0);
    final sticker = ctl.decal;
    final rider = ValueNotifier<String?>(null);
    return (
      rows: _pages[page].$2.rows(
        RideCtx(ctl, FacetLook.ps1, _thumbs, rider: rider, hasRider: true),
      ),
      design: () => ctl.design,
      showed: () => rider.value != null || ctl.decal != sticker,
    );
  }

  @override
  List<(String, ItemDesign Function())>? asked(
    int page,
    ItemDesign d,
    ActionRow row,
  ) => switch (row.id) {
    // (What the Paint page hands back.)
    'paint' => [
      for (final (name, c) in [('pink', 0xFFF04090), ('teal', 0xFF20B0A0)])
        (name, () => withDeckArt(d, _art(c))),
    ],
    // (The word typed: ride_test.dart types one.)
    'word' => [
      for (final w in ['MOON', 'STAR'])
        (
          w,
          () => d.copyWith(
            decals: [
              ...d.decals,
              ItemDecal(
                part: type.surfaces.last.id,
                art: '$wordSticker$w',
                size: 1.2,
                turn: -math.pi / 2,
              ),
            ],
          ),
        ),
    ],
    _ => null,
  };

  final _statePages = <int>[];

  @override
  int statePage(int i) => _statePages[i];

  @override
  late final int plain = type.presets.length;

  @override
  late final List<ItemDesign> states = () {
    final out = [for (final r in type.presets) RideKit.repair(r)];
    _statePages.addAll([for (final _ in out) -1]);
    // (Which page each slot is on, whatever it is ridden on.)
    final on = <String, int>{
      for (final d in out)
        for (var p = 0; p < pages.length; p++)
          for (final r in open(p, d).rows) r.id: p,
    };
    for (final s in type.slots) {
      for (final o in s.options) {
        for (final d in out.sublist(0, plain)) {
          if (s.when?.call(d) ?? true) {
            out.add(RideKit.repair(s.setIn(d, o.id)));
            _statePages.add(on['${s.kind.name}:${s.id}'] ?? -1);
            break;
          }
        }
      }
    }
    for (var i = 0; i < 40; i++) {
      final d = RideKit.shuffle(out[i % plain], null, i);
      out.add(
        d.copyWith(
          art: i.isOdd ? {deckArt: _art(0xFFF0C020)} : null,
          decals: [
            for (final s in type.surfaces)
              ItemDecal(part: s.id, art: type.stickers.first.$1, v: 0.45),
          ],
        ),
      );
      _statePages.add(-1);
    }
    return [for (final d in out) d.copyWith(name: 'Ride')];
  }();

  @override
  Map<String, Object?> json(ItemDesign d) => d.toJson();

  @override
  ItemDesign? alone(ItemDesign from, ItemDesign picked, String id) {
    // (A graphic brings its own colours, a snow shape the snow.)
    for (final s in type.slots) {
      if (id != '${s.kind.name}:${s.id}' || s.kind == RideSlotKind.addOn) {
        continue;
      }
      final only = s.setIn(from, s.valueIn(picked));
      return RideKit.validate(only).isEmpty ? only : null;
    }
    return picked;
  }

  // (Each graphic has colourways of its own.)
  @override
  String within(ItemDesign d, String id) =>
      id == 'colourway' ? '${d.parts['graphic']}' : '';

  @override
  Uint8List file(ItemDesign d) => _glb(d.toJson());

  @override
  Map<String, (String, bool Function(Map<String, Object?>))> get previews => {
    'sticker': (
      'which sticker the rows below work on',
      (f) => (f['images'] as List).isNotEmpty,
    ),
    'riderMove': (
      'the rider\'s move, in the character\'s own file '
          '(ride_export_test.dart); the ride says which moves fit it',
      (f) {
        final e = f['extras'] as Map;
        return e['stance'] is String && e['footZones'] is Map;
      },
    ),
  };

  @override
  Map<String, String> get dataOnly => const {};

  @override
  Map<String, String> get missing => const {};
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final type in RideKit.types.values) {
    group(type.label, () {
      final rides = _Rides(type);
      tearDownAll(() {
        // ignore: avoid_print
        print('${rides.bench.files} files compared');
        rides.bench.close();
      });

      test('every part and colour of the kit is a row', () {
        final rows = {
          for (var p = 0; p < rides.pages.length; p++) ...rides.rowsOf(p),
        };
        for (final s in type.slots) {
          expect(rows, contains('${s.kind.name}:${s.id}'));
        }
        for (final c in type.channels) {
          expect(rows, contains('colour:${c.id}'));
        }
        expect(rides.staleRules, isEmpty, reason: 'listed, but no such row');
      });

      test('the same design is the same file', () async {
        final d = rides.json(rides.states.last);
        expect((await rides.bench.export(d)).drawn, printOfGlb(_glb(d)).drawn);
      });

      for (var p = 0; p < rides.pages.length; p++) {
        test(
          rides.pages[p],
          () => rides.check(p),
          timeout: const Timeout(Duration(minutes: 10)),
        );
      }
    });
  }
}
