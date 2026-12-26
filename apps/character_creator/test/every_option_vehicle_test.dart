// Every option of the Vehicle Creator reaches the vehicle's files: each
// choice and colour of every page's own rows is made on every chassis and
// on every body, exported through the app's own job, and the files must
// differ in what they draw. The design's JSON in the file does not
// count. A new option, chassis or body is covered the day it is added.
// One page alone: --plain-name 'Chassis Car Front / Front'.
import 'dart:convert';
import 'dart:typed_data';

import 'package:character_creator/src/vehicles/vehicle_controller.dart';
import 'package:character_creator/src/vehicles/vehicle_render.dart';
import 'package:character_creator/src/vehicles/vehicle_tabs.dart';
import 'package:character_kit/facet.dart' show FacetLook;
import 'package:flutter_test/flutter_test.dart';
import 'package:vehicle_kit/vehicle_kit.dart';

import 'every_option_common.dart';

Uint8List _glb(Map<String, Object?> design) =>
    vehicleGlbJob((design, FacetLook.ps1.index));

/// The Vehicle Creator on vehicles of one [base] of the slot [slot] (a
/// chassis on any body, or a body on any chassis).
class _Vehicles extends EveryOption<VehicleDesign> {
  _Vehicles(this.slot, this.base);
  final VehicleSlot slot;
  final VehicleOption base;

  @override
  late final bench = ExportBench(_glb);

  final _thumbs = VehicleThumbs(VehicleFactory(inline: true), enabled: false);

  final _pages = [
    for (final c in vehicleCategories)
      for (final p in c.pages) (c, p),
  ];

  @override
  late final pages = [for (final (c, p) in _pages) '${c.label} / ${p.label}'];

  @override
  OpenPage<VehicleDesign> open(int page, VehicleDesign d) {
    final ctl = VehicleController(d);
    return (
      rows: _pages[page].$2.rows(VehicleCtx(ctl, FacetLook.ps1, _thumbs)),
      design: () => ctl.design,
      showed: () => false,
    );
  }

  /// [d] on this base.
  VehicleDesign _on(VehicleDesign d) =>
      VehicleKit.repair(slot.setIn(d, base.id));

  final _statePages = <int>[];

  @override
  int statePage(int i) => _statePages[i];

  @override
  late final int plain = vehiclePresets.length;

  @override
  late final List<VehicleDesign> states = () {
    final out = [for (final r in vehiclePresets) _on(r)];
    _statePages.addAll([for (final _ in out) -1]);
    // (Which page each slot is on, whatever it is made on.)
    final on = <String, int>{
      for (final d in out)
        for (var p = 0; p < pages.length; p++)
          for (final r in open(p, d).rows) r.id: p,
    };
    for (final s in VehicleKit.slots) {
      if (s.id == slot.id) continue;
      for (final o in s.options) {
        for (final d in out.sublist(0, plain)) {
          if (s.when?.call(d) ?? true) {
            out.add(VehicleKit.repair(s.setIn(d, o.id)));
            _statePages.add(on['part:${s.id}'] ?? -1);
            break;
          }
        }
      }
    }
    for (var i = 0; i < 40; i++) {
      out.add(_on(VehicleKit.shuffle(out[i % plain], null, i)));
      _statePages.add(-1);
    }
    return out;
  }();

  // (One name for all: a ready-made one's own would tell them apart.)
  @override
  Map<String, Object?> json(VehicleDesign d) =>
      d.copyWith(name: 'Vehicle').toJson();

  @override
  Uint8List file(VehicleDesign d) => _glb(json(d));

  @override
  Map<String, (String, bool Function(Map<String, Object?>))> get previews =>
      const {};

  // (Not lost on the way out: the creator does not draw one there either.
  // The row is shown on every closed body, vehicle_kit's `_hasRoof`; the
  // model only takes one on a flat roof, `takesRoofRack`.)
  @override
  Map<String, String> get dataOnly => {
    if (slot.id == 'body' && const {'bug', 'pod'}.contains(base.id))
      'part:rack':
          '`markers`: a round roof carries no rack, `rackNeedsFlatRoof` '
          'says so and names the one chosen',
  };

  @override
  Map<String, String> get missing => const {};
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final all = [
    for (final id in ['chassis', 'body'])
      if (VehicleKit.slot(id) case final s?)
        for (final o in s.options) _Vehicles(s, o),
  ];

  test('every part and colour of the kit is a row', () {
    final rows = {
      for (final v in all)
        for (var p = 0; p < v.pages.length; p++) ...v.rowsOf(p),
    };
    for (final s in VehicleKit.slots) {
      expect(rows, contains('part:${s.id}'));
    }
    for (final c in VehicleKit.channels) {
      expect(rows, contains('colour:${c.id}'));
    }
    expect(
      {for (final v in all) ...v.staleRules},
      isEmpty,
      reason: 'listed, but no such row',
    );
  });

  test('the sidecar says what the .glb says', () {
    for (final v in all) {
      final d = v.json(v.states.first);
      final side =
          jsonDecode(vehicleSidecarJob((d, FacetLook.ps1.index))) as Map;
      final extras = glbHead(_glb(d))['extras'] as Map;
      for (final k in side.keys.toSet().difference({
        'kind',
        'version',
        'name',
      })) {
        expect(extras[k], side[k], reason: '$k');
      }
    }
  });

  test('its name is in the file', () {
    final d = VehicleKit.start.copyWith(name: 'Moon Hopper');
    final f = glbHead(_glb(d.toJson()));
    expect((f['extras'] as Map)['vehicle'], 'Moon Hopper');
    expect([
      for (final n in f['nodes'] as List) (n as Map)['name'],
    ], contains('Moon Hopper'));
  });

  for (final v in all) {
    group('${v.slot.label} ${v.base.label}', () {
      tearDownAll(() {
        // ignore: avoid_print
        print('${v.bench.files} files compared');
        v.bench.close();
      });

      test('the same design is the same file', () async {
        final d = v.json(v.states.last);
        expect((await v.bench.export(d)).drawn, printOfGlb(_glb(d)).drawn);
      });

      for (var p = 0; p < v.pages.length; p++) {
        test(
          v.pages[p],
          () => v.check(p),
          timeout: const Timeout(Duration(minutes: 10)),
        );
      }
    });
  }
}
