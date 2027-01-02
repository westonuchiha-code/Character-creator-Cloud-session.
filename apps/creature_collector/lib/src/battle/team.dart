/// What you have with you: your monsters, and the bag. Pure Dart.
///
/// PLACEHOLDER WORDS (owner, 2027-01-02: "all the descriptions and dialogue
/// and stuff is pretty bad so we're going to have to rewrite all that"):
/// every item's `about`, and the names, are to be rewritten.
library;

import 'dart:math' as math;

import 'monsters.dart';
import 'wild.dart';
import 'moves.dart';
import 'types.dart';

/// What a medicine did.
typedef Cure = ({int by, Status? rid, String said});

/// What a thing does for the monster that has it with it.
enum Hold {
  /// A little health after every turn.
  mends,

  /// Goes first now and then, whatever the speed ([Holds.by] of 256).
  hurries,

  /// Hangs on with one left now and then.
  clings,

  /// Its moves of one type hurt a tenth more.
  boosts,

  /// Critical hits more often.
  sharpens,

  /// Harder to hit.
  blurs,

  /// Eaten when it is down to half: gives [Holds.by] health.
  feeds,

  /// Eaten when something ails it.
  cures,

  /// Its hits startle now and then.
  startles,

  /// Learns half of what there is without fighting.
  shares,

  /// Learns half as much again; wins twice the money.
  teaches,
  pays,

  /// Always gets away.
  escapes,

  /// Grows fonder of you sooner.
  soothes,

  /// Never changes.
  stays,

  /// Fewer wild ones come near.
  keepsOff,
}

class Holds {
  const Holds(this.what, {this.element, this.by = 0, this.confusion = false});
  final Hold what;
  final Element? element;
  final int by;

  /// It clears the head as well.
  final bool confusion;
}

/// A thing in the bag, one row each.
class Item {
  const Item(
    this.name,
    this.about, {
    this.price = 0,
    this.heals = 0,
    this.cures = const {},
    this.revives = false,
    this.restores = 0,
    this.toEach = false,
    this.ball,
    this.key = false,
    this.keepsOff = 0,
    this.holds,
    this.teaches,
    this.lasts = false,
    this.turns = false,
    this.raises,
  });
  final String name, about;

  /// It belongs to the story: never sold, used up or thrown away, and there is
  /// always room for it.
  final bool key;

  /// For how many steps it keeps wild ones away that are weaker than the first
  /// of yours.
  final int keepsOff;

  /// (0: never sold.)
  final int price;

  /// Health it gives back.
  final int heals;

  /// More than any has: all of it.
  static const all = 9999;

  /// What it rids a monster of.
  final Set<Status> cures;

  /// It brings back one that is down, with half its health (and does nothing
  /// for any other).
  final bool revives;

  /// How many uses it gives back to a move, and whether to every move or to
  /// one that is picked.
  final int restores;
  final bool toEach;

  bool get medicine => heals > 0 || cures.isNotEmpty || revives || restores > 0;

  /// It is for one move, and which has to be said.
  bool get asksMove => restores > 0 && !toEach;

  static bool _short(Monster m, int i) => m.left[i] < moves[m.moveIds[i]]!.uses;

  /// Whether it would do anything for [m] (for its move [move], if that has
  /// been picked).
  bool helps(Monster m, [int? move]) {
    if (restores > 0) {
      if (move != null) return _short(m, move);
      return [for (var i = 0; i < m.left.length; i++) i]
          .any((i) => _short(m, i));
    }
    return revives
        ? !m.up
        : m.up && (heals > 0 && m.hp < m.maxHp || cures.contains(m.status));
  }

  /// Does it: how much health that gave, what it is rid of, and what is said.
  Cure treat(Monster m, [int? move]) {
    assert(helps(m, move) && asksMove == (move != null));
    if (restores > 0) {
      for (var i = 0; i < m.left.length; i++) {
        if (toEach || i == move) {
          m.left[i] = math.min(moves[m.moveIds[i]]!.uses, m.left[i] + restores);
        }
      }
      return (
        by: 0,
        rid: null,
        said: toEach
            ? "${m.name}'s moves got uses back."
            : '${moves[m.moveIds[move!]]!.name} got uses back.',
      );
    }
    final to = revives ? math.max(1, m.maxHp ~/ 2) : m.hp + heals;
    final by = math.min(m.maxHp, to) - m.hp;
    final rid = revives || cures.contains(m.status) ? m.status : null;
    m.hp += by;
    if (rid != null) {
      m.status = null;
      m.sleeps = 0;
    }
    return (
      by: by,
      rid: rid,
      said: revives
          ? '${m.name} is back on its feet!'
          : [
              if (by > 0) '${m.name} got $by health back.',
              if (rid != null) '${m.name} is no longer ${rid.label}.',
            ].join(' '),
    );
  }

