// What the character on the stage is doing: any of Puppet Stage's moves
// and dance steps, played on loop (the Moves page), and the pose the
// saved thumbnail and the exported picture are taken in (the Pose page).
// Neither is part of the character: they are only how it is shown.
import 'dart:async';
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:material_ui/material_ui.dart';

import 'controller.dart';
import 'graphics_safety.dart';
import 'moves/gear_moves.dart';
import 'moves/moves.dart';
import 'moves/moves_gun.dart' show gunHolds, gunPlays;
import 'moves/moves_brush.dart' show brushMoveIds, brushPaint, brushPlays;
import 'moves/moves_energy.dart' show energyUse;
import 'moves/moves_everyday.dart' show everydayGroups, everydayIds;
import 'moves/moves_dance.dart';
import 'moves/moves_elder.dart' show elderIds;
import 'moves/moves_cheers.dart' show cheerIds;
import 'moves/moves_falls.dart' show tumbleIds;
import 'moves/moves_crawl.dart' show crawlIds;
import 'moves/moves_ground.dart';
import 'moves/moves_running.dart' show runningIds;
import 'moves/moves_walks.dart' show walkerIds;
import 'moves/moves_turning.dart' show turningIds;
import 'moves/moves_goofy.dart' show goofyIds;
import 'moves/moves_boxing.dart' show boxingIds;
import 'moves/moves_gestures.dart' show gestureIds;
import 'moves/moves_swagger.dart' show swaggerIds;
import 'moves/moves_drama.dart' show dramaIds;
import 'moves/moves_party.dart' show partyIds;
import 'moves/moves_kicks.dart' show kickIds;
import 'moves/moves_short_dances.dart' show shortDanceIds;
import 'moves/moves_stick.dart' show stickMoveIds;
import 'moves/moves_emotion.dart'
    show emotionGroups, emotionMoveIds, moodOfMove, photoPoseIds, photoPoses;
import 'moves/moves_jrpg.dart';
import 'moves/moves_manners.dart' show mannerIds;
import 'moves/moves_remix.dart';
import 'moves/moves_vape.dart' show vapePuffIds, vapeSummonIds, vapeTiming;
import 'moves/rig.dart';
import 'render.dart';
import 'rows.dart';
import 'theme.dart';

/// A pose for a portrait: a move stopped [at] seconds in.
class PortraitPose {
  const PortraitPose(this.id, this.label, this.move, this.at);
  final String id, label, move;
  final double at;
}

/// The poses a portrait can be taken in.
final portraitPoses = <PortraitPose>[
  ..._basicPoses,
  // The model poses (moves_photo.dart), each as its move starts; the
  // mirrored twins too.
  for (final m in photoPoses) PortraitPose(m.id, poseName(m.label), m.id, 0),
];

/// A model pose's short name from its move's label.
String poseName(String label) {
  final mirrored = label.contains(', mirrored');
  final s = label
      .replaceFirst('Pose: ', '')
      .replaceFirst(RegExp(r'(, mirrored)? \(held, loop\)'), '')
      .split(',')
      .first;
  return '${s[0].toUpperCase()}${s.substring(1)}'
      '${mirrored ? ' (mirrored)' : ''}';
}

