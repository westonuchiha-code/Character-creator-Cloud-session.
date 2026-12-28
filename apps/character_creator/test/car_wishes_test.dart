// Trying an option on costs nothing: what it pushes out comes back when it
// is taken off again, on every body, for every option.
import 'package:car_kit/car_kit.dart';
import 'package:character_creator/src/cars/car_controller.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  CarSlot slot(String label) =>
      CarKit.slots.firstWhere((s) => s.label == label);
  String option(CarSlot s, String label) =>
      s.options.firstWhere((o) => o.label == label).id;

  test('a porthole comes back when the open top goes', () {
    final bubble = slot('Bubble windows'), top = slot('Top');
    final van = carBodies.firstWhere((b) => b.label == 'Kei Van');
    final c = CarController();
    c.set(c.design.withPart('body', van.id));
    c.set(c.design.withPart(bubble.id, option(bubble, 'Porthole')));
    final before = c.design;
    final built = top.valueIn(before);
    c.set(before.withPart(top.id, option(top, 'Open top')));
    expect(bubble.valueIn(c.design), isNot(bubble.valueIn(before)));
    // (Looking at the choice shows it too, and changes nothing.)
    c.startPreview(c.design.withPart(top.id, built));
    expect(c.shown, before);
    c.endPreview();
    c.set(c.design.withPart(top.id, built));
    expect(c.design, before);
    // Undo and redo keep it too.
    c.undo();
    c.set(c.design.withPart(top.id, built));
    expect(c.design, before);
    // Changed by hand meanwhile: the newer choice stands.
    final other = before.withPart(bubble.id, bubble.start);
    c.set(other);
    c.set(c.design.withPart(top.id, option(top, 'Open top')));
    c.set(c.design.withPart(top.id, built));
    expect(c.design, other);
    // A loaded car brings nothing of the last one along.
    c.set(before);
    c.set(c.design.withPart(top.id, option(top, 'Open top')));
    c.load(c.design);
    expect(c.wishes.parts, isEmpty);
  });

  for (final body in carBodies) {
    test(
      'trying every option and going back changes nothing: ${body.label}',
      () {
        var dropped = 0;
        final w = Stopwatch()..start();
        var slowest = 0;
        for (var seed = 1; seed <= 2; seed++) {
          final start = CarKit.shuffle(
            CarKit.repair(CarDesign(parts: {'body': body.id})),
            null,
            seed,
          );
          for (final s in CarKit.slots) {
            for (final o in s.options) {
              if (carOptionProblem(start, s, o) != null) continue;
              final c = CarController(start);
              final was = c.design;
              final t = w.elapsedMilliseconds;
              c.set(was.withPart(s.id, o.id));
              if (c.wishes.parts.isNotEmpty) dropped++;
              c.set(c.design.withPart(s.id, s.valueIn(was)));
              final took = w.elapsedMilliseconds - t;
              if (took > slowest) slowest = took;
              expect(
                c.design.parts,
                was.parts,
                reason: 'seed $seed ${s.label}: ${o.label}',
              );
            }
          }
        }
        // ignore: avoid_print
        print(
          'CW ${body.label} pushed out $dropped times, slowest $slowest ms',
        );
        expect(dropped, greaterThan(0));
      },
    );
  }
}
