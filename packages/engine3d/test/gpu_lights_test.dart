// The light types beyond a point light, on the graphics card (`flutter
// test --enable-impeller --enable-flutter-gpu`), per corner and per
// pixel. Without Flutter GPU the renderer falls back to Classic.
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';

import 'lights_shared.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(GpuRenderer.prepare);
  lightTests(
    'GPU, per corner',
    GpuRenderer.new,
    const RenderOptions(lowRes: 0),
  );
  lightTests(
    'GPU, per pixel',
    GpuRenderer.new,
    RenderOptions.clean.copyWith(antiAlias: false),
  );
}