const _basicPoses = <PortraitPose>[
  PortraitPose('stand', 'Stand', 'idle', 0),
  PortraitPose('wave', 'Wave', 'wave', 0.6),
  PortraitPose('cheer', 'Cheer', 'cheer', 0.4),
  PortraitPose('point', 'Point', 'point', 0.8),
  PortraitPose('think', 'Think', 'think', 1.2),
  PortraitPose('shrug', 'Shrug', 'shrug', 0.7),
  PortraitPose('bboy', 'B-boy stance', 'stance', 1.4),
  PortraitPose('fists', 'Angry fists', 'angryFists', 1.2),
  PortraitPose('punch', 'Punch', 'punch', 0.35),
  PortraitPose('kick', 'Kick', 'kick', 0.5),
  PortraitPose('hop', 'Hop', 'jump', 0.55),
  PortraitPose('run', 'Run', 'run', 0.16),
  PortraitPose('walk', 'Walk', 'walk', 0.25),
  PortraitPose('crouch', 'Crouch', 'crouch', 0.4),
  PortraitPose('kneel', 'Kneel', 'kneel', 1.2),
  PortraitPose('sit', 'Sit', 'sit', 1.0),
  PortraitPose('bowSmall', 'Small bow', 'bowSmall', 0.5),
  PortraitPose('bow', 'Bow', 'bow', 1.0),
  PortraitPose('bowDeep', 'Deep bow', 'bowDeep', 2.0),
  PortraitPose('clap', 'Clap overhead', 'clapHigh', 0.35),
  PortraitPose('pump', 'Fist pump', 'fistPump', 0.35),
  PortraitPose('lean', 'Lean back', 'lean', 0.7),
  PortraitPose('robot', 'Robot', 'robot', 0.7),
  PortraitPose('armWave', 'Arm wave', 'armWave', 0.35),
  PortraitPose('mic', 'On the mic', 'rapMic', 0.35),
  PortraitPose('sword', 'Sword stance', 'swordStance', 1.4),
  PortraitPose('dance', 'Dance', 'dance', 0.4),
  PortraitPose('runningMan', 'Dance 1', 'runningMan', 0.3),
];

PortraitPose? portraitPoseById(String? id) {
  for (final p in portraitPoses) {
    if (p.id == id) return p;
  }
  return null;
}

/// What the stage plays and how portraits are posed (kept while the app
/// runs; the stage and the pages share it).
class StagePlay extends ChangeNotifier {
  /// The move the stage plays when none is picked.
  static const rest = 'selectIdle';

  String _move = rest;
  String? _pose;

  /// The move on the stage (a [Move.id]).
  String get move => _move;
  set move(String id) {
    if (id == _move || moveById(id) == null) return;
    _move = id;
    notifyListeners();
  }

  /// The portrait's pose (a [PortraitPose.id]; null: as the stage shows
  /// the character at that moment).
  String? get pose => _pose;
  set pose(String? id) {
    final next = portraitPoseById(id)?.id;
    if (next == _pose) return;
    _pose = next;
    notifyListeners();
  }

  PortraitPose? get portrait => portraitPoseById(_pose);

  /// True while the Pose page is open: the stage then holds the
  /// portrait's pose still, so it is seen large before a picture is
  /// taken.
  bool posing = false;

  /// The pose the stage holds now (null: it plays [move]).
  PortraitPose? get held => posing
      ? (_tryPose != null ? portraitPoseById(_tryPose!.$1) : portrait)
      : null;

  String? _tryMove;
  (String?,)? _tryPose;

  /// The move the stage plays now: one being tried in a grid, or [move].
  String get shown => _tryMove ?? _move;

  /// Plays [id] without choosing it (a grid's cursor on it).
  void tryMove(String id) {
    if (moveById(id) == null || id == _tryMove) return;
    _tryMove = id;
    notifyListeners();
  }

  /// Holds pose [id] without choosing it.
  void tryPose(String? id) {
    _tryPose = (portraitPoseById(id)?.id,);
    notifyListeners();
  }

  /// Back to what is chosen.
  void endTry() {
    if (_tryMove == null && _tryPose == null) return;
    _tryMove = null;
    _tryPose = null;
    notifyListeners();
  }
}

final stagePlay = StagePlay();

