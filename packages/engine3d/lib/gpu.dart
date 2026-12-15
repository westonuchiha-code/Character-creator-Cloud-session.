/// engine3d's GPU renderer ([GpuRenderer]): draws on the graphics card with
/// Flutter GPU and a depth buffer. Kept apart from `engine3d.dart` so only
/// apps that switch it on (with Impeller and Flutter GPU) bring it in.
library;

export 'src/gpu/gpu_renderer.dart';
