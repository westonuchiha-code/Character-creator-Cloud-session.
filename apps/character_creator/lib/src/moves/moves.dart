// Copied from apps/puppet_stage/lib/src/moves.dart (the human moves only;
// the animals' are left out): the minimal move player Character Creator
// needs to show an outfit in motion. Keep in step with Puppet Stage.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

import 'ankle_limits.dart';
import 'floor_lift.dart';
import 'floor_rest.dart';
import 'gear_moves.dart';
import 'wrist_limits.dart';
import 'rig.dart';
import 'dance_legs.dart';
import 'free_arm.dart';
import 'hand_place.dart';
import 'moves_body.dart';
import 'moves_brush.dart';
import 'moves_gun.dart';
import 'moves_dance.dart';
import 'moves_emotion.dart';
import 'moves_energy.dart';
import 'moves_everyday.dart';
import 'moves_elder.dart';
import 'moves_gait.dart';
import 'moves_cheers.dart' show cheerIds, cheers;
import 'moves_falls.dart' show tumbles;
import 'moves_boxing.dart' show boxing, boxingIds;
import 'moves_gestures.dart' show gestureIds, gestures;
import 'moves_kicks.dart' show kickIds, kicks;
import 'moves_running.dart';
import 'moves_walks.dart';
import 'moves_short_dances.dart' show shortDanceIds, shortDances;
import 'moves_swagger.dart' show swagger, swaggerIds;
import 'moves_drama.dart' show drama, dramaIds;
import 'moves_wheel.dart' show wheelId;
import 'moves_party.dart' show party, partyIds;
import 'moves_goofy.dart';
import 'moves_crawl.dart';
import 'moves_ground.dart';
import 'skin_bones.dart';
import 'moves_turning.dart';
import 'moves_human.dart';
import 'moves_jrpg.dart';
import 'moves_limit.dart' show limitEvents;
import 'moves_manners.dart';
import 'moves_more.dart';
import 'moves_remix.dart';
import 'leg_spacing.dart';
import 'moves_stick.dart';
import 'moves_vape.dart' show vapeEvents;
import 'stack_track.dart' show settleStack;
import 'spacing.dart';
import 'steady_arms.dart';

/// Joint angles in degrees (x: bend, y: twist, z: side), any size (no joint
/// has a limit); 'hips' turns the whole body. Special keys:
/// 'lift' moves the hips up/down in metres (scaled to the figure's size),
/// 'rise' in plain metres (flying), 'slide' = (sideways x, forward z) of the
/// hips in metres scaled like 'lift' (weight shifts, push-ups), and 'sit' (0..1, four legs) drops the
/// rump to the ground and tilts the body so the front legs still reach it.
typedef Pose = Map<String, (double, double, double)>;

/// A move written as keyframes.
class Move {
  const Move(
    this.id,
    this.label,
    this.duration,
    this.keys, {
    this.loop = true,
    this.rig = 'human',
    this.levelFeet = false,
    this.grounded = false,
    this.floorSlack = 0,
  });
  final String id, label;

  /// The skeleton it is written for ('human', 'quad', 'bird').
  final String rig;
  final double duration;
  final bool loop;

  /// Turns each foot against its leg's bend (on top of any foot angles in
  /// the keys) so the soles stay level on the floor: a bent knee does not
  /// tip the toes into the ground.
  final bool levelFeet;

  /// Lifts the hips, key by key, as far as it takes to keep the soles and
  /// the knees of the figure it is built for out of the floor.
  final bool grounded;

  /// How far (metres) a sole may dip before [grounded] lifts the hips: a
  /// walking foot rolls off its toe, which a short-legged figure's bigger
  /// shoe does a little under the floor.
  final double floorSlack;
  final List<(double, Pose)> keys;
}

const _arms = {'upperArmL': (0.0, 0.0, 6.0), 'upperArmR': (0.0, 0.0, -6.0)};

/// A closed fist: a hand shape laid over a move's keys
/// (`{...pose, ...closedFistR}`), the mitt drawn up short and thick
/// ('fistL' / 'fistR', 0 open to 1 closed; see [buildClip]). No move in
/// the pickers closes a hand now (the fist pump plays with an open hand);
/// it is kept for gripping, e.g. holding weapons, later.
const closedFistL = <String, (double, double, double)>{'fistL': (1, 0, 0)};

/// [closedFistL] on the right hand.
const closedFistR = <String, (double, double, double)>{'fistR': (1, 0, 0)};