/// The moves in the groups the Moves page shows them in.
List<(String, List<Move>)> get moveGroups {
  const idles = {'selectIdle', 'idle', 'idleLong', 'fidget', 'sway', 'stance'};
  final dances = {for (final m in danceMoves) m.id};
  const grooves = {
    'dance', 'bounce', 'twoStep', 'headbang', 'robot', 'armWave', //
    'fistPump', 'stomp', 'shimmy', 'lean', 'clapHigh', 'rap', 'rap2',
    'rapMic', 'scratch',
  };
  final jrpg = {
    for (final list in [jrpgBattle, jrpgDown, jrpgLimit, jrpgWorld])
      for (final m in list) m.id,
    for (final m in remixMoves) m.id,
    for (final m in remixField) m.id,
    ...jrpgWorldBorrowed,
    gearStanceId,
    ...vapeTiming.keys,
    // (their own groups, below)
    ...brushMoveIds,
    ...gunHolds.keys,
    ...energyUse.keys,
  };
  List<String> ids(Iterable<Move> list) => [for (final m in list) m.id];
  // The battle moves as a game uses them: waiting a turn, acting, being
  // hit or knocked back, getting out of the way, summoning, confused,
  // and winning (moves_jrpg.dart, and moves_remix.dart's cut from the
  // grooves and dances).
  final battle = <(String, List<String>)>[
    (
      'idle',
      [
        gearStanceId,
        'battleIdle',
        'battleIdleHigh',
        'battleIdleEase',
        ...ids(remixIdle),
      ],
    ),
    (
      'attack and magic',
      [
        'attack', 'special', 'castMagic', 'castChant', 'throwItem', //
        'useItem', 'defendMagic', 'heal',
        // (vape magic: offered with a vape wand held)
        for (final id in vapeTiming.keys)
          if (!vapePuffIds.contains(id) && !vapeSummonIds.contains(id)) id,
      ],
    ),
    ('enter, step out and flee', ids(remixBattleMove)),
    ('damage', ['hit', 'hitHeavy', ...ids(remixDamage)]),
    ('knocked back', ids(remixKnockedBack)),
    ('guard and dodge', ['guard', ...ids(remixDodge)]),
    ('summon', ['summon', ...vapeSummonIds, ...ids(remixSummon)]),
    ('confused', ids(remixConfused)),
    ('status', ids(remixStatus)),
    ('victory', ['victory', ...ids(remixVictory)]),
  ];
  final all = movesFor('human');
  // (the moods' bodies, older ones too, are under Emotions)
  final emotions = emotionMoveIds.toSet();
  List<Move> these(Iterable<String> ids) => [
    for (final id in ids)
      if (moveById(id) != null) moveById(id)!,
  ];
  return [
    (
      'Standing',
      [
        for (final id in idles)
          if (moveById(id) != null) moveById(id)!,
      ],
    ),
    (
      'Actions',
      [
        for (final m in all)
          if (!idles.contains(m.id) &&
              !dances.contains(m.id) &&
              !grooves.contains(m.id) &&
              !jrpg.contains(m.id) &&
              !mannerIds.contains(m.id) &&
              !elderIds.contains(m.id) &&
              !goofyIds.contains(m.id) &&
              !turningIds.contains(m.id) &&
              !groundGaits.containsKey(m.id) &&
              !crawlIds.contains(m.id) &&
              !runningIds.contains(m.id) &&
              !walkerIds.contains(m.id) &&
              !shortDanceIds.contains(m.id) &&
              !cheerIds.contains(m.id) &&
              !tumbleIds.contains(m.id) &&
              !kickIds.contains(m.id) &&
              !boxingIds.contains(m.id) &&
              !gestureIds.contains(m.id) &&
              !swaggerIds.contains(m.id) &&
              !dramaIds.contains(m.id) &&
              !partyIds.contains(m.id) &&
              !stickMoveIds.contains(m.id) &&
              !emotions.contains(m.id) &&
              !photoPoseIds.contains(m.id) &&
              !everydayIds.contains(m.id) &&
              !climbIds.contains(m.id) &&
              !platformIds.contains(m.id))
            m,
      ],
    ),
    // A body pose for every mood (moves_emotion.dart): picked, the stage
    // shows the mood's face with it.
    for (final (name, ids) in emotionGroups) (name, these(ids)),
    // Model poses (moves_photo.dart): standing, leaning and sitting
    // poses to show a character in, each held with a little life.
    ('Model poses', these(photoPoseIds)),
    // Everyday life (moves_everyday.dart): at a counter, on a sofa, in
    // bed, at work, in a shop, with things.
    for (final (name, ids) in everydayGroups) (name, these(ids)),
    // Japanese manners (moves_manners.dart): bows, kneeling bows, the
    // shrine, prayer hands, nods.
    ('Japanese manners', these(mannerIds)),
    // Older people (moves_elder.dart): a stooped stand and a slow walk.
    ('Older people', these(elderIds)),
    // Little loops of a step or two (moves_short_dances.dart).
    ('Short dances', these(shortDanceIds)),
    // Jumps for joy (moves_cheers.dart).
    ('Celebration jumps', these(cheerIds)),
    // Kicks (moves_kicks.dart).
    ('Kicks', these(kickIds)),
    // Boxing (moves_boxing.dart).
    ('Boxing', these(boxingIds)),
    // Gestures (moves_gestures.dart).
    ('Gestures', these(gestureIds)),
    // Showing off (moves_swagger.dart).
    ('Swagger', these(swaggerIds)),
    // Big feelings and showpieces (moves_drama.dart).
    ('Drama', these(dramaIds)),
    // Dancing at a party, holding a stage (moves_party.dart).
    ('Party and stage', these(partyIds)),
    // Falling down and being off balance (moves_falls.dart).
    ('Falls', these(tumbleIds)),
    // Silly ways to walk (moves_goofy.dart).
    ('Ways of walking', these(walkerIds)),
    ('Goofy walks', these(goofyIds)),
    // Round a curve, and back the other way (moves_turning.dart).
    ('Turning on the way', these(turningIds)),
    // Up and down slopes and stairs (moves_ground.dart).
    ('Slopes and stairs', these(groundGaits.keys)),
    ('Crawling and scooting', these(crawlIds)),
    // With full bags, and shot on the run (moves_running.dart).
    ('Running with something going on', these(runningIds)),
    // With a walking stick held (moves_stick.dart).
    ('Walking stick', these(stickMoveIds)),
    // The JRPG set (moves_jrpg.dart): each label says loop or once and
    // what the hands hold.
    for (final (name, list) in battle) ('JRPG battle: $name', these(list)),
    ('JRPG down', these(jrpgDown.map((m) => m.id))),
    ('JRPG limit breaks', these(jrpgLimit.map((m) => m.id))),
    // A vape wand's puffs (moves_vape.dart): offered with one held.
    ('Vape puffs', these(vapePuffIds)),
    // A paintbrush's strokes, dabs and swings (moves_brush.dart): offered
    // with a brush held, those for its size.
    ('Paintbrush', these(brushMoveIds)),
    // Holding, aiming and firing a gun (moves_gun.dart): with one held.
    ('Gun', these(gunHolds.keys)),
    // The energy attacks' poses (moves_energy.dart): charging, firing,
    // holding and the recoil with both hands, and one clip each off a
    // palm, the finger tips, the chest and the mouth.
    ('Energy', these(energyUse.keys)),
    (
      'JRPG world',
      // (a mood's body, sad, think or cheer, is under Emotions)
      these([
        for (final id in [...jrpgWorld.map((m) => m.id), ...jrpgWorldBorrowed])
          if (!emotions.contains(id)) id,
      ]),
    ),
    // The field moves cut from the walk, the jumps and the emotes
    // (moves_remix.dart): turning, stepping, the air, sitting and items.
    ('JRPG field: turn', these(ids(remixFieldTurn))),
    ('JRPG field: step, strafe and push', these(ids(remixFieldLocomotion))),
    ('JRPG field: jump back and fall', these(ids(remixFieldAir))),
    ('JRPG field: sit and get up', these(ids(remixFieldRest))),
    ('JRPG field: items', these(ids(remixFieldItem))),
    ('JRPG field: ladder and ledge', these(ids(remixFieldClimb))),
    // Hanging, shimmying, letting go; up a rope, a wall or vines
    // (moves_climb.dart).
    ('Climbing and ledges', these(climbIds)),
    // A 3D platformer's: second jumps, walls, edges, crawling, swimming
    // (moves_platform.dart).
    ('Platformer', these(platformIds)),
    ('JRPG field: door and hand over', these(ids(remixFieldWorld))),
    (
      'Grooves',
      [
        for (final m in all)
          if (grooves.contains(m.id)) m,
      ],
    ),
    (
      'Hip hop steps',
      [
        for (final m in all)
          if (dances.contains(m.id)) m,
      ],
    ),
  ];
}

