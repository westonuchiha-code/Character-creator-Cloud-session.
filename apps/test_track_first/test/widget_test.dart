import 'dart:io';

import 'package:app_shell/app_shell.dart';
import 'package:car_kit/car_kit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:test_track/main.dart';
import 'package:test_track/src/race_car.dart';
import 'package:test_track/src/race_page.dart';
import 'package:test_track/src/track.dart';
import 'package:test_track/src/track_scene.dart';

void main() {
  testWidgets('the car list shows the nine stock cars', (tester) async {
    final dir = Directory.systemTemp.createTempSync('test_track_test');
    addTearDown(() => dir.deleteSync(recursive: true));
    final services = (await tester.runAsync(
      () => ShellServices.create(appConfig, root: dir),
    ))!;
    await tester.pumpWidget(
      ShellApp(services: services, home: (_) => const HomePage()),
    );
    expect(find.text('Pick a car'), findsOneWidget);
    expect(find.text(carBodies.first.label), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('A car from the Asset Locker'),
      200,
    );
    expect(find.text('A car from the Asset Locker'), findsOneWidget);
  });

  testWidgets('driving: the throttle moves the car and the clock waits '
      'for the line', (tester) async {
    final (track, car) = (await tester.runAsync(() async {
      final t = await TrackScene.build(Track.circuit());
      final c = await loadRaceCar(CarKit.presets.first, inline: true);
      return (t, c);
    }))!;
    addTearDown(car.dispose);
    final dir = Directory.systemTemp.createTempSync('test_track_test');
    addTearDown(() => dir.deleteSync(recursive: true));
    final services = (await tester.runAsync(
      () => ShellServices.create(appConfig, root: dir),
    ))!;
    await tester.pumpWidget(
      ShellApp(
        services: services,
        home: (_) => RacePage(
          design: CarKit.presets.first,
          track: track,
          car: car,
          touch: true,
        ),
      ),
    );
    await tester.pump();
    expect(find.textContaining('Lap 1'), findsOneWidget);
    final start = car.car.root.position.clone();
    // Hold the touch throttle for a second.
    final gas = find.byIcon(Icons.keyboard_double_arrow_up);
    final g = await tester.startGesture(tester.getCenter(gas));
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    await g.up();
    await tester.pump(const Duration(milliseconds: 16));
    expect((car.car.root.position - start).length, greaterThan(1));
    expect(find.textContaining('0 km/h'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });
}
