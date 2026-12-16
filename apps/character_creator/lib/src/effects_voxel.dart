// The voxel versions of the effects on the Effects screen: which effects
// have one, the cubes of every frame built off the UI thread (vfx_kit's
// voxel.dart), each frame drawn once as a picture (then played like a
// flipbook), and the export (`<name>.voxel.glb`, `.vox`, `.voxel.json`).
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:app_shell/app_shell.dart';
import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:vfx_kit/vfx_kit.dart';

import 'graphics_safety.dart';

/// Names of the library effects that have a voxel version.
final voxelEffectNames = {for (final fx in voxelEffects) fx.name};

/// The cubes of every frame of [fx] and their merged-face meshes.
typedef VoxelBake = (List<VoxelFrame>, List<VoxelMesh>);

/// Builds [fx]'s voxel frames and meshes (top level: runs in the
/// background).
VoxelBake bakeVoxels(VfxEffect fx) {
  final frames = voxelFrames(fx);
  return (frames, [for (final f in frames) voxelMesh(f)]);
}

/// Side of a preview frame in pixels.
const voxelPreviewSize = 192;

final _renderer = GpuRenderer();

/// Every frame of [fx] in voxels as a picture (transparent around it),
/// from a three-quarter battle camera that fits the whole run.
Future<List<ui.Image>> voxelPreviewFrames(VfxEffect fx) async {
  final (frames, meshes) = await runInBackground(bakeVoxels, fx);
  final cam = voxelCamera(frames);
  final out = <ui.Image>[];
  for (final m in meshes) {
    await GraphicsSafety.beforeThumb();
    out.add(
      await GraphicsSafety.gpuWork(() async {
        final scene = Scene(sky: 0x00000000, fogNear: 50, fogFar: 90);
        if (m.triangleCount > 0) {
          scene.root.add(
            Node(
              mesh: voxelEngineMesh(m),
              material: Surface(lit: false, fogged: false),
            ),
          );
        }
        final img = await _renderer.renderImage(
          scene,
          cam,
          const RenderOptions().copyWith(
            fog: false,
            lowRes: GraphicsSafety.thumbLowRes(FacetLook.ps1, 144),
          ),
          width: voxelPreviewSize,
          height: voxelPreviewSize,
        );
        _renderer.clearCache();
        return img;
      }),
    );
  }
  return out;
}

/// [m] as an engine3d mesh (vertex colours, shading already baked in).
Mesh voxelEngineMesh(VoxelMesh m) {
  final col = Uint32List(m.colours.length);
  for (var i = 0; i < col.length; i++) {
    col[i] = m.colours[i] | 0xFF000000;
  }
  return Mesh(
    positions: m.positions,
    normals: m.normals,
    uvs: Float32List(m.colours.length * 2),
    indices: m.indices,
    colors: col,
  );
}

/// A three-quarter camera a little above, fitting every frame (the
/// pivot at the origin).
Camera voxelCamera(List<VoxelFrame> frames) {
  final lo = [-0.3, -0.3, -0.3], hi = [0.3, 0.3, 0.3];
  for (final f in frames) {
    for (var n = 0; n < f.length; n++) {
      for (var a = 0; a < 3; a++) {
        final v = f.ijk[n * 3 + a] * f.cell;
        lo[a] = math.min(lo[a], v);
        hi[a] = math.max(hi[a], v);
      }
    }
  }
  final c = Vector3(
    (lo[0] + hi[0]) / 2,
    (lo[1] + hi[1]) / 2,
    (lo[2] + hi[2]) / 2,
  );
  var r2 = 0.0;
  for (var a = 0; a < 3; a++) {
    r2 += (hi[a] - lo[a]) * (hi[a] - lo[a]);
  }
  const fov = 38.0;
  final cam = Camera(yaw: 0.5, pitch: -0.3, fov: fov, near: 0.05);
  cam.position =
      c -
      cam.forward * (0.5 * math.sqrt(r2) / math.sin(fov / 2 * math.pi / 180));
  return cam;
}
