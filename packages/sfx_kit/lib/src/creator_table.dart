// Which sounds suit what the creators make. A game (or the AI writing
// it) looks up an id from an export and gets several sounds for each
// moment; the choice is the game's.
//
// The rules below are short: a selector picks ids out of the creators'
// real lists (creator_lists.g.dart, a copy kept honest by
// tool/creator_check), and each moment names sounds. A name brings its
// other versions along: the designs and game kits of the same event,
// and every version of a `voice:` or `thing:` sound.
import 'dart:convert';

import 'creator_lists.g.dart';
import 'library.dart';
import 'sounds/designs.dart' show designEvents;
import 'sounds/kits.dart' show kitEvents;
import 'sounds/ui_sets.dart' show setEvents;

typedef CreatorEntry = Map<String, Object?>;

/// Kind (move, effect, roomObject...) to the ids of that kind.
final Map<String, List<CreatorEntry>> creatorLists = {
  for (final e in (jsonDecode(creatorListsJson) as Map).entries)
    e.key as String: [
      for (final x in e.value as List) (x as Map).cast<String, Object?>(),
    ],
};

/// What each kind of id is and where a game finds it.
const creatorKinds = <String, String>{
  'move': 'Character Creator moves: the clip\'s `moveId`',
  'monster:spider': 'Monster clips, spider',
  'monster:bat': 'Monster clips, bat',
  'monster:rat': 'Monster clips, rat',
  'monster:slime': 'Monster clips, slime',
  'monster:scorpionCrab': 'Monster clips, scorpion and crab',
  'monster:mushroom': 'Monster clips, mushroom',
  'effect': 'Effects library: the effect\'s name',
  'energy': 'Energy attacks: the attack\'s id',
  'weapon': 'Weapon Creator: the weapon\'s type',
  'itemFamily': 'Item Creator: the family',
  'itemType': 'Item Creator: `family:shape`',
  'roomObject': 'Room Creator objects: the object\'s id',
  'opening': 'Room Creator doors and windows: the style\'s id',
  'ground': 'Room Creator floors and grounds: the finish\'s id',
  'dungeon': 'Room Creator dungeon kinds',
  'room': 'Room Creator ready-made rooms and areas: the room\'s name',
  'backdrop': 'Room Creator far backdrops round an area',
  'battleBackdrop': 'Room Creator far backdrops round a battle',
  'timeOfDay': 'Room Creator times of day (outdoors)',
  'look': 'Lighting looks: the look\'s id',
  'weather': 'The `weather` a lighting look carries',
  'ride': 'Rides',
  'carBody': 'Car Creator bodies',
  'carPart': 'Car Creator parts: `slot:option`',
  'vehicle': 'Vehicle Creator chassis',
};

/// A selector's words: an id, `abc*` or `*abc`, `group=x`, `has=seat`,
/// `states=open`, `sound=x`, `breaks=x`, `ride=x`, `trigger=x`, and
/// `-abc` to leave one out again.
bool _picks(String word, CreatorEntry e) {
  final eq = word.indexOf('=');
  if (eq > 0) {
    final key = word.substring(0, eq), want = word.substring(eq + 1);
    if (key == 'has') return e.containsKey(want);
    final v = e[key];
    return v is List ? v.contains(want) : v == want;
  }
  // A room's id is its name: its spaces are written `_` here.
  final id = (e['id']! as String).replaceAll(' ', '_');
  if (word == '*') return true;
  if (word.endsWith('*')) {
    return id.startsWith(word.substring(0, word.length - 1));
  }
  if (word.startsWith('*')) return id.endsWith(word.substring(1));
  return id == word;
}

/// The words of [selector] that pick nothing (a mistake or a creator
/// that changed).
List<String> deadWords(String kind, String selector) => [
  for (final w in selector.split(RegExp(r'\s+')))
    if (!creatorLists[kind]!.any(
      (e) => _picks(w.startsWith('-') ? w.substring(1) : w, e),
    ))
      w,
];

Iterable<CreatorEntry> pick(String kind, String selector) {
  final words = selector.split(RegExp(r'\s+'));
  final yes = words.where((w) => !w.startsWith('-')).toList();
  final no = [
    for (final w in words)
      if (w.startsWith('-')) w.substring(1),
  ];
  return creatorLists[kind]!.where(
    (e) => yes.any((w) => _picks(w, e)) && !no.any((w) => _picks(w, e)),
  );
}

final Map<String, List<String>> _versions = () {
  final out = <String, List<String>>{};
  void add(String key, String name) => (out[key] ??= []).add(name);
  for (final s in allSfx) {
    add(s.name, s.name);
    final event = s.tags['event'];
    if (event == null) continue;
    add('${s.group}:$event', s.name);
    if (setEvents[event] case final plain? when s.group == 'ui') {
      if (plain != s.name) add(plain, s.name);
    }
    if (s.group == 'kit') {
      if (kitEvents[event] case final plain?) add(plain, s.name);
    } else if (designEvents[event] case (final group, final plain)
        when group == s.group) {
      add(plain, s.name);
    }
  }
  return out;
}();

/// The real sounds behind the names of a rule, in order.
List<String> soundsFor(String tokens) {
  final out = <String>{};
  for (final t in tokens.split(RegExp(r'\s+'))) {
    out.addAll(_versions[t] ?? (throw ArgumentError('no sound called $t')));
  }
  return out.toList();
}

/// One rule: these ids of this kind have these moments.
typedef CreatorRule = (
  String kind,
  String selector,
  Map<String, String> moments,
);

const _steps =
    'step_concrete step_wood step_grass step_tiles step_metal step_carpet step_sand step_gravel step_snow step_mud step_water';
const _runs =
    'step:footstep step_concrete_run step_wood_run step_grass_run step_tiles_run step_metal_run step_carpet_run step_sand_run step_gravel_run step_snow_run step_mud_run step_water_run';
const _swings = 'battle_swing_light battle_swing_medium battle_swing_heavy';
const _bladeHits =
    'battle_slash_flesh battle_hit_flesh battle_pierce battle_critical battle_hit_metal battle_hit_wood battle_hit_stone';
const _bluntHits =
    'battle_hit_blunt battle_hit_flesh_heavy battle_hit_metal battle_hit_wood battle_hit_stone';
const _powerUps = 'magic_energy_charge magic_limit_start magic_buff';
const _engineLoops =
    'car_engine_triple_900_loop car_engine_triple_2500_loop car_engine_triple_4500_loop car_engine_triple_6500_loop';
const _drink = 'battle_potion_drink thing:pour';
const _smash = 'world_crate_break thing:wood_smash';