/// The basic moves as posed by hand; [moves] plays them with a body's
/// timing (moves_human.dart).
const _keyedMoves = <Move>[
  Move('idle', 'Stand', 2.4, [
    (0, {..._arms, 'chest': (0, 0, 0)}),
    (
      1.2,
      {
        'upperArmL': (0, 0, 9),
        'upperArmR': (0, 0, -9),
        'chest': (-2, 0, 0),
        'head': (2, 3, 0),
      },
    ),
    (2.4, {..._arms, 'chest': (0, 0, 0)}),
  ]),
  Move('walk', 'Walk', 1.0, [
    (
      0,
      {
        'upperLegL': (-25, 0, 0),
        'lowerLegL': (5, 0, 0),
        'upperLegR': (20, 0, 0),
        'lowerLegR': (25, 0, 0),
        'upperArmL': (20, 0, 6),
        'upperArmR': (-20, 0, -6),
        'lowerArmL': (-10, 0, 0),
        'lowerArmR': (-20, 0, 0),
        'spine': (0, 5, 0),
        'lift': (0, 0, 0),
        'footL': (12, 0, 0),
        'footR': (-20, 0, 0),
      },
    ),
    (
      0.25,
      {
        'upperLegL': (0, 0, 0),
        'lowerLegL': (10, 0, 0),
        'upperLegR': (-10, 0, 0),
        'lowerLegR': (60, 0, 0),
        'upperArmL': (0, 0, 6),
        'upperArmR': (0, 0, -6),
        'lowerArmL': (-15, 0, 0),
        'lowerArmR': (-15, 0, 0),
        'lift': (0.025, 0, 0),
        'footL': (-10, 0, 0),
        'footR': (-38, 0, 0),
      },
    ),
    (
      0.5,
      {
        'upperLegL': (20, 0, 0),
        'lowerLegL': (25, 0, 0),
        'upperLegR': (-25, 0, 0),
        'lowerLegR': (5, 0, 0),
        'upperArmL': (-20, 0, 6),
        'upperArmR': (20, 0, -6),
        'lowerArmL': (-20, 0, 0),
        'lowerArmR': (-10, 0, 0),
        'spine': (0, -5, 0),
        'lift': (0, 0, 0),
        'footL': (-20, 0, 0),
        'footR': (12, 0, 0),
      },
    ),
    (
      0.75,
      {
        'upperLegL': (-10, 0, 0),
        'lowerLegL': (60, 0, 0),
        'upperLegR': (0, 0, 0),
        'lowerLegR': (10, 0, 0),
        'upperArmL': (0, 0, 6),
        'upperArmR': (0, 0, -6),
        'lowerArmL': (-15, 0, 0),
        'lowerArmR': (-15, 0, 0),
        'lift': (0.025, 0, 0),
        'footL': (-38, 0, 0),
        'footR': (-10, 0, 0),
      },
    ),
    (
      1.0,
      {
        'upperLegL': (-25, 0, 0),
        'lowerLegL': (5, 0, 0),
        'upperLegR': (20, 0, 0),
        'lowerLegR': (25, 0, 0),
        'upperArmL': (20, 0, 6),
        'upperArmR': (-20, 0, -6),
        'lowerArmL': (-10, 0, 0),
        'lowerArmR': (-20, 0, 0),
        'spine': (0, 5, 0),
        'lift': (0, 0, 0),
        'footL': (12, 0, 0),
        'footR': (-20, 0, 0),
      },
    ),
  ]),
  Move('run', 'Run', 0.62, [
    (
      0,
      {
        'upperLegL': (-50, 0, 0),
        'lowerLegL': (30, 0, 0),
        'upperLegR': (25, 0, 0),
        'lowerLegR': (70, 0, 0),
        'upperArmL': (40, 0, 8),
        'upperArmR': (-45, 0, -8),
        'lowerArmL': (-80, 0, 0),
        'lowerArmR': (-80, 0, 0),
        'spine': (12, 6, 0),
        'lift': (0, 0, 0),
        'footL': (12, 0, 0),
        'footR': (-60, 0, 0),
      },
    ),
    (
      0.155,
      {
        'upperLegL': (-10, 0, 0),
        'lowerLegL': (20, 0, 0),
        'upperLegR': (-20, 0, 0),
        'lowerLegR': (100, 0, 0),
        'upperArmL': (0, 0, 8),
        'upperArmR': (0, 0, -8),
        'lowerArmL': (-85, 0, 0),
        'lowerArmR': (-85, 0, 0),
        'spine': (12, 0, 0),
        'lift': (0.06, 0, 0),
        'footL': (-10, 0, 0),
        'footR': (-50, 0, 0),
      },
    ),
    (
      0.31,
      {
        'upperLegL': (25, 0, 0),
        'lowerLegL': (70, 0, 0),
        'upperLegR': (-50, 0, 0),
        'lowerLegR': (30, 0, 0),
        'upperArmL': (-45, 0, 8),
        'upperArmR': (40, 0, -8),
        'lowerArmL': (-80, 0, 0),
        'lowerArmR': (-80, 0, 0),
        'spine': (12, -6, 0),
        'lift': (0, 0, 0),
        'footL': (-60, 0, 0),
        'footR': (12, 0, 0),
      },
    ),
    (
      0.465,
      {
        'upperLegL': (-20, 0, 0),
        'lowerLegL': (100, 0, 0),
        'upperLegR': (-10, 0, 0),
        'lowerLegR': (20, 0, 0),
        'upperArmL': (0, 0, 8),
        'upperArmR': (0, 0, -8),
        'lowerArmL': (-85, 0, 0),
        'lowerArmR': (-85, 0, 0),
        'spine': (12, 0, 0),
        'lift': (0.06, 0, 0),
        'footL': (-50, 0, 0),
        'footR': (-10, 0, 0),
      },
    ),
    (
      0.62,
      {
        'upperLegL': (-50, 0, 0),
        'lowerLegL': (30, 0, 0),
        'upperLegR': (25, 0, 0),
        'lowerLegR': (70, 0, 0),
        'upperArmL': (40, 0, 8),
        'upperArmR': (-45, 0, -8),
        'lowerArmL': (-80, 0, 0),
        'lowerArmR': (-80, 0, 0),
        'spine': (12, 6, 0),
        'lift': (0, 0, 0),
        'footL': (12, 0, 0),
        'footR': (-60, 0, 0),
      },
    ),
  ]),
  Move('wave', 'Wave', 1.2, [
    (
      0,
      {
        'upperArmR': (0, 0, -160),
        'lowerArmR': (0, 0, -25),
        'handR': (0, -90, 0),
        'upperArmL': (0, 0, 6),
        'head': (0, -10, 0),
      },
    ),
    (
      0.3,
      {
        'upperArmR': (0, 0, -160),
        'lowerArmR': (0, 0, 20),
        'handR': (0, -90, 0),
        'upperArmL': (0, 0, 6),
        'head': (0, -10, 0),
      },
    ),
    (
      0.6,
      {
        'upperArmR': (0, 0, -160),
        'lowerArmR': (0, 0, -25),
        'handR': (0, -90, 0),
        'upperArmL': (0, 0, 6),
        'head': (0, -10, 0),
      },
    ),
    (
      0.9,
      {
        'upperArmR': (0, 0, -160),
        'lowerArmR': (0, 0, 20),
        'handR': (0, -90, 0),
        'upperArmL': (0, 0, 6),
        'head': (0, -10, 0),
      },
    ),
    (
      1.2,
      {
        'upperArmR': (0, 0, -160),
        'lowerArmR': (0, 0, -25),
        'upperArmL': (0, 0, 6),
        'head': (0, -10, 0),
      },
    ),
  ]),
  Move('dance', 'Dance', 1.6, levelFeet: true, [
    (
      0,
      {
        'upperArmL': (0, 0, 140),
        'upperArmR': (0, 0, -40),
        'lowerArmL': (0, 0, 20),
        'spine': (0, 0, 10),
        'head': (0, 0, -8),
        'upperLegL': (-10, 0, 0),
        'lowerLegL': (20, 0, 0),
        'lift': (-0.04, 0, 0),
      },
    ),
    (
      0.4,
      {
        'upperArmL': (0, 0, 60),
        'upperArmR': (0, 0, -60),
        'spine': (0, 15, 0),
        'lift': (0.02, 0, 0),
      },
    ),
    (
      0.8,
      {
        'upperArmL': (0, 0, 40),
        'upperArmR': (0, 0, -140),
        'lowerArmR': (0, 0, -20),
        'spine': (0, 0, -10),
        'head': (0, 0, 8),
        'upperLegR': (-10, 0, 0),
        'lowerLegR': (20, 0, 0),
        'lift': (-0.04, 0, 0),
      },
    ),
    (
      1.2,
      {
        'upperArmL': (0, 0, 60),
        'upperArmR': (0, 0, -60),
        'spine': (0, -15, 0),
        'lift': (0.02, 0, 0),
      },
    ),
    (
      1.6,
      {
        'upperArmL': (0, 0, 140),
        'upperArmR': (0, 0, -40),
        'lowerArmL': (0, 0, 20),
        'spine': (0, 0, 10),
        'head': (0, 0, -8),
        'upperLegL': (-10, 0, 0),
        'lowerLegL': (20, 0, 0),
        'lift': (-0.04, 0, 0),
      },
    ),
  ]),
  Move('jump', 'Hop', 1.1, loop: false, [
    (0, {..._arms}),
    (
      0.25,
      {
        'lift': (-0.18, 0, 0),
        'upperLegL': (-45, 0, 0),
        'upperLegR': (-45, 0, 0),
        'lowerLegL': (80, 0, 0),
        'lowerLegR': (80, 0, 0),
        'spine': (20, 0, 0),
        'footL': (-35, 0, 0),
        'footR': (-35, 0, 0),
        'upperArmL': (40, 0, 10),
        'upperArmR': (40, 0, -10),
      },
    ),
    (
      0.5,
      {
        'lift': (0.4, 0, 0),
        'upperArmL': (0, 0, 160),
        'upperArmR': (0, 0, -160),
        'lowerLegL': (20, 0, 0),
        'lowerLegR': (20, 0, 0),
        'footL': (35, 0, 0),
        'footR': (35, 0, 0),
      },
    ),
    (
      0.78,
      {
        'lift': (-0.12, 0, 0),
        'upperLegL': (-30, 0, 0),
        'upperLegR': (-30, 0, 0),
        'lowerLegL': (55, 0, 0),
        'lowerLegR': (55, 0, 0),
        'spine': (12, 0, 0),
        'footL': (-25, 0, 0),
        'footR': (-25, 0, 0),
      },
    ),
    (1.1, {..._arms}),
  ]),
  Move('sit', 'Sit down', 1.0, loop: false, [
    (0, {..._arms}),
    (
      1.0,
      {
        'lift': (-0.45, 0, 0),
        'upperLegL': (-90, 0, 0),
        'upperLegR': (-90, 0, 0),
        'lowerLegL': (90, 0, 0),
        'lowerLegR': (90, 0, 0),
        'upperArmL': (-30, 0, 5),
        'upperArmR': (-30, 0, -5),
        'lowerArmL': (-40, 0, 0),
        'lowerArmR': (-40, 0, 0),
      },
    ),
  ]),
  Move('clap', 'Clap', 0.5, [
    (
      0,
      {
        'upperArmL': (-55, 0, 25),
        'upperArmR': (-55, 0, -25),
        'lowerArmL': (-40, 0, -30),
        'lowerArmR': (-40, 0, 30),
      },
    ),
    (
      0.25,
      {
        'upperArmL': (-55, 0, 8),
        'upperArmR': (-55, 0, -8),
        'lowerArmL': (-40, 0, -50),
        'lowerArmR': (-40, 0, 50),
      },
    ),
    (
      0.5,
      {
        'upperArmL': (-55, 0, 25),
        'upperArmR': (-55, 0, -25),
        'lowerArmL': (-40, 0, -30),
        'lowerArmR': (-40, 0, 30),
      },
    ),
  ]),
  Move('bow', 'Bow', 2.0, loop: false, [
    (0, {..._arms}),
    (
      0.6,
      {
        'spine': (35, 0, 0),
        'chest': (20, 0, 0),
        'head': (10, 0, 0),
        'upperArmL': (-10, 0, 4),
        'upperArmR': (-10, 0, -4),
      },
    ),
    (
      1.3,
      {
        'spine': (35, 0, 0),
        'chest': (20, 0, 0),
        'head': (10, 0, 0),
        'upperArmL': (-10, 0, 4),
        'upperArmR': (-10, 0, -4),
      },
    ),
    (2.0, {..._arms}),
  ]),
  // (both played from their scores in moves_body.dart)
  Move('bowSmall', 'Small bow', 1.2, loop: false, [
    (0, {..._arms}),
    (1.2, {..._arms}),
  ]),
  Move('bowDeep', 'Deep bow', 4.2, loop: false, [
    (0, {..._arms}),
    (4.2, {..._arms}),
  ]),
  Move('point', 'Point', 1.6, loop: false, [
    (0, {..._arms}),
    (
      0.4,
      {
        'upperArmR': (-90, 0, -10),
        'lowerArmR': (-5, 0, 0),
        'head': (0, -15, 0),
        'chest': (0, -10, 0),
      },
    ),
    (
      1.6,
      {
        'upperArmR': (-90, 0, -10),
        'lowerArmR': (-5, 0, 0),
        'head': (0, -15, 0),
        'chest': (0, -10, 0),
      },
    ),
  ]),
  Move('cheer', 'Cheer', 0.8, [
    (
      0,
      {
        'upperArmL': (0, 0, 160),
        'upperArmR': (0, 0, -160),
        'lift': (0.0, 0, 0),
        'head': (-10, 0, 0),
      },
    ),
    (
      0.4,
      {
        'upperArmL': (0, 0, 130),
        'upperArmR': (0, 0, -130),
        'lowerArmL': (0, 0, 30),
        'lowerArmR': (0, 0, -30),
        'lift': (0.06, 0, 0),
        'head': (-15, 0, 0),
      },
    ),
    (
      0.8,
      {
        'upperArmL': (0, 0, 160),
        'upperArmR': (0, 0, -160),
        'lift': (0.0, 0, 0),
        'head': (-10, 0, 0),
      },
    ),
  ]),
  Move('kick', 'Kick', 1.0, loop: false, [
    (0, {..._arms}),
    (
      0.3,
      {
        'upperLegR': (20, 0, 0),
        'lowerLegR': (80, 0, 0),
        'upperArmL': (-30, 0, 20),
        'upperArmR': (30, 0, -20),
      },
    ),
    (
      0.45,
      {
        'upperLegR': (-85, 0, 0),
        'lowerLegR': (0, 0, 0),
        'spine': (-10, 0, 0),
        'upperArmL': (30, 0, 30),
        'upperArmR': (-30, 0, -30),
      },
    ),
    (1.0, {..._arms}),
  ]),
  Move('lie', 'Fall over', 1.4, loop: false, [
    (0, {..._arms}),
    (
      0.5,
      {
        'lift': (-0.3, 0, 0),
        'hips': (-40, 0, 0),
        'upperArmL': (0, 0, 60),
        'upperArmR': (0, 0, -60),
      },
    ),
    (
      1.0,
      {
        'lift': (-0.8, 0, 0),
        'hips': (-90, 0, 0),
        'upperArmL': (0, 0, 80),
        'upperArmR': (0, 0, -80),
        'head': (10, 0, 0),
      },
    ),
    (
      1.4,
      {
        'lift': (-0.8, 0, 0),
        'hips': (-90, 0, 0),
        'upperArmL': (0, 0, 70),
        'upperArmR': (0, 0, -70),
        'head': (5, 0, 0),
      },
    ),
  ]),
  Move('think', 'Think', 2.4, [
    (
      0,
      {
        'upperArmR': (-40, 0, -20),
        'lowerArmR': (-125, 0, 0),
        'upperArmL': (-20, 0, 25),
        'lowerArmL': (-80, 0, -30),
        'head': (8, 0, 6),
      },
    ),
    (
      1.2,
      {
        'upperArmR': (-40, 0, -20),
        'lowerArmR': (-125, 0, 0),
        'upperArmL': (-20, 0, 25),
        'lowerArmL': (-80, 0, -30),
        'head': (12, 8, -4),
      },
    ),
    (
      2.4,
      {
        'upperArmR': (-40, 0, -20),
        'lowerArmR': (-125, 0, 0),
        'upperArmL': (-20, 0, 25),
        'lowerArmL': (-80, 0, -30),
        'head': (8, 0, 6),
      },
    ),
  ]),
  Move('talk', 'Talk', 2.0, [
    (
      0,
      {
        'upperArmL': (-20, 0, 10),
        'lowerArmL': (-60, 20, 0),
        'upperArmR': (-5, 0, -8),
        'head': (0, 0, 0),
      },
    ),
    (
      0.5,
      {
        'upperArmL': (-5, 0, 8),
        'upperArmR': (-25, 0, -10),
        'lowerArmR': (-65, -20, 0),
        'head': (4, 6, 0),
      },
    ),
    (
      1.0,
      {
        'upperArmL': (-25, 0, 15),
        'lowerArmL': (-55, 30, 0),
        'upperArmR': (-10, 0, -8),
        'head': (-3, -4, 0),
      },
    ),
    (
      1.5,
      {
        'upperArmL': (-5, 0, 8),
        'upperArmR': (-20, 0, -12),
        'lowerArmR': (-60, -25, 0),
        'head': (3, 2, 0),
      },
    ),
    (
      2.0,
      {
        'upperArmL': (-20, 0, 10),
        'lowerArmL': (-60, 20, 0),
        'upperArmR': (-5, 0, -8),
        'head': (0, 0, 0),
      },
    ),
  ]),
  Move('shrug', 'Shrug', 1.4, loop: false, [
    (0, {..._arms}),
    (
      0.4,
      {
        'upperArmL': (-10, 0, 25),
        'upperArmR': (-10, 0, -25),
        'lowerArmL': (-80, 60, 0),
        'lowerArmR': (-80, -60, 0),
        'head': (0, 0, 12),
        'chest': (-4, 0, 0),
      },
    ),
    (
      1.0,
      {
        'upperArmL': (-10, 0, 25),
        'upperArmR': (-10, 0, -25),
        'lowerArmL': (-80, 60, 0),
        'lowerArmR': (-80, -60, 0),
        'head': (0, 0, 12),
        'chest': (-4, 0, 0),
      },
    ),
    (1.4, {..._arms}),
  ]),
  Move('nod', 'Nod yes', 0.8, [
    (0, {..._arms, 'head': (0, 0, 0)}),
    (0.2, {..._arms, 'head': (18, 0, 0)}),
    (0.4, {..._arms, 'head': (0, 0, 0)}),
    (0.6, {..._arms, 'head': (18, 0, 0)}),
    (0.8, {..._arms, 'head': (0, 0, 0)}),
  ]),
  Move('shake', 'Shake head', 0.8, [
    (0, {..._arms, 'head': (0, 0, 0)}),
    (0.2, {..._arms, 'head': (0, 28, 0)}),
    (0.6, {..._arms, 'head': (0, -28, 0)}),
    (0.8, {..._arms, 'head': (0, 0, 0)}),
  ]),
  // (A one-off attack, a left and a right: it does not loop.)
  Move('punch', 'Punch', 0.7, loop: false, [
    (
      0,
      {
        'upperArmL': (-60, 0, 20),
        'lowerArmL': (-110, 0, 0),
        'upperArmR': (-60, 0, -20),
        'lowerArmR': (-110, 0, 0),
        'spine': (5, 15, 0),
      },
    ),
    (
      0.17,
      {
        'upperArmL': (-90, 0, 5),
        'lowerArmL': (-5, 0, 0),
        'upperArmR': (-60, 0, -20),
        'lowerArmR': (-110, 0, 0),
        'spine': (5, -20, 0),
      },
    ),
    (
      0.35,
      {
        'upperArmL': (-60, 0, 20),
        'lowerArmL': (-110, 0, 0),
        'upperArmR': (-60, 0, -20),
        'lowerArmR': (-110, 0, 0),
        'spine': (5, 0, 0),
      },
    ),
    (
      0.52,
      {
        'upperArmL': (-60, 0, 20),
        'lowerArmL': (-110, 0, 0),
        'upperArmR': (-90, 0, -5),
        'lowerArmR': (-5, 0, 0),
        'spine': (5, 20, 0),
      },
    ),
    (
      0.7,
      {
        'upperArmL': (-60, 0, 20),
        'lowerArmL': (-110, 0, 0),
        'upperArmR': (-60, 0, -20),
        'lowerArmR': (-110, 0, 0),
        'spine': (5, 15, 0),
      },
    ),
  ]),
  Move('crouch', 'Crouch', 0.8, loop: false, [
    (0, {..._arms}),
    (
      0.8,
      {
        'lift': (-0.38, 0, 0),
        'upperLegL': (-70, 0, 6),
        'upperLegR': (-70, 0, -6),
        'lowerLegL': (120, 0, 0),
        'lowerLegR': (120, 0, 0),
        'footL': (-50, 0, 0),
        'footR': (-50, 0, 0),
        'spine': (25, 0, 0),
        'upperArmL': (-40, 0, 10),
        'upperArmR': (-40, 0, -10),
        'lowerArmL': (-40, 0, 0),
        'lowerArmR': (-40, 0, 0),
      },
    ),
  ]),
  // ---- Music video moves (loops timed for ~86 BPM: one beat 0.7 s) ----
  Move('rap', 'Rap', 1.4, [
    (
      0.0,
      {
        'upperArmR': (-55, 0, -12),
        'lowerArmR': (-70, 0, 10),
        'upperArmL': (-15, 0, 10),
        'lowerArmL': (-25, 0, 0),
        'head': (10, 0, 0),
        'spine': (6, 6, 0),
        'lift': (-0.03, 0, 0),
        'lowerLegL': (10, 0, 0),
        'lowerLegR': (10, 0, 0),
        'upperLegL': (-5, 0, 0),
        'upperLegR': (-5, 0, 0),
      },
    ),
    (
      0.35,
      {
        'upperArmR': (-75, 0, -12),
        'lowerArmR': (-45, 0, 10),
        'upperArmL': (-15, 0, 10),
        'lowerArmL': (-25, 0, 0),
        'head': (-4, 0, 0),
        'spine': (2, 0, 0),
        'lift': (0, 0, 0),
      },
    ),
    (
      0.7,
      {
        'upperArmR': (-50, 0, -25),
        'lowerArmR': (-75, 0, 25),
        'upperArmL': (-20, 0, 12),
        'lowerArmL': (-30, 0, 0),
        'head': (10, 0, 0),
        'spine': (6, -6, 0),
        'lift': (-0.03, 0, 0),
        'lowerLegL': (10, 0, 0),
        'lowerLegR': (10, 0, 0),
        'upperLegL': (-5, 0, 0),
        'upperLegR': (-5, 0, 0),
      },
    ),
    (
      1.05,
      {
        'upperArmR': (-75, 0, -12),
        'lowerArmR': (-45, 0, 10),
        'upperArmL': (-15, 0, 10),
        'lowerArmL': (-25, 0, 0),
        'head': (-4, 0, 0),
        'spine': (2, 0, 0),
        'lift': (0, 0, 0),
      },
    ),
    (
      1.4,
      {
        'upperArmR': (-55, 0, -12),
        'lowerArmR': (-70, 0, 10),
        'upperArmL': (-15, 0, 10),
        'lowerArmL': (-25, 0, 0),
        'head': (10, 0, 0),
        'spine': (6, 6, 0),
        'lift': (-0.03, 0, 0),
        'lowerLegL': (10, 0, 0),
        'lowerLegR': (10, 0, 0),
        'upperLegL': (-5, 0, 0),
        'upperLegR': (-5, 0, 0),
      },
    ),
  ]),
  Move('rap2', 'Rap (both hands)', 1.4, [
    (
      0.0,
      {
        'upperArmL': (-80, 0, 20),
        'lowerArmL': (-20, 0, 0),
        'upperArmR': (-30, 0, -20),
        'lowerArmR': (-60, 0, 0),
        'chest': (8, 15, 0),
        'head': (8, -10, 0),
        'lift': (-0.03, 0, 0),
      },
    ),
    (
      0.35,
      {
        'upperArmL': (-55, 0, 15),
        'lowerArmL': (-45, 0, 0),
        'upperArmR': (-45, 0, -15),
        'lowerArmR': (-45, 0, 0),
        'chest': (2, 0, 0),
        'head': (-4, 0, 0),
        'lift': (0, 0, 0),
      },
    ),
    (
      0.7,
      {
        'upperArmL': (-30, 0, 20),
        'lowerArmL': (-60, 0, 0),
        'upperArmR': (-80, 0, -20),
        'lowerArmR': (-20, 0, 0),
        'chest': (8, -15, 0),
        'head': (8, 10, 0),
        'lift': (-0.03, 0, 0),
      },
    ),
    (
      1.05,
      {
        'upperArmL': (-55, 0, 15),
        'lowerArmL': (-45, 0, 0),
        'upperArmR': (-45, 0, -15),
        'lowerArmR': (-45, 0, 0),
        'chest': (2, 0, 0),
        'head': (-4, 0, 0),
        'lift': (0, 0, 0),
      },
    ),
    (
      1.4,
      {
        'upperArmL': (-80, 0, 20),
        'lowerArmL': (-20, 0, 0),
        'upperArmR': (-30, 0, -20),
        'lowerArmR': (-60, 0, 0),
        'chest': (8, 15, 0),
        'head': (8, -10, 0),
        'lift': (-0.03, 0, 0),
      },
    ),
  ]),
  Move('rapMic', 'Rap with a mic', 1.4, [
    (
      0.0,
      {
        'upperArmR': (-75, 0, 25),
        'lowerArmR': (-115, 0, 0),
        'upperArmL': (-45, 0, 25),
        'lowerArmL': (-40, 0, 0),
        'head': (10, 0, 0),
        'lift': (-0.03, 0, 0),
      },
    ),
    (
      0.35,
      {
        'upperArmR': (-75, 0, 25),
        'lowerArmR': (-115, 0, 0),
        'upperArmL': (-70, 0, 15),
        'lowerArmL': (-20, 0, 0),
        'head': (-3, 0, 0),
        'lift': (0, 0, 0),
      },
    ),
    (
      0.7,
      {
        'upperArmR': (-75, 0, 25),
        'lowerArmR': (-115, 0, 0),
        'upperArmL': (-45, 0, 30),
        'lowerArmL': (-50, 0, 0),
        'head': (10, 0, 0),
        'lift': (-0.03, 0, 0),
      },
    ),
    (
      1.05,
      {
        'upperArmR': (-75, 0, 25),
        'lowerArmR': (-115, 0, 0),
        'upperArmL': (-70, 0, 15),
        'lowerArmL': (-20, 0, 0),
        'head': (-3, 0, 0),
        'lift': (0, 0, 0),
      },
    ),
    (
      1.4,
      {
        'upperArmR': (-75, 0, 25),
        'lowerArmR': (-115, 0, 0),
        'upperArmL': (-45, 0, 25),
        'lowerArmL': (-40, 0, 0),
        'head': (10, 0, 0),
        'lift': (-0.03, 0, 0),
      },
    ),
  ]),
  Move('bounce', 'Bounce to the beat', 0.7, levelFeet: true, [
    (
      0.0,
      {
        ..._arms,
        'head': (12, 0, 0),
        'lift': (-0.04, 0, 0),
        'lowerLegL': (14, 0, 0),
        'lowerLegR': (14, 0, 0),
        'upperLegL': (-7, 0, 0),
        'upperLegR': (-7, 0, 0),
        'spine': (5, 0, 0),
      },
    ),
    (
      0.35,
      {..._arms, 'head': (-4, 0, 0), 'lift': (0, 0, 0), 'spine': (0, 0, 0)},
    ),
    (
      0.7,
      {
        ..._arms,
        'head': (12, 0, 0),
        'lift': (-0.04, 0, 0),
        'lowerLegL': (14, 0, 0),
        'lowerLegR': (14, 0, 0),
        'upperLegL': (-7, 0, 0),
        'upperLegR': (-7, 0, 0),
        'spine': (5, 0, 0),
      },
    ),
  ]),
  Move('stance', 'B-boy stance', 2.8, [
    (
      0.0,
      {
        'upperArmL': (-40, 0, -28),
        'lowerArmL': (-100, 0, -35),
        'upperArmR': (-45, 0, 28),
        'lowerArmR': (-100, 0, 35),
        'head': (-8, 0, 0),
        'upperLegL': (0, 0, 8),
        'upperLegR': (0, 0, -8),
      },
    ),
    (
      1.4,
      {
        'upperArmL': (-42, 0, -28),
        'lowerArmL': (-100, 0, -35),
        'upperArmR': (-47, 0, 28),
        'lowerArmR': (-100, 0, 35),
        'head': (-4, 8, 0),
        'chest': (-2, 0, 0),
        'upperLegL': (0, 0, 8),
        'upperLegR': (0, 0, -8),
      },
    ),
    (
      2.8,
      {
        'upperArmL': (-40, 0, -28),
        'lowerArmL': (-100, 0, -35),
        'upperArmR': (-45, 0, 28),
        'lowerArmR': (-100, 0, 35),
        'head': (-8, 0, 0),
        'upperLegL': (0, 0, 8),
        'upperLegR': (0, 0, -8),
      },
    ),
  ]),
  Move('scratch', 'DJ scratching', 0.7, [
    (
      0.0,
      {
        'spine': (18, 0, 0),
        'head': (12, 0, 0),
        'upperArmR': (-45, 0, -12),
        'lowerArmR': (-55, 0, 25),
        'handR': (0, 0, 0),
        'upperArmL': (-45, 0, 12),
        'lowerArmL': (-60, 0, -20),
        'lift': (-0.02, 0, 0),
      },
    ),
    (
      0.175,
      {
        'spine': (18, -4, 0),
        'head': (8, 0, 0),
        'upperArmR': (-38, 0, -20),
        'lowerArmR': (-50, 0, 35),
        'upperArmL': (-45, 0, 16),
        'lowerArmL': (-60, 0, -20),
        'lift': (0, 0, 0),
      },
    ),
    (
      0.35,
      {
        'spine': (18, 0, 0),
        'head': (12, 0, 0),
        'upperArmR': (-45, 0, -12),
        'lowerArmR': (-55, 0, 25),
        'upperArmL': (-45, 0, 8),
        'lowerArmL': (-60, 0, -20),
        'lift': (-0.02, 0, 0),
      },
    ),
    (
      0.525,
      {
        'spine': (18, 4, 0),
        'head': (8, 0, 0),
        'upperArmR': (-50, 0, -6),
        'lowerArmR': (-60, 0, 15),
        'upperArmL': (-45, 0, 16),
        'lowerArmL': (-60, 0, -20),
        'lift': (0, 0, 0),
      },
    ),
    (
      0.7,
      {
        'spine': (18, 0, 0),
        'head': (12, 0, 0),
        'upperArmR': (-45, 0, -12),
        'lowerArmR': (-55, 0, 25),
        'upperArmL': (-45, 0, 12),
        'lowerArmL': (-60, 0, -20),
        'lift': (-0.02, 0, 0),
      },
    ),
  ]),
  Move('swordStance', 'Sword stance', 2.8, [
    (
      0.0,
      {
        'upperArmL': (-115, 0, -18),
        'lowerArmL': (-35, 0, 0),
        'upperArmR': (-115, 0, 18),
        'lowerArmR': (-35, 0, 0),
        'upperLegL': (-18, 0, 12),
        'lowerLegL': (22, 0, 0),
        'upperLegR': (12, 0, -10),
        'lowerLegR': (12, 0, 0),
        'lift': (-0.07, 0, 0),
        'chest': (0, 20, 0),
        'head': (0, -20, 0),
      },
    ),
    (
      1.4,
      {
        'upperArmL': (-118, 0, -18),
        'lowerArmL': (-35, 0, 0),
        'upperArmR': (-118, 0, 18),
        'lowerArmR': (-35, 0, 0),
        'upperLegL': (-18, 0, 12),
        'lowerLegL': (22, 0, 0),
        'upperLegR': (12, 0, -10),
        'lowerLegR': (12, 0, 0),
        'lift': (-0.075, 0, 0),
        'chest': (-2, 20, 0),
        'head': (0, -20, 0),
      },
    ),
    (
      2.8,
      {
        'upperArmL': (-115, 0, -18),
        'lowerArmL': (-35, 0, 0),
        'upperArmR': (-115, 0, 18),
        'lowerArmR': (-35, 0, 0),
        'upperLegL': (-18, 0, 12),
        'lowerLegL': (22, 0, 0),
        'upperLegR': (12, 0, -10),
        'lowerLegR': (12, 0, 0),
        'lift': (-0.07, 0, 0),
        'chest': (0, 20, 0),
        'head': (0, -20, 0),
      },
    ),
  ]),
  Move('swordCut', 'Sword cut', 1.4, loop: false, [
    (
      0.0,
      {
        'upperArmL': (-115, 0, -18),
        'lowerArmL': (-35, 0, 0),
        'upperArmR': (-115, 0, 18),
        'lowerArmR': (-35, 0, 0),
        'lift': (-0.05, 0, 0),
      },
    ),
    (
      0.15,
      {
        'upperArmL': (-142, 0, -14),
        'lowerArmL': (-15, 0, 0),
        'upperArmR': (-142, 0, 14),
        'lowerArmR': (-15, 0, 0),
        'handR': (70, 0, 0),
        'spine': (-4, 0, 0),
        'lift': (-0.025, 0, 0),
      },
    ),
    (
      0.35,
      {
        'upperArmL': (-170, 0, -10),
        'lowerArmL': (-20, 0, 0),
        'upperArmR': (-175, 0, 10),
        'lowerArmR': (-5, 0, 0),
        // (the blade up along the arms, not down the back over the head)
        'handR': (70, 0, 0),
        'spine': (-8, 0, 0),
        'lift': (0, 0, 0),
      },
    ),
    (
      0.55,
      {
        'upperArmL': (-60, 0, -15),
        'lowerArmL': (-5, 0, 0),
        'upperArmR': (-60, 0, 15),
        'lowerArmR': (-5, 0, 0),
        'spine': (25, 0, 0),
        'upperLegL': (-40, 0, 0),
        'lowerLegL': (40, 0, 0),
        'upperLegR': (20, 0, 0),
        'lift': (-0.15, 0, 0),
      },
    ),
    (
      1.4,
      {
        'upperArmL': (-60, 0, -15),
        'lowerArmL': (-5, 0, 0),
        'upperArmR': (-60, 0, 15),
        'lowerArmR': (-5, 0, 0),
        'spine': (20, 0, 0),
        'upperLegL': (-40, 0, 0),
        'lowerLegL': (40, 0, 0),
        'upperLegR': (20, 0, 0),
        'lift': (-0.15, 0, 0),
      },
    ),
  ]),
  Move('kneel', 'Kneel (seiza)', 1.2, loop: false, [
    (0.0, {..._arms}),
    (
      1.2,
      {
        'lift': (-0.55, 0, 0),
        'upperLegL': (-90, 0, 0),
        'upperLegR': (-90, 0, 0),
        'lowerLegL': (160, 0, 0),
        'lowerLegR': (160, 0, 0),
        'footL': (-70, 0, 0),
        'footR': (-70, 0, 0),
        'upperArmL': (-25, 0, 5),
        'upperArmR': (-25, 0, -5),
        'lowerArmL': (-55, 0, 0),
        'lowerArmR': (-55, 0, 0),
        'head': (12, 0, 0),
      },
    ),
  ]),
  // ---- Dances for the music videos (loops of 2 or 4 beats at 86 BPM;
  // actions can speed them to the song's tempo with Action.rate). ----
  Move('twoStep', 'Two-step', 1.4, levelFeet: true, [
    (
      0,
      {
        'upperArmL': (-20, 0, 20),
        'upperArmR': (25, 0, -15),
        'lowerArmL': (-40, 0, 0),
        'lowerArmR': (-30, 0, 0),
        'spine': (0, 0, 6),
        'upperLegL': (-20, 0, 6),
        'lowerLegL': (25, 0, 0),
        'lift': (-0.02, 0, 0),
        'head': (6, 10, 0),
      },
    ),
    (
      0.35,
      {
        'upperArmL': (0, 0, 15),
        'upperArmR': (0, 0, -15),
        'lowerArmL': (-30, 0, 0),
        'lowerArmR': (-30, 0, 0),
        'lift': (-0.05, 0, 0),
        'lowerLegL': (12, 0, 0),
        'lowerLegR': (12, 0, 0),
        'head': (12, 0, 0),
      },
    ),
    (
      0.7,
      {
        'upperArmL': (25, 0, 15),
        'upperArmR': (-20, 0, -20),
        'lowerArmL': (-30, 0, 0),
        'lowerArmR': (-40, 0, 0),
        'spine': (0, 0, -6),
        'upperLegR': (-20, 0, -6),
        'lowerLegR': (25, 0, 0),
        'lift': (-0.02, 0, 0),
        'head': (6, -10, 0),
      },
    ),
    (
      1.05,
      {
        'upperArmL': (0, 0, 15),
        'upperArmR': (0, 0, -15),
        'lowerArmL': (-30, 0, 0),
        'lowerArmR': (-30, 0, 0),
        'lift': (-0.05, 0, 0),
        'lowerLegL': (12, 0, 0),
        'lowerLegR': (12, 0, 0),
        'head': (12, 0, 0),
      },
    ),
    (
      1.4,
      {
        'upperArmL': (-20, 0, 20),
        'upperArmR': (25, 0, -15),
        'lowerArmL': (-40, 0, 0),
        'lowerArmR': (-30, 0, 0),
        'spine': (0, 0, 6),
        'upperLegL': (-20, 0, 6),
        'lowerLegL': (25, 0, 0),
        'lift': (-0.02, 0, 0),
        'head': (6, 10, 0),
      },
    ),
  ]),
  Move('headbang', 'Head bang', 0.7, [
    (
      0,
      {
        ..._arms,
        'head': (45, 0, 0),
        'spine': (20, 0, 0),
        'chest': (10, 0, 0),
        'lift': (-0.04, 0, 0),
        'lowerLegL': (15, 0, 0),
        'lowerLegR': (15, 0, 0),
        'upperLegL': (-8, 0, 0),
        'upperLegR': (-8, 0, 0),
      },
    ),
    (
      0.25,
      {
        ..._arms,
        'head': (-20, 0, 0),
        'spine': (5, 0, 0),
        'chest': (0, 0, 0),
        'lift': (0, 0, 0),
      },
    ),
    (
      0.7,
      {
        ..._arms,
        'head': (45, 0, 0),
        'spine': (20, 0, 0),
        'chest': (10, 0, 0),
        'lift': (-0.04, 0, 0),
        'lowerLegL': (15, 0, 0),
        'lowerLegR': (15, 0, 0),
        'upperLegL': (-8, 0, 0),
        'upperLegR': (-8, 0, 0),
      },
    ),
  ]),
  Move('robot', 'Robot', 2.8, [
    (
      0,
      {
        'upperArmL': (-90, 0, 10),
        'lowerArmL': (0, 0, 0),
        'upperArmR': (0, 0, -10),
        'lowerArmR': (-90, 0, 0),
        'head': (0, 30, 0),
      },
    ),
    (
      0.6,
      {
        'upperArmL': (-90, 0, 10),
        'lowerArmL': (0, 0, 0),
        'upperArmR': (0, 0, -10),
        'lowerArmR': (-90, 0, 0),
        'head': (0, 30, 0),
      },
    ),
    (
      0.7,
      {
        'upperArmL': (0, 0, 90),
        'lowerArmL': (0, 0, 90),
        'upperArmR': (0, 0, -90),
        'lowerArmR': (0, 0, 0),
        'head': (0, -30, 0),
      },
    ),
    (
      1.3,
      {
        'upperArmL': (0, 0, 90),
        'lowerArmL': (0, 0, 90),
        'upperArmR': (0, 0, -90),
        'lowerArmR': (0, 0, 0),
        'head': (0, -30, 0),
      },
    ),
    (
      1.4,
      {
        'upperArmL': (0, 0, 10),
        'lowerArmL': (-90, 0, 0),
        'upperArmR': (-90, 0, -10),
        'lowerArmR': (0, 0, 0),
        'head': (10, 0, 0),
        'spine': (0, 20, 0),
      },
    ),
    (
      2.0,
      {
        'upperArmL': (0, 0, 10),
        'lowerArmL': (-90, 0, 0),
        'upperArmR': (-90, 0, -10),
        'lowerArmR': (0, 0, 0),
        'head': (10, 0, 0),
        'spine': (0, 20, 0),
      },
    ),
    (
      2.1,
      {
        'upperArmL': (0, 0, 160),
        'upperArmR': (0, 0, -20),
        'lowerArmR': (-90, 0, 0),
        'head': (0, 0, 0),
        'spine': (0, -20, 0),
      },
    ),
    (
      2.7,
      {
        'upperArmL': (0, 0, 160),
        'upperArmR': (0, 0, -20),
        'lowerArmR': (-90, 0, 0),
        'head': (0, 0, 0),
        'spine': (0, -20, 0),
      },
    ),
    (
      2.8,
      {
        'upperArmL': (-90, 0, 10),
        'lowerArmL': (0, 0, 0),
        'upperArmR': (0, 0, -10),
        'lowerArmR': (-90, 0, 0),
        'head': (0, 30, 0),
      },
    ),
  ]),
  Move('armWave', 'Arm wave', 1.4, levelFeet: true, [
    (
      0,
      {
        'upperArmL': (0, 0, 80),
        'lowerArmL': (0, 0, 40),
        'upperArmR': (0, 0, -100),
        'lowerArmR': (0, 0, -20),
        'spine': (0, 0, 5),
      },
    ),
    (
      0.35,
      {
        'upperArmL': (0, 0, 95),
        'lowerArmL': (0, 0, 0),
        'upperArmR': (0, 0, -85),
        'lowerArmR': (0, 0, 20),
        'spine': (0, 0, 0),
      },
    ),
    (
      0.7,
      {
        'upperArmL': (0, 0, 100),
        'lowerArmL': (0, 0, -20),
        'upperArmR': (0, 0, -80),
        'lowerArmR': (0, 0, -40),
        'spine': (0, 0, -5),
      },
    ),
    (
      1.05,
      {
        'upperArmL': (0, 0, 85),
        'lowerArmL': (0, 0, 20),
        'upperArmR': (0, 0, -95),
        'lowerArmR': (0, 0, 0),
        'spine': (0, 0, 0),
      },
    ),
    (
      1.4,
      {
        'upperArmL': (0, 0, 80),
        'lowerArmL': (0, 0, 40),
        'upperArmR': (0, 0, -100),
        'lowerArmR': (0, 0, -20),
        'spine': (0, 0, 5),
      },
    ),
  ]),
  // Punching the air: the hand cocked by the shoulder with the elbow
  // forward, thrown up and forward on the beat and dropping back (never
  // a hand to the brow); the other arm hangs loose and swings.
  Move('fistPump', 'Fist pump', 0.7, levelFeet: true, [
    (
      0,
      {
        'upperArmL': (7, 0, 9),
        'lowerArmL': (-20, 0, 0),
        'upperArmR': (-24, 0, -36),
        'lowerArmR': (-112, 0, 0),
        'head': (8, 0, 0),
        'lift': (-0.03, 0, 0),
      },
    ),
    (
      0.15,
      {
        'upperArmL': (-9, 0, 13),
        'lowerArmL': (-36, 0, 0),
        'upperArmR': (-152, 0, -20),
        'lowerArmR': (-24, 0, 0),
        'head': (-12, 0, 0),
        'lift': (0.02, 0, 0),
      },
    ),
    (
      0.7,
      {
        'upperArmL': (7, 0, 9),
        'lowerArmL': (-20, 0, 0),
        'upperArmR': (-24, 0, -36),
        'lowerArmR': (-112, 0, 0),
        'head': (8, 0, 0),
        'lift': (-0.03, 0, 0),
      },
    ),
  ]),
  Move('sway', 'Sway', 2.8, levelFeet: true, [
    (
      0,
      {
        'upperArmL': (10, 0, 12),
        'upperArmR': (-10, 0, -8),
        'spine': (0, 0, 8),
        'head': (0, 0, 6),
        'lift': (-0.01, 0, 0),
      },
    ),
    (
      1.4,
      {
        'upperArmL': (-10, 0, 8),
        'upperArmR': (10, 0, -12),
        'spine': (0, 0, -8),
        'head': (0, 0, -6),
        'lift': (-0.01, 0, 0),
      },
    ),
    (
      2.8,
      {
        'upperArmL': (10, 0, 12),
        'upperArmR': (-10, 0, -8),
        'spine': (0, 0, 8),
        'head': (0, 0, 6),
        'lift': (-0.01, 0, 0),
      },
    ),
  ]),
  Move('stomp', 'Stomp', 1.4, levelFeet: true, [
    (
      0,
      {
        'upperArmL': (-30, 0, 25),
        'lowerArmL': (-60, 0, 0),
        'upperArmR': (-30, 0, -25),
        'lowerArmR': (-60, 0, 0),
        'upperLegL': (-60, 0, 0),
        'lowerLegL': (70, 0, 0),
        'spine': (10, 0, 0),
      },
    ),
    (
      0.3,
      {
        'upperArmL': (-10, 0, 30),
        'lowerArmL': (-40, 0, 0),
        'upperArmR': (-10, 0, -30),
        'lowerArmR': (-40, 0, 0),
        'lift': (-0.05, 0, 0),
        'lowerLegL': (15, 0, 0),
        'lowerLegR': (15, 0, 0),
        'head': (15, 0, 0),
      },
    ),
    (
      0.7,
      {
        'upperArmL': (-30, 0, 25),
        'lowerArmL': (-60, 0, 0),
        'upperArmR': (-30, 0, -25),
        'lowerArmR': (-60, 0, 0),
        'upperLegR': (-60, 0, 0),
        'lowerLegR': (70, 0, 0),
        'spine': (10, 0, 0),
      },
    ),
    (
      1.0,
      {
        'upperArmL': (-10, 0, 30),
        'lowerArmL': (-40, 0, 0),
        'upperArmR': (-10, 0, -30),
        'lowerArmR': (-40, 0, 0),
        'lift': (-0.05, 0, 0),
        'lowerLegL': (15, 0, 0),
        'lowerLegR': (15, 0, 0),
        'head': (15, 0, 0),
      },
    ),
    (
      1.4,
      {
        'upperArmL': (-30, 0, 25),
        'lowerArmL': (-60, 0, 0),
        'upperArmR': (-30, 0, -25),
        'lowerArmR': (-60, 0, 0),
        'upperLegL': (-60, 0, 0),
        'lowerLegL': (70, 0, 0),
        'spine': (10, 0, 0),
      },
    ),
  ]),
  Move('shimmy', 'Shimmy', 0.7, levelFeet: true, [
    (
      0,
      {
        'upperArmL': (-40, 0, 40),
        'lowerArmL': (-70, 0, 0),
        'upperArmR': (-40, 0, -40),
        'lowerArmR': (-70, 0, 0),
        'chest': (0, 18, 0),
        'lift': (-0.04, 0, 0),
        'lowerLegL': (18, 0, 0),
        'lowerLegR': (18, 0, 0),
      },
    ),
    (
      0.175,
      {
        'upperArmL': (-40, 0, 40),
        'lowerArmL': (-70, 0, 0),
        'upperArmR': (-40, 0, -40),
        'lowerArmR': (-70, 0, 0),
        'chest': (0, -18, 0),
        'lift': (-0.05, 0, 0),
      },
    ),
    (
      0.35,
      {
        'upperArmL': (-40, 0, 40),
        'lowerArmL': (-70, 0, 0),
        'upperArmR': (-40, 0, -40),
        'lowerArmR': (-70, 0, 0),
        'chest': (0, 18, 0),
        'lift': (-0.04, 0, 0),
      },
    ),
    (
      0.525,
      {
        'upperArmL': (-40, 0, 40),
        'lowerArmL': (-70, 0, 0),
        'upperArmR': (-40, 0, -40),
        'lowerArmR': (-70, 0, 0),
        'chest': (0, -18, 0),
        'lift': (-0.05, 0, 0),
      },
    ),
    (
      0.7,
      {
        'upperArmL': (-40, 0, 40),
        'lowerArmL': (-70, 0, 0),
        'upperArmR': (-40, 0, -40),
        'lowerArmR': (-70, 0, 0),
        'chest': (0, 18, 0),
        'lift': (-0.04, 0, 0),
        'lowerLegL': (18, 0, 0),
        'lowerLegR': (18, 0, 0),
      },
    ),
  ]),
  Move('lean', 'Lean back', 1.4, [
    (
      0,
      {
        'upperArmL': (20, 0, 20),
        'upperArmR': (20, 0, -20),
        'lowerArmL': (-20, 0, 0),
        'lowerArmR': (-20, 0, 0),
        'spine': (-14, 0, 0),
        'head': (10, 0, 0),
        'lowerLegL': (20, 0, 0),
        'lowerLegR': (20, 0, 0),
        'upperLegL': (-12, 0, 0),
        'upperLegR': (-12, 0, 0),
        'lift': (-0.05, 0, 0),
      },
    ),
    (
      0.7,
      {
        'upperArmL': (25, 0, 22),
        'upperArmR': (25, 0, -22),
        'lowerArmL': (-15, 0, 0),
        'lowerArmR': (-15, 0, 0),
        'spine': (-20, 0, 0),
        'head': (-5, 0, 0),
        'lowerLegL': (24, 0, 0),
        'lowerLegR': (24, 0, 0),
        'upperLegL': (-14, 0, 0),
        'upperLegR': (-14, 0, 0),
        'lift': (-0.06, 0, 0),
      },
    ),
    (
      1.4,
      {
        'upperArmL': (20, 0, 20),
        'upperArmR': (20, 0, -20),
        'lowerArmL': (-20, 0, 0),
        'lowerArmR': (-20, 0, 0),
        'spine': (-14, 0, 0),
        'head': (10, 0, 0),
        'lowerLegL': (20, 0, 0),
        'lowerLegR': (20, 0, 0),
        'upperLegL': (-12, 0, 0),
        'upperLegR': (-12, 0, 0),
        'lift': (-0.05, 0, 0),
      },
    ),
  ]),
  // (the arms are placed by hand_place.dart: these keys are the rest of
  // the body, the head lifting into each clap)
  Move('clapHigh', 'Clap overhead', 1.4, levelFeet: true, [
    (
      0,
      {
        'upperArmL': (0, 0, 150),
        'upperArmR': (0, 0, -150),
        'lowerArmL': (0, 0, 20),
        'lowerArmR': (0, 0, -20),
        'head': (0, 0, 0),
      },
    ),
    (
      0.35,
      {
        'upperArmL': (0, 0, 150),
        'upperArmR': (0, 0, -150),
        'lowerArmL': (0, 0, 20),
        'lowerArmR': (0, 0, -20),
        'head': (-10, 0, 0),
      },
    ),
    (
      0.7,
      {
        'upperArmL': (0, 0, 150),
        'upperArmR': (0, 0, -150),
        'lowerArmL': (0, 0, 20),
        'lowerArmR': (0, 0, -20),
        'head': (0, 0, 0),
      },
    ),
    (
      1.05,
      {
        'upperArmL': (0, 0, 150),
        'upperArmR': (0, 0, -150),
        'lowerArmL': (0, 0, 20),
        'lowerArmR': (0, 0, -20),
        'head': (-10, 0, 0),
      },
    ),
    (
      1.4,
      {
        'upperArmL': (0, 0, 150),
        'upperArmR': (0, 0, -150),
        'lowerArmL': (0, 0, 20),
        'lowerArmR': (0, 0, -20),
        'head': (0, 0, 0),
      },
    ),
  ]),
];

