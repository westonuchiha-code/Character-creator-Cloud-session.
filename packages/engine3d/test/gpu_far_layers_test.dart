// Ground layers far from the camera, on the graphics card (`flutter test
// --enable-impeller --enable-flutter-gpu`), in the PS1 look and clean.
// Without Flutter GPU the renderer falls back to Classic.
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';

import 'far_layers_shared.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(GpuRenderer.prepare);
  farLayerTests('GPU, PS1 look', GpuRenderer.new, const RenderOptions());
  farLayerTests(
    'GPU, clean',
    GpuRenderer.new,
    RenderOptions.clean.copyWith(antiAlias: false),
  );
}