const List<CreatorRule> creatorRules = [
  // ------------------------------------------------------------- moves
  (
    'move',
    'walk walkBack turnLeft turnRight turnAround stepForward stepBack strafeLeft strafeRight',
    {'each footfall': _steps},
  ),
  ('move', 'run fleeRun runStop flee', {'each footfall': _runs}),
  ('move', 'runStop', {'stopping': 'step_scuff body_slide'}),
  ('move', 'creep', {'each footfall': 'step_carpet step_scuff'}),
  (
    'move',
    'push pull',
    {
      'while moving': 'world_push_loop step_scuff',
      'straining': 'voice:grumble voice:effort',
    },
  ),
  (
    'move',
    'jump jumpBack joyHop jumpBig jumpBigForward rideOllie rideOllie_*',
    {'takeOff': 'body_jump voice:effort', 'land': 'body_land body_land_heavy'},
  ),
  ('move', 'land', {'land': 'body_land body_land_heavy'}),
  // A platformer's moves (moves_platform.dart).
  (
    'move',
    'doubleJump secondHop',
    {'jumping again': 'body_jump voice:effort body_roll'},
  ),
  (
    'move',
    'longJump',
    {'takeOff': 'body_jump voice:effort', 'land': 'body_land body_slide'},
  ),
  (
    'move',
    'wallSlideLeft wallSlideRight',
    {'while sliding': 'body_slide step_scuff'},
  ),
  (
    'move',
    'wallKickLeft wallKickRight',
    {'the kick off': 'body_jump step_scuff voice:effort'},
  ),
  ('move', 'runTurn', {'the turn': 'step_scuff body_slide'}),
  (
    'move',
    'teeterFront teeterBack',
    {
      'the voice': 'voice:gasp voice:scream',
      'the feet': 'step_scuff body_cloth',
    },
  ),
  ('move', 'crouchWalk', {'each footfall': 'step_carpet step_scuff'}),
  ('move', 'crawl', {'each hand and knee': 'step_scuff body_cloth'}),
  ('move', 'swimIdle swimForward', {'each stroke': 'body_splash step_water'}),
  (
    'move',
    'swimUnder',
    {'all the time': 'place_underwater_loop place_bubbles_loop'},
  ),
  ('move', 'swimOut', {'coming out': 'body_splash body_grab voice:effort'}),
  (
    'move',
    'ledgeQuickUp ledgeQuickUpRun ledgeJumpUp ledgeJumpUpRun',
    {'the pull': 'body_grab body_jump voice:effort'},
  ),
  (
    'move',
    'landHard',
    {
      'land': 'body_land_heavy battle_fall',
      'the voice': 'voice:ugh voice:grumble',
    },
  ),
  ('move', 'glideHang', {'in the air': 'place_wind_gust body_rope'}),
  ('move', 'groundPoundStart', {'the spin': 'body_roll body_jump'}),
  ('move', 'groundPoundFall', {'while falling': 'body_fall_loop voice:effort'}),
  (
    'move',
    'groundPoundLand',
    {'land': 'body_land_heavy magic_earth_hit battle_fall'},
  ),
  ('move', 'fall', {'while falling': 'body_fall_loop voice:scream'}),
  (
    'move',
    'rideOllie rideOllie_*',
    {
      'the board leaving the ground': 'board_ollie board_flip',
      'the board landing': 'board_land board_bail',
    },
  ),
  ('move', 'ridePush ridePush_*', {'the push': 'board_push step_scuff'}),
  (
    'move',
    'rideStand rideStand_* rideCruise rideCruise_*',
    {
      'while rolling': 'board_roll_loop board_roll_rough_loop board_roll_pavement_loop board_roll_wood_loop board_roll_soft_loop',
    },
  ),
  (
    'move',
    'wave point bow bowSmall bowDeep shrug nod shake cheer bigWave nodSmall eshaku eshakuFolded keirei keireiFolded saikeirei saikeireiFolded lookAround inspect selectIdle shyTwist fidget idleLong lean leanWall scratch',
    {'cloth moving': 'body_cloth body_cloth_big body_gear_rattle'},
  ),
  (
    'move',
    'cheer bigWave emoCatCheer emoSpirited victory joyHop',
    {'the voice': 'voice:laugh voice:effort'},
  ),
  (
    'move',
    'clap clapHigh victoryClap clubCheer gassho shrineBow',
    {'each clap': 'body_clap body_snap'},
  ),
  ('move', 'shrineBow gassho', {'the shrine': 'thing:shrine_bell'}),
  (
    'move',
    'seizaBow dogeza kneel sadKneel crouch',
    {'going down': 'body_kneel body_cloth_big'},
  ),
  ('move', 'pushUp', {'each push': 'voice:effort body_cloth'}),
  ('move', 'sit sitChair', {'sitting down': 'body_sit body_cloth_big'}),
  (
    'move',
    'standFromChair standUp getUp',
    {'getting up': 'body_cloth_big body_cloth body_gear_rattle'},
  ),
  ('move', 'getUp', {'the voice': 'voice:yawn voice:grumble'}),
  ('move', 'lie', {'lying down': 'body_cloth_big body_sit'}),
  (
    'move',
    'sleep dozing emoSleepiness',
    {
      'the voice': 'voice:yawn voice:sigh',
      'asleep': 'magic_status_sleep voice:hum',
    },
  ),
  (
    'move',
    'talk rap rap2 rapMic idleRap victoryRap victoryRapSword victoryMic chainAlley singSway singReach',
    {
      'the letters of the text':
          'ui_text_low ui_text_mid ui_text_high ui_text_robot ui_text_type',
    },
  ),
  ('move', 'think aizuchi', {'the voice': 'voice:hum voice:huh'}),
  (
    'move',
    'kick punch',
    {
      'the swing': 'battle_swing_fist battle_swing_light voice:effort',
      'landing it': 'battle_punch_hit battle_kick_hit battle_hit_blunt',
      'missing': 'battle_miss',
    },
  ),
  (
    'move',
    'swordStance battleIdle battleIdleHigh battleIdleEase gearStance stance',
    {'settling': 'body_gear_rattle body_cloth'},
  ),
  (
    'move',
    'battleEnter swordStance',
    {'drawing the weapon': 'battle_sword_draw body_gear_rattle'},
  ),
  (
    'move',
    'swordCut attack special',
    {
      'the swing': '$_swings voice:effort',
      'landing it': _bladeHits,
      'missing': 'battle_miss',
    },
  ),
  ('move', 'special', {'winding up': _powerUps}),
  (
    'move',
    'limitOverdrive limitSteelRush limitStarfall limitWildWings',
    {
      'start': 'magic_limit_start magic_energy_charge voice:effort',
      'hit': '$_bladeHits battle_hit_flesh_heavy',
    },
  ),
  (
    'move',
    'castMagic castChant heal defendMagic summon',
    {
      'chanting': 'magic_charge_loop magic_summon_gather',
      'casting': 'magic_cast',
    },
  ),
  ('move', 'heal', {'the magic': 'magic_heal magic_heal_big magic_cure'}),
  ('move', 'defendMagic', {'the magic': 'magic_barrier battle_guard_up'}),
  ('move', 'summon', {'it appears': 'magic_summon_appear magic_teleport_in'}),
  (
    'move',
    'throwItem',
    {'throwing': 'battle_throw battle_swing_light voice:effort'},
  ),
  (
    'move',
    'useItem drinkPotion',
    {
      'using it': '$_drink thing:cork',
      'the effect': 'magic_heal magic_cure magic_buff',
    },
  ),
  (
    'move',
    'hit hitHeavy hurt knockedBack emoPain',
    {'the voice': 'voice:ugh creature_pain'},
  ),
  (
    'move',
    'hit hitHeavy hurt',
    {'the blow': 'battle_hit_flesh battle_hit_flesh_heavy battle_hit_blunt'},
  ),
  ('move', 'knockedBack', {'thrown back': 'battle_knockback body_slide'}),
  (
    'move',
    'guard',
    {'a blow stopped': 'battle_block_shield battle_parry battle_guard_up'},
  ),
  (
    'move',
    'dodgeStep dodgeSlide',
    {'dodging': 'battle_dodge body_slide body_roll'},
  ),
  (
    'move',
    'ko koLying dead',
    {
      'falling': 'battle_fall body_land_heavy',
      'the voice': 'voice:ugh creature_death',
    },
  ),
  (
    'move',
    'revive',
    {
      'the magic': 'magic_revive magic_heal_big',
      'getting up': 'body_cloth_big body_cloth body_gear_rattle',
    },
  ),
  (
    'move',
    'victory victoryDance victoryDanceSword victoryClap victoryRap victoryRapSword victoryMic',
    {'the win': 'ui_level_up ui_quest_done'},
  ),
  (
    'move',
    'confused emoDizzy',
    {'the state': 'magic_status_confuse voice:huh'},
  ),
  ('move', 'poisoned', {'the state': 'magic_status_poison voice:ugh'}),
  ('move', 'lowHealth', {'the state': 'body_heartbeat_loop voice:sigh'}),
  ('move', 'stunned emoStunned', {'the state': 'magic_status_stun voice:gasp'}),
  ('move', 'petrified', {'the state': 'magic_status_stone battle_hit_stone'}),
  (
    'move',
    'berserk',
    {'the state': 'magic_status_berserk creature_roar voice:grumble'},
  ),
  ('move', 'taunt', {'the voice': 'voice:laugh voice:giggle'}),
  ('move', 'startled', {'the voice': 'voice:gasp voice:scream'}),
  ('move', 'summonShimmy', {'the call': 'magic_summon_gather magic_cast'}),
  (
    'move',
    'openChest',
    {
      'the lid': 'world_chest_open world_chest_locked',
      'the find': 'ui_item_get ui_item_rare',
    },
  ),
  ('move', 'pickUp', {'picking it up': 'body_pickup ui_item_get ui_coin'}),
  (
    'move',
    'giveItem receiveItem',
    {'handoff': 'body_pickup ui_item_get body_cloth'},
  ),
  (
    'move',
    'ladderClimb ladderClimbTop',
    {'each rung': 'step_ladder body_grab'},
  ),
  (
    'move',
    'ledgeClimbUp ledgeGrab ledgeHang ledgeShimmyLeft ledgeShimmyRight wallClimb',
    {
      'each hand': 'body_grab step_scuff',
      'straining': 'voice:effort voice:grumble',
    },
  ),
  (
    'move',
    'ledgeDrop',
    {
      'letting go': 'body_cloth body_grab',
      'landing': 'body_land body_land_heavy',
    },
  ),
  (
    'move',
    'ropeClimb',
    {'each hand': 'body_rope body_grab', 'straining': 'voice:effort'},
  ),
  (
    'move',
    'doorOpen doorPull',
    {
      'the door': 'world_door_open world_door_metal_open world_door_slide world_door_locked world_gate',
    },
  ),
  // Dances: the feet and the clothes; the music is the game's.
  (
    'move',
    'group=dance/dance group=battle/showcase stomp twoStep sway shimmy lean* headbang robot armWave fistPump dance victoryDance victoryDanceSword idleTwoStep idleBounce',
    {'feet and clothes': 'step_scuff step_wood body_cloth body_snap body_clap'},
  ),
  ('move', 'idleScratch scratch', {'the record': 'thing:needle_drop'}),
  ('move', 'sad', {'the voice': 'voice:sigh voice:sob'}),
  ('move', 'angryFists', {'the voice': 'voice:grumble'}),
  // Emotions.
  (
    'move',
    'emoJoy emoContentment emoLove emoAdoration emoPride emoHope emoSerene emoSmug emoSmugGlow emoNervousSmile emoNostalgia',
    {'the voice': 'voice:hum'},
  ),
  (
    'move',
    'emoAmusement emoLaughter emoNervousLaugh emoManicGrin emoJoyTears emoExcitement emoTriumph emoCatCheer emoJoy emoSpirited',
    {'the voice': 'voice:laugh'},
  ),
  (
    'move',
    'emoTease emoMischief emoSly emoFlirtyWink emoShyness emoEmbarrassment',
    {'the voice': 'voice:giggle'},
  ),
  ('move', 'emoCrying emoGrief', {'the voice': 'voice:cry voice:sob'}),
  ('move', 'emoBawling', {'the voice': 'voice:sob voice:cry'}),
  (
    'move',
    'emoHollowDread emoGuilt emoShame emoLoneliness',
    {'the voice': 'voice:sob voice:sigh'},
  ),
  (
    'move',
    'emoSurprise emoAwe emoShock emoDisbelief emoWonder emoShocked emoAghast emoStartled',
    {'the voice': 'voice:gasp'},
  ),
  (
    'move',
    'emoRelief emoBoredom emoExhaustion emoLonging emoDrained emoHaggard emoWorry emoSulk emoPout emoNostalgia emoUnimpressed emoGrubby',
    {'the voice': 'voice:sigh'},
  ),
  (
    'move',
    'emoConfusion emoCuriosity emoSuspicious emoDisbelief',
    {'the voice': 'voice:huh'},
  ),
  (
    'move',
    'emoAnxiety emoJitters emoFear',
    {'the voice': 'voice:shiver body_heartbeat_loop'},
  ),
  ('move', 'emoTerror emoPanic', {'the voice': 'voice:scream voice:gasp'}),
  (
    'move',
    'emoStrain emoStrainPucker emoDetermination emoResolve',
    {'the voice': 'voice:effort voice:grumble'},
  ),
  ('move', 'emoDisgust emoContempt', {'the voice': 'voice:ugh voice:grumble'}),
  (
    'move',
    'emoAnnoyance emoFrustration emoRage emoSharkRage emoGlower emoMenace',
    {'the voice': 'voice:grumble'},
  ),
  (
    'move',
    'emoRage emoSharkRage',
    {'the voice': 'creature_roar creature_snarl'},
  ),
  ('move', 'emoMunching', {'eating': 'voice:munch thing:bite'}),
  // Vapes and energy: the marked moments take their effect's sounds.
  ('move', 'vape*', {'drawing in': 'magic_smoke_draw voice:sigh'}),
  (
    'move',
    'energyHold',
    {'while it flows': 'magic_energy_beam_loop magic_charge_loop'},
  ),
  // Paintbrushes.
  (
    'move',
    'brushStroke brushStrokeDown brushStaffStroke',
    {'the stroke': 'thing:brush_stroke'},
  ),
  (
    'move',
    'brushDab brushFlick brushStaffDab',
    {'the paint': 'thing:brush_flick'},
  ),
  (
    'move',
    'brushStaffSwing',
    {
      'the swing': 'battle_swing_heavy thing:brush_stroke',
      'landing it': 'battle_hit_blunt thing:brush_flick',
    },
  ),
  (
    'move',
    'brushStaffSlam',
    {
      'the swing': 'battle_swing_heavy voice:effort',
      'landing it': 'thing:brush_slam battle_hit_flesh_heavy',
    },
  ),

  // ---------------------------------------------------------- monsters
  (
    'monster:spider',
    'walk run dodge',
    {'each step': 'creature_spider_walk creature_shell_walk'},
  ),
  (
    'monster:spider',
    'attack',
    {'hit': 'creature_spider_attack battle_pierce battle_hit_flesh'},
  ),
  (
    'monster:spider',
    'castMagic',
    {'cast': 'magic_cast battle_throw magic_poison_cast'},
  ),
  (
    'monster:spider',
    'hit guard',
    {'hurt': 'creature_spider_hurt creature_pain'},
  ),
  ('monster:spider', 'ko', {'dying': 'creature_spider_die creature_death'}),
  (
    'monster:spider',
    'battleIdle victory',
    {'the voice': 'creature_spider_attack creature_shell_click'},
  ),
  (
    'monster:bat',
    'hover fly dodge battleIdle',
    {'each wingbeat': 'creature_bat_flap battle_swing_light'},
  ),
  ('monster:bat', 'glide', {'gliding': 'place_wind_gust battle_swing_light'}),
  ('monster:bat', 'crawl', {'each step': 'creature_rat_scurry step_scuff'}),
  (
    'monster:bat',
    'attack',
    {'hit': 'creature_bat_bite battle_pierce battle_hit_flesh'},
  ),
  (
    'monster:bat',
    'castMagic',
    {'cast': 'creature_bat_screech magic_wind_cast'},
  ),
  ('monster:bat', 'hit guard', {'hurt': 'creature_bat_hurt creature_pain'}),
  ('monster:bat', 'ko', {'dying': 'creature_bat_hurt creature_death'}),
  (
    'monster:bat',
    'victory',
    {'the voice': 'creature_bat_screech creature_bat_flap'},
  ),
  (
    'monster:rat',
    'walk run creep dodge',
    {'each step': 'creature_rat_scurry step_scuff'},
  ),
  (
    'monster:rat',
    'idle sniff happy nervous scared irritated threat sick battleIdle victory',
    {'the voice': 'creature_rat_squeak creature_rat_attack'},
  ),
  (
    'monster:rat',
    'attack',
    {'hit': 'creature_rat_attack battle_pierce battle_hit_flesh'},
  ),
  (
    'monster:rat',
    'castMagic',
    {'cast': 'creature_rat_squeak creature_bat_screech'},
  ),
  ('monster:rat', 'hit guard', {'hurt': 'creature_rat_hurt creature_pain'}),
  ('monster:rat', 'ko', {'dying': 'creature_rat_hurt creature_death'}),
  (
    'monster:slime',
    'idle walk run creep happy scared threat battleIdle dodge victory',
    {'moving': 'creature_slime_move step_mud'},
  ),
  (
    'monster:slime',
    'attack',
    {'hit': 'creature_slime_attack battle_hit_blunt battle_hit_flesh'},
  ),
  (
    'monster:slime',
    'castMagic',
    {'cast': 'creature_slime_attack magic_water_cast magic_poison_cast'},
  ),
  ('monster:slime', 'hit guard', {'hurt': 'creature_slime_hurt creature_pain'}),
  ('monster:slime', 'ko', {'dying': 'creature_slime_die creature_death'}),
  (
    'monster:scorpionCrab',
    'walk run dodge',
    {'each step': 'creature_shell_walk creature_spider_walk'},
  ),
  (
    'monster:scorpionCrab',
    'idle battleIdle victory',
    {'the claws': 'creature_shell_click creature_shell_walk'},
  ),
  (
    'monster:scorpionCrab',
    'attack',
    {'hit': 'creature_shell_attack battle_hit_flesh battle_hit_blunt'},
  ),
  (
    'monster:scorpionCrab',
    'sting',
    {
      'hit': 'battle_pierce magic_poison_hit creature_shell_attack battle_hit_flesh_heavy',
    },
  ),
  (
    'monster:scorpionCrab',
    'castMagic',
    {'cast': 'magic_cast magic_earth_cast'},
  ),
  (
    'monster:scorpionCrab',
    'hit guard',
    {'hurt': 'creature_shell_hurt battle_block_shield creature_pain'},
  ),
  (
    'monster:scorpionCrab',
    'ko',
    {'dying': 'creature_shell_hurt creature_death'},
  ),
  (
    'monster:mushroom',
    'walk run dodge battleIdle victory',
    {'each hop': 'creature_mushroom_hop thing:mushroom'},
  ),
  (
    'monster:mushroom',
    'sprout',
    {'emerge': 'thing:mushroom creature_mushroom_hop magic_earth_cast'},
  ),
  (
    'monster:mushroom',
    'attack',
    {'hit': 'creature_mushroom_attack battle_hit_blunt battle_hit_flesh'},
  ),
  (
    'monster:mushroom',
    'capSpin',
    {
      'spinning': 'battle_swing_medium magic_wind_cast',
      'hit': 'creature_mushroom_attack battle_hit_blunt battle_hit_flesh',
    },
  ),
  (
    'monster:mushroom',
    'castMagic',
    {
      'cast': 'magic_cast magic_poison_cast',
      'spores': 'creature_mushroom_spores magic_smoke_puff',
    },
  ),
  (
    'monster:mushroom',
    'hit guard',
    {'hurt': 'creature_mushroom_hurt creature_pain'},
  ),
  ('monster:mushroom', 'ko', {'dying': 'creature_mushroom_die creature_death'}),

  // ----------------------------------------------------------- effects
  (
    'effect',
    'heal_sparkles vape_heal potion_drink_glow ether_glow',
    {'with it': 'magic_heal magic_heal_big magic_cure'},
  ),
  ('effect', 'elixir_burst', {'with it': 'magic_heal_big magic_revive'}),
  (
    'effect',
    'vape_heal_cast vape_revive_cast vape_barrier_cast cast_circle magic_ring',
    {'with it': 'magic_cast magic_charge_loop'},
  ),
  (
    'effect',
    'vape_revive phoenix_down_rise revive_beam',
    {'with it': 'magic_revive magic_holy_hit'},
  ),
  (
    'effect',
    'vape_barrier guard_up lightning_dome',
    {'with it': 'magic_barrier battle_guard_up'},
  ),
  (
    'effect',
    'hit_spark shield_block block_spark_big',
    {'with it': 'battle_block_shield battle_hit_metal'},
  ),
  (
    'effect',
    'parry_clang counter_flash',
    {'with it': 'battle_parry battle_hit_metal'},
  ),
  (
    'effect',
    'smoke_puff smoke_burst_hand smoke_rings smoke_trick smoke_wisps smoke_haze vape_french_inhale vape_jellyfish_cast',
    {'with it': 'magic_smoke_puff magic_smoke_cloud'},
  ),
  (
    'effect',
    'smoke_cloud_big',
    {'with it': 'magic_smoke_cloud magic_smoke_jet'},
  ),
  (
    'effect',
    'smoke_jet vape_ring_shot_cast vape_ring_barrage_cast vape_steam_cast',
    {'with it': 'magic_smoke_jet magic_smoke_puff'},
  ),
  (
    'effect',
    'vape_french_inhale',
    {'drawing in': 'magic_smoke_draw voice:sigh'},
  ),
  (
    'effect',
    'summon_gather summon_swirl summon_fog summon_ring',
    {'with it': 'magic_summon_gather magic_charge_loop magic_cast'},
  ),
  (
    'effect',
    'summon_materialise summon_rise summon_portal',
    {'with it': 'magic_summon_appear magic_teleport_in'},
  ),
  (
    'effect',
    'teleport_in',
    {'with it': 'magic_teleport_in magic_summon_appear'},
  ),
  (
    'effect',
    'teleport_out',
    {'with it': 'magic_teleport_out magic_smoke_puff'},
  ),
  (
    'effect',
    'vape_lightning_cast vape_thunderstorm_cast',
    {'with it': 'magic_lightning_cast thing:arc_loop'},
  ),
  (
    'effect',
    'vape_lightning vape_lightning_big lightning_strike vape_thunderstorm',
    {'with it': 'magic_lightning_hit place_thunder_near'},
  ),
  ('effect', 'vape_water_cast', {'with it': 'magic_water_cast thing:pour'}),
  (
    'effect',
    'vape_water vape_water_big',
    {'with it': 'magic_water_hit body_splash'},
  ),
  (
    'effect',
    'vape_fire_cast fire_stream vape_magma_cast',
    {'with it': 'magic_fire_cast magic_smoke_jet'},
  ),
  (
    'effect',
    'vape_fire vape_fire_big fire_ring burn_hit vape_magma',
    {'with it': 'magic_fire_hit battle_explosion_small'},
  ),
  (
    'effect',
    'vape_earth_cast',
    {'with it': 'magic_earth_cast world_push_loop'},
  ),
  (
    'effect',
    'vape_earth vape_earth_big spike_burst',
    {'with it': 'magic_earth_hit world_wall_break'},
  ),
  (
    'effect',
    'vape_ice_cast vape_blizzard_cast frost_bolt',
    {'with it': 'magic_ice_cast magic_wind_cast'},
  ),
  (
    'effect',
    'vape_ice vape_ice_big ice_slash freeze_hit vape_blizzard',
    {'with it': 'magic_ice_hit world_glass_break'},
  ),
  (
    'effect',
    'vape_blizzard',
    {'while it blows': 'place_wind_strong_loop place_wind_high_loop'},
  ),
  ('effect', 'vape_wind_cast', {'with it': 'magic_wind_cast place_wind_gust'}),
  (
    'effect',
    'vape_wind vape_wind_big',
    {'with it': 'magic_wind_hit place_wind_gust'},
  ),
  (
    'effect',
    'vape_holy_cast vape_radiant_cast',
    {'with it': 'magic_holy_cast magic_cast'},
  ),
  (
    'effect',
    'vape_holy vape_holy_big vape_radiant energy_pillar',
    {'with it': 'magic_holy_hit magic_energy_blast'},
  ),
  ('effect', 'vape_dark_cast', {'with it': 'magic_dark_cast magic_cast'}),
  (
    'effect',
    'vape_dark vape_dark_big',
    {'with it': 'magic_dark_hit creature_growl'},
  ),
  (
    'effect',
    'vape_poison_cast vape_toxic_fog_cast',
    {'with it': 'magic_poison_cast magic_smoke_jet'},
  ),
  (
    'effect',
    'vape_poison vape_poison_big poison_hit vape_toxic_fog',
    {'with it': 'magic_poison_hit magic_status_poison'},
  ),
  ('effect', 'vape_steam', {'with it': 'magic_smoke_cloud thing:steam_loop'}),
  ('effect', 'buff_up', {'with it': 'magic_buff ui_level_up'}),
  ('effect', 'debuff_down', {'with it': 'magic_debuff magic_dark_cast'}),
  (
    'effect',
    'level_up level_up_column',
    {'with it': 'ui_level_up ui_quest_done'},
  ),
  ('effect', 'item_pickup', {'with it': 'ui_item_get body_pickup'}),
  ('effect', 'coin_burst', {'with it': 'ui_coin ui_tally'}),
  (
    'effect',
    'critical_flash crit_star_burst',
    {'with it': 'battle_critical battle_hit_flesh_heavy'},
  ),
  (
    'effect',
    'poison_bubbles',
    {'with it': 'magic_status_poison magic_poison_hit'},
  ),
  (
    'effect',
    'sleep_zzz sleep_hit',
    {'with it': 'magic_status_sleep voice:yawn'},
  ),
  (
    'effect',
    'stun_stars stun_hit ko_spiral',
    {'with it': 'magic_status_stun thing:bounce'},
  ),
  (
    'effect',
    'confuse_swirl confuse_hit',
    {'with it': 'magic_status_confuse voice:huh'},
  ),
  ('effect', 'burn_embers', {'with it': 'magic_status_burn magic_fire_hit'}),
  ('effect', 'freeze_frost', {'with it': 'magic_status_freeze magic_ice_hit'}),
  (
    'effect',
    'sword_slash energy_slash',
    {'with it': 'battle_slash_flesh battle_swing_medium'},
  ),
  (
    'effect',
    'heavy_slash',
    {'with it': 'battle_swing_heavy battle_slash_flesh battle_hit_flesh_heavy'},
  ),
  ('effect', 'pierce', {'with it': 'battle_pierce battle_slash_flesh'}),
  ('effect', 'blunt_hit', {'with it': _bluntHits}),
  ('effect', 'punch_impact', {'with it': 'battle_punch_hit battle_hit_blunt'}),
  ('effect', 'kick_impact', {'with it': 'battle_kick_hit battle_hit_blunt'}),
  ('effect', 'footstep_dust', {'with it': '$_steps step_scuff'}),
  ('effect', 'landing_dust', {'with it': 'body_land body_land_heavy'}),
  (
    'effect',
    'door_dust',
    {'with it': 'world_door_open world_door_close world_gate'},
  ),
  ('effect', 'splash_small', {'with it': 'body_splash step_water'}),
  (
    'effect',
    'save_point_glow save_crystal_glow',
    {'near it': 'thing:orb_glow thing:crystal', 'saving': 'ui_save'},
  ),
  (
    'effect',
    'chest_open_sparkle',
    {'with it': 'world_chest_open ui_item_rare'},
  ),
  (
    'effect',
    'treasure_sparkle interact_sparkle',
    {'with it': 'ui_notify thing:crystal', 'taking it': 'ui_item_rare'},
  ),
  (
    'effect',
    'quest_marker_bounce',
    {'when it appears': 'ui_notify ui_quest_done'},
  ),
  (
    'effect',
    'exit_arrows exit_column exit_edge',
    {'going through': 'ui_move_page magic_teleport_out'},
  ),
  (
    'effect',
    'bomb_throw_explosion wreck_fireball fire_part_ball_blue fire_part_ball_orange',
    {'with it': 'battle_explosion battle_explosion_big battle_explosion_small'},
  ),
  (
    'effect',
    'wreck_flash wreck_shockwave',
    {'with it': 'battle_explosion_big battle_explosion'},
  ),
  (
    'effect',
    'wreck_dust wreck_debris',
    {'with it': 'car_crash_big car_crash world_wall_break'},
  ),
  ('effect', 'miss_whiff', {'with it': 'battle_miss battle_swing_light'}),
  (
    'effect',
    'spiral_beam',
    {
      'while it flows': 'magic_energy_beam_loop magic_charge_loop',
      'firing': 'magic_energy_blast battle_gun_energy',
    },
  ),
  (
    'effect',
    'rain rain_splashes',
    {
      'while it falls': 'place_rain_light_loop place_rain_loop place_rain_heavy_loop place_rain_roof_loop place_rain_window_loop',
    },
  ),
  ('effect', 'snow', {'outside': 'place_wind_loop place_wind_high_loop'}),
  (
    'effect',
    'fire_* -fire_stream -fire_ring -fire_electrical_* -fire_part_arcs -fire_part_ball_blue -fire_part_ball_orange -fire_part_smoke_*',
    {'while it burns': 'place_fire_loop place_torch_loop'},
  ),
  (
    'effect',
    'fire_electrical_* fire_part_arcs',
    {'while it burns': 'thing:arc_loop place_fire_loop'},
  ),
  (
    'effect',
    'car_steam_light car_steam_medium car_steam_heavy car_steam_stream',
    {'while it leaks': 'thing:steam_loop'},
  ),
  (
    'effect',
    'car_steam_puff car_oil_smoke_puff car_black_smoke_puff tyre_smoke_puff',
    {'with it': 'magic_smoke_puff car_backfire'},
  ),
  (
    'effect',
    'tyre_smoke_light tyre_smoke_medium tyre_smoke_heavy trail_smoke',
    {
      'while it slides': 'car_tyre_squeal_loop car_skid_gravel_loop',
      'starting': 'car_tyre_chirp car_rev_triple car_rev_four_turbo',
    },
  ),
  (
    'effect',
    'rim_sparks_light rim_sparks rim_sparks_shower scrape_sparks_light scrape_sparks_medium scrape_sparks_heavy',
    {'while it scrapes': 'car_scrape_loop board_grind_loop'},
  ),
  (
    'effect',
    'boost_flame_* nitro_flame_*',
    {'firing': 'car_boost car_turbo_spool magic_fire_cast'},
  ),
  ('effect', 'boost_end nitro_end', {'with it': 'car_blow_off car_backfire'}),
  (
    'effect',
    'backfire_pop_small backfire_pop_large',
    {'with it': 'car_backfire battle_gun_pistol'},
  ),
  (
    'effect',
    'spray_dirt trail_dust',
    {'while it sprays': 'car_skid_dirt_loop car_skid_gravel_loop'},
  ),
  (
    'effect',
    'spray_gravel',
    {'while it sprays': 'car_skid_gravel_loop car_skid_dirt_loop'},
  ),
  (
    'effect',
    'spray_grass',
    {'while it sprays': 'car_skid_dirt_loop board_roll_soft_loop'},
  ),
  (
    'effect',
    'spray_snow trail_powder',
    {'while it sprays': 'board_snow_loop car_skid_dirt_loop'},
  ),
  (
    'effect',
    'spray_water splash_shallows water_wake trail_mist',
    {
      'while it sprays': 'thing:spray_loop place_river_loop',
      'going in': 'car_splash body_splash',
    },
  ),
  ('effect', 'debris_glass', {'with it': 'car_glass world_glass_break'}),
  ('effect', 'debris_plastic', {'with it': 'thing:cone car_bump'}),
  (
    'effect',
    'debris_metal',
    {'with it': 'thing:clang thing:bin_lid car_crash'},
  ),
  ('effect', 'debris_wood', {'with it': _smash}),
  ('effect', 'debris_sparks', {'with it': 'battle_hit_metal thing:clang'}),
  (
    'energy',
    '*',
    {
      'energyGather': 'magic_energy_charge magic_charge_loop',
      'energyRelease': 'magic_energy_blast battle_gun_energy',
      'while it flows': 'magic_energy_beam_loop magic_charge_loop',
      'landing': 'battle_explosion magic_fire_hit',
    },
  ),
  ('energy', 'flame_ball', {'energyRelease': 'magic_fire_cast'}),
  ('energy', 'beam_wave', {'landing': 'magic_holy_hit'}),

  // ----------------------------------------------------------- weapons
  (
    'weapon',
    'group=sword',
    {
      'drawing it': 'battle_sword_draw body_gear_rattle',
      'putting it away': 'battle_sword_sheathe body_gear_rattle',
      'swinging': '$_swings battle_swing_double',
      'landing it': _bladeHits,
      'parrying': 'battle_parry battle_hit_metal',
      'missing': 'battle_miss',
    },
  ),
  (
    'weapon',
    'giantFork giantSpoon',
    {'landing it': 'battle_hit_blunt thing:clang thing:bin_lid'},
  ),
  ('weapon', 'raceFlag', {'waving': 'thing:flag_loop body_cloth_big'}),
  (
    'weapon',
    'group=shield',
    {
      'raising it': 'battle_guard_up body_gear_rattle',
      'a blow stopped': 'battle_block_shield battle_hit_metal battle_hit_wood',
      'parrying': 'battle_parry',
      'hitting with it': _bluntHits,
    },
  ),
  (
    'weapon',
    'gunShield',
    {'firing': 'battle_gun_pistol battle_gun_auto battle_gun_energy'},
  ),
  (
    'weapon',
    'group=vape',
    {
      'drawing in': 'magic_smoke_draw voice:sigh',
      'breathing out': 'magic_smoke_puff magic_smoke_cloud magic_smoke_jet',
    },
  ),
  ('weapon', 'axeWand', {'hitting with it': _bluntHits}),
  (
    'weapon',
    'group=brush',
    {
      'painting': 'thing:brush_stroke',
      'flicking paint': 'thing:brush_flick',
      'swinging': _swings,
      'landing it': 'battle_hit_blunt thing:brush_flick',
    },
  ),
  (
    'weapon',
    'giantBrush mopStaff houseBrush',
    {'slamming it down': 'thing:brush_slam battle_hit_flesh_heavy'},
  ),

  // ------------------------------------------------------------- items
  (
    'itemFamily',
    'potion',
    {
      'picking it up': 'body_pickup ui_item_get',
      'opening': 'thing:cork thing:can_open',
      'drinking': _drink,
      'breaking': 'world_glass_break world_pot_break',
      'the effect': 'magic_heal magic_cure magic_buff',
    },
  ),
  (
    'itemFamily',
    'key',
    {
      'picking it up': 'ui_item_get world_keys',
      'using it':
          'world_door_unlock thing:unlock world_door_locked thing:locked',
    },
  ),
  (
    'itemFamily',
    'coin',
    {'picking it up': 'ui_coin ui_tally', 'spending': 'ui_buy ui_sell'},
  ),
  (
    'itemFamily',
    'gem',
    {'picking it up': 'ui_item_rare ui_item_get', 'touching': 'thing:crystal'},
  ),
  (
    'itemFamily',
    'book',
    {
      'picking it up': 'body_pickup ui_item_get',
      'turning a page': 'world_paper thing:page',
    },
  ),
  (
    'itemFamily',
    'box',
    {
      'picking it up': 'body_pickup ui_item_get',
      'opening': 'world_paper world_cupboard',
      'breaking': 'world_crate_break thing:wrapper',
    },
  ),
  (
    'itemFamily',
    'spikeball',
    {
      'throwing': 'battle_throw battle_swing_light',
      'hitting': 'battle_hit_blunt battle_pierce',
    },
  ),
  (
    'itemFamily',
    'orb',
    {
      'picking it up': 'ui_item_rare ui_item_get',
      'waking it': 'thing:orb_glow',
      'dropping it': 'thing:marble thing:bounce',
    },
  ),
  (
    'itemFamily',
    'mushroom',
    {
      'picking it': 'thing:mushroom ui_item_get',
      'eating': 'thing:bite voice:munch',
    },
  ),
  (
    'itemFamily',
    'desk',
    {
      'picking it up': 'body_pickup ui_item_get',
      'using it': 'thing:keyboard world_paper',
    },
  ),
  (
    'itemFamily',
    'chest',
    {
      'opening': 'world_chest_open',
      'closing': 'world_chest_close thing:lid',
      'locked': 'world_chest_locked thing:locked',
      'the find': 'ui_item_get ui_item_rare',
    },
  ),
  (
    'itemFamily',
    'accessory',
    {
      'picking it up': 'ui_item_get body_pickup',
      'putting it on': 'ui_equip ui_unequip body_cloth',
    },
  ),
  (
    'itemFamily',
    'food',
    {
      'picking it up': 'ui_item_get body_pickup',
      'eating': 'thing:bite voice:munch',
    },
  ),
  (
    'itemFamily',
    'bag',
    {
      'picking it up': 'ui_item_get body_cloth_big',
      'opening': 'body_cloth thing:wrapper',
    },
  ),
  (
    'itemType',
    'group=potion',
    {'the effect': 'magic_heal magic_cure magic_buff'},
  ),
  (
    'itemType',
    'group=potion -potion:can16 -potion:can12 -potion:bottlecan -potion:juicebox -potion:pouch -potion:ivbag -potion:milk -potion:tube -potion:sports -potion:twolitre -potion:gallon',
    {'opening': 'thing:cork', 'breaking': 'world_glass_break world_pot_break'},
  ),
  (
    'itemType',
    'potion:can16 potion:can12 potion:bottlecan potion:twolitre potion:ramune',
    {'opening': 'thing:can_open'},
  ),
  (
    'itemType',
    'potion:juicebox potion:pouch potion:ivbag potion:milk potion:tube potion:sports potion:gallon',
    {'opening': 'thing:wrapper'},
  ),
  ('itemType', 'group=potion', {'drinking': _drink}),
  (
    'itemType',
    'group=key',
    {
      'picking it up': 'ui_item_get world_keys',
      'using it':
          'world_door_unlock thing:unlock world_door_locked thing:locked',
    },
  ),
  (
    'itemType',
    'group=coin',
    {
      'picking it up': 'ui_coin ui_tally',
      'dropping it': 'world_arcade_coin thing:marble',
    },
  ),
  (
    'itemType',
    'group=gem',
    {'picking it up': 'ui_item_rare ui_item_get', 'touching': 'thing:crystal'},
  ),
  (
    'itemType',
    'group=book',
    {
      'turning a page': 'world_paper thing:page',
      'picking it up': 'body_pickup ui_item_get',
    },
  ),
  (
    'itemType',
    'group=box',
    {
      'opening': 'world_paper thing:wrapper',
      'putting it down': 'step_wood battle_hit_wood',
    },
  ),
  (
    'itemType',
    'group=spikeball',
    {
      'throwing': 'battle_throw battle_swing_light',
      'hitting': 'battle_hit_blunt battle_pierce',
    },
  ),
  ('itemType', 'spikeball:toy spikeball:sensory', {'bouncing': 'thing:bounce'}),
  (
    'itemType',
    'spikeball:bomb spikeball:grenade spikeball:mine',
    {
      'going off':
          'battle_explosion battle_explosion_small battle_explosion_big',
    },
  ),
  (
    'itemType',
    'group=orb -orb:marble -orb:shooter -orb:bouncy',
    {
      'waking it': 'thing:orb_glow',
      'picking it up': 'ui_item_rare ui_item_get',
    },
  ),
  (
    'itemType',
    'orb:marble orb:shooter orb:bead',
    {'dropping it': 'thing:marble'},
  ),
  ('itemType', 'orb:bouncy', {'bouncing': 'thing:bounce'}),
  (
    'itemType',
    'group=mushroom',
    {
      'picking it': 'thing:mushroom ui_item_get',
      'eating': 'thing:bite voice:munch',
    },
  ),
  (
    'itemType',
    'desk:rayGun',
    {
      'firing': 'battle_gun_energy magic_energy_blast',
      'empty': 'battle_gun_empty battle_reload',
    },
  ),
  (
    'itemType',
    'group=chest',
    {
      'opening': 'world_chest_open',
      'closing': 'world_chest_close thing:lid',
      'locked': 'world_chest_locked thing:locked',
      'breaking': _smash,
    },
  ),

  // ------------------------------------------------------ room objects
  ('roomObject', 'has=seat', {'sitting down': 'body_sit body_cloth_big'}),
  (
    'roomObject',
    'states=closed',
    {
      'opening': 'world_cupboard world_drawer_open',
      'closing': 'world_drawer_close world_cupboard',
      'locked': 'world_chest_locked world_door_locked',
    },
  ),
  (
    'roomObject',
    'crate skBox',
    {'opening': 'world_chest_open', 'breaking': _smash},
  ),
  ('roomObject', 'grLockers apFiler', {'opening': 'world_locker'}),
  (
    'roomObject',
    'gtChest gtTopBox gtToolBox gtSocketCase',
    {'opening': 'world_locker', 'rummaging': 'thing:ratchet body_gear_rattle'},
  ),
  (
    'roomObject',
    'group=Lights sfLampTall sfLampPost sfLampHook inYardLight arTower inWallLamp wnStringLights rdTunnelBore grLights',
    {
      'switching': 'world_switch ui_toggle_on ui_toggle_off',
      'near it': 'place_neon_loop place_room_tone_loop',
      'breaking': 'world_glass_break car_glass',
    },
  ),
  (
    'roomObject',
    'tv skCrt ctTv',
    {
      'switching on': 'world_tv_on ui_toggle_on',
      'switching off': 'world_tv_off ui_toggle_off',
      'static': 'world_tv_static_loop thing:radio_tune',
    },
  ),
  (
    'roomObject',
    'sgMonitor vtScope vtMeter vtScopeBench',
    {'switching on': 'world_tv_on thing:meter'},
  ),
  (
    'roomObject',
    'has=readable books skBookcase twMagRack fdMenu',
    {'reading': 'world_paper thing:page'},
  ),
  (
    'roomObject',
    'has=water',
    {
      'near it': 'place_river_loop thing:fountain_loop',
      'something falling in': 'body_splash step_water',
    },
  ),
  (
    'roomObject',
    'pdFountain pdLighthouse',
    {'while it plays': 'thing:fountain_loop'},
  ),
  (
    'roomObject',
    'sound=arcade',
    {
      'near it': 'world_arcade_blips place_crowd_loop',
      'a coin put in': 'world_arcade_coin ui_coin',
      'playing': 'world_button_press world_arcade_blips',
    },
  ),
  (
    'roomObject',
    'acClaw* twClaw',
    {
      'the claw moving': 'world_claw thing:small_motor',
      'a prize dropping': 'thing:capsule ui_item_rare',
    },
  ),
  (
    'roomObject',
    'acGun*',
    {'shooting': 'battle_gun_pistol battle_gun_energy battle_gun_auto'},
  ),
  (
    'roomObject',
    'acDriver* acBike* acTwinRacerBlank acBucketDriverBlank acUprightDriverBlank acCarBack* acOffroadBlank acCockpitSimBlank acSimBlank',
    {
      'driving': 'car_rev_triple car_rev_four_turbo car_tyre_chirp',
      'the start': 'car_race_beep car_race_go',
    },
  ),
  (
    'roomObject',
    'twAirHockey',
    {'hitting the puck': 'thing:puck', 'while it runs': 'thing:fan_loop'},
  ),
  (
    'roomObject',
    'twCapsule',
    {
      'turning the crank': 'thing:capsule',
      'a coin put in': 'world_arcade_coin ui_coin',
    },
  ),
  (
    'roomObject',
    'twChanger acBillChanger acAtm acTrayBin',
    {
      'coins coming out': 'ui_tally world_arcade_coin thing:capsule',
      'pressing a button': 'world_button_press ui_confirm',
    },
  ),
  (
    'roomObject',
    'twCheckout ofReception ofReceptionCorner',
    {
      'paying': 'ui_buy ui_sell',
      'calling someone': 'board_bike_bell thing:shrine_bell',
    },
  ),
  (
    'roomObject',
    'grVending twCooler ktFridge',
    {'near it': 'world_fridge place_machine_room_loop place_neon_loop'},
  ),
  ('roomObject', 'grVending', {'buying': 'world_vending world_arcade_coin'}),
  (
    'roomObject',
    'twCooler ktFridge',
    {'opening': 'world_fridge world_cupboard'},
  ),
  (
    'roomObject',
    'ride=bumper',
    {'while it drives': 'thing:bumper_loop', 'a knock': 'thing:bumper_hit'},
  ),
  ('roomObject', 'rdRinkWall rdRinkCorner', {'a knock': 'thing:bumper_hit'}),
  (
    'roomObject',
    'ride=track ride=piece',
    {'while it runs': 'thing:track_loop'},
  ),
  (
    'roomObject',
    'ride=spin ride=kiddie',
    {
      'while it runs': 'thing:ride_loop',
      'starting': 'world_arcade_coin world_lift_start',
      'stopping': 'world_lift_stop thing:shrine_bell',
    },
  ),
  (
    'roomObject',
    'trigger=switch',
    {'switching': 'world_switch ui_toggle_on ui_toggle_off'},
  ),
  (
    'roomObject',
    'trigger=button',
    {'pressing': 'world_button_press world_button_floor'},
  ),
  ('roomObject', 'trigger=lever', {'pulling': 'world_lever thing:ratchet'}),
  (
    'roomObject',
    'trigger=key',
    {
      'picking it up': 'ui_item_get world_keys',
      'using it': 'world_door_unlock thing:unlock',
    },
  ),
  // Music players and media: their own noises; the music is the game's.
  (
    'roomObject',
    'sound=boombox sound=hifi ctSpeakers skConsole ctWalkman vtReelDeck',
    {
      'switching on': 'world_hifi_on world_button_press',
      'putting something in': 'world_tape world_cd',
    },
  ),
  (
    'roomObject',
    'sound=cdplayer',
    {
      'putting a disc in': 'world_cd world_tape',
      'pressing a button': 'world_button_press ui_confirm',
    },
  ),
  (
    'roomObject',
    'sound=remote skGamepad ctMouse ctPad ctPadSticks',
    {'pressing a button': 'world_button_press thing:keyboard'},
  ),
  (
    'roomObject',
    'sound=tape tpCassette* tpVhs* sgDataTape sgMicroCassettes sgTapeBox sgTapeReel',
    {'handling it': 'world_tape body_pickup'},
  ),
  (
    'roomObject',
    'tpCd* tpJewelCase tpSlimCase sgMiniDisc sgCd* agCdTower agCdDrawers',
    {'handling it': 'world_cd body_pickup'},
  ),
  (
    'roomObject',
    'sgFloppy* sgDrive525 sgHardDrive sgDiskCard sgDataRecorder',
    {
      'reading it': 'thing:floppy',
      'putting it in': 'world_tape world_button_press',
    },
  ),
  (
    'roomObject',
    'sgCartDrive sgGameCard sgBigCart',
    {
      'putting it in': 'world_tape world_button_press',
      'starting': 'thing:computer_start',
    },
  ),
  (
    'roomObject',
    'sgComputer ctAllInOne apComputer ctWordPro ofCubicle ofCubicleCorner',
    {'switching on': 'thing:computer_start', 'typing': 'thing:keyboard'},
  ),
  ('roomObject', 'apKeyBoard', {'keys taken off it': 'world_keys body_pickup'}),
  (
    'roomObject',
    'vrTurntable vrAcrylicDeck vrRecord vrSingle',
    {'the needle going down': 'thing:needle_drop'},
  ),
  (
    'roomObject',
    'vrRecordSleeve vrInner* vrRecordBin vrRecordStand',
    {'handling it': 'world_paper body_cloth'},
  ),
  (
    'roomObject',
    'ctCordless ctSlimPhone',
    {
      'ringing': 'thing:phone_ring',
      'pressing a button': 'world_button_press ui_confirm',
    },
  ),
  ('roomObject', 'ctPager', {'going off': 'thing:pager'}),
  (
    'roomObject',
    'ctDisposable ctCompact',
    {'taking a picture': 'thing:camera'},
  ),
  (
    'roomObject',
    'vtClockRadio vtValveRadio vtTransistor',
    {
      'tuning': 'thing:radio_tune',
      'switching on': 'world_hifi_on world_button_press',
    },
  ),
  (
    'roomObject',
    'vtScope vtScopeBench vtMeter vtValveTray',
    {'measuring': 'thing:meter'},
  ),
  ('roomObject', 'hmWallClock', {'ticking': 'thing:clock_tick_loop'}),
  (
    'roomObject',
    'hmCurtainsShut hmCurtainsOpen',
    {'drawing them': 'thing:curtain'},
  ),
  ('roomObject', 'hmFanPedestal hmFanBox', {'while it runs': 'thing:fan_loop'}),
  (
    'roomObject',
    'inDuct hmRadiator',
    {'near it': 'thing:fan_loop place_room_tone_loop'},
  ),
  // Kitchen, bathroom, laundry, office.
  (
    'roomObject',
    'ktRange fdPan apKitchenette apKitchenetteWood',
    {'cooking': 'thing:frying'},
  ),
  ('roomObject', 'ktKettle ktRange', {'boiling': 'thing:kettle'}),
  (
    'roomObject',
    'ktSink apBasin hmBathtub apKitchenette apKitchenetteWood',
    {'the tap running': 'thing:tap_loop'},
  ),
  (
    'roomObject',
    'hmMicrowave',
    {
      'finishing': 'thing:microwave',
      'the door': 'world_cupboard world_button_press',
    },
  ),
  (
    'roomObject',
    'hmToaster',
    {
      'pushing the toast down': 'world_lever world_button_press',
      'the toast popping up': 'world_switch thing:ratchet',
    },
  ),
  ('roomObject', 'apShower', {'while it runs': 'thing:shower_loop'}),
  ('roomObject', 'apToilet', {'flushing': 'thing:toilet'}),
  ('roomObject', 'apWasher apDryer', {'while it runs': 'thing:washer_loop'}),
  (
    'roomObject',
    'ofWaterCooler',
    {'filling a cup': 'thing:water_cooler thing:pour'},
  ),
  ('roomObject', 'ofCopier', {'copying': 'thing:copier'}),
  (
    'roomObject',
    'ofWhiteboard ofWhiteboardStand',
    {'writing on it': 'thing:brush_stroke ui_text_type'},
  ),
  (
    'roomObject',
    'apMailboxes sfPostBox',
    {
      'the flap': 'world_locker world_cupboard',
      'a letter': 'world_paper thing:page',
    },
  ),
  // Small things picked up, eaten, drunk, opened.
  (
    'roomObject',
    'mug sdGlass sdBottle sdBottle2L fdDrink fdMiso',
    {'drinking': _drink, 'breaking': 'world_glass_break world_pot_break'},
  ),
  (
    'roomObject',
    'sdCan* sdSixPack sdCase',
    {'opening': 'thing:can_open', 'picking it up': 'body_pickup ui_item_get'},
  ),
  (
    'roomObject',
    'ck* bk* fd* ch* cn* -bkPriceTag -bkRack -fdMenu -fdDrink -fdPan -fdMixBowl -chair',
    {
      'eating': 'thing:bite voice:munch',
      'picking it up': 'body_pickup ui_item_get',
    },
  ),
  (
    'roomObject',
    'cnBar cnBoxBar cnOpenBar cnTin tbSoftPack tbFlipTop tbCarton tbCase tbTube tbCigarBox tbGiftBox vpPouch vpTallBox vpWindowBox vpTube',
    {'opening': 'thing:wrapper'},
  ),
  (
    'roomObject',
    'tbCigLit tbCigarLit tbCig tbCigar tbCigarHalf',
    {
      'lighting it': 'thing:lighter',
      'breathing out': 'magic_smoke_puff voice:sigh',
    },
  ),
  (
    'roomObject',
    'tbCigButt at*',
    {'putting one out': 'step_scuff magic_smoke_puff'},
  ),
  ('roomObject', 'lt*', {'lighting it': 'thing:lighter'}),
  (
    'roomObject',
    'mnBill mnFan mnLoose mnBundle mnBrick mnPile',
    {'taking it': 'world_paper ui_buy ui_sell'},
  ),
  ('roomObject', 'mnCoins mnTower', {'taking it': 'ui_coin ui_tally'}),
  (
    'roomObject',
    'hh*',
    {
      'pressing a button': 'world_button_press ui_move_chip ui_confirm_chip',
      'playing': 'world_arcade_blips ui_coin_chip ui_level_up_chip ui_item_get_chip ui_error_chip',
    },
  ),
  (
    'roomObject',
    'grSprayKit grMural skGraffiti',
    {'spraying': 'magic_smoke_jet car_boost', 'painting': 'thing:brush_stroke'},
  ),
  (
    'roomObject',
    'skDeckRack skDeck_*',
    {'taking it down': 'board_pick_up board_set_down'},
  ),
  (
    'roomObject',
    'skTee skSocks skHoodie bcTowel bcBlanket',
    {'picking it up': 'body_cloth body_cloth_big'},
  ),
  ('roomObject', 'skBeanbag*', {'sitting down': 'thing:leaves'}),
  // Shops, street, yard.
  ('roomObject', 'twShutter', {'moving': 'world_shutter thing:crane_loop'}),
  ('roomObject', 'sfBin* twMallBin', {'the lid': 'thing:bin_lid'}),
  ('roomObject', 'sfMeter', {'a coin put in': 'world_arcade_coin ui_coin'}),
  (
    'roomObject',
    'sfTrafficLight',
    {'crossing': 'car_reverse_beep_loop ui_count_beep'},
  ),
  (
    'roomObject',
    'sfHydrant',
    {
      'broken open': 'thing:fountain_loop thing:spray_loop',
      'hit': 'thing:clang',
    },
  ),
  (
    'roomObject',
    'sfUtilityPole inCabinet',
    {
      'near it': 'place_neon_loop thing:arc_loop',
      'hit': 'battle_hit_wood battle_hit_metal',
    },
  ),
  (
    'roomObject',
    'sfCone sfBarricade cbBarrierLamp',
    {'knocked over': 'thing:cone'},
  ),
  ('roomObject', 'tkTyreWall arTyre arTyres', {'hit': 'thing:tyre_thud'}),
  (
    'roomObject',
    'tkJersey arBlocks sfBollardStone inBarrier inWall cbBarrier',
    {'hit': 'battle_hit_stone car_crash'},
  ),
  (
    'roomObject',
    'tkBarrel',
    {
      'going off': 'battle_explosion battle_explosion_big',
      'hit': 'thing:clang thing:bin_lid',
    },
  ),
  (
    'roomObject',
    'tkChevronR tkChevronL tkMarkerPost sfBollard sfSignBlade sfSignPost sfSignRoad rsNa* rsEu* rsJp* sfMeter fcMetal* fcChain* fcGate* dgGirder dgPanel dgPipes inPipeRun inPipeBridge inTank inContainer inDock rpSteel arTower arArch',
    {'hit': 'thing:clang car_crash battle_hit_metal'},
  ),
  (
    'roomObject',
    'inContainer',
    {'the doors': 'world_door_metal_open world_door_metal_close'},
  ),
  (
    'roomObject',
    'fcMetalGate fcChainGate fcGateLeaf fcChainLeaf',
    {'opening': 'world_gate world_door_metal_open'},
  ),
  (
    'roomObject',
    'tkCrate fcPicket* fcFarm* cbHoarding* cbCrate* cbBarrierBoard cbBarrierLeg rpPlank* rpTrestle* frRopeFence dgPallet wnSled bcVolleyNet',
    {'breaking': _smash},
  ),
  (
    'roomObject',
    'rpPlank rpSteel rpDirt rpRoadEnd arRamp',
    {
      'landing on it': 'car_land board_land',
      'going over it': 'board_roll_wood_loop car_rumble_strip_loop',
    },
  ),
  // Garage.
  (
    'roomObject',
    'gtHammer grWorkbench gtBench gtPegboard',
    {'hammering': 'thing:hammer'},
  ),
  (
    'roomObject',
    'gtWrench gtRatchet gtSocketCase gtScrewdriver gtPliers',
    {'using it': 'thing:ratchet'},
  ),
  (
    'roomObject',
    'gtFloorJack gtJackStand gtChock',
    {'using it': 'thing:ratchet thing:clang'},
  ),
  ('roomObject', 'gtCreeper', {'rolling': 'board_roll_rough_loop board_push'}),
  ('roomObject', 'gtLift gtHoist', {'moving': 'thing:crane_loop thing:press'}),
  ('roomObject', 'gtCompressor', {'while it runs': 'thing:compressor_loop'}),
  (
    'roomObject',
    'gtTyreChanger',
    {'using it': 'thing:impact_wrench thing:tyre_thud'},
  ),
  ('roomObject', 'gtOilDrain', {'draining': 'thing:pour'}),
  // Nature, beach, winter.
  (
    'roomObject',
    'group=Trees group=Bushes group=Grass ntfCedar* ntfTreeThin ntfVerge group=Plants ktPlanter twPlanter',
    {
      'brushing past': 'thing:leaves step_grass',
      'in the wind': 'place_wind_loop place_forest_loop',
    },
  ),
  (
    'roomObject',
    'group=Trees ntfCedar* ntfTreeThin ntfLog ntfStump',
    {'hit': 'battle_hit_wood thing:wood_smash'},
  ),
  ('roomObject', 'group=Flowers', {'picking one': 'thing:leaves ui_item_get'}),
  (
    'roomObject',
    'group=Rocks ntfRockFace* dgStalagmites dgPillar* dgFallenBlocks dgRubble dgRuinWall',
    {'hit': 'battle_hit_stone world_wall_break'},
  ),
  (
    'roomObject',
    'frShrine',
    {'the bell': 'thing:shrine_bell', 'clapping': 'body_clap body_snap'},
  ),
  (
    'roomObject',
    'rdTunnelMouth rdTunnelBore',
    {'inside': 'place_cave_loop car_pass_by'},
  ),
  ('roomObject', 'bcUmbrella*', {'opening': 'body_cloth_big thing:fabric_top'}),
  (
    'roomObject',
    'bcSurfLong bcSurfShort bcLifeRing* bcRowboat bcJetty*',
    {'in the water': 'body_splash place_waves_loop'},
  ),
  (
    'roomObject',
    'bcSandcastle bcSandFort',
    {'flattened': 'step_sand step_sand_run'},
  ),
  (
    'roomObject',
    'bcShells bcStarfish bcCoconuts',
    {'picking it up': 'body_pickup ui_item_get'},
  ),
  ('roomObject', 'bcCoconuts', {'falling': 'battle_hit_wood thing:cone'}),
  ('roomObject', 'wnSnow* wnDrift*', {'hit': 'board_snow_land step_snow'}),
  (
    'roomObject',
    'wnFirewood wnLogPile',
    {
      'burning': 'place_fire_loop place_torch_loop',
      'picking one up': 'battle_hit_wood body_pickup',
    },
  ),
  (
    'roomObject',
    'wnSled wnSkiRack',
    {'on the snow': 'board_snow_loop board_snow_turn'},
  ),
  (
    'roomObject',
    'wnStovePipe inChimney',
    {'near it': 'place_fire_loop place_wind_high_loop'},
  ),
  // Dungeons and industry.
  (
    'roomObject',
    'dgCrystals',
    {'touching': 'thing:crystal', 'near it': 'thing:orb_glow'},
  ),
  (
    'roomObject',
    'dgValve dgPipes inPipeRun',
    {'turning it': 'thing:valve', 'leaking': 'thing:steam_loop'},
  ),
  ('roomObject', 'dgGrate', {'moving it': 'world_gate thing:clang'}),
  (
    'roomObject',
    'dgSewage dgChannel',
    {
      'near it': 'place_sewer_loop place_river_loop',
      'something falling in': 'body_splash step_water',
    },
  ),
  ('roomObject', 'dgPress', {'pressing': 'thing:press'}),
  ('roomObject', 'dgConveyor', {'while it runs': 'thing:conveyor_loop'}),
  ('roomObject', 'inCrane', {'moving': 'thing:crane_loop'}),
  (
    'roomObject',
    'skCratePink skCrateLime skCratePurple',
    {'knocked over': 'thing:cone world_crate_break'},
  ),
  (
    'roomObject',
    'hmMirrorRound hmMirrorTall hmCoffeeGlass ktJarShelves',
    {'breaking': 'world_glass_break car_glass'},
  ),
  ('roomObject', 'acStanchions pdRail pdRailPost', {'hit': 'thing:clang'}),
  (
    'roomObject',
    'dc_crack',
    {'appearing': 'world_wall_break world_glass_break'},
  ),
  (
    'roomObject',
    'dc_splat dc_spill dc_teal_drip dc_pink_drip',
    {'appearing': 'thing:brush_flick'},
  ),
  (
    'roomObject',
    'dc_pink_tag dc_cyan_tag',
    {'spraying': 'magic_smoke_jet car_boost'},
  ),
  (
    'roomObject',
    'skSticker_* dc_stickers dc_stickers_alt skPoster_*',
    {'putting it up': 'world_paper thing:wrapper'},
  ),

  // -------------------------------------------------- doors and windows
  (
    'opening',
    'door entry plank round arch',
    {
      'opening': 'world_door_open',
      'closing': 'world_door_close thing:shut',
      'locked': 'world_door_locked thing:locked',
      'unlocking': 'world_door_unlock thing:unlock',
      'knocking': 'world_knock thing:knock',
    },
  ),
  (
    'opening',
    'steel porthole factory',
    {
      'opening': 'world_door_metal_open thing:valve',
      'closing': 'world_door_metal_close thing:clang',
      'locked': 'world_door_locked thing:locked',
      'unlocking': 'world_door_unlock thing:unlock',
      'knocking': 'world_knock thing:knock',
    },
  ),
  ('opening', 'shutter', {'moving': 'world_shutter thing:crane_loop'}),
  ('opening', 'slatted', {'opening': 'thing:curtain world_door_open'}),
  (
    'opening',
    'window slider',
    {'opening': 'thing:window_open', 'closing': 'thing:window_close'},
  ),
  (
    'opening',
    'window slider taped round glassBlock',
    {
      'breaking': 'world_glass_break car_glass',
      'rain on it': 'place_rain_window_loop place_rain_light_loop',
    },
  ),

  // ------------------------------------------------------------ ground
  // Each surface's own steps, and the footstep designs, which suit any.
  ('ground', '*', {'walking': 'step:footstep'}),
  ('ground', '* -snowIce -snowIcyBrick', {'running': 'step:footstep'}),
  (
    'ground',
    'oak walnut skaterOak phBoardFloor',
    {
      'walking': 'step_wood',
      'running': 'step_wood_run',
      'a board on it': 'board_roll_wood_loop board_roll_loop',
    },
  ),
  (
    'ground',
    'blueCarpet greyCarpet pkCarpet phCarpetTiles',
    {
      'walking': 'step_carpet',
      'running': 'step_carpet_run',
      'a board on it': 'board_roll_soft_loop board_roll_rough_loop',
    },
  ),
  (
    'ground',
    'pkRubber phRubberFloor phFoamMats',
    {
      'walking': 'step_carpet step_scuff',
      'running': 'step_carpet_run',
      'a board on it': 'board_roll_soft_loop board_roll_rough_loop',
    },
  ),
  (
    'ground',
    'checker terracotta marble pkBathroom pkKitchen pkLinoleum phEnamelTiles',
    {
      'walking': 'step_tiles',
      'running': 'step_tiles_run',
      'a board on it': 'board_roll_loop board_roll_pavement_loop',
    },
  ),
  (
    'ground',
    'concrete pkConcrete paving asphalt phSlabs phAsphalt phAsphaltGrey phPavement phConcrete phKerb phPoolAqua phPoolCream phPoolCoral dgFactoryConcrete dgFactoryCracked dgRuinFlags dgSewerGrime',
    {
      'walking': 'step_concrete',
      'running': 'step_concrete_run',
      'a board on it':
          'board_roll_loop board_roll_rough_loop board_roll_pavement_loop',
      'tyres on it': 'car_road_loop car_tyre_squeal_loop car_tyre_chirp',
    },
  ),
  ('ground', 'dgSewerGrime', {'walking': 'step_mud step_water'}),
  (
    'ground',
    'grass phMeadow phGrass dgRuinMoss',
    {
      'walking': 'step_grass',
      'running': 'step_grass_run',
      'tyres on it': 'car_skid_dirt_loop car_skid_gravel_loop',
    },
  ),
  (
    'ground',
    'phDirt phEarth phMud phLitter dgCaveDirt',
    {
      'walking': 'step_mud step_grass step_gravel',
      'running': 'step_mud_run step_grass_run step_gravel_run',
      'tyres on it': 'car_skid_dirt_loop car_skid_gravel_loop',
    },
  ),
  ('ground', 'phLitter', {'walking': 'thing:leaves'}),
  (
    'ground',
    'phGravel phStones phPebbles dgCaveScree',
    {
      'walking': 'step_gravel',
      'running': 'step_gravel_run',
      'tyres on it': 'car_skid_gravel_loop car_skid_dirt_loop',
    },
  ),
  (
    'ground',
    'phSand phSandWhite phSandCoral phSandRipple',
    {
      'walking': 'step_sand',
      'running': 'step_sand_run',
      'tyres on it': 'car_skid_dirt_loop car_skid_gravel_loop',
    },
  ),
  (
    'ground',
    'phSandWet',
    {
      'walking': 'step_sand step_mud',
      'running': 'step_sand_run step_mud_run',
      'tyres on it': 'car_skid_dirt_loop car_skid_gravel_loop',
    },
  ),
  (
    'ground',
    'dgTreadPlate',
    {'walking': 'step_metal', 'running': 'step_metal_run'},
  ),
  (
    'ground',
    'snowFresh snowPacked snowCobbles',
    {
      'walking': 'step_snow',
      'running': 'step_snow_run',
      'sliding on it': 'board_snow_loop board_snow_turn',
    },
  ),
  (
    'ground',
    'snowSlush',
    {
      'walking': 'step:slush step_mud',
      'running': 'step_mud_run step_water_run',
      'tyres on it': 'thing:spray_loop car_splash',
    },
  ),
  (
    'ground',
    'snowIce snowIcyBrick',
    {'walking': 'step:ice', 'sliding on it': 'body_slide board_snow_turn'},
  ),
  (
    'dungeon',
    'cave',
    {
      'all the time': 'place_cave_loop place_dungeon_drips_loop',
      'now and then': 'place_drip creature_bat_flap creature_rat_scurry',
    },
  ),
  (
    'dungeon',
    'ruin',
    {
      'all the time':
          'place_wind_loop place_dungeon_drips_loop place_crickets_loop',
      'now and then': 'place_owl place_wind_gust world_wall_break',
    },
  ),
  (
    'dungeon',
    'sewer',
    {
      'all the time': 'place_sewer_loop place_dungeon_drips_loop',
      'now and then': 'place_drip creature_rat_squeak creature_rat_scurry',
    },
  ),
  (
    'dungeon',
    'factory',
    {
      'all the time': 'place_machine_room_loop thing:conveyor_loop',
      'now and then': 'thing:press thing:clang thing:valve',
    },
  ),

  ('roomObject', 'pdFountain', {'while it plays': 'place_waterfall_loop'}),
  // ------------------------------- rooms, areas, skies and weather
  (
    'room',
    'Living_room Bedroom L-shaped_loft Mezzanine',
    {
      'all the time':
          'place_home_loop place_home_night_loop place_room_tone_loop',
      'now and then': 'thing:clock_tick_loop world_door_close',
    },
  ),
  (
    'room',
    'Skater_bedroom Teen_bedroom,_1999',
    {
      'all the time': 'place_home_loop place_home_night_loop place_computers_loop place_room_tone_loop',
      'now and then': 'thing:page board_set_down',
    },
  ),
  (
    'room',
    'Kitchen',
    {
      'all the time':
          'place_home_loop place_home_night_loop place_room_tone_loop',
      'now and then': 'world_fridge thing:tap_loop thing:kettle',
    },
  ),
  (
    'room',
    'Listening_den',
    {
      'all the time':
          'place_home_night_loop place_room_tone_loop place_home_loop',
      'now and then': 'thing:needle_drop thing:radio_tune',
    },
  ),
  (
    'room',
    'Office_lobby',
    {
      'all the time':
          'place_office_loop place_room_tone_loop place_computers_loop',
      'now and then': 'thing:phone_ring thing:copier world_door_auto',
    },
  ),
  (
    'room',
    '101_Office',
    {
      'all the time':
          'place_office_loop place_computers_loop place_room_tone_loop',
      'now and then': 'thing:phone_ring thing:copier',
    },
  ),
  (
    'room',
    'Garage_hangout Tin_garage_hangout',
    {
      'all the time': 'place_tin_shed_loop place_neon_loop place_wind_loop',
      'now and then': 'thing:ratchet thing:clang',
    },
  ),
  (
    'room',
    'Big_hall',
    {
      'all the time':
          'place_hallway_loop place_crowd_loop place_room_tone_loop',
      'now and then': 'world_door_close step_tiles',
    },
  ),
  (
    'room',
    'Corner_shop_stock_room',
    {
      'all the time': 'place_shop_loop place_room_tone_loop place_neon_loop',
      'now and then': 'thing:wrapper world_locker',
    },
  ),
  (
    'room',
    'Arcade',
    {
      'all the time': 'place_arcade_loop place_crowd_loop place_neon_loop',
      'now and then': 'world_arcade_coin world_vending',
    },
  ),
  (
    'room',
    'Back_yard',
    {
      'all the time': 'place_garden_loop place_birds_loop place_wind_loop place_crickets_loop',
      'now and then': 'place_bird_call creature_dog_bark',
    },
  ),
  (
    'room',
    'RiverFlair_fun_park',
    {
      'all the time': 'place_fairground_loop place_crowd_loop place_city_loop',
      'now and then': 'thing:air_horn thing:capsule',
    },
  ),
  (
    'room',
    'RiverFlair_boat_pond',
    {
      'all the time':
          'place_lapping_loop place_fairground_loop place_garden_loop',
      'now and then': 'body_splash place_bird_call',
    },
  ),
  (
    'room',
    'Meadow_hollow',
    {
      'all the time': 'place_garden_loop place_wind_loop place_birds_loop place_river_loop place_crickets_loop',
      'now and then': 'place_bird_call place_wind_gust',
    },
  ),
  (
    'room',
    'Lakeside_edge_of_town',
    {
      'all the time': 'place_lapping_loop place_city_loop place_city_night_loop place_wind_loop place_frogs_loop',
      'now and then': 'place_bird_call car_pass_by',
    },
  ),
  (
    'room',
    'Banger_ground',
    {
      'all the time': 'place_race_day_loop place_wind_loop place_birds_loop',
      'now and then': 'thing:tyre_thud thing:clang',
    },
  ),
  (
    'room',
    'Drained_pool',
    {
      'all the time':
          'place_wind_loop place_wind_high_loop place_race_day_loop',
      'now and then': 'thing:clang',
    },
  ),
  (
    'room',
    'Track_kit_circuit',
    {
      'all the time': 'place_race_day_loop place_wind_loop place_crowd_loop',
      'now and then': 'car_pass_by thing:air_horn',
    },
  ),
  (
    'room',
    'Road_network Interchange',
    {
      'all the time': 'place_highway_loop place_city_loop place_wind_loop',
      'now and then': 'car_pass_by car_horn',
    },
  ),
  (
    'room',
    'Town_streets',
    {
      'all the time': 'place_city_loop place_city_night_loop place_highway_loop place_crowd_loop',
      'now and then': 'car_pass_by thing:siren_loop creature_dog_bark',
    },
  ),
  (
    'room',
    'Cedar_pass',
    {
      'all the time': 'place_forest_loop place_wind_high_loop place_birds_loop place_river_loop',
      'now and then': 'place_owl place_crow car_pass_by',
    },
  ),
  (
    'room',
    'The_works',
    {
      'all the time':
          'place_yard_loop place_machine_room_loop place_highway_loop',
      'now and then': 'thing:clang thing:crane_loop',
    },
  ),
  (
    'room',
    '108_Laundry',
    {
      'all the time':
          'thing:washer_loop place_room_tone_loop place_hallway_loop',
      'now and then': 'world_door_close thing:tap_loop',
    },
  ),
  (
    'room',
    'Hall,* Stairs,*',
    {
      'all the time': 'place_hallway_loop place_room_tone_loop place_neon_loop',
      'now and then': 'world_door_close world_keys step_concrete',
    },
  ),
  (
    'room',
    'group=apartments -101_Office -108_Laundry -Hall,* -Stairs,*',
    {
      'all the time':
          'place_home_loop place_home_night_loop place_room_tone_loop',
      'now and then': 'world_knock world_door_close',
    },
  ),
  (
    'room',
    '102_Mika_(gamer) 303_Zed_(sci-fi_nerd) 304_Lin_(student)',
    {'all the time': 'place_computers_loop'},
  ),
  ('room', '104_Rosa_(plant_lover)', {'all the time': 'place_garden_loop'}),
  (
    'room',
    '203_Sunny_(arcade_collector)',
    {'all the time': 'place_arcade_loop'},
  ),
  (
    'room',
    '205_Kai_(night_owl_DJ) 107_Lou_(musician)',
    {'now and then': 'thing:needle_drop'},
  ),
  (
    'room',
    '207_Gus_(tinkerer)',
    {'now and then': 'thing:ratchet thing:hammer'},
  ),
  (
    'room',
    '305_Bea_(water_lover)',
    {'all the time': 'place_bubbles_loop place_lapping_loop'},
  ),
  ('room', '302_Marco_(chef)', {'now and then': 'thing:frying'}),
  (
    'room',
    '208_Pip_(cat_person)',
    {'now and then': 'creature_cat_meow creature_cat_purr_loop'},
  ),
  (
    'room',
    'Living_room Office_lobby Bedroom Skater_bedroom Kitchen L-shaped_loft Big_hall Mezzanine Teen_bedroom,_1999 Listening_den Corner_shop_stock_room Arcade group=apartments',
    {'when it rains': 'place_rain_window_loop place_rain_roof_loop'},
  ),
  (
    'room',
    'Garage_hangout Tin_garage_hangout',
    {'when it rains': 'place_rain_roof_loop place_rain_window_loop'},
  ),
  (
    'room',
    'has=outdoor RiverFlair*',
    {
      'when it rains': 'place_rain_loop place_rain_light_loop place_rain_heavy_loop place_rain_leaves_loop place_storm_loop',
    },
  ),
  (
    'backdrop',
    'hills',
    {'all the time': 'place_wind_loop place_garden_loop place_birds_loop'},
  ),
  (
    'backdrop',
    'woodedHills',
    {'all the time': 'place_forest_loop place_wind_loop place_birds_loop'},
  ),
  (
    'backdrop',
    'mountains',
    {'all the time': 'place_wind_high_loop place_forest_loop place_wind_loop'},
  ),
  (
    'backdrop',
    'skyline',
    {
      'all the time':
          'place_city_loop place_city_night_loop place_highway_loop',
    },
  ),
  (
    'backdrop',
    'harbour',
    {'all the time': 'place_harbour_loop place_lapping_loop place_waves_loop'},
  ),
  (
    'battleBackdrop',
    'hills',
    {
      'all the time':
          'place_wind_loop place_garden_loop place_wind_strong_loop',
    },
  ),
  (
    'battleBackdrop',
    'treeline hillsAndTrees',
    {'all the time': 'place_forest_loop place_wind_loop place_crickets_loop'},
  ),
  (
    'timeOfDay',
    'dawn',
    {
      'all the time': 'place_birds_loop place_mist_loop',
      'now and then': 'place_bird_call place_crow',
    },
  ),
  (
    'timeOfDay',
    'day',
    {
      'all the time': 'place_garden_loop place_birds_loop place_city_loop place_cicadas_loop',
      'now and then': 'place_bird_call car_pass_by',
    },
  ),
  (
    'timeOfDay',
    'dusk',
    {
      'all the time': 'place_cicadas_loop place_crickets_loop place_wind_loop',
      'now and then': 'place_crow place_owl',
    },
  ),
  (
    'timeOfDay',
    'night',
    {
      'all the time':
          'place_crickets_loop place_city_night_loop place_frogs_loop',
      'now and then': 'place_owl place_wolf_howl',
    },
  ),
  (
    'look',
    'clearDay goldenHour',
    {
      'all the time':
          'place_garden_loop place_birds_loop place_wind_loop place_city_loop',
    },
  ),
  (
    'look',
    'harshNoon',
    {'all the time': 'place_cicadas_loop place_wind_desert_loop'},
  ),
  (
    'look',
    'overcast',
    {'all the time': 'place_wind_loop place_city_loop place_harbour_loop'},
  ),
  (
    'look',
    'sunsetBacklight',
    {'all the time': 'place_cicadas_loop place_waves_loop place_wind_loop'},
  ),
  (
    'look',
    'blueHour',
    {
      'all the time':
          'place_city_night_loop place_crickets_loop place_wind_high_loop',
    },
  ),
  (
    'look',
    'moonlight',
    {
      'all the time':
          'place_crickets_loop place_frogs_loop place_home_night_loop',
      'now and then': 'place_owl place_wolf_howl',
    },
  ),
  (
    'look',
    'neonNight',
    {
      'all the time':
          'place_city_night_loop place_neon_loop place_highway_loop',
    },
  ),
  (
    'look',
    'bloodMoon',
    {
      'all the time': 'place_wind_strong_loop place_ruins_loop place_cave_loop',
      'now and then': 'place_wolf_howl place_crow',
    },
  ),
  (
    'look',
    'spookyGreen',
    {
      'all the time':
          'place_mist_loop place_ruins_loop place_dungeon_drips_loop',
      'now and then': 'place_owl place_wolf_howl',
    },
  ),
  ('look', 'campfire', {'all the time': 'place_fire_loop place_crickets_loop'}),
  (
    'look',
    'torchlight',
    {
      'all the time': 'place_torch_loop place_cave_loop place_dungeon_drips_loop place_ruins_loop',
    },
  ),
  (
    'look',
    'forgeGlow',
    {'all the time': 'place_lava_loop place_machine_room_loop place_fire_loop'},
  ),
  (
    'look',
    'underwater',
    {'all the time': 'place_underwater_loop place_bubbles_loop'},
  ),
  (
    'look',
    'cosyLamp',
    {
      'all the time': 'place_home_loop place_home_night_loop place_room_tone_loop place_fire_loop',
      'when it rains': 'place_rain_window_loop place_rain_roof_loop',
    },
  ),
  (
    'look',
    'fluorescent',
    {
      'all the time': 'place_office_loop place_shop_loop place_hallway_loop place_room_tone_loop',
    },
  ),
  (
    'look',
    'brokenTube',
    {'all the time': 'place_neon_loop place_tin_shed_loop place_hallway_loop'},
  ),
  (
    'look',
    'tvRoom',
    {
      'all the time':
          'place_room_tone_loop place_home_night_loop place_computers_loop',
    },
  ),
  (
    'look',
    'arcadeGlow',
    {'all the time': 'place_arcade_loop place_crowd_loop'},
  ),
  (
    'look',
    'sciFiBlue',
    {
      'all the time': 'place_control_room_loop place_computers_loop place_machine_room_loop',
    },
  ),
  (
    'look',
    'redAlert',
    {
      'all the time':
          'place_control_room_loop place_machine_room_loop thing:siren_loop',
    },
  ),
  (
    'look',
    'policeLights',
    {
      'all the time': 'place_city_night_loop place_highway_loop',
      'now and then': 'thing:siren_loop',
    },
  ),
  (
    'look',
    'clubLights stageSpotlight',
    {'all the time': 'place_crowd_loop place_neon_loop place_hallway_loop'},
  ),
  (
    'weather',
    'rain',
    {
      'all the time': 'place_rain_light_loop place_rain_loop place_rain_heavy_loop place_rain_leaves_loop place_storm_loop',
      'under a roof': 'place_rain_roof_loop place_rain_window_loop',
      'now and then': 'place_thunder_far place_thunder_near',
    },
  ),
  (
    'weather',
    'fog',
    {
      'all the time': 'place_mist_loop place_harbour_loop',
      'now and then': 'place_drip place_crow',
    },
  ),
  (
    'weather',
    'mist',
    {
      'all the time': 'place_mist_loop place_birds_loop place_forest_loop',
      'now and then': 'place_drip place_bird_call',
    },
  ),
  (
    'weather',
    'snow',
    {
      'all the time':
          'place_snow_loop place_blizzard_loop place_wind_high_loop',
      'now and then': 'place_wind_gust place_crow',
    },
  ),
  (
    'weather',
    'dust',
    {
      'all the time': 'place_wind_desert_loop place_sandstorm_loop',
      'now and then': 'place_wind_gust place_crow',
    },
  ),
  (
    'weather',
    'bubbles',
    {'all the time': 'place_bubbles_loop place_underwater_loop'},
  ),
  (
    'look',
    'rain',
    {
      'all the time': 'place_rain_light_loop place_rain_loop place_rain_heavy_loop place_rain_leaves_loop place_storm_loop',
      'under a roof': 'place_rain_roof_loop place_rain_window_loop',
      'now and then': 'place_thunder_far place_thunder_near',
    },
  ),
  (
    'look',
    'storm',
    {
      'all the time':
          'place_storm_loop place_rain_heavy_loop place_wind_strong_loop',
      'under a roof': 'place_rain_roof_loop place_rain_window_loop',
      'now and then': 'place_thunder_near place_thunder_far',
    },
  ),
  (
    'look',
    'fog',
    {
      'all the time': 'place_mist_loop place_harbour_loop',
      'now and then': 'place_drip place_crow',
    },
  ),
  (
    'look',
    'dawnMist',
    {
      'all the time': 'place_mist_loop place_birds_loop place_forest_loop',
      'now and then': 'place_drip place_bird_call',
    },
  ),
  (
    'look',
    'snowDay',
    {
      'all the time':
          'place_snow_loop place_blizzard_loop place_wind_high_loop',
      'now and then': 'place_wind_gust place_crow',
    },
  ),
  (
    'look',
    'desertHeat',
    {
      'all the time': 'place_wind_desert_loop place_sandstorm_loop',
      'now and then': 'place_wind_gust place_crow',
    },
  ),
  ('dungeon', 'ruin', {'all the time': 'place_ruins_loop'}),

  // ------------------------------------------------------ rides, cars
  (
    'ride',
    'skateboard',
    {
      'rolling': 'board_roll_loop board_roll_rough_loop board_roll_pavement_loop board_roll_wood_loop board_roll_soft_loop',
      'pushing': 'board_push step_scuff',
      'a trick': 'board_ollie board_flip',
      'landing': 'board_land board_bail',
      'grinding': 'board_grind_on board_grind_loop board_slide_loop',
      'stopping': 'board_powerslide step_scuff',
      'handling it': 'board_pick_up board_set_down',
    },
  ),
  (
    'carBody',
    '*',
    {
      'the doors': 'car_door_open car_door_close',
      'locking': 'car_lock car_indicator_loop',
      'bonnet and boot': 'car_lid_open car_lid_close',
      'horn': 'car_horn car_horn_small car_horn_truck',
      'handbrake': 'car_handbrake thing:ratchet',
      'windows': 'thing:small_motor',
      'driving': 'car_road_loop car_rumble_strip_loop',
      'sliding': 'car_tyre_squeal_loop car_tyre_chirp car_skid_gravel_loop car_skid_dirt_loop',
      'braking': 'car_brake_squeal car_tyre_chirp',
      'a knock': 'car_bump car_crash',
      'a crash': 'car_crash_big car_crash car_glass',
      'landing': 'car_land car_bump',
      'through water': 'car_splash thing:spray_loop',
      'passing by': 'car_pass_by place_wind_gust',
    },
  ),
  (
    'carBody',
    'keiTruck keiVan microVan',
    {'reversing': 'car_reverse_beep_loop thing:pager'},
  ),
  (
    'carPart',
    'engine:stockThree engine:turboThree engine:fourSwap',
    {
      'starting': 'car_engine_start car_engine_stop',
      'changing gear': 'car_gear_shift car_gear_grind',
    },
  ),
  (
    'carPart',
    'engine:stockThree',
    {
      'running, by revs': _engineLoops,
      'revving': 'car_rev_triple car_backfire',
    },
  ),
  (
    'carPart',
    'engine:turboThree',
    {
      'running, by revs': 'car_engine_triple_turbo_900_loop car_engine_triple_turbo_2500_loop car_engine_triple_turbo_4500_loop car_engine_triple_turbo_6500_loop',
      'revving': 'car_rev_triple_turbo car_turbo_spool car_blow_off',
    },
  ),
  (
    'carPart',
    'engine:fourSwap',
    {
      'running, by revs': 'car_engine_four_turbo_850_loop car_engine_four_turbo_2500_loop car_engine_four_turbo_4500_loop car_engine_four_turbo_7000_loop',
      'revving': 'car_rev_four_turbo car_turbo_spool car_blow_off',
    },
  ),
  (
    'carPart',
    'engine:electric',
    {
      'starting': 'car_engine_start_electric ui_toggle_on',
      'running, by speed': 'car_engine_electric_1000_loop car_engine_electric_3000_loop car_engine_electric_6000_loop car_engine_electric_9000_loop',
    },
  ),
  (
    'carPart',
    'group=intercooler -intercooler:none group=intake',
    {'on boost': 'car_turbo_spool car_blow_off'},
  ),
  ('carPart', 'group=exhaust', {'lifting off': 'car_backfire car_blow_off'}),
  (
    'carPart',
    'group=tyre',
    {
      'on the road': 'car_road_loop car_rumble_strip_loop',
      'sliding': 'car_tyre_squeal_loop car_tyre_chirp car_skid_gravel_loop car_skid_dirt_loop',
    },
  ),
  ('carPart', 'group=brakes', {'braking': 'car_brake_squeal car_tyre_chirp'}),
  (
    'carPart',
    'group=shifter',
    {'changing gear': 'car_gear_shift car_gear_grind'},
  ),
  (
    'carPart',
    'headlights:popUp headlights:cutIn headlights:frogEye',
    {'lamps on': 'thing:small_motor world_switch'},
  ),
  ('carPart', 'bumperF:winch', {'pulling': 'thing:crane_loop'}),
  (
    'carPart',
    'bumperF:steelBar bumperF:bullBar bumperF:pushBar',
    {'hitting something': 'thing:clang car_crash'},
  ),
  (
    'carPart',
    'skidPlates:plates',
    {'touching the ground': 'car_scrape_loop thing:clang'},
  ),
  (
    'carPart',
    'roofSign:patrolBar roofSign:patrolVee roofSign:beacon',
    {'switched on': 'thing:siren_loop'},
  ),
  ('carPart', 'roofSign:taxi* fareMeter:dash', {'a fare': 'ui_tally ui_buy'}),
  (
    'carPart',
    'ornament:airHorns roofShow:airHorns roofShow:hornRack',
    {'sounding them': 'thing:air_horn'},
  ),
  (
    'carPart',
    'roofPoles:flags roofPoles:whips backFit:tarp backFit:canopy',
    {'in the wind': 'thing:flag_loop'},
  ),
  (
    'carPart',
    'top:open top:popTop backFit:canopy backFit:tarp bedTop:hardCover roofLoad:tentBox',
    {'opening it': 'thing:fabric_top thing:small_motor'},
  ),
  (
    'carPart',
    'curtains:tied curtains:drawn',
    {'drawing them': 'thing:curtain'},
  ),
  (
    'carPart',
    'rearDoors:twin',
    {
      'opening': 'car_door_open car_lid_open',
      'closing': 'car_door_close car_lid_close',
    },
  ),
  (
    'carPart',
    'backFit:bottleCrates',
    {'over a bump': 'thing:marble thing:crystal'},
  ),
  (
    'carPart',
    'backFit:tools backFit:campKit backFit:parts backFit:shopBox bedTop:toolBoxes bedTop:workBox roofRack:rack roofRack:ladder',
    {'over a bump': 'body_gear_rattle thing:ratchet'},
  ),
  (
    'carPart',
    'backFit:soundWall roofPoles:radio',
    {'switched on': 'world_hifi_on thing:radio_tune'},
  ),
  ('carPart', 'backFit:computers', {'switched on': 'thing:computer_start'}),
  (
    'carPart',
    'harness:fourPoint',
    {'buckling up': 'battle_reload world_button_press'},
  ),
  (
    'carPart',
    'dash:screen dash:gaugePod',
    {'switched on': 'ui_toggle_on thing:meter'},
  ),
  (
    'vehicle',
    'kart car monster',
    {
      'running': _engineLoops,
      'sliding': 'car_tyre_squeal_loop car_skid_dirt_loop',
      'a crash': 'car_crash car_crash_big',
      'horn': 'car_horn car_horn_small',
    },
  ),
  (
    'vehicle',
    'monster',
    {'horn': 'car_horn_truck thing:air_horn', 'landing': 'car_land car_bump'},
  ),
  (
    'vehicle',
    'boat',
    {
      'on the water': 'thing:spray_loop place_waves_loop',
      'running': _engineLoops,
      'horn': 'thing:air_horn car_horn_truck',
    },
  ),
];