/// Every human move: the keyframed ones above and the new ones in
/// moves_more.dart.
/// The basic moves exactly as posed (for the tools that compare them with
/// what [moves] plays).
List<Move> get keyedMoves => _keyedMoves;

final moves = <Move>[
  for (final m in _keyedMoves) _keyed(m),
  ...moreMoves,
  ...danceMoves,
  ...jrpgMoves,
  ...remixMoves,
  ...remixField,
  ...gearMoves,
  ...mannerMoves,
  ...climbMoves,
  ...platformMoves,
  ...emotionPoses,
  ...photoPoses,
  ...rideMoves,
  ...energyMoves,
  ...brushMoves,
  ...gunMoves,
  ...everydayMoves,
  ...elderMoves,
  ...goofyMoves,
  ...turningMoves,
  ...groundMoves,
  ...crawlMoves,
  ...runningMoves,
  ...walkerMoves,
  ...shortDances,
  ...cheers,
  ...tumbles,
  ...kicks,
  ...boxing,
  ...gestures,
  ...swagger,
  ...drama,
  ...party,
  ...stickMoves,
];

/// One of [_keyedMoves] made ready (once: [moves] has the same one).
Move _keyed(Move m) => _ready[m.id] ??= switch (m.id) {
  'walk' => gaitMove(m.id, m.label, m.duration, walkGait),
  'run' => gaitMove(m.id, m.label, m.duration, runGait),
  _ => humanMove(bodyMove(m)),
};
final _ready = <String, Move>{};

