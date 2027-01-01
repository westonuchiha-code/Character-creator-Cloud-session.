import 'renderer.dart';
import 'scene.dart';

/// The picture the creators show, as numbers a game can match: the
/// `render` block every creator's `.glb` carries in its root `extras`.
///
/// [options] is what the previews draw with (the PS1 look by default;
/// [RenderOptions.clean] for the clean one). [nearest] says whether the
/// file's textures are unfiltered (the era's `look`); null takes it
/// from [options]. Fog uses a [Scene]'s numbers (its defaults when
/// none is given): scenes set their own, so these are the creators'
/// starting values.
///
/// Keys: `preset` ('ps1' or 'clean'), `lowResHeight` (internal picture
/// height in pixels; 0 = the screen's own), `wobble` (vertices snap to
/// whole pixels of that picture), `wobbleStepPixels`, `fog` {`enabled`,
/// `color` '#RRGGBB', `near`, `far`: metres, linear between},
/// `drawDistance` (metres; nothing beyond is drawn), `textureFilter`
/// ('nearest' or 'linear'), `mipmaps`, `lighting` ('vertex' = per corner
/// as the PS1, 'pixel'), `antiAlias`, `perspectiveCorrectTextures`
/// (false in the PS1 look: affine texture warp is the engine's, not the
/// file's), `brightLight` ('keepHue' with [RenderOptions.keepHue], else
/// left out).
Map<String, Object?> renderLookJson({
  RenderOptions options = const RenderOptions(),
  bool? nearest,
  Scene? scene,
}) {
  final s = scene ?? Scene();
  String hex(int c) =>
      '#${(c & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
  double r(double v) => (v * 1000).round() / 1000;
  final ps1 = options.lowRes > 0 && options.wobble;
  final filterNearest = nearest ?? !options.smoothTextures;
  return {
    'preset': ps1 ? 'ps1' : 'clean',
    'lowResHeight': options.lowRes,
    'wobble': options.wobble,
    'wobbleStepPixels': r(options.wobbleStep),
    'fog': {
      'enabled': options.fog,
      'color': hex(s.fogColor),
      'near': r(s.fogNear),
      'far': r(s.fogFar),
    },
    'drawDistance': r(options.drawDistance),
    'textureFilter': filterNearest ? 'nearest' : 'linear',
    'mipmaps': options.mipmaps,
    'lighting': !options.lighting
        ? 'none'
        : options.pixelLighting
        ? 'pixel'
        : 'vertex',
    'antiAlias': options.antiAlias,
    if (options.keepHue) 'brightLight': 'keepHue',
    'perspectiveCorrectTextures': options.smoothTextures,
  };
}
