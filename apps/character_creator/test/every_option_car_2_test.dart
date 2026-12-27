// Every option of the Car Creator reaches the car's file: the rest of its
// pages (every_option_car_test.dart has the first ones and says how).
// One page alone: --plain-name 'Livery / Wrap'.
import 'package:flutter_test/flutter_test.dart';

import 'every_option_cars.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  checkCarPages(Cars(), first: false);
}
