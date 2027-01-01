/// Where a drive happens: one exported area, or a big world kept round
/// the car. [DriveSession] asks only this of it, so the same session
/// (physics, camera, marks, smoke, the page) runs in both.
library;

import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';

import '../exports/glb.dart' show Json;
import '../scene/area_view.dart';
import '../scene/car_view.dart';
import '../scene/rail_breaks.dart';
import '../sim/car_body.dart';
import '../sim/ground.dart';
import '../sim/vec.dart';
import '../world/rails.dart';
import '../world/tracks.dart';
import '../world/world.dart';

/// A safe place on a road and the way to face there.
typedef PlaceSpot = ({Vec3 position, double yaw});

abstract class DrivePlace {
  /// The ground and the walls.
  DriveGround get ground;

  /// What is drawn of it.
  Node get root;

  /// Its skid marks (an area's `extras.skidMarks`) and their pictures
  /// by set.
  Json? get skidInfo;
  Map<String, ui.Image> get skidPictures;

  /// Which guardrails and the like are broken in this drive.
  RailBook get rails;

  /// What they leave standing and throw (null: nothing here breaks).
  RailPieces? get railPieces;

  /// Its race track (null: streets only).
  Track? get track;

  /// How far the camera has to draw, metres.
  double get drawDistance;

  /// Where a drive starts when there is no track.
  PlaceSpot? startSpot();

  /// The safe place on a road nearest [near], facing most nearly
  /// [facing].
  PlaceSpot? resetSpot(Vec3 near, {Vec3? facing});

  /// Whether [at] is off its ground plan altogether (past its edge).
  bool gone(Vec3 at);

  /// Its middle: a car that fell off its edge is put back toward it.
  Vec3 get middle;

  /// [scene]'s sky and fog.
  void lightScene(Scene scene);

  /// Once a frame before the physics, with the car as it is and [dt]
  /// seconds gone. False: the ground ahead of the car is not here yet
  /// and the car must stand still this frame.
  bool before(double dt, CarBody car) => true;

  /// Once a frame before it is drawn: hides what [camera] cannot see
  /// in a view [aspect] times as wide as high, and keeps [scene]'s
  /// light and the [car]'s as they are now.
  void show(Scene scene, Camera camera, double aspect, CarView car);

  /// Told after each frame drawn how many draws it took (a place that
  /// keeps a frame's work within a budget).
  void drew(int drawCalls) {}

  /// What went wrong with the place while driving, to tell the player
  /// (null: nothing).
  String? get problem => null;

  /// The drive is over (what the place loaded for it is let go).
  void leave() {}
}

/// One exported area.
class AreaPlace extends DrivePlace {
  AreaPlace(this.view) : world = World.single(view.area) {
    // (The area is kept from drive to drive: every one starts whole.)
    view.area.railBook = rails;
    view.rails?.mend();
  }

  @override
  final RailBook rails = RailBook();
  @override
  RailPieces? get railPieces => view.railPieces;
  final AreaView view;
  final World world;

  @override
  DriveGround get ground => world;
  @override
  Node get root => view.root;
  @override
  Json? get skidInfo => view.area.extras['skidMarks'] as Json?;
  @override
  Map<String, ui.Image> get skidPictures => view.skidPictures;
  @override
  Track? get track => view.area.tracks.firstOrNull;
  @override
  double get drawDistance => view.reach * 1.3;

  PlaceSpot? _spot(WorldSpot? s) =>
      s == null ? null : (position: s.position, yaw: s.yaw);

  @override
  PlaceSpot? startSpot() => _spot(world.resetSpot(Vec3.zero));
  @override
  PlaceSpot? resetSpot(Vec3 near, {Vec3? facing}) =>
      _spot(world.resetSpot(near, facing: facing));
  @override
  bool gone(Vec3 at) => world.areasAt(at.x, at.z).isEmpty;
  @override
  Vec3 get middle => (view.area.boundsMin + view.area.boundsMax) / 2;
  @override
  void lightScene(Scene scene) => view.lightScene(scene);
  @override
  void show(Scene scene, Camera camera, double aspect, CarView car) =>
      view.cull(camera, aspect);
}
