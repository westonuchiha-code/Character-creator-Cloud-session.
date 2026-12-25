// The light types beyond a point light, in the Classic renderer.
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'lights_shared.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  lightTests('Classic', Renderer.new, const RenderOptions(lowRes: 0));
}