/// Moves for a skeleton kind.
List<Move> movesFor(String rig) => rig == 'human' ? moves : const [];

Move? moveById(String id, [String rig = 'human']) {
  // (The everyday ones, idle first of all, without making every other
  // move ready: that takes seconds.)
  if (rig == 'human') {
    for (final m in _keyedMoves) {
      if (m.id == id) return _keyed(m);
    }
  }
  if (firstPersonOf.containsKey(id)) {
    return firstPersonMoves.firstWhere((m) => m.id == id);
  }
  if (everydayFirstMove(id) case final m?) return m;
  for (final m in movesFor(rig)) {
    if (m.id == id) return m;
  }
  return null;
}

/// When something happens in move [id] that its hands are there for: a
/// blow of the work, a limit break's hits, a vape spell's breath.
List<double> _landsAt(String id) => {
  for (final (_, at) in everydayById[id]?.cues ?? const <(String, double)>[])
    at,
  for (final e in vapeEvents(id) ?? const <Map<String, Object?>>[])
    e['t']! as double,
  for (final l in Loadout.values)
    for (final e in limitEvents(id, l) ?? const <Map<String, Object?>>[])
      e['t']! as double,
}.toList();

/// The legs of [c] as it stands at rest, and the sole of its own shoes.
LegSize legSizeOf(Character c) => _legSizes[c] ??= () {
  restPose(c);
  final w = _jointWorlds(c), nodes = <Node, Matrix4>{};
  for (final child in c.root.children) {
    child.visit(Matrix4.identity(), (n, m) => nodes[n] = m.clone());
  }
  Vector3 at(String n) => w[n]!.getTranslation();
  final hip = at('upperLegL'), knee = at('lowerLegL'), ankle = at('footL');
  // (Its shoe near the floor: all the corners that go with the foot.)
  final low = <(double, double)>[];
  // (A list of its own: worn cloth adds its joints to [nodes] as it moves.)
  final skinned = [
    for (final MapEntry(key: n, value: world) in nodes.entries)
      if (n.skin != null && n.mesh != null) (n.skin!, n.mesh!, world),
  ];
  for (final (skin, mesh, world) in skinned) {
    skin.update(mesh, world, nodes);
    final p = mesh.positions;
    final per = skin.jointIndices.length ~/ mesh.vertexCount;
    for (var v = 0; v < mesh.vertexCount; v++) {
      if (p[v * 3 + 1] > ankle.y * 0.55) continue;
      var best = 0;
      for (var k = 1; k < per; k++) {
        if (skin.weights[v * per + k] > skin.weights[v * per + best]) best = k;
      }
      if (boneAt(skin, v * per + best).name != 'footL') continue;
      low.add((p[v * 3 + 2] - ankle.z, p[v * 3 + 1] - ankle.y));
    }
  }
  final s = ankle.y / LegSize.base.ankleY;
  final sole = low.length > 4
      ? LegSize.soleOf(low)
      : [for (final (z, y) in LegSize.base.sole) (z * s, y * s)];
  return LegSize(
    thigh: (knee - hip).length,
    shin: (ankle - knee).length,
    hipY: hip.y,
    hipX: hip.x.abs(),
    // (over the lowest of the shoe)
    ankleY: -sole.map((p) => p.$2).reduce(math.min),
    size: c.hipsY / c.liftRef,
    sole: sole,
    under: low,
    hipZ: hip.z,
    bones: (knee - hip, ankle - knee),
  );
}();
final _legSizes = Expando<LegSize>();