  /// What it catches with (null: nothing).
  final Ball? ball;

  /// What it does for the one that has it with it (null: nothing).
  final Holds? holds;

  /// The move it teaches; [lasts]: again and again.
  final String? teaches;
  final bool lasts;

  /// It is for one of yours, in some way.
  bool get mayBeGiven => holds != null || teaches != null || turns || medicine;

  /// It makes some of them change.
  final bool turns;

  /// The number it raises for one fight.
  final Stat? raises;
}

/// How many times better than the plain one, in halves.
enum Ball {
  basic(2),
  better(3),
  best(4);

  const Ball(this.halves);
  final int halves;
}

const items = <String, Item>{
  'ball': Item(
    'Ball',
    'Catches wild monsters.',
    price: 200,
    ball: Ball.basic, //
  ),
  'betterBall': Item(
    'Better Ball',
    'Catches better than a Ball.', //
    price: 600,
    ball: Ball.better,
  ),
  'bestBall': Item(
    'Best Ball',
    'Catches better still.',
    price: 1200,
    ball: Ball.best, //
  ),
  'potion': Item(
    'Potion',
    'Gives a monster 20 health.',
    price: 300,
    heals: 20, //
  ),
  'betterPotion': Item(
    'Better Potion',
    'Gives a monster 50 health.',
    price: 700,
    heals: 50, //
  ),
  'bestPotion': Item(
    'Best Potion',
    'Gives a monster 200 health.',
    price: 1200,
    heals: 200, //
  ),
  'fullPotion': Item(
    'Full Potion',
    'Gives a monster all its health.',
    price: 2500,
    heals: Item.all, //
  ),
  'reviver': Item(
    'Reviver',
    'Brings back one that has fainted.',
    price: 1500,
    revives: true, //
  ),
  'antidote': Item(
    'Antidote',
    'Cures poison.',
    price: 100,
    cures: {Status.poisoned}, //
  ),
  'paralysisCure': Item(
    'Paralysis Cure',
    'Cures paralysis.',
    price: 200,
    cures: {Status.paralysed}, //
  ),
  'sleepCure': Item(
    'Sleep Cure',
    'Wakes a monster up.',
    price: 250,
    cures: {Status.asleep}, //
  ),
  'burnCure': Item(
    'Burn Cure',
    'Cures a burn.',
    price: 250,
    cures: {Status.burned}, //
  ),
  'freezeCure': Item(
    'Freeze Cure',
    'Thaws a monster out.',
    price: 250,
    cures: {Status.frozen}, //
  ),
  'fullCure': Item(
    'Full Cure',
    'Cures whatever ails a monster.',
    price: 600,
    cures: {
      Status.poisoned, Status.paralysed, Status.asleep, Status.burned, //
      Status.frozen,
    },
  ),
  // (Never sold, only found; none is anywhere yet.)
  'moveDrops': Item(
    'Move Drops',
    'Gives one move 10 uses back.',
    restores: 10, //
  ),
  'strongMoveDrops': Item(
    'Strong Move Drops',
    'Gives one move all its uses back.',
    restores: Item.all, //
  ),
  'moveDrink': Item(
    'Move Drink',
    'Gives every move 10 uses back.',
    restores: 10,
    toEach: true, //
  ),
  'strongMoveDrink': Item(
    'Strong Move Drink',
    'Gives every move all its uses back.',
    restores: Item.all,
    toEach: true, //
  ),
  // (Not in the second town's shop; nowhere else yet.)
  'spray': Item(
    'Monster Spray',
    'Keeps weaker wild monsters off for 100 steps.',
    price: 350,
    keepsOff: WildNumbers.spray, //
  ),
  'parcel': Item(
    "Professor's Parcel",
    'For the professor, from the shop.',
    key: true, //
  ),
  'townMap': Item('Town Map', 'Shows where you are.', key: true),
  // What teaches a move, once: disks and tapes.
  'floppy_headbutt': Item(
    'Floppy: Headbutt',
    'Teaches Headbutt to one that can learn it. Plays once.',
    price: 1000,
    teaches: 'headbutt',
  ),
  'floppy_doubleKick': Item(
    'Floppy: Two Kicks',
    'Teaches Two Kicks to one that can learn it. Plays once.',
    price: 1000,
    teaches: 'doubleKick',
  ),
  'floppy_mudSlap': Item(
    'Floppy: Mud Slap',
    'Teaches Mud Slap to one that can learn it. Plays once.',
    price: 1000,
    teaches: 'mudSlap',
  ),
  'floppy_slasher': Item(
    'Floppy: Slasher',
    'Teaches Slasher to one that can learn it. Plays once.',
    price: 1000,
    teaches: 'slasher',
  ),
  'floppy_swoop': Item(
    'Floppy: Swoop',
    'Teaches Swoop to one that can learn it. Plays once.',
    price: 1000,
    teaches: 'swoop',
  ),
  'tape_lullaby': Item(
    'Tape: Lullaby',
    'Teaches Lullaby to one that can learn it. Plays once.',
    price: 1500,
    teaches: 'lullaby',
  ),
  'tape_shriek': Item(
    'Tape: Shriek',
    'Teaches Shriek to one that can learn it. Plays once.',
    price: 1500,
    teaches: 'shriek',
  ),
  'tape_warmFront': Item(
    'Tape: Hot Day',
    'Teaches Hot Day to one that can learn it. Plays once.',
    price: 1500,
    teaches: 'warmFront',
  ),
  'tape_callRain': Item(
    'Tape: Call Rain',
    'Teaches Call Rain to one that can learn it. Plays once.',
    price: 1500,
    teaches: 'callRain',
  ),
  'tape_chime': Item(
    'Tape: Chime',
    'Teaches Chime to one that can learn it. Plays once.',
    price: 1500,
    teaches: 'chime',
  ),
  'video_nightGrip': Item(
    'Video: Cold Grip',
    'Teaches Cold Grip to one that can learn it. Plays once.',
    price: 2000,
    teaches: 'nightGrip',
  ),
  'video_shadeBall': Item(
    'Video: Dark Ball',
    'Teaches Dark Ball to one that can learn it. Plays once.',
    price: 2000,
    teaches: 'shadeBall',
  ),
  'video_dustStorm': Item(
    'Video: Dust Wind',
    'Teaches Dust Wind to one that can learn it. Plays once.',
    price: 2000,
    teaches: 'dustStorm',
  ),
  'video_sleepOff': Item(
    'Video: Sleep Off',
    'Teaches Sleep Off to one that can learn it. Plays once.',
    price: 2000,
    teaches: 'sleepOff',
  ),
  'video_bite': Item(
    'Video: Bite',
    'Teaches Bite to one that can learn it. Plays once.',
    price: 2000,
    teaches: 'bite',
  ),
  'disc_coalBreath': Item(
    'CD: Coal Puff',
    'Teaches Coal Puff to one that can learn it. Plays once.',
    price: 3000,
    teaches: 'coalBreath',
  ),
  'disc_frostBeam': Item(
    'CD: Cold Beam',
    'Teaches Cold Beam to one that can learn it. Plays once.',
    price: 3000,
    teaches: 'frostBeam',
  ),
  'disc_forkedBolt': Item(
    'CD: Forked',
    'Teaches Forked to one that can learn it. Plays once.',
    price: 3000,
    teaches: 'forkedBolt',
  ),
  'disc_breaker': Item(
    'CD: Breaker',
    'Teaches Breaker to one that can learn it. Plays once.',
    price: 3000,
    teaches: 'breaker',
  ),
  'disc_sludgeBomb': Item(
    'CD: Bile Bomb',
    'Teaches Bile Bomb to one that can learn it. Plays once.',
    price: 3000,
    teaches: 'sludgeBomb',
  ),
  // What one of them has with it.
  'oldToast': Item(
    'Old Toast',
    'Held: a little health back after every turn.',
    price: 3000,
    holds: Holds(.mends),
  ),
  'fastWatch': Item(
    'Fast Watch',
    'Held: it runs ahead. Now and then you go first.',
    price: 3000,
    holds: Holds(.hurries, by: 60),
  ),
  'wristband': Item(
    'Stubborn Wristband',
    'Held: now and then it hangs on with one health.',
    price: 3000,
    holds: Holds(.clings, by: 30),
  ),
  'luckyDice': Item(
    'Lucky Dice',
    'Held: more critical hits.',
    price: 3000,
    holds: Holds(.sharpens),
  ),
  'darkShades': Item(
    'Dark Shades',
    'Held: it is harder to hit.',
    price: 3000,
    holds: Holds(.blurs, by: 20),
  ),
  'sourBox': Item(
    'Sour Music Box',
    'Held: what it hits may be startled.',
    price: 3000,
    holds: Holds(.startles, by: 30),
  ),
  'pager': Item(
    'Pager',
    'Held: it hears about every fight, and learns from it.',
    price: 3000,
    holds: Holds(.shares),
  ),
  'notebook': Item(
    'Full Notebook',
    'Held: it learns half as much again.',
    price: 5000,
    holds: Holds(.teaches),
  ),
  'coinPouch': Item(
    'Coin Pouch',
    'Held: twice the money from a Warden.',
    price: 3000,
    holds: Holds(.pays),
  ),
  'sneaker': Item(
    'Left Sneaker',
    'Held: you always get away from wild ones.',
    price: 1000,
    holds: Holds(.escapes),
  ),
  'photo': Item(
    'Photo of You',
    'Held: it grows fond of you sooner.',
    price: 2000,
    holds: Holds(.soothes),
  ),
  'statuette': Item(
    'Little Statue',
    'Held: it never changes.',
    price: 200,
    holds: Holds(.stays),
  ),
  'amulet': Item(
    'Old Amulet',
    'Held by the first: fewer wild ones come.',
    price: 1000,
    holds: Holds(.keepsOff),
  ),
  // Held, and eaten when it is time.
  'cookie': Item(
    'Cookie',
    'Held: eaten when half its health is gone. Gives 10 back.',
    price: 100,
    heals: 10,
    holds: Holds(.feeds, by: 10),
  ),
  'candyBar': Item(
    'Candy Bar',
    'Held: eaten when half its health is gone. Gives 30 back.',
    price: 300,
    heals: 30,
    holds: Holds(.feeds, by: 30),
  ),
  'blueCap': Item(
    'Blue Cap',
    'Held: eaten at once against poison.',
    price: 100,
    cures: {.poisoned},
    holds: Holds(.cures),
  ),
  'glowCap': Item(
    'Glow Cap',
    'Held: eaten at once against sleep.',
    price: 100,
    cures: {.asleep},
    holds: Holds(.cures),
  ),
  'stripeCap': Item(
    'Stripe Cap',
    'Held: eaten at once against paralysis.',
    price: 100,
    cures: {.paralysed},
    holds: Holds(.cures),
  ),
  'frostCap': Item(
    'Frost Cap',
    'Held: eaten at once against burns.',
    price: 100,
    cures: {.burned},
    holds: Holds(.cures),
  ),
  'emberCup': Item(
    'Ember Cup',
    'Held: eaten at once against ice.',
    price: 100,
    cures: {.frozen},
    holds: Holds(.cures),
  ),
  'inkCap': Item(
    'Ink Cap',
    'Held: eaten at once when it is confused.',
    price: 100,
    holds: Holds(.cures, confusion: true),
  ),
  'goldenJelly': Item(
    'Golden Jelly',
    'Held: eaten at once against anything that ails it.',
    price: 500,
    cures: {.poisoned, .asleep, .paralysed, .burned, .frozen},
    holds: Holds(.cures, confusion: true),
  ),
  // Held: one type of its moves hurts a tenth more.
  'leatherRoll': Item(
    'Leather Roll',
    'Held: its Normal moves hurt more.',
    price: 1000,
    holds: Holds(.boosts, element: .normal),
  ),
  'litLighter': Item(
    'Lit Lighter',
    'Held: its Fire moves hurt more.',
    price: 1000,
    holds: Holds(.boosts, element: .fire),
  ),
  'seaPearl': Item(
    'Sea Pearl',
    'Held: its Water moves hurt more.',
    price: 1000,
    holds: Holds(.boosts, element: .water),
  ),
  'powerChip': Item(
    'Power Chip',
    'Held: its Electric moves hurt more.',
    price: 1000,
    holds: Holds(.boosts, element: .electric),
  ),
  'leafMorel': Item(
    'Forest Morel',
    'Held: its Grass moves hurt more.',
    price: 1000,
    holds: Holds(.boosts, element: .grass),
  ),
  'iceDrop': Item(
    'Ice Drop',
    'Held: its Ice moves hurt more.',
    price: 1000,
    holds: Holds(.boosts, element: .ice),
  ),
  'wrench': Item(
    'Heavy Wrench',
    'Held: its Fighting moves hurt more.',
    price: 1000,
    holds: Holds(.boosts, element: .fighting),
  ),
  'venomSac': Item(
    'Venom Sac',
    'Held: its Poison moves hurt more.',
    price: 1000,
    holds: Holds(.boosts, element: .poison),
  ),
  'oreLump': Item(
    'Ore Lump',
    'Held: its Ground moves hurt more.',
    price: 1000,
    holds: Holds(.boosts, element: .ground),
  ),
  'feather': Item(
    'Gray Feather',
    'Held: its Flying moves hurt more.',
    price: 1000,
    holds: Holds(.boosts, element: .flying),
  ),
  'crystalBall': Item(
    'Crystal Ball',
    'Held: its Psychic moves hurt more.',
    price: 1000,
    holds: Holds(.boosts, element: .psychic),
  ),
  'silkSpool': Item(
    'Spider Silk',
    'Held: its Bug moves hurt more.',
    price: 1000,
    holds: Holds(.boosts, element: .bug),
  ),
  'worryStone': Item(
    'Worry Stone',
    'Held: its Rock moves hurt more.',
    price: 1000,
    holds: Holds(.boosts, element: .rock),
  ),
  'statueEye': Item(
    'Statue Eye',
    'Held: its Ghost moves hurt more.',
    price: 1000,
    holds: Holds(.boosts, element: .ghost),
  ),
  'oldScale': Item(
    'Old Scale',
    'Held: its Dragon moves hurt more.',
    price: 1000,
    holds: Holds(.boosts, element: .dragon),
  ),
  'blackFang': Item(
    'Black Fang',
    'Held: its Dark moves hurt more.',
    price: 1000,
    holds: Holds(.boosts, element: .dark),
  ),
  'ingot': Item(
    'Ingot',
    'Held: its Steel moves hurt more.',
    price: 1000,
    holds: Holds(.boosts, element: .steel),
  ),
  // Drunk in a fight: one number up until it is over.
  'drinkAttack': Item(
    'Sports Squash',
    'In a fight: raises attack until it is over.',
    price: 400,
    raises: .attack,
  ),
  'drinkDefence': Item(
    'Juice Box',
    'In a fight: raises defense until it is over.',
    price: 400,
    raises: .defence,
  ),
  'drinkSpeed': Item(
    'Cola',
    'In a fight: raises speed until it is over.',
    price: 400,
    raises: .speed,
  ),
  'drinkSpAttack': Item(
    'Pouch Punch',
    'In a fight: raises special attack until it is over.',
    price: 400,
    raises: .specialAttack,
  ),
  'drinkSpDefence': Item(
    'Milk',
    'In a fight: raises special defense until it is over.',
    price: 400,
    raises: .specialDefence,
  ),
  'drinkAccuracy': Item(
    'Fish Soy',
    'In a fight: raises accuracy until it is over.',
    price: 400,
    raises: .accuracy,
  ),
  // What makes some of them change.
  'battery': Item(
    'Live Battery',
    'It hums. Some of them change when they touch it.',
    price: 2100,
    turns: true,
  ),
  'frozenPint': Item(
    'Frozen Pint',
    'It never melts. Some of them change when they lick it.',
    price: 2100,
    turns: true,
  ),
  'seaShell': Item(
    'Wet Shell',
    'You can hear it. Some of them change when they do.',
    price: 2100,
    turns: true,
  ),
  'oldBook': Item(
    'Old Book',
    'Some of them change when it is read to them.',
    price: 2100,
    turns: true,
  ),
};

