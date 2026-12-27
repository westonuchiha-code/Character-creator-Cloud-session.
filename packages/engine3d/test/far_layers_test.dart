// Ground layers far from the camera, Classic renderer; and the glTF
// loader's layer and depth bias.
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'far_layers_shared.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  farLayerTests('Classic', Renderer.new, const RenderOptions(lowRes: 0));
  loaderBiasTests();
}