/// The skeleton Puppet Stage's moves are played on.
Character rigOf(FacetCharacter c) => Character(
  'human',
  c.root,
  c.joints,
  c.rest,
  c.hipsY,
  liftRef: FacetCharacter.liftRef,
);

/// Puts [c] in [pose] (a fresh character: nothing else is animating it).
void poseCharacter(FacetCharacter c, PortraitPose pose) {
  final m = moveById(pose.move);
  if (m == null) return;
  Animator({m.id: buildClip(m, rigOf(c))})
    ..play(m.id, fade: 0, from: pose.at)
    ..update(0);
}

// ------------------------------------------------------------ pages

/// The Moves page: a row per group of moves. Left and right play the
/// next one there and then; A opens the group's list (the cursor in it
/// plays each, B goes back to the one that was on). With gear held
/// ([loadout]), every move still: those that play well with it
/// (gear_moves.dart) with the gear, the rest (dances, moves for empty
/// hands) with the gear put away for the move, marked ([gearAwayBadge]).
/// A move that carries a mood (moves_emotion.dart's [moodOfMove]) puts
/// the mood's face on with it ([controller]).
/// [brush]: the size class of the brush in the right hand (none: no
/// brush): the paintbrush moves for it are offered.
List<PageRow> movesRows({
  Loadout loadout = Loadout.unarmed,
  CreatorController? controller,
  BrushSize? brush,
  bool stick = false,
  GunInfo? gun,
}) => [
  for (final (name, all) in moveGroups)
    if ([
          for (final m in all)
            if (stickMoveIds.contains(m.id)
                ? stick
                : gunHolds.containsKey(m.id)
                ? gunPlays(m.id, gun)
                : brushPaint.containsKey(m.id)
                ? brushPlays(m.id, brush)
                : gearSafe(m.id, loadout) || gearSafe(m.id, Loadout.unarmed))
              m,
        ]
        case final list when list.isNotEmpty)
      ChoiceRow(
        name,
        [
          for (final m in list)
            Choice(
              // (A limit break: the loadout's own version.)
              jrpgLimit.contains(m) && gearSafe(m.id, loadout)
                  ? gearMove(m, loadout: loadout).label
                  : m.label,
              selected: m.id == stagePlay.move,
              pick: () {
                stagePlay.move = m.id;
                final mood = moodOfMove(m.id);
                if (mood != null) controller?.showMood(mood);
              },
              preview: () {
                stagePlay.tryMove(m.id);
                final mood = moodOfMove(m.id);
                if (mood != null) {
                  controller?.tryMood(mood);
                } else {
                  controller?.endMoodTry();
                }
              },
              badge: gearAway(m.id, loadout) ? gearAwayBadge : null,
              tip: gearAway(m.id, loadout)
                  ? 'The gear is put away for this move'
                  : null,
            ),
        ],
        id: 'moves-$name',
        grid: true,
        gridTitle: '$name (${list.length})',
        endPreview: () {
          stagePlay.endTry();
          controller?.endMoodTry();
        },
        help: loadout != Loadout.unarmed
            ? 'Gear is held: a marked move puts it away while it plays. '
                  'Moves only play in the preview; they are not saved.'
            : 'Moves only play in the preview; they are not saved.',
      ),
];

