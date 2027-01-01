// Undo while a model is still being built: what is on show is
// always the design's own model, never the one before it.
import 'dart:async';

import 'package:character_creator/src/cars/car_controller.dart';
import 'package:character_creator/src/cars/car_render.dart';
import 'package:character_creator/src/cars/car_stage.dart';
import 'package:character_creator/src/items/item_controller.dart';
import 'package:character_creator/src/items/item_render.dart';
import 'package:character_creator/src/items/item_stage.dart';
import 'package:character_creator/src/monsters/monster_controller.dart';
import 'package:character_creator/src/monsters/monster_render.dart';
import 'package:character_creator/src/monsters/monster_stage.dart';
import 'package:character_creator/src/rides/ride_controller.dart';
import 'package:character_creator/src/rides/ride_render.dart';
import 'package:character_creator/src/rides/ride_stage.dart';
import 'package:character_creator/src/settle.dart';
import 'package:character_creator/src/stage.dart' show CharacterStageState;
import 'package:character_creator/src/vehicles/vehicle_controller.dart';
import 'package:character_creator/src/vehicles/vehicle_render.dart';
import 'package:character_creator/src/vehicles/vehicle_stage.dart';
import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart' show FacetLook;
import 'package:flutter_test/flutter_test.dart';
import 'package:item_kit/item_kit.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monster_kit/monster_kit.dart';
import 'package:ride_kit/ride_kit.dart';
import 'package:vehicle_kit/vehicle_kit.dart';

/// Holds builds back until told, and remembers what each model is of.
class _Gate {
  Completer<void>? shut;
  final of = <Object, Object>{};

  Future<T> build<T extends Object>(Object d, Future<T> Function() make) async {
    await shut?.future;
    final m = await make();
    of[m] = d;
    return m;
  }
}

class _Cars extends CarFactory {
  _Cars(this.gate) : super(inline: true, keep: 0);
  final _Gate gate;
  @override
  Future<CarModel> build(CarDesign d) => gate.build(d, () => super.build(d));
}

class _Items extends ItemFactory {
  _Items(this.gate) : super(inline: true, keep: 0);
  final _Gate gate;
  @override
  Future<ItemModel> build(GameItemDesign d, FacetLook look) =>
      gate.build(d, () => super.build(d, look));
}

class _Monsters extends MonsterFactory {
  _Monsters(this.gate) : super(inline: true, keep: 0);
  final _Gate gate;
  @override
  Future<MonsterModel> build(
    MonsterDesign d,
    FacetLook look, {
    bool thumb = false,
  }) => gate.build(d, () => super.build(d, look));
}

class _Rides extends RideFactory {
  _Rides(this.gate) : super(inline: true, keep: 0);
  final _Gate gate;
  @override
  Future<RideModel> build(ItemDesign d, FacetLook look, {RideFoot? foot}) =>
      gate.build(d, () => super.build(d, look, foot: foot));
}

class _Vehicles extends VehicleFactory {
  _Vehicles(this.gate) : super(inline: true, keep: 0);
  final _Gate gate;
  @override
  Future<VehicleModel> build(VehicleDesign d, FacetLook look) =>
      gate.build(d, () => super.build(d, look));
}

void main() {
  for (final (name, make) in <(String, (dynamic, Widget) Function(_Gate))>[
    (
      'car',
      (g) {
        final c = CarController();
        return (c, CarStage(controller: c, factory: _Cars(g), cam: CarCam()));
      },
    ),
    (
      'item',
      (g) {
        final c = ItemController();
        return (
          c,
          ItemStage(controller: c, factory: _Items(g), cam: ItemCam()),
        );
      },
    ),
    (
      'monster',
      (g) {
        final c = MonsterController();
        return (
          c,
          MonsterStage(controller: c, factory: _Monsters(g), cam: MonsterCam()),
        );
      },
    ),
    (
      'ride',
      (g) {
        final c = RideController();
        return (
          c,
          RideStage(controller: c, factory: _Rides(g), cam: RideCam()),
        );
      },
    ),
    (
      'vehicle',
      (g) {
        final c = VehicleController();
        return (
          c,
          VehicleStage(controller: c, factory: _Vehicles(g), cam: VehicleCam()),
        );
      },
    ),
  ]) {
    testWidgets('$name: undo during a build', (tester) async {
      final was = CharacterStageState.settle;
      CharacterStageState.settle = Settle.defaultQuiet;
      addTearDown(() => CharacterStageState.settle = was);
      final gate = _Gate();
      final (dynamic c, Widget stage) = make(gate);
      await tester.pumpWidget(
        MaterialApp(
          home: Center(child: SizedBox(width: 200, height: 200, child: stage)),
        ),
      );
      final dynamic st = tester.state(find.byWidget(stage));
      Object? shown() {
        final dynamic on = switch (name) {
          'car' => st.car,
          'monster' => st.monster,
          _ => st.ride,
        };
        return on == null ? null : gate.of[on.model as Object];
      }

      Future<void> run(int frames) async {
        for (var i = 0; i < frames; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 5)),
          );
          await tester.pump(const Duration(milliseconds: 20));
        }
      }

      await run(10);
      final first = c.design as Object;
      expect(shown(), same(first));

      // Another one, and one more while its build is under way...
      gate.shut = Completer();
      c.randomise(null);
      final second = c.design as Object;
      await run(20);
      c.randomise(null);
      await run(2);
      gate.shut!.complete();
      gate.shut = null;
      await run(2);
      expect(shown(), same(first));
      // ...undone before the presses go quiet: back to the second.
      c.undo();
      await run(40);
      expect(c.shown, same(second));
      expect(shown(), same(second));
      await tester.pumpWidget(const SizedBox());
      await run(2);
    });
  }
}
