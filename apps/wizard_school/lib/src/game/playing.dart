/// What the game's screen needs of a place being played, whichever it is.
library;

import 'package:engine3d/engine3d.dart';

import 'chase_camera.dart';
import 'input.dart';

abstract interface class Playing {
  Scene get scene;
  ChaseCamera get camera;
  RenderOptions get options;

  /// Plays a sound of the library by its name; ends a looping one.
  abstract void Function(String name) play, hush;

  void advance(double dt, Asked a);

  /// Back at the start, everything as it was.
  void again();

  /// The run is over: its grade is up.
  bool get over;

  /// Someone to talk to, somebody talking, whether she has her spell here.
  bool get canTalk;
  bool get talking;
  bool get casts;

  /// The jump button held now does nothing till it is let go.
  void swallowJump();

  /// Ends what keeps sounding (paused).
  void quiet();
}

/// The clean look (`RenderOptions.clean`: full resolution, smooth
/// textures and edges), seeing across the place: no fog.
const clearSight = RenderOptions(
  lowRes: 0,
  wobble: false,
  smoothTextures: true,
  pixelLighting: true,
  mipmaps: true,
  antiAlias: true,
  drawDistance: 160,
  fog: false,
);