/// Ids that make no sound of their own, and why: nothing is forgotten,
/// only left out on purpose.
const List<(String kind, String selector, String why)> creatorSilent = [
  (
    'look',
    'sideLight flashback dream',
    'a way of lighting a scene, not a place: use the place\'s own sounds',
  ),
  ('move', 'idle emoDeadpan emoFlatDeadpan emoBlankStare', 'standing still'),
  ('monster:spider', 'idle', 'standing still: battleIdle has its voice'),
  ('monster:bat', 'idle', 'hanging asleep'),
  ('monster:rat', 'rest', 'asleep'),
  ('monster:slime', 'rest', 'asleep'),
  ('monster:mushroom', 'idle rest', 'standing still'),
  (
    'effect',
    'fire_part_smoke_* car_oil_smoke_light car_oil_smoke_medium car_oil_smoke_heavy car_oil_smoke_stream car_black_smoke_light car_black_smoke_medium car_black_smoke_heavy car_black_smoke_stream wreck_smoke_column',
    'drifting smoke: what burns makes the sound',
  ),
  (
    'effect',
    'rim_sparks_light_end rim_sparks_end rim_sparks_shower_end scrape_sparks_light_end scrape_sparks_medium_end scrape_sparks_heavy_end backfire_pop_end spray_dirt_end spray_gravel_end spray_grass_end spray_water_end spray_snow_end splash_shallows_end',
    'the last of an effect fading: fade out its loop',
  ),
  (
    'roomObject',
    'table skDoorDesk ktTable counter ofMeetingTable hmCoffeeWood hmCoffeeBlock shelf skWallShelf twGondola bkRack vpStand bkPriceTag fdMixBowl',
    'stands there: what is put on it makes the sound',
  ),
  ('roomObject', 'rug skRug rdRinkFloor', 'a floor: use the ground sounds'),
  ('roomObject', 'twPillar acBrickPillar bcLifeguard', 'part of the building'),
  ('opening', 'passage archway', 'an open way through: nothing moves'),
  (
    'carPart',
    'group=drive group=strutBrace group=battery group=radiator group=spareWheel group=engineView group=grille group=towHook group=lightCovers group=fogLamps group=taillights group=bumperR group=underglow group=dashGlow group=skirts group=overfenders group=mirrors group=visors group=bonnet group=wing group=louvres group=aeroFinish group=snorkel group=doorCrest group=rim group=rimFinish group=rimRear group=wheelSize group=tyreWidth group=offset group=camber group=ride group=seats group=seatCover group=seatSides group=steering group=shiftKnob group=mats group=rollCage group=rearCabin group=interiorWear group=paintFinish group=twoTone group=finish2 group=trimStyle group=pattern group=windowTint group=livery group=wrap group=number group=numberTop group=script group=signwriting group=stickerDoor group=stickerQuarter group=stickerBonnet group=banner group=stickerRear group=stickerWindow group=plate group=plateFront group=wear group=dirt group=cabGuard group=artPanel group=topper group=decor group=pipeFinish group=mudFlaps group=sideMoulding group=sidePanels group=sunVisor group=chin group=canards group=oilCooler group=noseSpare group=sideLouvres group=aerial group=cornerLamps group=dayLights group=noseStrip group=rearBar group=bubbles group=roofWindows',
    'a look only',
  ),
  (
    'carPart',
    'intercooler:none skidPlates:none bumperF:stock bumperF:lip bumperF:aero bumperF:rally bumperF:chunky bumperF:overrider bumperF:wideMouth bumperF:micro headlights:rect headlights:round* headlights:boxFour headlights:slim headlights:square headlights:slant roofRack:none roofRack:basket roofRack:lightBar roofRack:podRack roofSign:none fareMeter:none dash:stock ornament:none ornament:helmet ornament:figure ornament:charm curtains:none harness:none backFit:none backFit:lined backFit:camper backFit:bikes backFit:skatePile backFit:lounge backFit:trash backFit:tinyRoom backFit:bar backFit:showVan backFit:atv backFit:lumber backFit:crates backFit:hay backFit:sacks backFit:firewood backFit:paper roofShow:none roofShow:hornFins roofShow:spikeCrown roofShow:mirrorBall roofShow:rollCage roofPoles:none roofLoad:none roofLoad:pod roofLoad:luggage roofLoad:kayak roofLoad:surfboard roofLoad:boards bedTop:none bedTop:bedRack top:stock top:highRoof rearDoors:none',
    'a look only',
  ),
];