/// Money as it is written: '$3,000'.
String dollars(int n) => '\$${commas(n)}';
String commas(int n) =>
    '$n'.replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => ',');

class Team {
  /// Six with you; more go to storage.
  static const most = 6;
  final mine = <Monster>[];
  final storage = <Monster>[];

  /// What you have to spend (as much as the old games start you with).
  int money = 3000;

  /// Steps (metres) a spray still keeps the weaker wild ones off.
  double spray = 0;

  /// True: it came along. False: it went to storage.
  bool add(Monster m) {
    final room = mine.length < most;
    (room ? mine : storage).add(m);
    return room;
  }

  /// The first that can fight (null: none).
  Monster? get first => mine.where((m) => m.up).firstOrNull;

  /// Sixty kinds of things, up to 99 of each.
  static const kindsMost = 60, eachMost = 99;
  final bag = <String, int>{};

  static bool _key(String item) => items[item]?.key ?? false;

  /// How many more of it there is room for.
  int room(String item) {
    final now = bag[item] ?? 0;
    final full = bag.keys.where((k) => !_key(k)).length >= kindsMost;
    return now == 0 && full && !_key(item) ? 0 : eachMost - now;
  }

  /// False: no room.
  bool put(String item, [int n = 1]) {
    final now = bag[item] ?? 0;
    if (room(item) < n) return false;
    bag[item] = now + n;
    return true;
  }

  void take(String item, [int n = 1]) {
    final now = bag[item]! - n;
    assert(now >= 0);
    now == 0 ? bag.remove(item) : bag[item] = now;
  }

  void rest() {
    for (final m in mine) {
      m.rest();
    }
  }
}