/// Builds the clip of [m] for [c] (its joints, rest pose and size).
AnimationClip buildClip(Move m, Character c) {
  // (A crawl is worked out on this figure's own, all of it.)
  if (c.rig == 'human' && crawlIds.contains(m.id)) return buildCrawl(m, c);
  // (On a slope or stairs the legs are worked out on this figure's own.)
  final onGround = c.rig == 'human' && groundRoots.containsKey(m.id);
  if (onGround) m = groundKeys(m, legSizeOf(c));
  // 'sit' turns into a body tilt, straight front legs and folded back legs
  // for this animal's proportions.
  final tilt = c.span > 0
      ? math.asin(math.min(0.95, c.clearance / c.span)) * 180 / math.pi
      : 0.0;
  Pose expand(Pose k) {
    final s = k['sit']?.$1;
    if (s == null || s == 0) return k;
    final out = Map.of(k);
    void add(String j, double x) {
      final e = out[j] ?? (0.0, 0.0, 0.0);
      out[j] = (e.$1 + x * s, e.$2, e.$3);
    }

    add('hips', -tilt);
    add('legFL', tilt);
    add('legFR', tilt);
    add('legBL', tilt - 80);
    add('legBR', tilt - 80);
    add('shinBL', 150);
    add('shinBR', 150);
    add('neck', -tilt * 0.7);
    add('head', tilt * 0.3);
    return out;
  }

  Pose level(Pose k) {
    if (!m.levelFeet) return k;
    final out = Map.of(k);
    for (final side in ['L', 'R']) {
      final sum = (k['upperLeg$side']?.$1 ?? 0) + (k['lowerLeg$side']?.$1 ?? 0);
      final f = out['foot$side'] ?? (0.0, 0.0, 0.0);
      out['foot$side'] = (f.$1 - sum, f.$2, f.$3);
    }
    return out;
  }

  // (Every foot within what an ankle does: ankle_limits.dart; every hand
  // within what a wrist does: wrist_limits.dart.)
  final own = [for (final k in m.keys) level(expand(k.$2))];
  final keys = [
    for (final (i, k) in m.keys.indexed)
      (k.$1, naturalHands(onGround ? own[i] : naturalFeet(own[i]))),
  ];
  const special = {'lift', 'rise', 'sit', 'slide', 'fistL', 'fistR'};
  final names = <String>{for (final k in keys) ...k.$2.keys}
    ..removeAll(special);
  // (a hand that is placed has its whole arm placed: without a track for
  // the elbow a low squat's arms were left hanging behind the hips)
  for (final hand in [
    ...placedHands(m.id),
    if (stickMoveIds.contains(m.id)) 'handR',
  ]) {
    final side = hand.substring(hand.length - 1);
    names.addAll([hand, 'lowerArm$side', 'upperArm$side']);
  }
  final hips = c.joints['hips']!;
  final restHips = Vector3(0, c.hipsY, 0);
  final size = c.hipsY / c.liftRef;
  final channels = <Channel>[];
  final times = Float32List.fromList([for (final k in keys) k.$1]);
  for (final name in names) {
    final node = c.joints[name];
    if (node == null) continue;
    final rest = c.rest[name] ?? (0.0, 0.0, 0.0);
    final values = Float32List(keys.length * 4);
    for (var i = 0; i < keys.length; i++) {
      final e = keys[i].$2[name] ?? (0.0, 0.0, 0.0);
      final q = euler(rest.$1 + e.$1, rest.$2 + e.$2, rest.$3 + e.$3);
      values.setAll(i * 4, [q.x, q.y, q.z, q.w]);
    }
    channels.add(Channel(node, AnimPath.rotation, times, values));
  }
  if (keys.any((k) => k.$2.keys.any(special.contains))) {
    final values = Float32List(keys.length * 3);
    for (var i = 0; i < keys.length; i++) {
      final k = keys[i].$2;
      final lift =
          (k['lift']?.$1 ?? 0) * size +
          (k['rise']?.$1 ?? 0) -
          (k['sit']?.$1 ?? 0) * c.clearance;
      final slide = k['slide'];
      values.setAll(i * 3, [
        restHips.x + (slide?.$1 ?? 0) * size,
        restHips.y + lift,
        restHips.z + (slide?.$2 ?? 0) * size,
      ]);
    }
    channels.add(Channel(hips, AnimPath.translation, times, values));
  }
  // A closed hand: the mitt drawn up short and thick ('fistL', 'fistR':
  // 0 open to 1 closed).
  for (final side in ['L', 'R']) {
    final hand = c.joints['hand$side'];
    if (hand == null || !keys.any((k) => k.$2.containsKey('fist$side'))) {
      continue;
    }
    final open = _openHand[hand] ??= hand.scale.clone();
    final values = Float32List(keys.length * 3);
    for (var i = 0; i < keys.length; i++) {
      final f = (keys[i].$2['fist$side']?.$1 ?? 0).clamp(0.0, 1.0);
      values.setAll(i * 3, [
        open.x * (1 + 0.75 * f),
        open.y * (1 - 0.42 * f),
        open.z * (1 - 0.08 * f),
      ]);
    }
    channels.add(Channel(hand, AnimPath.scale, times, values));
  }
  final clip = AnimationClip(
    m.id,
    channels,
    duration: m.duration,
    loop: m.loop,
  );
  if (!onGround) _floorFeet(c, clip, own, keys);
  if (c.rig == 'human') _legsAfterFeet(c, clip);
  // (a dance, or a foot on its toes: on this figure's own shoes)
  if (c.rig == 'human' && footed(m.id)) {
    restPose(c);
    feetOnFloor(c.root, c.joints, clip);
    // (the rest of it too: a knee stepping back, a thick body's belly)
    if (m.id == 'pushUp') {
      liftOffFloor(c.root, c.joints, clip, eased: true);
    }
  }
  if (m.grounded) _ground(c, clip, keys.length, m.floorSlack);
  // (an emotion pose's toes, knees and shoes kept on the floor as made)
  if (c.rig == 'human' && photoStand[m.id] != null) {
    // (a model pose's standing feet, each set on the floor)
    standFeet(
      c.root,
      c.joints,
      clip,
      keys.length,
      () => restPose(c),
      photoStand[m.id]!,
    );
  } else if (c.rig == 'human' && emotionPoseIds.contains(m.id)) {
    keepOnFloor(c.root, c.joints, clip, keys.length);
  }
  // (the low-poly realistic bodies' trousers are their legs: given room)
  if (c.rig == 'human' && measuredClosely(c.root) && !_legsPosed(m.id)) {
    final own = List.of(clip.channels);
    final n = _dense(c, clip, keys.length, const [
      'upperLegL', 'lowerLegL', 'footL', 'upperLegR', 'lowerLegR', 'footR', //
    ]);
    if (!spaceLegs(c.root, c.joints, clip, n, () => restPose(c))) {
      clip.channels
        ..clear()
        ..addAll(own);
    }
  } else if (c.rig == 'human' && dancePlants.containsKey(m.id)) {
    // (a dance's legs clear of each other on this figure: before the arms,
    // which keep clear of the legs)
    spaceDanceLegs(c.root, c.joints, clip, keys.length, () => restPose(c));
  }
  // (an emotion pose with one hand laid on the figure: the other arm is
  // given room, then the hand is laid)
  // (a fall onto the hands: the body on the floor first, the arms given
  // room on the way down, then the hands planted)
  final keyed = armKeys(c, clip);
  final falls = c.rig == 'human' && fallOnHands.containsKey(m.id);
  if (falls) restOnFloor(c, clip, () => restPose(c));
  if (c.rig == 'human' &&
      (armsSpaced(m.id) || emotionSpaced.contains(m.id) || falls)) {
    // (a clip whose arms are clear everywhere keeps its own keys)
    final own = List.of(clip.channels);
    final moved = spaceArms(
      c.root,
      c.joints,
      clip,
      _dense(c, clip, keys.length),
      () => restPose(c),
      head: !handAtHead.contains(m.id) && !emotionAtHead.contains(m.id),
      legs: !handOnLegs.contains(m.id),
      evenLegs: _evenLegs.contains(m.id),
      held: m.id.startsWith('ledge'),
      dance: dancePlants.containsKey(m.id) && !measuredClosely(c.root),
      // (a model pose's arm that is not laid on anything)
      hanging: {
        if (photoStand.containsKey(m.id) &&
            (placedHands(m.id).isEmpty || emotionTouch.containsKey(m.id)))
          for (final side in const ['L', 'R'])
            if (!(emotionTouch[m.id]?.any((t) => t.side == side) ?? false))
              side,
      },
    );
    if (!moved) {
      clip.channels
        ..clear()
        ..addAll(own);
    }
  }
  // (a vape wand in the hand, in a move whose hands are not placed: kept
  // out of the arm and the body)
  if (c.rig == 'human' && placedHands(m.id).isEmpty && holdsWand(c.joints)) {
    final own = List.of(clip.channels);
    final moved = clearWand(
      c.root,
      c.joints,
      clip,
      _dense(c, clip, keys.length, const ['upperArmR', 'lowerArmR', 'handR']),
      () => restPose(c),
      keepArm: armKept.contains(m.id),
    );
    if (!moved) {
      clip.channels
        ..clear()
        ..addAll(own);
    }
  }
  if (isGunHit(m.id)) {
    // (The gun goes with the chest, from where this figure carries it when
    // ready: worked out with that move.)
    final hand = c.joints['handR'], chest = c.joints['chest'];
    if (hand != null && chest != null) {
      if (gunOut[hand] == null) {
        buildClip(moveById('gunReady')!, c);
        restPose(c);
      }
      gunBearer[hand] = (c.root, chest);
    }
  }
  placeHands(
    m.id,
    c.root,
    c.joints,
    clip,
    falls
        ? _dense(c, clip, keys.length, const [
            'upperArmL', 'lowerArmL', 'handL', //
            'upperArmR', 'lowerArmR', 'handR',
          ])
        : keys.length,
    () => restPose(c),
  );
  // (the low-poly bodies: a placed hand keeps its touch, but on its way
  // there or back, or by its fore arm, it does not cut into the body)
  if (c.rig == 'human' &&
      measuredClosely(c.root) &&
      placedHands(m.id).isNotEmpty &&
      // (Hit with a gun in the hands: they stay as far from the chest as
      // they were made room for when ready.)
      !isGunHit(m.id) &&
      // (Hands in the pockets belong against the clothes.)
      !walkerPocketed.contains(m.id) &&
      !_legsPosed(m.id)) {
    void room() {
      final own = List.of(clip.channels);
      final n = _dense(c, clip, keys.length, const [
        'upperArmL', 'lowerArmL', 'handL', //
        'upperArmR', 'lowerArmR', 'handR',
      ]);
      if (!spaceArms(
        c.root,
        c.joints,
        clip,
        n,
        () => restPose(c),
        head: false,
        slack: 0.02,
      )) {
        clip.channels
          ..clear()
          ..addAll(own);
      }
    }

    final placed = List.of(clip.channels);
    final hand = c.joints['handR'];
    if (m.id == 'gunReady' && hand != null) gunOut[hand] = 0;
    room();
    // (A broad trunk or a belly pushes the left hand off a gun held across
    // it: the gun is carried further out and up, with both hands on it.)
    for (
      var out = 0.05;
      m.id == 'gunReady' &&
          hand != null &&
          out < 0.36 &&
          gunLeftOff(c.root, c.joints, clip, size) > 0.02;
      out += 0.05
    ) {
      gunOut[hand] = out;
      clip.channels
        ..clear()
        ..addAll(placed);
      placeHands(m.id, c.root, c.joints, clip, keys.length, () => restPose(c));
      room();
    }
  }
  // (and in the moments an everyday hand hangs, its finger tips too)
  if (c.rig == 'human' && everydayPlaced[clip] != null) {
    spaceHangingArms(
      c,
      clip,
      _dense(c, clip, keys.length, const [
        'upperArmL', 'lowerArmL', 'handL', //
        'upperArmR', 'lowerArmR', 'handR',
      ]),
    );
  }
  // (the arm a placed hand leaves free is given room too)
  final free = c.rig == 'human' ? freeArm(m.id) : null;
  if (free != null && !_asPosed.contains(m.id)) {
    spaceFreeArm(c, clip, free, () => _dense(c, clip, keys.length));
  }
  if (stickMoveIds.contains(m.id)) {
    leanOnStick(m.id, c.root, c.joints, clip, size, () => restPose(c));
  }
  fitClimb(m.id, c, clip);
  if (c.rig == 'human') {
    // (a hand or foot with no keys of its own gets some to be put with)
    if (platformHeld(m.id) && !platformHung.contains(m.id)) {
      _dense(c, clip, keys.length, const [
        'upperArmL', 'lowerArmL', 'handL', //
        'upperArmR', 'lowerArmR', 'handR',
        'upperLegL', 'lowerLegL', 'footL',
        'upperLegR', 'lowerLegR', 'footR',
      ]);
    }
    fitPlatform(m.id, c, clip);
  }
  fitRide(m.id, c, clip);
  // (the low-poly bodies: riding, the legs are put on the board last, so
  // the arms are given room from them where they are now)
  if (c.rig == 'human' &&
      measuredClosely(c.root) &&
      m.id.startsWith('ride') &&
      placedHands(m.id).isEmpty) {
    spaceArms(c.root, c.joints, clip, keys.length, () => restPose(c));
  }
  // (an arm thrown out for a frame or two by any of this: led across)
  if (c.rig == 'human') {
    steadyArms(
      c,
      clip,
      keyed,
      head: !handAtHead.contains(m.id) && !emotionAtHead.contains(m.id),
      legs: !handOnLegs.contains(m.id),
      marks: _landsAt(m.id),
    );
  }
  // (a cartwheel: carried by its hands and feet, one after the other)
  if (c.rig == 'human' && m.id == wheelId) {
    final n = _dense(c, clip, keys.length, const [
      'upperArmL', 'lowerArmL', 'handL', 'upperArmR', 'lowerArmR', 'handR', //
      'upperLegL', 'lowerLegL', 'footL', 'upperLegR', 'lowerLegR', 'footR',
    ]);
    wheelOver(c.root, c.joints, clip, n, () => restPose(c));
  } else
  // (lying, falling and kneeling down: on the floor by the figure's own
  // skin)
  if (c.rig == 'human' &&
      (floorRestMoves.contains(m.id) || plantedRest.containsKey(m.id)) &&
      !falls) {
    restOnFloor(c, clip, () => restPose(c));
  }
  // (a big jump: pushing off and landing on the toes)
  if (jumpTimings[m.id] case final jump? when c.rig == 'human') {
    jumpOverFloor(
      c,
      clip,
      () => restPose(c),
      // (out of a run the foot stays down till it leaves)
      push: m.id == 'longJump' ? jump.takeOff + 0.04 : jump.takeOff - 0.17,
      off: jump.takeOff,
      apex: jump.apex,
      down: jump.land,
    );
  }
  // (two monitors carried: where they leave the arms, now all is placed)
  settleStack(c.root, clip);
  return clip;
}