/// Whether the stage puts the gear of [loadout] away for move [id]: gear
/// is held and the move does not play well with it.
bool gearAway(String id, Loadout loadout) =>
    loadout != Loadout.unarmed && id != gearStanceId && !gearSafe(id, loadout);

/// The Moves page's mark on a move played with the gear put away.
const gearAwayBadge = Icons.back_hand_outlined;

/// The Pose page: the pose of the saved thumbnail and the exported
/// picture, as pictures of the character in each. The stage holds the
/// pose while the page is on show.
List<PageRow> poseRows(CharacterDesign design, FacetLook look) {
  final all = <PortraitPose?>[null, ...portraitPoses];
  String name(PortraitPose? p) => p?.label ?? 'As on stage';
  return [
    ChoiceRow(
      'Pose',
      [
        for (final p in all)
          Choice(
            name(p),
            selected: p?.id == stagePlay.pose,
            pick: () => stagePlay.pose = p?.id,
            preview: () => stagePlay.tryPose(p?.id),
            picture: () => p == null
                ? CharThumb(design: design, framing: Framing.full, look: look)
                : PoseThumb(design: design, look: look, pose: p),
          ),
      ],
      id: 'pose',
      gridTitle: 'Portrait pose',
      endPreview: stagePlay.endTry,
      help:
          'The saved thumbnail and the exported picture are taken in this '
          'pose, from where the camera is.',
    ),
  ];
}

// ------------------------------------------------------------ pictures