/// The table: kind to id to its moments. A moment the export already
/// times (a cue) carries `at`, its seconds from the clip's start.
Map<String, Map<String, CreatorEntry>> creatorTable() {
  final moments = <String, Map<String, Map<String, String>>>{};
  for (final (kind, selector, what) in creatorRules) {
    for (final e in pick(kind, selector)) {
      final m = (moments[kind] ??= {})[e['id']! as String] ??= {};
      what.forEach((when, tokens) {
        m[when] = m[when] == null ? tokens : '${m[when]} $tokens';
      });
    }
  }
  // An effect a clip sets off takes that effect's own sounds.
  for (final e in creatorLists['move']!) {
    for (final cue in _cues(e)) {
      if (cue['cue'] != 'effect') continue;
      final name = cue['effect']! as String;
      final tokens =
          moments['effect']?[name]?.values.first ??
          moments['energy']!['ball']![name == 'energyEnd' ? 'landing' : name];
      if (tokens == null) throw StateError('no sounds for the effect $name');
      final m = (moments['move'] ??= {})[e['id']! as String] ??= {};
      m[name] = tokens;
    }
  }
  return {
    for (final kind in creatorLists.keys)
      kind: {
        for (final e in creatorLists[kind]!)
          if (moments[kind]?[e['id']] case final m?)
            e['id']! as String: {
              if (e['seconds'] != null) 'seconds': e['seconds'],
              if (e['loop'] != null) 'loop': e['loop'],
              'moments': [
                for (final w in m.entries)
                  {
                    'when': w.key,
                    if (_times(e, w.key) case final t when t.isNotEmpty)
                      'at': t,
                    'sounds': soundsFor(w.value),
                  },
              ],
            },
      },
  };
}

List<CreatorEntry> _cues(CreatorEntry e) => [
  for (final c in e['cues'] as List? ?? const [])
    (c as Map).cast<String, Object?>(),
];

List<num> _times(CreatorEntry e, String when) => [
  for (final c in _cues(e))
    if ((c['effect'] ?? c['cue']) == when) c['t']! as num,
];

/// Kind to id to the reason it is silent.
Map<String, Map<String, String>> creatorSilence() {
  final out = <String, Map<String, String>>{};
  for (final (kind, selector, why) in creatorSilent) {
    for (final e in pick(kind, selector)) {
      (out[kind] ??= {})[e['id']! as String] = why;
    }
  }
  return out;
}

/// What the export writes beside the manifest as `creator_sounds.json`.
Map<String, Object?> creatorSounds() => {
  'format': 'sfx-for-creators/1',
  'about':
      'Creator ids and the sounds in sfx.json that suit them, by moment. '
      'Every sound listed fits; which one to use is the game\'s choice. '
      '`at` is seconds from the start of the clip, where the clip marks the '
      'moment, on the standard figure: a clip\'s own events win over it.',
  'kinds': creatorKinds,
  'sounds': creatorTable(),
  'silent': creatorSilence(),
};