/// Moves whose arms are left exactly as posed (no room made for them):
/// a robot moves like one, and on the floor the arms carry the body
/// (the posters' 'proneRead' too: propped on the elbows).
const _asPosed = {
  'robot', 'lie', 'pushUp', 'proneRead', ...onFloorMoves, ...climbIds, //
  ...platformHung,
};

// Moves whose legs are held by something: a ladder's rungs, a board, a
// ledge.
bool _legsPosed(String id) =>
    climbIds.contains(id) ||
    platformHung.contains(id) ||
    id.startsWith('ledge') ||
    id.startsWith('ride');

/// Whether the arms of move [id] are given room from the body (not the
/// moves left as posed, nor those whose hands are placed to touch).
bool armsSpaced(String id) => placedHands(id).isEmpty && !_asPosed.contains(id);

/// Moves whose arms do best with the legs taken as even tubes (a knee
/// swung up between arm and body leaves no way round its real shape).
const _evenLegs = {'ladderClimbTop', 'riverBow'};

/// Moves with a hand that belongs at the head, and moves whose hands lie
/// on the legs (the spacing rule lets them touch there).
const handAtHead = {'think', 'salute', 'facepalm', 'headbang', 'inspect'};
const handOnLegs = {
  'kneel', 'sit', 'crouch', 'bowDeep', 'sadKneel', 'saikeirei', //
};