/// The pose pictures of one character; tells its listeners as each
/// arrives.
class PoseSet extends ChangeNotifier {
  final images = <String, ui.Image>{};
  bool _dropped = false;

  void _add(String id, ui.Image image) {
    if (_dropped) return;
    images[id] = image;
    notifyListeners();
  }
}

/// Makes and keeps the pose pictures of the last few characters (the
/// model is built in the background; one model is posed and
/// photographed for each pose).
class PoseThumbs {
  PoseThumbs(this.factory, {this.keep = 3});
  final ModelFactory factory;
  final int keep;

  /// Side of a picture in pixels.
  static const size = 144;

  final _sets = <String, PoseSet>{};
  final _renderer = GpuRenderer();
  Future<void> _queue = Future.value();

  static final _of = Expando<PoseThumbs>();
  static PoseThumbs of(ModelFactory factory) =>
      _of[factory] ??= PoseThumbs(factory);

  PoseSet request(CharacterDesign d, FacetLook look) {
    final key = '${look.name}|${jsonEncode(d.toJson())}';
    final have = _sets.remove(key);
    if (have != null) return _sets[key] = have;
    final set = _sets[key] = PoseSet();
    while (_sets.length > keep) {
      _sets.remove(_sets.keys.first)!._dropped = true;
    }
    _latest = set;
    _queue = _queue.then((_) => _make(set, d, look)).catchError((_) {});
    return set;
  }

  /// The set asked for last: older ones still waiting are skipped (and
  /// forgotten, so asking again makes them).
  PoseSet? _latest;

  Future<void> _make(PoseSet set, CharacterDesign d, FacetLook look) async {
    if (set._dropped) return;
    if (!identical(set, _latest)) {
      _sets.removeWhere((_, v) => identical(v, set));
      return;
    }
    final model = await factory.build(d, look);
    final camera = frameCamera(model.spec, Framing.full);
    final options = look.render.copyWith(
      fog: false,
      lowRes: GraphicsSafety.thumbLowRes(look, 110),
    );
    for (final p in portraitPoses) {
      if (set._dropped) return;
      await GraphicsSafety.beforeThumb();
      await GraphicsSafety.gpuWork(() => _draw(set, model, p, camera, options));
    }
  }

  Future<void> _draw(
    PoseSet set,
    FacetModel model,
    PortraitPose p,
    Camera camera,
    RenderOptions options,
  ) async {
    // (A fresh figure each time: a pose leaves no joint as it was.)
    final c = await instantiateFacet(model);
    try {
      poseCharacter(c, p);
      c.animate(0);
      final scene = Scene(sky: 0x00000000, fogNear: 50, fogFar: 90)
        ..root.add(c.root);
      set._add(
        p.id,
        await _renderer.renderImage(
          scene,
          camera,
          options,
          width: size,
          height: size,
        ),
      );
    } finally {
      _renderer.clearCache();
      c.dispose();
    }
  }
}

/// The picture of [design] in [pose] (a quiet tile until it is ready).
class PoseThumb extends StatefulWidget {
  const PoseThumb({
    super.key,
    required this.design,
    required this.look,
    required this.pose,
  });
  final CharacterDesign design;
  final FacetLook look;
  final PortraitPose pose;

  @override
  State<PoseThumb> createState() => _PoseThumbState();
}

class _PoseThumbState extends State<PoseThumb> {
  PoseSet? _set;

  void _changed() {
    if (mounted) setState(() {});
  }

  void _ask() {
    final studio = Studio.of(context);
    // (Nothing is rendered in widget tests.)
    final next = studio.thumbs.enabled
        ? PoseThumbs.of(studio.factory).request(widget.design, widget.look)
        : null;
    if (identical(next, _set)) return;
    _set?.removeListener(_changed);
    _set = next?..addListener(_changed);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _ask();
  }

  @override
  void didUpdateWidget(PoseThumb old) {
    super.didUpdateWidget(old);
    _ask();
  }

  @override
  void dispose() {
    _set?.removeListener(_changed);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final image = _set?.images[widget.pose.id];
    return AspectRatio(
      aspectRatio: 1,
      child: image == null
          ? Container(color: Cc.night)
          : RawImage(
              image: image,
              fit: BoxFit.cover,
              filterQuality: FilterQuality.none,
            ),
    );
  }
}
