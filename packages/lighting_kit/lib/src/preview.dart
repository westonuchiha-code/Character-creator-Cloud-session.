/// A look on a preview's scene, kept going: what each creator's stage
/// does with the look its design names (and a video with the look of a
/// shot). One object for the rig, the shadow under the thing, the pools
/// of the spotlights and the picking of a look.
library;

import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';

import 'export.dart';
import 'look.dart';
import 'looks.dart';
import 'rig.dart';
import 'shadow.dart';
import 'shots.dart';

/// What a picker steps through: no look (null: the creator's own light),
/// every look, then every shot set-up.
final List<LightingLook?> lightingChoices = [
  null,
  ...lightingLooks,
  ...lightingShots,
];

/// The look or shot [steps] places on from the one called [id] (null or
/// unknown: none) in [lightingChoices], going round at the ends; its id
/// (null: none).
String? stepLighting(String? id, int steps) {
  final at = lightingChoices.indexWhere((l) => l?.id == id);
  final n = lightingChoices.length;
  return lightingChoices[((at < 0 ? 0 : at) + steps % n + n) % n]?.id;
}

/// What a picker shows for the look called [id] ('None' for none; a
/// look this set does not know by its id).
String lightingLabel(String? id) =>
    id == null ? 'None' : lightingLookById(id)?.label ?? id;

/// The thing a shadow goes under: its node (the shadow is its child, at
/// its feet), its size in its own space (metres) and whether its shadow
/// is a rounded box (a car, a table) or round (a person).
class ShadowUnder {
  const ShadowUnder(
    this.node, {
    required this.width,
    required this.height,
    required this.depth,
    this.box = false,
    this.turn = 0,
  });
  final Node node;
  final double width, height, depth;
  final bool box;

  /// How far the thing is turned (degrees, as `FarLight.turn` counts).
  final double turn;
}

/// A look on a preview's [scene]. [show] puts one on (null: off, the
/// scene as it was), [update] keeps its changing lights going.
class LookPreview {
  LookPreview(this.scene);
  final Scene scene;

  LightRig? _rig;
  Node? _shadow;
  Node? _shadowParent;

  // What [show] was last given (to set it out again as the camera goes
  // round, for a look set out round the camera).
  LightSubject? _subject;
  List<PointLight> _lamps = const [];
  Node? _ground;
  double _groundY = 0;
  ShadowUnder? _under;
  ui.Image? _blots;
  double _cameraTurn = 180;

  /// The look on show (null: none).
  LightingLook? get look => _rig?.look;

  /// Its picture grade (null: none), for the finished picture
  /// (`paintGraded`, `gradeMatrix`).
  LookGrade? get grade => look?.grade;

  /// Puts [look] on the scene in place of the one on show (null: takes
  /// it off). [subject]: what its own lights stand round. [cameraTurn]:
  /// where the camera stands round it (`turnOf`). [lamps]: the place's
  /// own lights, which the look may flicker or turn off. [ground]: where
  /// the spotlights' pools are laid (a node of the scene), at [groundY].
  /// [under] with [blots] (`shadowImage`): the thing a shadow goes under.
  void show(
    LightingLook? look, {
    LightSubject? subject,
    double cameraTurn = 180,
    double time = 0,
    Iterable<PointLight> lamps = const [],
    Node? ground,
    double groundY = 0,
    ShadowUnder? under,
    ui.Image? blots,
  }) {
    clear();
    if (look == null) return;
    _subject = subject;
    _lamps = [...lamps];
    _ground = ground;
    _groundY = groundY;
    _under = under;
    _blots = blots;
    _cameraTurn = cameraTurn;
    final frameTurn = look.frame == LookFrame.camera ? cameraTurn - 180 : 0.0;
    final rig = _rig = applyLook(
      scene,
      look,
      subject: subject,
      cameraTurn: cameraTurn,
      time: time,
    );
    rig.adoptLamps(_lamps);
    if (ground != null) rig.addPools(ground, groundY: groundY);
    rig.update(time);
    if (under != null && blots != null) {
      final place = shadowPlace(
        look,
        width: under.width,
        height: under.height,
        depth: under.depth,
        box: under.box,
        turn: under.turn,
        frameTurn: frameTurn,
      );
      if (place != null) {
        _shadow = shadowNode(blots, place);
        _shadowParent = under.node..add(_shadow!);
      }
    }
  }

  /// Sets the look's changing lights as they are at [t] seconds. With
  /// [cameraTurn], a look set out round the camera follows it round.
  void update(double t, {double? cameraTurn}) {
    final rig = _rig;
    if (rig == null) return;
    final look = rig.look!;
    if (cameraTurn != null &&
        look.frame == LookFrame.camera &&
        (cameraTurn - _cameraTurn).abs() > 0.5) {
      show(
        look,
        subject: _subject,
        cameraTurn: cameraTurn,
        time: t,
        lamps: _lamps,
        ground: _ground,
        groundY: _groundY,
        under: _under,
        blots: _blots,
      );
      return;
    }
    rig.update(t);
  }

  /// Takes the look off: the scene as it was before [show].
  void clear() {
    _rig?.remove();
    _rig = null;
    if (_shadow case final s?) _shadowParent?.children.remove(s);
    _shadow = null;
    _shadowParent = null;
  }
}