/// The moves whose arms are held as they are keyed whatever wand is in the
/// hand: the battle stance, seen the whole fight long. The wrist gives the
/// wand room there ([clearWand]).
const armKept = {'gearStance'};

/// Between keys far apart an arm can swing through the body though it
/// is clear of it in both: the arms of such a clip get a key every 60th
/// of a second (read off the clip as it plays) for [spaceArms] to work
/// on. Returns how many keys the arms then have. ([parts]: these joints
/// instead of the arms', all of them keyed.)
int _dense(
  Character c,
  AnimationClip clip,
  int count, [
  List<String> parts = const [
    'upperArmL', 'lowerArmL', 'upperArmR', 'lowerArmR', //
  ],
]) {
  final arms = [for (final p in parts) ?c.joints[p]];
  final keyed = {
    for (final ch in clip.channels)
      if (ch.path == AnimPath.rotation) ch.target,
  };
  if ((count < 2 || clip.duration / (count - 1) <= 0.035) &&
      keyed.containsAll(arms)) {
    return count;
  }
  final n = (clip.duration * 60).ceil();
  final times = Float32List.fromList([
    for (var i = 0; i <= n; i++) clip.duration * i / n,
  ]);
  final was = {
    for (final e in c.joints.entries) e.key: e.value.rotation.clone(),
  };
  final at = c.joints['hips']?.position.clone();
  final values = {for (final a in arms) a: Float32List((n + 1) * 4)};
  restPose(c);
  final own = AnimationClip(
    clip.name,
    [
      for (final ch in clip.channels)
        if (ch.path == AnimPath.rotation && arms.contains(ch.target)) ch,
    ],
    duration: clip.duration,
    loop: clip.loop,
  );
  for (var i = 0; i <= n; i++) {
    // (the last key of a loop is its first)
    own.apply(clip.loop && i == n ? 0 : times[i]);
    for (final a in arms) {
      final q = a.rotation;
      values[a]!.setAll(i * 4, [q.x, q.y, q.z, q.w]);
    }
  }
  clip.channels.removeWhere(
    (ch) => ch.path == AnimPath.rotation && arms.contains(ch.target),
  );
  for (final a in arms) {
    clip.channels.add(Channel(a, AnimPath.rotation, times, values[a]!));
  }
  for (final e in was.entries) {
    c.joints[e.key]!.rotation = e.value;
  }
  if (at != null) c.joints['hips']!.position = at;
  return n + 1;
}

/// The size of each hand a move has closed into a fist, as it was made.
final _openHand = Expando<Vector3>();

/// Raises the hips in each key of [clip] by however far a sole or a knee
/// of [c] would otherwise be under the floor (y = 0 where [c] stands).
/// The joints' places (character space) as [c] stands now.
Map<String, Matrix4> _jointWorlds(Character c) {
  final out = <String, Matrix4>{};
  for (final child in c.root.children) {
    child.visit(Matrix4.identity(), (n, w) {
      if (n.name.isNotEmpty) out[n.name] = w.clone();
    });
  }
  return out;
}

/// How far (degrees) a foot turns round its shin: eased from [_toeEase],
/// never past [_toeMost].
const _toeEase = 40.0, _toeMost = 60.0;

/// Legs that follow their feet. A foot turned further out (or in) than an
/// ankle and a shin go was turned by the hip: the leg is swung round the
/// line from its hip to its ankle, the knee going the way the toes point,
/// till the ankle has a turn it can make. The hip, the ankle and the foot
/// stay where they are. (Left at the ankle, a foot half way round wrung
/// the bottom of the leg thin.)
void _legsAfterFeet(Character c, AnimationClip clip) {
  for (final side in ['L', 'R']) {
    final joints = [
      for (final n in ['upperLeg', 'lowerLeg', 'foot']) c.joints['$n$side'],
    ];
    final channels = [
      for (final j in joints)
        clip.channels
            .where((x) => x.target == j && x.path == AnimPath.rotation)
            .firstOrNull,
    ];
    if (joints.contains(null) || channels.contains(null)) continue;
    final [upper, lower, foot] = joints.cast<Node>();
    final times = channels[2]!.times;
    for (var i = 0; i < times.length; i++) {
      clip.apply(times[i]);
      var moved = false;
      for (var pass = 0; pass < 4; pass++) {
        final f = foot.rotation;
        var turn = 2 * math.atan2(f.y, f.w) * 180 / math.pi;
        turn = (turn + 180) % 360 - 180;
        final most = turn.abs() <= _toeEase
            ? turn.abs()
            : _toeMost -
                  (_toeMost - _toeEase) *
                      math.exp(
                        -(turn.abs() - _toeEase) / (_toeMost - _toeEase),
                      );
        final over = pass == 0 ? turn.abs() - most : turn.abs() - _toeMost;
        if (over < 0.5) break;
        final w = _jointWorlds(c);
        final hip = w['upperLeg$side']!.getTranslation();
        final knee = w['lowerLeg$side']!.getTranslation();
        final ankle = w['foot$side']!.getTranslation();
        final down = ankle - hip;
        // (a leg folded right up has no line to swing round)
        if (down.length <
            0.45 * ((knee - hip).length + (ankle - knee).length)) {
          break;
        }
        Quaternion world(String n) =>
            Quaternion.fromRotation(w[n]!.getRotation())..normalize();
        final qu = world('upperLeg$side'), qf = world('foot$side');
        final above = qu * upper.rotation.conjugated();
        final by = Quaternion.fromRotation(
          Matrix4.compose(
            Vector3.zero(),
            Quaternion.axisAngle(
              down.normalized(),
              -turn.sign * over * math.pi / 180,
            ),
            Vector3.all(1),
          ).getRotation(),
        );
        final nu = (by * qu)..normalize();
        upper.rotation = (above.conjugated() * nu)..normalize();
        final nl = (nu * lower.rotation)..normalize();
        foot.rotation = (nl.conjugated() * qf)..normalize();
        moved = true;
      }
      if (!moved) continue;
      for (final (ch, j) in [(channels[0]!, upper), (channels[2]!, foot)]) {
        final q = j.rotation;
        ch.values.setAll(i * 4, [q.x, q.y, q.z, q.w]);
      }
    }
  }
}

