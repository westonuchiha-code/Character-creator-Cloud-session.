// The designs the .glb export is checked on (test/glb_export_test.dart,
// tool/export_sheet_test.dart): every body as it starts, and every body
// with as much fitted as it takes.
import 'package:car_kit/car_kit.dart';

/// [body] as a new car of it starts.
CarDesign plainCar(String body) =>
    CarKit.repair(CarDesign(name: body, parts: {'body': body}));

/// [body] with as much on it as fits: each slot, in turn, takes its
/// last option that the body and the choices before it allow
/// (left-hand drive; the bay's view slot and the inside's condition left
/// as they start).
CarDesign kittedCar(String body) {
  var d = plainCar(body).withPart('drive', Drive.lhd.name);
  for (final s in CarKit.slots) {
    // (The inside's condition is not a part fitted: it is checked at
    // every stage on its own, test/interior_wear_test.dart.)
    if (s.id == 'body' ||
        s.id == 'drive' ||
        s == CarKit.bayViewSlot ||
        // (A three-wheeler's nose takes the whole front kit's place: the
        // kitted car keeps its own nose and its kit; the cowl is checked
        // on every body in test/show_truck_test.dart.)
        s == CarKit.noseSlot ||
        // (Blood is not a part fitted either: the same faces drawn
        // again with its picture. Checked at every level on every body
        // in test/blood_test.dart.)
        s == CarKit.bloodSlot ||
        s.id == InteriorWear.slot) {
      continue;
    }
    for (final o in s.options.reversed) {
      if (o.id == s.start) break;
      final next = d.withPart(s.id, o.id);
      if (CarKit.validate(next).isEmpty) {
        d = next;
        break;
      }
    }
  }
  return d.copyWith(name: '$body kitted');
}