/// A foot that ankle_limits.dart eased and that would then go into the
/// floor (a toe pushing off, a kneeling foot up on its toes: the shoe has
/// no toe joint, so the ankle bends for it) keeps the move's own angle at
/// that key.
void _floorFeet(
  Character c,
  AnimationClip clip,
  List<Pose> own,
  List<(double, Pose)> keys,
) {
  final hips = c.joints['hips'];
  if (hips == null || c.joints['footL'] == null) return;
  final was = {
    for (final e in c.joints.entries) e.key: e.value.rotation.clone(),
  };
  final at = hips.position.clone();
  restPose(c);
  final rest = _jointWorlds(c);
  // The sole's corners and the tip of the toe, in each foot's own space.
  final sole = <String, List<Vector3>>{};
  for (final side in ['L', 'R']) {
    final foot = rest['foot$side'];
    if (foot == null) continue;
    final ankle = foot.getTranslation();
    final s = ankle.y / 0.105;
    final back = Matrix4.inverted(foot);
    sole['foot$side'] = [
      for (final z in [0.235, -0.075])
        for (final x in [-0.05, 0.05])
          back.transformed3(Vector3(ankle.x + x * s, 0, ankle.z + z * s)),
      for (final (y, z) in [(0.03, 0.275), (0.065, 0.24)])
        back.transformed3(Vector3(ankle.x, y * s, ankle.z + z * s)),
      for (final x in [-0.04, 0.04])
        back.transformed3(
          Vector3(ankle.x + x * s, ankle.y + 0.085 * s, ankle.z + 0.06 * s),
        ),
    ];
  }
  for (final e in sole.entries) {
    final node = c.joints[e.key]!;
    Channel? ch;
    for (final x in clip.channels) {
      if (x.target == node && x.path == AnimPath.rotation) ch = x;
    }
    if (ch == null) continue;
    final r = c.rest[e.key] ?? (0.0, 0.0, 0.0);
    final n = math.min(keys.length, own.length);
    Quaternion q((double, double, double)? a) => a == null
        ? euler(r.$1, r.$2, r.$3)
        : euler(r.$1 + a.$1, r.$2 + a.$2, r.$3 + a.$3);
    final wanted = [for (var i = 0; i < n; i++) q(own[i][e.key])];
    final eased = [
      for (var i = 0; i < n; i++) !identical(keys[i].$2[e.key], own[i][e.key]),
    ];
    final given = List.filled(n, false);
    double low() {
      final w = _jointWorlds(c)[e.key]!;
      return e.value.map((p) => w.transformed3(p).y).reduce(math.min);
    }

    // At each key and on the way to it from the one before.
    for (var i = 0; i < n; i++) {
      if (!eased[i] && (i == 0 || !eased[i - 1])) continue;
      for (final f in [1.0, 0.75, 0.5, 0.25]) {
        if (i == 0 && f < 1) break;
        final j = i == 0 ? 0 : i - 1;
        clip.apply(keys[j].$1 + (keys[i].$1 - keys[j].$1) * f);
        final now = node.rotation.clone();
        // (Near the floor a foot goes no lower than the move puts it.)
        node.rotation = _nlerp(wanted[j], wanted[i], f);
        final floor = math.min(0.03, low()) - 0.002;
        node.rotation = now;
        if (low() >= floor) continue;
        for (final k in {j, i}) {
          final w = wanted[k];
          ch.values.setAll(k * 4, [w.x, w.y, w.z, w.w]);
          eased[k] = false;
          given[k] = true;
        }
        break;
      }
    }
    // A key beside one given back goes half way back, so the foot's speed
    // changes there no faster than elsewhere; round a loop's seam too
    // (its last key is its first).
    final loop = clip.loop && n > 2;
    final m = loop ? n - 1 : n;
    bool back(int k) => given[k] || (loop && k == 0 && given[n - 1]);
    bool beside(int k) =>
        (loop || k > 0) && back((k + m - 1) % m) ||
        (loop || k + 1 < m) && back((k + 1) % m);
    // Between two given back close together (a leg drawn up under the body)
    // the foot stays near them too: let go for a key or two and taken back,
    // it fluttered.
    double near(int k) {
      var a = k, b = k;
      while (a >= 0 && !given[a]) {
        a--;
      }
      while (b < n && !given[b]) {
        b++;
      }
      if (a < 0 || b >= n || keys[b].$1 - keys[a].$1 > 0.25) return 0;
      final away = math.min(keys[k].$1 - keys[a].$1, keys[b].$1 - keys[k].$1);
      return math.max(0, 1 - away / 0.134);
    }

    for (var k = 0; k < m; k++) {
      final v = ch.values;
      final hold = math.max(beside(k) ? 0.5 : 0.0, near(k));
      if (back(k)) {
        final w = wanted[k];
        v.setAll(k * 4, [w.x, w.y, w.z, w.w]);
      } else if (eased[k] && hold > 0) {
        final now = Quaternion(
          v[k * 4],
          v[k * 4 + 1],
          v[k * 4 + 2],
          v[k * 4 + 3],
        );
        final h = _nlerp(now, wanted[k], hold);
        v.setAll(k * 4, [h.x, h.y, h.z, h.w]);
      }
    }
    if (loop) ch.values.setAll((n - 1) * 4, ch.values.sublist(0, 4));
  }
  for (final e in was.entries) {
    c.joints[e.key]!.rotation = e.value;
  }
  hips.position = at;
}

Quaternion _nlerp(Quaternion a, Quaternion b, double t) {
  final s = a.x * b.x + a.y * b.y + a.z * b.z + a.w * b.w < 0 ? -1 : 1;
  return Quaternion(
    a.x + (b.x * s - a.x) * t,
    a.y + (b.y * s - a.y) * t,
    a.z + (b.z * s - a.z) * t,
    a.w + (b.w * s - a.w) * t,
  )..normalize();
}

void _ground(Character c, AnimationClip clip, int count, double slack) {
  final hips = c.joints['hips'];
  if (hips == null || c.joints['footL'] == null) return;
  Channel? travel;
  for (final ch in clip.channels) {
    if (ch.target == hips && ch.path == AnimPath.translation) travel = ch;
  }
  if (travel == null) return;
  Map<String, Matrix4> worlds() {
    final out = <String, Matrix4>{};
    for (final child in c.root.children) {
      child.visit(Matrix4.identity(), (n, w) {
        if (n.name.isNotEmpty) out[n.name] = w.clone();
      });
    }
    return out;
  }

  final was = {
    for (final e in c.joints.entries) e.key: e.value.rotation.clone(),
  };
  final at = hips.position.clone();
  restPose(c);
  final rest = worlds();
  // The sole under each ankle (toe and heel) and the front of each knee,
  // in their joints' own space.
  final points = <(String, Vector3)>[];
  for (final side in ['L', 'R']) {
    final foot = rest['foot$side'], knee = rest['lowerLeg$side'];
    if (foot == null || knee == null) continue;
    final ankle = foot.getTranslation();
    final s = ankle.y / 0.105;
    // The corners of the sole.
    for (final z in [0.235, -0.075]) {
      for (final x in [-0.05, 0.05]) {
        points.add((
          'foot$side',
          Matrix4.inverted(foot)
              .transformed3(Vector3(ankle.x + x * s, 0, ankle.z + z * s)),
        ));
      }
    }
    // The top of the shoe (it is what lies on the floor kneeling).
    for (final x in [-0.04, 0.04]) {
      points.add((
        'foot$side',
        Matrix4.inverted(foot).transformed3(
          Vector3(ankle.x + x * s, ankle.y + 0.085 * s, ankle.z + 0.06 * s),
        ),
      ));
    }
    // The front of the toe (a foot rolling over its tip).
    for (final (y, z) in [(0.03, 0.275), (0.065, 0.24)]) {
      points.add((
        'foot$side',
        Matrix4.inverted(foot)
            .transformed3(Vector3(ankle.x, y * s, ankle.z + z * s)),
      ));
    }
    final k = knee.getTranslation();
    points.add((
      'lowerLeg$side',
      Matrix4.inverted(knee).transformed3(Vector3(k.x, k.y - 0.05 * s, k.z)),
    ));
  }
  var raise = <double>[];
  for (var i = 0; i < count; i++) {
    clip.apply(travel.times[i]);
    final w = worlds();
    var low = 0.0;
    for (final (joint, p) in points) {
      low = math.min(low, w[joint]!.transformed3(p).y);
    }
    raise.add(low < -slack ? -(low + slack) : 0);
  }
  // In a loop the hips rise into a lift and out of it, never in one
  // key: each key's lift is at least what it needs and no corner sharper
  // than its neighbours make it, round the seam too.
  final round = clip.loop && count > 3;
  final n = round ? count - 1 : count;
  for (var pass = 0; round && pass < 3; pass++) {
    raise = [
      for (var i = 0; i < count; i++)
        () {
          final k = round ? i % n : i;
          final a = round ? (k + n - 1) % n : math.max(0, k - 1);
          final b = round ? (k + 1) % n : math.min(n - 1, k + 1);
          return math.max(raise[k], (raise[a] + 2 * raise[k] + raise[b]) / 4);
        }(),
    ];
  }
  for (var i = 0; i < count; i++) {
    travel.values[i * 3 + 1] += raise[i];
  }
  for (final e in was.entries) {
    c.joints[e.key]!.rotation = e.value;
  }
  hips.position = at;
}

/// The moves whose feet are set on the floor by the figure's own shoes
/// (feetOnFloor): the dances, tracked on one pair of shoes, and the
/// moves posed with a foot tipped on its toes or heel.
bool footed(String id) =>
    _footed.contains(id) ||
    danceOrder.contains(id) ||
    shortDanceIds.contains(id) ||
    cheerIds.contains(id) ||
    kickIds.contains(id) ||
    boxingIds.contains(id) ||
    gestureIds.contains(id) ||
    swaggerIds.contains(id) ||
    dramaIds.contains(id) ||
    partyIds.contains(id);
const _footed = {
  'pushUp', 'fidget', 'angryFists', 'joyHop', 'startled', //
  'energyFire', 'energyChest',
};

/// Every move for [c].
Map<String, AnimationClip> clipsFor(Character c) => {
  for (final m in movesFor(c.rig)) m.id: buildClip(m, c),
};

/// How the arms of [c] stand when nothing is played: hanging as it was made
/// (none given back), but with a vape wand in the hand turned out as far as
/// the wand needs to hang clear of the hip and the leg. Joint: its turn. An
/// export's joints stand so ([restPose] is the figure as it was made).
Map<String, Quaternion> standingArms(Character c) {
  const arm = ['upperArmR', 'lowerArmR', 'handR'];
  if (c.rig != 'human' || !holdsWand(c.joints)) return const {};
  restPose(c);
  final clip = AnimationClip('stand', [], duration: 1);
  clip.channels.addAll([
    for (final j in arm)
      Channel(
        c.joints[j]!,
        AnimPath.rotation,
        Float32List.fromList([0]),
        Float32List.fromList(c.joints[j]!.rotation.storage),
      ),
  ]);
  if (!clearWand(c.root, c.joints, clip, 1, () => restPose(c), leg: true)) {
    return const {};
  }
  return {for (final (i, j) in arm.indexed) j: _quat(clip.channels[i].values)};
}

Quaternion _quat(Float32List v) => Quaternion(v[0], v[1], v[2], v[3]);

/// Puts every joint back to its resting pose.
void restPose(Character c) {
  for (final name in c.joints.keys) {
    final node = c.joints[name];
    if (node == null) continue;
    final r = c.rest[name];
    node.rotation = r == null ? Quaternion.identity() : euler(r.$1, r.$2, r.$3);
  }
  for (final side in ['L', 'R']) {
    final hand = c.joints['hand$side'];
    final open = hand == null ? null : _openHand[hand];
    if (open != null) hand!.scale = open.clone();
  }
  c.joints['hips']!.position = Vector3(0, c.hipsY, 0);
}
