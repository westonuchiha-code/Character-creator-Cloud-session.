/// The game out of its fights: where you are, what you do there and what
/// is said. Nothing drawn: the picture asks it. Pure Dart.
library;

import 'dart:math' as math;

import '../battle/battle.dart';
import '../battle/journal.dart';
import '../battle/monsters.dart';
import '../battle/moves.dart';
import '../battle/team.dart';
import '../battle/wild.dart';
import 'bag.dart';
import 'banks.dart';
import 'boxes.dart';
import 'clock.dart';
import 'people.dart';
import 'place.dart';
import 'road_wardens.dart';
import 'saved.dart';
import 'story.dart';
import 'things.dart';
import 'walker.dart';
import 'warden.dart';
import 'ways.dart' as roads;
import 'ways.dart' show End;
import 'words.dart';

/// Where you come out, by where you came from and where you go (else at a
/// place's first start).
const comesOut = {
  ('home_downstairs', 'home_bedroom'): 'start_1',
  ('town', 'home_downstairs'): 'start_1',
  ('home_downstairs', 'town'): 'home_door_out',
  ('lab_inside', 'town'): 'lab_door_out',
  ('rival_house', 'rival_bedroom'): 'start_1',
  ('town', 'rival_house'): 'start_1',
  ('rival_house', 'town'): 'rival_door_out',
  ('gamer_house', 'town'): 'gamer_door_out',
  ('neighbour_house', 'town'): 'neighbour_door_out',
  ('couple_house', 'town'): 'couple_door_out',
  ('couple_bedroom', 'couple_house'): 'start_1',
  ('heal_inside', 'town_2'): 'heal_door_out',
  ('store_inside', 'town_2'): 'store_door_out',
  ('ochre_house', 'town_2'): 'ochre_door_out',
  ('plum_house', 'town_2'): 'plum_door_out',
  ('plum_bedroom', 'plum_house'): 'start_1',
};

/// A fight that is to be: yours, theirs, and whether theirs is a wild one
/// ([warden]: another Warden's, who has [others] after that one.)
typedef Meeting = ({
  Monster mine,
  Monster theirs,
  bool wild,
  Warden? warden,
  List<Monster> others,
});

/// On the telephone.
enum Phoning { pickUp, listen, hangUp }

class World with Asks {
  World(
    this.places, {
    GameClock? clock,
    this.walks = 1.5,
    this.runs = 3.6,
    this.ways = roads.ways,
  }) : clock = clock ?? GameClock() {
    _arrange();
  }

  /// Everything as it is at the very start.
  void _arrange() {
    game = math.Random().nextInt(1 << 32);
    played = 0;
    story = Story();
    team = Team();
    journal = Journal();
    follower = rivalsOwn = null;
    people.clear();
    _stand('home_bedroom', 'start_0');
    final lab = places['lab_inside'];
    if (lab != null) {
      people.addAll([
        Someone.at('professor', lab, 'npc_0'),
        Someone.at('rival', lab, 'npc_1'),
        Someone.at('lab_bench', lab, 'npc_2'),
        Someone.at('lab_tubes', lab, 'npc_3'),
      ]);
    }
    final town = places['town'];
    if (town != null) {
      people.addAll([
        Someone.at('town_fence', town, 'npc_0'),
        Someone.at('town_lower', town, 'npc_1'),
      ]);
    }
    final his = places['rival_house'];
    if (his != null) people.add(Sitter.at('rival_sister', his, 'npc_0'));
    final road = places['road_1'];
    if (road != null) {
      people.addAll([
        Rester.at('road_walker', road, 'npc_0'),
        Someone.at('road_jumper', road, 'npc_1'),
        ...roadWardens(),
      ]);
    }
    for (final MapEntry(key: id, value: folk) in _livesIn.entries) {
      final p = places[id];
      if (p != null) {
        people.addAll([
          for (final (i, (who, make)) in folk.indexed) make(who, p, 'npc_$i'),
        ]);
      }
    }
  }

  /// The second town's people by where they are, in the order of its marks
  /// npc_0, npc_1...
  static const _livesIn =
      <String, List<(String, Someone Function(String, Place, String))>>{
        'town_2': [
          ('town2_sleeper', Sleeper.at),
          ('town2_kin', Someone.at),
          ('town2_hall', Someone.at),
          ('town2_pond', Someone.at),
          ('town2_far_side', Someone.at),
          ('town2_healer', Someone.at),
        ],
        'heal_inside': [
          ('heal_keeper', Keeper.at),
          ('heal_friends', Keeper.at),
          ('heal_bench', Sitter.at),
          ('heal_visitor', Someone.at),
        ],
        'store_inside': [
          ('shop_clerk', Keeper.at),
          ('shop_customer', Someone.at),
        ],
        'ochre_house': [
          ('ochre_sitter', Sitter.at),
          ('ochre_keeper', Someone.at),
        ],
        'plum_house': [('plum_sewer', Sitter.at), ('plum_sitter', Sitter.at)],
      };

  /// Everyone else.
  final people = <Someone>[];
  Someone _who(String id) => people.firstWhere((p) => p.id == id);

  /// Your partner behind you (null: you have none yet).
  Follower? follower;

  /// Your rival's behind them.
  Follower? rivalsOwn;

  /// What you have with you.
  var team = Team();

  /// Which monsters you know.
  var journal = Journal();

  /// All you have are in it.
  void _note() {
    for (final m in [...team.mine, ...team.storage]) {
      journal.got(m.kindId);
    }
  }

  /// The one of yours that walks behind you: the first you had.
  Monster? get _own => [...team.mine, ...team.storage].firstOrNull;

  /// The luck of what comes out of the grass.
  var luck = math.Random();

  /// The fight that is on (null: none). Whoever shows it says how it ended
  /// with [fought].
  Meeting? fight;

  void fought(Battle b) {
    _keepOf(b);
    b.met.forEach(journal.saw);
    _note();
  }

  /// What beating [p] brings (twice that, with the right thing).
  int prizeOf(Warden p) =>
      p.prize *
      (team.mine.any((m) => items[m.held]?.holds?.what == Hold.pays) ? 2 : 1);

  void _keepOf(Battle b) {
    final warden = fight?.warden;
    fight = null;
    black = 1;
    _dark = false;
    _follows();
    if (warden != null) {
      if (b.won == Side.mine) {
        warden.beaten = true;
        team.money += prizeOf(warden);
      } else {
        warden.goBack();
        _home();
      }
      return;
    }
    if (!b.wild) {
      story.won = b.won == Side.mine;
      team.rest();
      return;
    }
    _inGrass = -WildNumbers.quiet * 1.0;
    if (b.caught) {
      final m = b.monster(Side.theirs);
      if (!team.add(m)) {
        say([for (final l in toStorage) l.replaceAll('{wild}', m.name)]);
      }
    } else if (b.won == Side.theirs) {
      _home();
    }
  }

  /// All of yours are down: you wake where they were last healed, at home or in
  /// a healing house, with half your money.
  void _home() {
    team
      ..rest()
      ..money ~/= 2;
    final at = story.healedAt;
    at == null ? _stand('home_downstairs', 'start_1') : _stand(at, 'start_0');
    _say(at == null ? backHome : backAtHealers);
  }

  /// Metres gone through tall grass since the last look for something.
  double _inGrass = 0;

  double _walked = 0;

  /// What a spray does is over after so many steps, wherever they are.
  bool _wearsOff(double gone) {
    // (The longer they go with you, the fonder they are.)
    if ((_walked += gone) >= 128) {
      _walked = 0;
      for (final m in team.mine) {
        m.warms(1);
      }
    }
    if (team.spray <= 0) return false;
    team.spray = math.max(0, team.spray - gone);
    if (team.spray > 0) return false;
    you.speed = 0;
    say(sprayOver);
    return true;
  }

  /// Every step through tall grass something may come out.
  bool _grass(double gone) {
    final area = areas[place.id];
    if (area == null || team.first == null) return false;
    if (!wildAt(you.x, you.z)) return false;
    _inGrass += gone;
    if (_inGrass < 1) return false;
    _inGrass -= 1;
    final m = area.step(
      luck,
      often: items[team.mine.first.held]?.holds?.what == Hold.keepsOff
          ? 0.5
          : 1,
      night: isNight,
    );
    if (m == null) return false;
    if (team.spray > 0 && m.level < team.first!.level) return false;
    you.speed = 0;
    _darken(0.35);
    _do(
      () => fight = (
        mine: team.first!,
        theirs: m,
        wild: true,
        warden: null,
        others: const [],
      ),
    );
    _acts.add((dt) => fight == null);
    return true;
  }

  /// Other wild ones come out.
  bool get isNight => clock.daylight < 0.5;

  /// Whether wild ones live at ([x], [z]): in the tall grass out of town,
  /// not in a tuft between the houses.
  bool wildAt(double x, double z) =>
      (place.id != 'town' || _outside(x, z)) && place.inGrass(x, z);
  static bool _outside(double x, double z) => z < -12 || x < -44;

  Leader get _lead => (x: you.x, y: you.y, z: you.z, speed: you.speed);

  /// What the others say, with the names picked.
  String named(String t) => t
      .replaceAll('{you}', story.you)
      .replaceAll('{rival}', story.rival)
      .replaceAll('{mine}', kinds[story.partner]?.name ?? '')
      .replaceAll('{theirs}', kinds[story.rivals]?.name ?? '');

  /// What happens by itself, one after the other: each until it says so.
  final _acts = <bool Function(double dt)>[];

  /// Things are happening: you stand and watch.
  bool get acting => _acts.isNotEmpty;

  /// Whom the camera keeps to in place of you (null: you).
  Someone? get watched {
    if (_watched != null) return _watched;
    final b = box;
    if (b is! Saying || !b.page.startsWith('${story.rival}:')) return null;
    for (final p in people) {
      if (p.id == 'rival' && p.place == place.id) return p;
    }
    return null;
  }

  Someone? _watched;

  /// Not yet awake: all is dark.
  bool _dark = false;

  /// From the very start: the professor's welcome, what you and your rival are
  /// called, then you wake up.
  void begin() {
    _dark = true;
    black = 1;
    say(
      intro,
      then: () => _name(askYou, readyNames, (n) {
        story.you = n;
        say(
          introRival,
          then: () => _name(askRival, readyRivals, (n) {
            story.rival = n;
            say(introEnd, then: () => _dark = false);
          }),
        );
      }),
    );
  }

  /// Which game this is, and for how long it has been played, seconds.
  int game = 0;
  double played = 0;

  /// Puts what is to be kept on the device (null: nothing is kept). False: it
  /// could not.
  Future<bool> Function(Json)? keeps;

  /// The game the save on the device is of (null: there is none).
  int? _savedGame;

  /// The game is opened: on with [saved], or a new one. [broken]: there is a
  /// save, but it cannot be read.
  void open(Saved? saved, {bool broken = false}) {
    _dark = true;
    black = 1;
    if (saved == null) {
      if (!broken) return begin();
      // (Not written over without asking.)
      _savedGame = -1;
      box = Saying(saveBroken, then: begin);
      return;
    }
    _savedGame = saved.game;
    final minutes = saved.played ~/ 60;
    box = Choosing(
      '${saved.story.you}\n'
      'Time played: ${minutes ~/ 60}:${'${minutes % 60}'.padLeft(2, '0')}',
      const ['Continue', 'New game'],
      (i) {
        if (i == 1) return begin();
        takeUp(saved);
        _dark = false;
      },
    );
  }

  /// All there is to keep. (What follows you is the first of your team, and
  /// stands beside you.)
  Json toKeep() => {
    'version': Saved.version,
    'game': game,
    'played': played,
    'clockAhead': clock.ahead.inMicroseconds,
    'story': keepStory(story),
    'team': keepTeam(team),
    'journal': keepJournal(journal),
    'at': standing(place.id, you.x, you.y, you.z, you.facing),
    'people': {
      for (final p in people)
        p.id: {
          ...standing(p.place, p.x, p.y, p.z, p.facing),
          if (p is Warden) 'beaten': p.beaten,
        },
    },
    'rivalsOwn': switch (rivalsOwn) {
      final f? => standing('', f.x, f.y, f.z, f.facing),
      _ => null,
    },
  };

  /// Everything as [s] has it.
  void takeUp(Saved s) {
    game = s.game;
    played = s.played;
    clock.ahead = s.ahead;
    story = s.story;
    team = s.team;
    journal = s.journal;
    ringing = null;
    for (final p in people) {
      final (at, beaten) = s.people[p.id] ?? (null, false);
      if (at == null) continue;
      p
        ..place = at.place
        ..x = at.x
        ..y = at.y
        ..z = at.z
        ..facing = at.facing;
      if (p is Warden) p.beaten = beaten;
    }
    final his = s.rivalsOwn, theirs = story.rivals;
    rivalsOwn = his == null || theirs == null
        ? null
        : Follower(theirs, his.x, his.y, his.z, his.facing);
    final a = s.you;
    final own = _own;
    follower = own == null
        ? null
        : Follower(own.kindId, a.x, a.y, a.z, a.facing);
    _put(a.place, a.x, a.y, a.z, a.facing);
    // (Saved in a doorway: that does not take you through it.)
    _spent = _doorway?.name;
  }

  /// The player's own menu.
  static const notes = 'Journal',
      mine = 'Team',
      bag = 'Bag',
      saves = 'Save',
      closes = 'Close';
  Choosing? _menu;

  void _openMenu() {
    you.speed = 0;
    follower?.speed = 0;
    final rows = [
      if (story.journal) notes,
      if (team.mine.isNotEmpty) mine,
      bag, saves, closes, //
    ];
    box = _menu = Choosing('What do you want to do?', rows, (i) {
      switch (rows[i]) {
        case notes:
          _openJournal();
        case mine:
          _openTeam();
        case bag:
          _openBag();
        case saves:
          _askSave();
      }
    }, back: () {});
  }

  void _openJournal([int on = 0]) {
    final all = journal.pages;
    box = Listing(
      [
        for (final k in all)
          (
            what:
                '${Journal.numberOf(k)}  '
                '${journal.seen.contains(k) ? kinds[k]!.name : '-----'}',
            much: journal.caught.contains(k) ? 'caught' : '',
            dull: !journal.seen.contains(k),
          ),
        (what: closes, much: '', dull: false),
      ],
      (_) => 'Seen: ${journal.seen.length}\nCaught: ${journal.caught.length}',
      (i) {
        if (i == all.length) return;
        final k = all[i];
        if (!journal.seen.contains(k)) return _openJournal(i);
        box = Reading(
          k,
          whole: journal.caught.contains(k),
          then: () => _openJournal(i),
        );
      },
      chosen: on,
      back: () {},
    );
  }

  /// Yours, in the order they go: the first walks with you, and the first
  /// that can fights.
  void _openTeam([int on = 0]) {
    final all = team.mine;
    box = Listing(
      [...monsterRows(team.mine), (what: closes, much: '', dull: false)],
      (i) => i == all.length ? 'Close the list.' : stateOf(all[i]),
      (i) {
        if (i < all.length) _openMine(i);
      },
      chosen: on,
      back: () {},
    );
  }

  void _openMine(int i) {
    final m = team.mine[i];
    void again() => _openTeam(i);
    final does = ['Look', 'Swap', if (m.held != null) 'Take', closes];
    box = Choosing(m.name, does, (k) {
      switch (does[k]) {
        case 'Look':
          box = Looking(m, again);
        case 'Swap':
          _swap(i);
        case 'Take':
          _takeFrom(i);
        default:
          again();
      }
    }, back: again);
  }

  void _swap(int i) {
    final all = team.mine;
    box = Listing(
      monsterRows(team.mine),
      (_) => 'Swap ${all[i].name} with which one?',
      (k) {
        final it = all[i];
        all[i] = all[k];
        all[k] = it;
        _follows();
        _openTeam(k);
      },
      chosen: i,
      back: () => _openTeam(i),
    );
  }

  /// The first of yours is the one that walks with you.
  void _follows() {
    final f = follower, now = _own?.kindId;
    if (f == null || now == null || now == f.kind) return;
    // (Another size: it is put down beside you anew.)
    f
      ..through(you)
      ..kind = now;
  }

  /// What is in the bag, and your money.
  void _openBag([int on = 0]) {
    final all = [...team.bag.keys];
    box = Listing(
      [...bagRows(team), (what: closes, much: '', dull: false)],
      (i) => [
        if (i < all.length)
          items[all[i]]!.about
        else if (all.isEmpty)
          'The bag is empty.'
        else
          'Close the bag.',
        'Money: ${dollars(team.money)}',
      ].join('\n'),
      (i) {
        if (i < all.length) _openItem(all[i], i);
      },
      chosen: math.min(on, all.length),
      back: () {},
      things: [...all, null],
    );
  }

  void _openItem(String id, int row) {
    final item = items[id]!, have = team.bag[id]!;
    void again() => _openBag(row);
    final does = ['Use', if (item.holds != null) 'Give', 'Toss', closes];
    box = Choosing('${item.name} x$have', does, (at) {
      // (0: use; 1: throw away; 2: nothing; 3: give.)
      final i = switch (does[at]) {
        'Use' => 0,
        'Toss' => 1,
        'Give' => 3,
        _ => 2,
      };
      switch (i) {
        case 0 || 3 when !item.key && item.mayBeGiven && team.mine.isEmpty:
          say(const ['You have no monster to use it on.'], then: again);
        case 3:
          _giveTo(id, row);
        case 0 when item.teaches != null:
          _teach(id, row);
        case 0 when item.turns:
          _turn(id, row);
        case 0 when id == 'townMap':
          say([...mapSays, mapHere.replaceAll('{where}', _where)], then: again);
        case 0 when item.key:
          say(notToOpen, then: again);
        case 1 when item.key:
          say(notToToss, then: again);
        case 0 when item.keepsOff > 0 && team.spray > 0:
          say(sprayOn, then: again);
        case 0 when item.keepsOff > 0:
          team
            ..take(id)
            ..spray = item.keepsOff * 1.0;
          say(sprayed, then: again);
        case 0 when item.raises != null:
          say(const ['That is for a fight.'], then: again);
        case 0 when !item.medicine && item.holds != null:
          say(const ['Give it to one of yours to hold.'], then: again);
        case 0 when !item.medicine:
          say(const ['That is for a fight with a wild monster.'], then: again);
        case 0 when team.mine.isEmpty:
          say(const ['You have no monster to use it on.'], then: again);
        case 0:
          _treat(id, row);
        case 1:
          _toss(id, row);
        default:
          again();
      }
    }, back: again);
  }

  /// Which part of the map you are on (indoors: the town the house is in).
  String get _where => switch (place.id) {
    'road_1' => onRoad,
    'town_2' => inSecond,
    final id when _livesIn.containsKey(id) || id == 'plum_bedroom' => inSecond,
    _ => inFirst,
  };

  void _treat(String id, int row, [int on = 0]) {
    final item = items[id]!;
    void again() => _openBag(row);
    box = Listing(
      monsterRows(team.mine),
      (i) => onWhich(team.mine[i]),
      (i) {
        final m = team.mine[i];
        if (!item.helps(m)) {
          return say(noEffect, then: () => _treat(id, row, i));
        }
        void give([int? move]) {
          if (!item.helps(m, move)) {
            return say(noEffect, then: () => _treat(id, row, i));
          }
          team.take(id);
          say([item.treat(m, move).said], then: again);
        }

        if (!item.asksMove) return give();
        box = whichMove(item, m, give, () => _treat(id, row, i));
      },
      chosen: on,
      back: again,
    );
  }

  /// One of yours has [id] with it from now on; what it had goes back in the
  /// bag.
  void _giveTo(String id, int row, [int on = 0]) {
    final item = items[id]!;
    void again() => _openBag(row);
    box = Listing(
      monsterRows(team.mine),
      (i) => stateOf(team.mine[i]),
      (i) {
        final m = team.mine[i], had = m.held;
        team.take(id);
        if (had != null && !team.put(had)) {
          team.put(id);
          return say(noRoom, then: again);
        }
        m.held = id;
        say([
          if (had != null) 'You took back the ${items[had]!.name}.',
          '${m.name} has the ${item.name} now.',
        ], then: again);
      },
      chosen: on,
      back: again,
    );
  }

  /// What one of yours has goes back in the bag.
  void _takeFrom(int i) {
    final m = team.mine[i], had = m.held!;
    void again() => _openTeam(i);
    if (!team.put(had)) return say(noRoom, then: again);
    m.held = null;
    say(['You took back the ${items[had]!.name}.'], then: again);
  }

  /// A disk or a tape played to one of yours: gone, once it has learned.
  void _teach(String id, int row, [int on = 0]) {
    final item = items[id]!, move = item.teaches!, name = moves[move]!.name;
    void again() => _openBag(row);
    box = Listing(
      monsterRows(team.mine),
      (i) => whetherIt(item, team.mine[i]),
      (i) {
        final m = team.mine[i];
        if (m.moveIds.contains(move) || !m.kind.canLearn(move)) {
          return say([whetherIt(item, m)], then: () => _teach(id, row, i));
        }
        void learns([int? at]) {
          final old = at == null ? null : moves[m.moveIds[at]]!.name;
          m.take(move, at);
          if (!item.lasts) team.take(id);
          say([
            if (old != null) '${m.name} forgot $old...',
            '${m.name} learned $name!',
          ], then: again);
        }

        if (m.moveIds.length < Monster.movesMost) return learns();
        box = Listing(
          moveRows(m),
          (_) => 'Which one should it forget for $name?',
          learns,
          back: () => _teach(id, row, i),
        );
      },
      chosen: on,
      back: again,
    );
  }

  /// Something that makes some of them change.
  void _turn(String id, int row, [int on = 0]) {
    void again() => _openBag(row);
    box = Listing(
      monsterRows(team.mine),
      (i) => 'Use it on which one?',
      (i) {
        final m = team.mine[i], to = m.turnedBy(id);
        if (to == null || !m.mayChange) {
          return say(noEffect, then: () => _turn(id, row, i));
        }
        team.take(id);
        final name = m.name;
        say(
          ['What? $name is changing!'],
          then: () {
            m.change(to);
            journal.got(to);
            _follows();
            say([
              '$name changed into: ${m.kind.name}!',
            ], then: () => box = Looking(m, again));
          },
        );
      },
      chosen: on,
      back: again,
    );
  }

  void _toss(String id, int row) {
    void again() => _openBag(row);
    final name = items[id]!.name, have = team.bag[id]!;
    void ask(int n) {
      final what = n == 1 ? 'the $name' : '$n of the $name';
      box = Choosing('Throw away $what?', const ['No', 'Yes'], (i) {
        if (i == 0) return again();
        team.take(id, n);
        say(['You threw away $what.'], then: again);
      }, back: again);
    }

    if (have == 1) return ask(1);
    box = Counting('Throw away how many?', have, ask, back: again);
  }

  void _askSave() => box = Choosing('Save the game?', const ['Yes', 'No'], (i) {
    if (i == 1) return;
    if (_savedGame == null || _savedGame == game) return _save();
    box = Choosing(
      'There is a save of another game. Save over it?',
      const ['No', 'Yes'],
      (i) {
        if (i == 1) _save();
      },
      back: () {},
    );
  }, back: () {});

  void _save() {
    bool? went;
    (keeps?.call(toKeep()) ?? Future.value(false)).then(
      (ok) => went = ok,
      onError: (Object _) => went = false,
    );
    _acts.add((dt) => went != null);
    _do(() {
      if (went!) _savedGame = game;
      say(went! ? gameSaved : notSaved);
    });
  }

  void _name(String question, List<String> ready, void Function(String) then) {
    box = Choosing(question, ['My own', ...ready], chosen: 1, (i) {
      if (i > 0) return then(ready[i - 1]);
      box = Spelling(question, then);
    });
  }

  /// The places there are, by name.
  final Map<String, Place> places;

  /// How those out of doors join.
  final List<(End, End)> ways;
  final GameClock clock;
  final double walks, runs;

  late Place place;
  late Walker you;

  var story = Story();

  /// How long the phone has been ringing (null: it is not).
  double? ringing;

  /// What you do on the telephone now, and for how long (null: nothing).
  Phoning? phoning;
  double phoned = 0;

  /// Off its cradle, in your hand.
  bool get handsetUp => switch (phoning) {
    null => false,
    Phoning.pickUp => phoned >= phoneMoves.take,
    Phoning.listen => true,
    Phoning.hangUp => phoned < phoneMoves.back,
  };

  /// Seconds: your picking it up and hanging it up, when in them the handset
  /// leaves the phone and is back; where you stand for it (null: where you
  /// are). The view sets them, from your own moves.
  ({
    double pickUp,
    double take,
    double hangUp,
    double back,
    ({double x, double z, double facing})? at,
  })
  phoneMoves = (pickUp: 1, take: 0.5, hangUp: 1, back: 0.5, at: null);

  /// Seconds: getting up from the log, until a thing is in your hand and the
  /// giving over, and sitting down again. The view sets them, from the moves.
  ({double up, double hands, double over, double down}) giving = (
    up: 2,
    hands: 1,
    over: 2,
    down: 2,
  );

  /// How black the picture is, 0 to 1.
  double black = 1;

  /// What happens once it is black: you are put down elsewhere, in the place
  /// named.
  (String, void Function())? _going;

  /// The place you are on your way into (null: none).
  String? get leads => _going?.$1;

  /// Whether a place can be gone into, and be seen (null: all can, always).
  /// Until it can it stays black.
  bool Function(String place)? ready;

  /// All of place [p] has been read, or from now on only its marks.
  void take(Place p) {
    places[p.id] = p;
    if (p.id == place.id) _put(p.id, you.x, you.y, you.z, you.facing);
  }

  /// A way out that did not let you through: nothing until you are off it.
  String? _spent;

  static const fadeTime = 0.3;

  void _stand(String id, String at) {
    final s = places[id]!.spot(at)!;
    _put(id, s.x, s.y, s.z, s.facing);
  }

  void _put(String id, double x, double y, double z, double facing) {
    if (ready != null && !places[id]!.whole) {
      _going = (id, () => _put(id, x, y, z, facing));
      black = 1;
      you.speed = 0;
      return;
    }
    place = places[id]!;
    you = Walker(
      place.solids,
      x: x,
      y: y,
      z: z,
      facing: facing,
      keepsOff: place.waters.isEmpty ? null : place.deep,
      step: place.outdoor
          ? 0.3
          : place.climbs
          ? 0.22
          : 0.06,
      walks: walks,
      runs: runs,
    );
    follower
      ?..through(you)
      ..settle(you, place);
    _looked = null;
    _spent = null;
    leap = _its = null;
    // The first time down, the phone rings.
    if (id == 'home_downstairs' && !story.momCalled) ringing = 0;
  }

  /// Puts you in place [id] at its spot [at], as it is.
  void goTo(String id, String at) {
    _watched = null;
    _stand(id, at);
  }

  void say(List<String> pages, {void Function()? then}) =>
      box = Saying([for (final p in pages) named(p)], then: then);

  void advance(double dt, Wish w) {
    if (!_dark) played += dt;
    if (_going case (final to, final arrive)) {
      you.speed = 0;
      black = math.min(1, black + dt / fadeTime);
      if (black == 1 && (ready?.call(to) ?? true)) {
        _going = null;
        arrive();
      }
      return;
    }
    if (!_dark) {
      if (black < 1 || (ready?.call(place.id) ?? true)) {
        black = math.max(0, black - dt / fadeTime);
      } else if (box == null) {
        you.speed = 0;
        return;
      }
    }
    if (ringing case final r?) ringing = r + dt;
    if (box case final b?) {
      you.speed = 0;
      if (w.menu && identical(b, _menu)) {
        box = null;
        return;
      }
      answer(b, dt, w);
      return;
    }
    regarding = null;
    if (leap != null) return _falls(dt);
    if (_acts.isNotEmpty) {
      you.speed = 0;
      follower?.advance(
        dt,
        _lead,
        facing: you.facing,
        place: place,
        walker: you,
      );
      if (follower case final f? when !f.hidden && _watched is Warden) {
        _offOthers(f);
      }
      final r = _who('rival');
      rivalsOwn?.advance(dt, (x: r.x, y: r.y, z: r.z, speed: r.speed));
      if (_acts.first(dt)) _acts.removeAt(0);
      return;
    }
    if (w.menu && black == 0) return _openMenu();
    if (w.use) {
      if (_someone case final p?) return _talk(p);
      final t = place.before(you.x, you.y, you.z, you.facing, _says);
      if (t != null) return _look(t);
    }
    if (_overBank(w)) return;
    final (x, z) = (you.x, you.z);
    you.advance(dt, w.x, w.z, run: w.run);
    _apart();
    final dx = you.x - x, dz = you.z - z;
    if (follower case final f?) {
      f.advance(dt, _lead, facing: you.facing, place: place, walker: you);
      if (!f.hidden && dt > 0) {
        f.aside(you.x, you.z, you.facing, dt);
        _offOthers(f);
      }
    }
    if (_edge() || _challenge() || _called() || _spotted()) return;
    if (_crosses() || _shut()) return;
    final gone = math.sqrt(dx * dx + dz * dz);
    if (_wearsOff(gone) || _grass(gone)) return;
    _doors();
  }

  /// On your way down over a bank (null: you are not).
  Leap? leap;

  /// The one that follows comes down with you: from where, to where (null: it
  /// is put down beside you after).
  Leap? _its;

  /// Over the edge of a bank: down you go.
  bool _overBank(Wish w) {
    final push = math.sqrt(w.x * w.x + w.z * w.z);
    if (push < 0.2) return false;
    for (final b in place.banks) {
      final f = b.under(you.x, you.y, you.z, w.x / push, w.z / push);
      if (f == null) continue;
      final (x, z) = place.solids.pushOut(
        f.x + f.dx * 0.8,
        f.z + f.dz * 0.8,
        Walker.radius,
        f.y + you.step,
        f.y + Walker.tall,
      );
      final y = place.solids.floorBelow(x, z, f.y + 0.6)?.y;
      if (y == null) continue;
      final to = leap = Leap(you.x, you.y, you.z, x, y, z);
      you.speed = 0;
      _its = null;
      if (follower case final own? when !own.hidden) {
        final at = own.landing((x: x, y: y, z: z, speed: 0), to.facing, place);
        if (at case (final x, final y, final z)) {
          _its = Leap(own.x, own.y, own.z, x, y, z);
        }
      }
      return true;
    }
    return false;
  }

  void _falls(double dt) {
    final l = leap!..t += dt;
    final (x, y, z) = l.at;
    you
      ..x = x
      ..y = y
      ..z = z
      ..speed = 0
      ..facing = Walker.turned(you.facing, l.facing, dt * 14);
    if (_its case final its?) {
      its.t = l.t;
      final (x, y, z) = its.at;
      final k = its.gone;
      final far = math.sqrt(
        math.pow(its.toX - its.x, 2) + math.pow(its.toZ - its.z, 2),
      );
      follower!
        ..x = x
        ..y = y + 1.2 * k * (1 - k)
        ..z = z
        ..speed = k > 0 && k < 1 ? far / Leap.air : 0
        ..facing = Walker.turned(follower!.facing, its.facing, dt * 14);
    }
    if (!l.over) return;
    you.facing = l.facing;
    if (follower case final f?) {
      if (_its case final its?) {
        f.lands(its.toX, its.toY, its.toZ, l.facing);
      } else {
        f
          ..through(you)
          ..settle(you, place);
      }
    }
    leap = _its = null;
  }

  /// What follows you goes through nobody else either.
  void _offOthers(Follower f) {
    for (final p in people) {
      if (p.place != place.id) continue;
      final (px, pz) = p is Sleeper ? p.near(f.x, f.z) : (p.x, p.z);
      final dx = f.x - px, dz = f.z - pz, room = f.wide / 2 + 0.25;
      final d = math.sqrt(dx * dx + dz * dz);
      if (d > room || d < 1e-6) continue;
      f
        ..x = px + dx / d * room
        ..z = pz + dz / d * room;
    }
    final r = math.min(0.5, f.wide / 2);
    final (x, z) = place.solids.pushOut(f.x, f.z, r, f.y + 0.3, f.y + 1);
    final (ix, iz) = place.solids.within(x, z, f.wide / 2);
    f
      ..x = ix
      ..z = iz;
  }

  /// Nobody walks through anybody.
  void _apart() {
    for (final p in people) {
      if (p.place != place.id) continue;
      final (px, pz) = p.near(you.x, you.z);
      final dx = you.x - px, dz = you.z - pz;
      final d = math.sqrt(dx * dx + dz * dz);
      if (d > p.room || d < 1e-6) continue;
      final (ox, oz) = place.solids.pushOut(
        px + dx / d * p.room,
        pz + dz / d * p.room,
        Walker.radius,
        you.y + you.step,
        you.y + Walker.tall,
      );
      final (x, z) = place.solids.within(ox, oz, Walker.radius);
      you
        ..x = x
        ..z = z;
    }
  }

  /// Who is right before you (null: nobody).
  Someone? get _someone {
    for (final p in people) {
      if (p.place != place.id) continue;
      final (px, pz) = p is Sleeper ? p.near(you.x, you.z) : (p.x, p.z);
      final dx = px - you.x, dz = pz - you.z;
      final d = math.sqrt(dx * dx + dz * dz);
      final ahead = (dx * math.sin(you.facing) + dz * math.cos(you.facing)) / d;
      if (d < p.reach && ahead > 0.6) return p;
    }
    return null;
  }

  /// What someone is called in the text box.
  String nameOf(Someone p) => switch (p) {
    Warden(:final name) => name,
    Someone(id: 'professor') => 'Professor',
    Someone(id: 'rival_sister') => "${story.rival}'s sister",
    Someone(id: 'road_walker') => hiker,
    Someone(id: 'road_jumper') => jumper,
    Someone(:final id) when townsfolk.containsKey(id) => townsfolk[id]!.$1,
    _ => story.rival,
  };

  /// Whoever has just seen you: a mark over them.
  Someone? startled;

  /// Another Warden sees you: they come up to you, and you fight.
  bool _spotted() {
    if (team.first == null) return false;
    for (final p in people) {
      if (p is! Warden || !p.sees(you, place)) continue;
      you.speed = 0;
      _do(() => _watched = p);
      // (The mark, once they are in the picture.)
      _wait(0.5);
      _do(() => startled = p);
      _wait(0.9);
      _do(() => startled = null);
      final dx = p.x - you.x, dz = p.z - you.z;
      final d = math.sqrt(dx * dx + dz * dz);
      if (d > 1.15) {
        final x = you.x + dx / d * 1.15, z = you.z + dz / d * 1.15;
        _acts.add((dt) => p.goTo(x, z, dt, walks, place));
      }
      _fights(p);
      return true;
    }
    return false;
  }

  /// You face each other, they have their say, and it is on.
  void _fights(Warden p) {
    _acts.add((dt) {
      final to = math.atan2(p.x - you.x, p.z - you.z);
      you.facing = Walker.turned(you.facing, to, dt * 10);
      return p.turnTo(you.x, you.z, dt) && math.cos(you.facing - to) > 0.999;
    });
    _say([for (final l in p.before) '${p.name}: $l']);
    _do(() => _watched = null);
    _darken(0.5);
    _do(() {
      final [first, ...others] = p.team();
      fight = (
        mine: team.first!,
        theirs: first,
        wild: false,
        warden: p,
        others: others,
      );
    });
    _acts.add((dt) => fight == null);
  }

  void _wait(double seconds) {
    var gone = 0.0;
    _acts.add((dt) => (gone += dt) >= seconds);
  }

  void _talk(Someone p) {
    _looked = null;
    if (p is Warden) {
      if (!p.beaten && team.first != null) return _fights(p);
      _acts.add((dt) => p.turnTo(you.x, you.z, dt));
      return _say([for (final l in p.after) '${p.name}: $l']);
    }
    if (p is Sleeper) return say(sleeping);
    if (p is! Sitter) _acts.add((dt) => p.turnTo(you.x, you.z, dt));
    if (p.id == 'road_walker' && !story.gifted) return _gift();
    switch (p.id) {
      case 'heal_keeper':
        return _do(() => _heal(p));
      case 'shop_clerk':
        return _do(_trade);
      case 'town2_healer':
        return _do(
          () => box = Choosing(askWildOnes, const ['Yes', 'No'], (i) {
            say(i == 0 ? _linesOf(p) : noWildOnes);
          }),
        );
      case 'rival_sister' when story.journal && !story.map:
        return _mapFor();
      case 'professor' when story.parcel && !story.journal:
        return _deliver(p);
      case final id when townsfolk.containsKey(id):
        return _say(_linesOf(p));
    }
    _say(switch (p.id) {
      'road_walker' => hikerAfter,
      'road_jumper' => jumperSays,
      'rival_sister' when story.map => sisterDone,
      'rival_sister' => story.won == null ? sisterBefore : sisterAfter,
      'professor' when story.journal => outThere,
      'professor' when story.won != null => keepFighting,
      'professor' when story.partner != null => letItFight,
      'professor' when story.offered => notYet,
      'professor' => offer,
      'rival' when story.partner != null => rivalProud,
      'rival' when story.offered => rivalWaits,
      _ => rivalBefore,
    });
    if (p.id == 'professor') _do(() => story.offered = true);
  }

  /// A potion, once (kept for you while your bag is full).
  void _gift() {
    _say(hikerGives);
    _do(() {
      if (!team.put('potion')) return say(hikerWaits);
      story.gifted = true;
      // Up from the log, it is put in your hand, and down again.
      final p = _who('road_walker')..doing = 'benchUp';
      final sat = p.facing;
      _watched = p;
      _wait(giving.up);
      _do(() => p.doing = 'idle');
      _acts.add((dt) => p.turnTo(you.x, you.z, dt));
      _do(
        () => p
          ..doing = 'giveItem'
          ..gives = 'potion',
      );
      _wait(giving.hands);
      _do(() {
        p.gives = null;
        say(hikerGave);
      });
      _wait(giving.over - giving.hands);
      _do(() {
        p.doing = 'idle';
        _watched = null;
      });
      _acts.add((dt) => p.turnTo(p.x + math.sin(sat), p.z + math.cos(sat), dt));
      _do(() => p.doing = 'benchSit');
      _wait(giving.down);
      _do(() {
        p
          ..doing = null
          ..facing = sat;
      });
    });
  }

  List<String> _linesOf(Someone p) {
    final (name, lines) = townsfolk[p.id]!;
    return [for (final l in lines) '$name: $l'];
  }

  /// [p] does [move] with their hands, for as long as that takes.
  void _hands(Someone p, String move) {
    _do(() => p.doing = move);
    _wait(giving.over);
    _do(() => p.doing = null);
  }

  /// In a healing house: yours are healed for free, and you wake up here from
  /// now on.
  void _heal(Someone p) => say(
    healWelcome,
    then: () {
      _watched = p;
      box = Choosing(askHeal, const ['Yes', 'No'], (i) {
        if (i == 1) return say(healBye, then: () => _watched = null);
        say(healTakes);
        _hands(p, 'receiveItem');
        _do(() {
          team.rest();
          story.healedAt = place.id;
        });
        _hands(p, 'giveItem');
        _say([...healDone, ...healBye]);
        _do(() => _watched = null);
      });
    },
  );

  /// What a shop has, in its order ([_gone]: none left).
  static const stock = {
    'store_inside': [
      'ball', 'antidote', 'paralysisCure', 'burnCure', 'potion', //
      'cookie', 'candyBar', 'glowCap', 'inkCap', //
      'drinkAttack', 'drinkDefence', 'drinkSpeed', //
      'floppy_headbutt', 'floppy_mudSlap', 'floppy_doubleKick', //
      'tape_lullaby', 'tape_shriek', 'video_nightGrip', 'video_bite', //
      'fastWatch', 'luckyDice', 'sneaker', 'statuette', //
      'battery', 'frozenPint', 'seaShell', 'oldBook', //
    ],
  };
  static const _gone = {
    'store_inside': {'potion'},
  };

  /// The clerk: sells nothing until the parcel is where it belongs.
  void _trade() {
    final p = _who('shop_clerk');
    if (!story.parcel) return _errand(p);
    if (!story.journal) return say(clerkWaits);
    _watched = p;
    void done() => say(clerkBye, then: () => _watched = null);
    box = Choosing(askTrade, const [buys, sells, leaves], (i) {
      switch (i) {
        case 0:
          _buy();
        case 1:
          _sell();
        default:
          done();
      }
    }, back: done);
  }

  void _buy([int on = 0]) {
    final all = stock[place.id]!, none = _gone[place.id] ?? const {};
    box = Listing(
      [
        for (final k in all)
          (
            what: items[k]!.name,
            much: none.contains(k) ? 'sold out' : dollars(items[k]!.price),
            dull: none.contains(k),
          ),
        (what: closes, much: '', dull: false),
      ],
      (i) => [
        i == all.length ? 'Close the list.' : items[all[i]]!.about,
        'Money: ${dollars(team.money)}',
      ].join('\n'),
      (i) {
        if (i == all.length) return _trade();
        final k = all[i], price = items[k]!.price, room = team.room(k);
        void again() => _buy(i);
        if (none.contains(k)) return say(soldOut, then: again);
        if (room == 0) return say(noRoom, then: again);
        if (team.money < price) return say(tooDear, then: again);
        box = Counting(
          howMany,
          math.min(room, team.money ~/ price),
          (n) => _agreed(askBuy, n * price, () {
            team
              ..put(k, n)
              ..money -= n * price;
            say(bought, then: again);
          }, again),
          back: again,
        );
      },
      chosen: on,
      back: _trade,
      things: [...all, null],
    );
  }

  void _sell([int on = 0]) {
    final all = [
      for (final k in team.bag.keys)
        if (items[k]!.price > 0) k,
    ];
    if (all.isEmpty) return say(nothingToSell, then: _trade);
    // (For half of what it costs.)
    int worth(String k) => items[k]!.price ~/ 2;
    box = Listing(
      [
        for (final k in all)
          (
            what: '${items[k]!.name} x${team.bag[k]}',
            much: dollars(worth(k)),
            dull: false,
          ),
        (what: closes, much: '', dull: false),
      ],
      (i) => [
        i == all.length ? 'Close the list.' : items[all[i]]!.about,
        'Money: ${dollars(team.money)}',
      ].join('\n'),
      (i) {
        if (i == all.length) return _trade();
        final k = all[i];
        void again() => _sell(i);
        void ask(int n) => _agreed(askSell, n * worth(k), () {
          team
            ..take(k, n)
            ..money += n * worth(k);
          say(sold, then: again);
        }, again);
        if (team.bag[k] == 1) return ask(1);
        box = Counting(howMany, team.bag[k]!, ask, back: again);
      },
      chosen: math.min(on, all.length),
      back: _trade,
      things: [...all, null],
    );
  }

  void _agreed(
    String question,
    int much,
    void Function() yes,
    void Function() no,
  ) => box = Choosing(
    question.replaceAll('{much}', dollars(much)),
    const ['Yes', 'No'],
    (i) => i == 0 ? yes() : no(),
    back: no,
  );

  /// The first time in the shop with a partner: you are called over, and given
  /// the parcel for the professor.
  bool _called() {
    if (place.id != 'store_inside' || story.parcel || black > 0) return false;
    if (story.partner == null) return false;
    final p = _who('shop_clerk');
    you.speed = 0;
    follower?.speed = 0;
    _do(() => _watched = p);
    _say(clerkCalls.sublist(0, 1));
    _do(() => _watched = null);
    // (Over to the counter, before the clerk.)
    final (x, z) = _counter;
    var gone = 0.0;
    _acts.add((dt) => (gone += dt) > 6 || !_walkYou(x, z, dt));
    _acts.add((dt) {
      final to = math.atan2(p.x - you.x, p.z - you.z);
      you
        ..speed = 0
        ..facing = Walker.turned(you.facing, to, dt * 10);
      return math.cos(you.facing - to) > 0.999;
    });
    _do(() => _errand(p, called: true));
    return true;
  }

  static const _counter = (1.05, 1.9);

  void _errand(Someone p, {bool called = false}) {
    say(called ? clerkCalls.sublist(1) : clerkCalls);
    _do(() {
      _watched = p
        ..doing = 'giveItem'
        ..gives = 'parcel';
    });
    _wait(giving.hands);
    _do(() {
      p.gives = null;
      team.put('parcel');
      story.parcel = true;
      say(gotParcel);
    });
    _wait(giving.over - giving.hands);
    _do(() => p.doing = _watched = null);
    _say(clerkWaits);
  }

  /// The parcel is where it belongs: a journal for each of you.
  void _deliver(Someone p) {
    final r = _who('rival'), lab = place;
    _say(parcelAsks);
    _do(() {
      team.take('parcel');
      say(parcelGiven);
    });
    _say(parcelThanks);
    // Your rival comes in, and up to the professor at the other side of you.
    final lane = you.x < 0 ? 1.0 : -1.0;
    final z = you.z.clamp(p.z + 0.4, 1.4);
    _do(() {
      final s = lab.spot('start_0')!;
      r
        ..place = lab.id
        ..x = s.x
        ..y = s.y
        ..z = s.z
        ..facing = math.pi;
      _watched = r;
    });
    _wait(0.5);
    _say(rivalComes);
    _acts
      ..add((dt) => r.goTo(lane, 1.9, dt, walks, lab))
      ..add((dt) => r.goTo(lane, z, dt, walks, lab))
      ..add((dt) => r.turnTo(p.x, p.z, dt));
    _do(() => _watched = null);
    _say(rivalAsks);
    _say(journalGives);
    _do(() {
      story.journal = true;
      say(gotJournal);
    });
    _say(journalWhy);
    _say(rivalBoasts);
    _acts
      ..add((dt) => r.goTo(lane, 1.9, dt, walks, lab))
      ..add((dt) => r.goTo(0, 3.9, dt, walks, lab));
    _do(() => r.place = '');
  }

  /// The town map, once (never too much to carry).
  void _mapFor() {
    _say(sisterMap);
    _do(() {
      team.put('townMap');
      story.map = true;
      say(gotMap);
    });
  }

  /// In a healing house: yours that are stored, one out or one in.
  void _store() =>
      box = Choosing(askStorage, const [takeOut, putIn, closes], (i) {
        switch (i) {
          case 0:
            _takeOut();
          case 1:
            _putIn();
        }
      }, back: () {});

  void _takeOut([int on = 0]) {
    final all = team.storage;
    if (all.isEmpty) return say(storageEmpty, then: _store);
    box = Listing(
      [
        ...monsterRows(all),
        (what: closes, much: '', dull: false), //
      ],
      (i) => i == all.length ? 'Close the list.' : stateOf(all[i]),
      (i) {
        if (i == all.length) return _store();
        if (team.mine.length == Team.most) {
          return say(sixAlready, then: () => _takeOut(i));
        }
        team.mine.add(all.removeAt(i));
        _takeOut(i);
      },
      chosen: math.min(on, all.length),
      back: _store,
    );
  }

  void _putIn([int on = 0]) {
    final all = team.mine;
    box = Listing(
      [
        ...monsterRows(all),
        (what: closes, much: '', dull: false), //
      ],
      (i) => i == all.length ? 'Close the list.' : stateOf(all[i]),
      (i) {
        if (i == all.length) return _store();
        if (!all.any((m) => m.up && !identical(m, all[i]))) {
          return say(needsOne, then: () => _putIn(i));
        }
        team.storage.add(all.removeAt(i));
        _follows();
        _putIn(i);
      },
      chosen: math.min(on, all.length),
      back: _store,
    );
  }

  void _do(void Function() that) => _acts.add((_) {
    that();
    return true;
  });
  void _say(List<String> pages) => _do(() => say(pages));

  /// Out of town with no partner: the professor comes running.
  bool _edge() {
    if (place.id != 'town' || story.partner != null) return false;
    if (you.z > -14 && you.x > -44) return false;
    final p = _who('professor');
    final back = you.z <= -14 ? (0.0, 1.0) : (1.0, 0.0);
    double x(double far) => you.x + back.$1 * far;
    double z(double far) => you.z + back.$2 * far;
    p
      ..place = 'town'
      ..x = x(13)
      ..z = z(13)
      ..y = place.solids.floorBelow(x(13), z(13), you.y + 2)?.y ?? you.y;
    you.speed = 0;
    follower?.speed = 0;
    // (A step to the side: he is not to stand in front of you.)
    final side = 0.75 * back.$2;
    _acts
      ..add((dt) => p.goTo(x(1.1) + side, z(1.1), dt, runs, place))
      ..add((dt) {
        you.facing = Walker.turned(
          you.facing,
          math.atan2(p.x - you.x, p.z - you.z),
          dt * 10,
        );
        return p.turnTo(you.x, you.z, dt) &&
            math.cos(you.facing - math.atan2(p.x - you.x, p.z - you.z)) > 0.99;
      });
    _say(stopThere);
    _do(() {
      final s = places['lab_inside']!.spot('npc_0')!;
      p
        ..place = 'lab_inside'
        ..x = s.x
        ..y = s.y
        ..z = s.z
        ..facing = s.facing;
      _going = ('lab_inside', () => _stand('lab_inside', 'start_0'));
    });
    // Brought in, he speaks at once.
    _acts.add((dt) {
      final near = 0.9;
      return you.z <= near || !_walkYou(0, near, dt);
    });
    _do(() => you.speed = 0);
    if (!story.offered) _say(offer);
    _do(() => story.offered = true);
    return true;
  }

  /// On your way out of the lab with your partner: your rival's fight.
  bool _challenge() {
    if (place.id != 'lab_inside' || story.rivals == null) return false;
    if (story.won != null || you.z < 2.1 || you.x.abs() > 1.6) return false;
    final r = _who('rival'), lab = place;
    final x = you.x, z = you.z;
    you.speed = 0;
    _do(() => _watched = r);
    _acts.add((dt) => r.turnTo(x, z, dt));
    _say([rivalStops.first]);
    _acts
      ..add((dt) => r.goTo(r.x, 1.1, dt, walks, lab))
      ..add((dt) => r.goTo(x - 1.1, z - 0.5, dt, walks, lab))
      ..add((dt) {
        you.facing = Walker.turned(
          you.facing,
          math.atan2(r.x - you.x, r.z - you.z),
          dt * 10,
        );
        return r.turnTo(x, z, dt);
      });
    _do(() => _watched = null);
    _say([rivalStops.last]);
    _darken(0.5);
    _do(
      () => fight = (
        mine: team.first!,
        theirs: Monster(story.rivals!, 5, spark: 8),
        wild: false,
        warden: null,
        others: const [],
      ),
    );
    _acts.add((dt) => fight == null);
    _do(() => say(story.won! ? rivalLost : rivalWon));
    _say(rivalLeaves);
    // Round you and out, their monster behind them.
    _acts
      ..add((dt) => r.goTo(x - 1.1, 3.2, dt, walks, lab))
      ..add((dt) => r.goTo(0, 3.9, dt, walks, lab));
    _do(() {
      r.place = '';
      rivalsOwn = null;
    });
    return true;
  }

  /// As it is once both have picked: for tests and films from there.
  void picked(String mine) {
    final lab = places['lab_inside']!, r = _who('rival'), his = beats(mine);
    final t = lab.thing('$partnerSpot${partners.indexOf(his) + 1}')!;
    story
      ..offered = true
      ..partner = mine
      ..rivals = his
      ..won = null;
    team = Team()..add(Monster(mine, 5));
    _note();
    follower = Follower(mine, you.x, you.y, you.z, you.facing)..hidden = true;
    rivalsOwn = Follower(his, t.x, t.top, t.z, 0);
    r
      ..place = 'lab_inside'
      ..x = t.x
      ..z = t.z + 0.85
      ..facing = math.pi;
  }

  void _darken(double seconds) {
    _do(() => _dark = true);
    _acts.add((dt) => (black = math.min(1, black + dt / seconds)) == 1);
  }

  /// Walks you towards ([x], [z]). False: there, or no further.
  bool _walkYou(double x, double z, double dt) {
    final dx = x - you.x, dz = z - you.z;
    final d = math.sqrt(dx * dx + dz * dz);
    if (d < 0.05) return false;
    you.advance(dt, dx / d, dz / d);
    return you.speed > 0.05;
  }

  /// Which of the three (left to right from the lab's door) stands on [spot] (null: it is taken, or no such).
  String? partnerOn(String spot) {
    if (!spot.startsWith(partnerSpot)) return null;
    final k = partners[int.parse(spot.substring(partnerSpot.length)) - 1];
    return k == story.partner || k == story.rivals ? null : k;
  }

  /// The one of the three you are being asked about (null: none).
  String? regarding;

  void _lookAtPartner(String kind) {
    final name = kinds[kind]!.name;
    List<String> it(List<String> l) => _it(l, kind);
    if (story.partner != null) {
      return say(it(staysHere));
    }
    if (!story.offered) return say(it(looksBack));
    regarding = kind;
    say(
      ['The $name. ${kinds[kind]!.about}'],
      then: () =>
          box = Choosing(it([askTake]).single, const ['Yes', 'No'], (i) {
            if (i == 0) _take(kind);
          }),
    );
  }

  static List<String> _it(List<String> said, String kind) => [
    for (final l in said) l.replaceAll('{it}', kinds[kind]!.name),
  ];

  void _take(String kind) {
    final lab = place, r = _who('rival'), his = beats(kind);
    ({double x, double y, double z}) stand(String k) {
      final t = lab.thing('$partnerSpot${partners.indexOf(k) + 1}')!;
      return (x: t.x, y: t.top, z: t.z);
    }

    final at = stand(kind), to = stand(his);
    final own = Monster(kind, 5);
    say(
      _it(taken, kind),
      then: () =>
          box = Choosing(_it([askName], kind).single, const ['Yes', 'No'], (i) {
            if (i == 1) return;
            box = Spelling(whatName, (n) => own.called = n);
          }, back: () {}),
    );
    story.partner = kind;
    team.add(own);
    _note();
    follower = Follower(kind, at.x, at.y, at.z, 0);
    _acts.add((dt) => r.turnTo(to.x, to.z, dt));
    _say(rivalPicks);
    _do(() => _watched = r);
    _acts
      ..add((dt) => r.goTo(r.x, 1.5, dt, walks, lab))
      ..add((dt) => r.goTo(to.x, 1.5, dt, walks, lab))
      ..add((dt) => r.goTo(to.x, to.z + 0.85, dt, walks, lab));
    _do(() {
      story.rivals = his;
      rivalsOwn = Follower(his, to.x, to.y, to.z, 0);
    });
    _do(() => say(rivalGot));
    _do(() => _watched = null);
  }

  /// Over the end of the road: on into the next area, as far to that side of
  /// the road as you were, and going the same way along it. (So back again you
  /// are where you left.)
  bool _crosses() {
    if (!place.outdoor) return false;
    for (final (a, b) in ways) {
      for (final (here, there) in [(a, b), (b, a)]) {
        if (here.place != place.id) continue;
        final next = places[there.place], s = place.spot(here.spot);
        final to = next?.spot(there.spot);
        if (next == null || s == null || to == null) continue;
        final o = here.out, x = you.x - s.x, z = you.z - s.z;
        // (To the right of one walking out.)
        final side = z * o.dx - x * o.dz;
        if (x * o.dx + z * o.dz < 0 || side.abs() > roads.roadReach) continue;
        final (ix, iz) = (-there.out.dx, -there.out.dz);
        final turned = you.facing - math.atan2(o.dx, o.dz);
        _going = (
          next.id,
          () {
            final (x, z) = places[next.id]!.solids.pushOut(
              to.x + ix * roads.roadIn - iz * side,
              to.z + iz * roads.roadIn + ix * side,
              Walker.radius,
              to.y + 0.3,
              to.y + Walker.tall,
            );
            _put(next.id, x, to.y, z, math.atan2(ix, iz) + turned);
          },
        );
        return true;
      }
    }
    return false;
  }

  /// At an end of the road with nothing beyond it: no further, and told so
  /// (again once you have gone away from it).
  bool _shut() {
    for (final e in roads.closed) {
      final s = e.place == place.id ? place.spot(e.spot) : null;
      if (s == null) continue;
      final o = e.out;
      final past = (you.x - s.x) * o.dx + (you.z - s.z) * o.dz;
      if (past < -2) _told = false;
      if (past < 0) continue;
      you
        ..x -= o.dx * past
        ..z -= o.dz * past;
      if (_told) return false;
      _told = true;
      you.speed = 0;
      follower?.speed = 0;
      say(roadClosed);
      return true;
    }
    return false;
  }

  bool _told = false;

  /// Where a road leaves the area is no door: [_crosses] and [_shut] see to
  /// it.
  bool _roadsEnd(Spot s) => [
    for (final (a, b) in ways) ...[a, b],
    ...roads.closed,
  ].any((e) => e.place == place.id && e.spot == s.name);

  Spot? get _doorway => place.spots
      .where((s) => s.to != null && !_roadsEnd(s))
      .where((s) => s.holds(you.x, you.y, you.z))
      .firstOrNull;

  void _doors() {
    final d = _doorway;
    if (d == null) {
      _spent = null;
      return;
    }
    if (d.name == _spent) return;
    _spent = d.name;
    final stay = _stay(d);
    if (stay != null) return say(stay);
    final to = places.values.where((p) => p.called == d.to).firstOrNull;
    if (to == null) {
      // (A door that is locked.)
      final shut = things[place.id]?[d.name];
      if (shut != null) say(shut);
      return;
    }
    final at = comesOut[(place.id, to.id)] ?? 'start_0';
    _going = (to.id, () => _stand(to.id, at));
  }

  /// What keeps you from going out by [d] (null: nothing).
  List<String>? _stay(Spot d) => switch (place.id) {
    'home_bedroom' when !story.clockSet => clockStopped,
    'home_downstairs' when ringing != null => phoneFirst,
    'lab_inside' when story.offered && story.partner == null => notOutYet,
    _ => null,
  };

  bool _says(Thing t) =>
      isClock(t.name) ||
      partnerOn(t.name) != null ||
      (things[place.id]?.containsKey(t.name) ?? false);

  /// Your own bedroom: its bed, clock and computer do more than others'.
  bool get _yours => place.id == 'home_bedroom';

  /// What is right before you to look at (null: nothing).
  Thing? get before => box == null && _going == null && !acting
      ? place.before(you.x, you.y, you.z, you.facing, _says)
      : null;

  /// What you are reading or being told about (null: nothing).
  Thing? get lookedAt => box == null ? null : _looked;
  Thing? _looked;

  void _look(Thing t) {
    _looked = t;
    if (_yours && t.name == wallClock) return _lookAtClock();
    if (isClock(t.name)) return say(["It's ${clock.said}."]);
    if (partnerOn(t.name) case final k?) return _lookAtPartner(k);
    if (_yours && t.name == bed && team.mine.isNotEmpty) return _lieDown(t);
    if (_yours && t.name == computer && !story.potionFound) {
      return _findPotion(t);
    }
    if (t.name == terminal && team.mine.isNotEmpty) {
      return say(things[place.id]![t.name]!, then: _store);
    }
    if (t.name == phone && ringing != null) return _answerPhone(t);
    say(things[place.id]![t.name]!);
  }

  void _answerPhone(Thing t) {
    final m = phoneMoves, at = m.at;
    final to = at?.facing ?? math.atan2(t.x - you.x, t.z - you.z);
    if (at != null) {
      // (Over to it: it may be round the corner of the table.)
      var gone = 0.0;
      _acts.add(
        (dt) => (gone += dt) > 2.5 || !_walkYou(at.x, at.z, math.min(dt, 0.03)),
      );
    }
    _acts.add((dt) {
      you.facing = Walker.turned(you.facing, to, dt * 10);
      if (at != null) {
        final k = 1 - math.exp(-10 * dt);
        you
          ..x += (at.x - you.x) * k
          ..z += (at.z - you.z) * k;
      }
      if (1 - math.cos(you.facing - to) > 1e-5) return false;
      you.facing = to;
      return true;
    });
    void begin(Phoning p) => _do(() {
      phoning = p;
      phoned = 0;
    });
    begin(Phoning.pickUp);
    _acts.add((dt) {
      phoned += dt;
      if (phoned >= m.take) ringing = null;
      return phoned >= m.pickUp;
    });
    begin(Phoning.listen);
    _say(momsCall);
    begin(Phoning.hangUp);
    _acts.add((dt) => (phoned += dt) >= m.hangUp);
    _do(() {
      phoning = null;
      story.momCalled = true;
    });
  }

  /// At home everyone rests for free.
  void _lieDown(Thing t) => say(
    things[place.id]![t.name]!,
    then: () => box = Choosing('Rest for a while?', const ['Yes', 'No'], (i) {
      if (i == 1) return;
      _darken(0.8);
      var slept = 0.0;
      _acts.add((dt) => (slept += dt) > 0.8);
      _do(() {
        team.rest();
        _dark = false;
      });
      _acts.add((dt) => black == 0);
      _say(wellRested);
    }),
  );

  void _findPotion(Thing t) {
    // (It stays there if you have no room for it.)
    final got = story.potionFound = team.put('potion');
    say([
      ...things[place.id]![t.name]!,
      ...potionStored,
      ...got ? potionTaken : bagFull,
    ]);
  }

  void _lookAtClock() {
    if (!story.clockSet) {
      say(const ['The clock has stopped.'], then: _setClock);
      return;
    }
    say(
      ["It's ${clock.said}."],
      then: () => box = Choosing('Set the clock?', const ['No', 'Yes'], (i) {
        if (i == 1) _setClock();
      }),
    );
  }

  void _setClock() {
    // (It starts from the time it is.)
    final now = clock.time;
    _ask(now.hour, now.minute);
  }

  void _ask(int hour, int minute) => box = SettingClock(hour, minute, (h, m) {
    box = Choosing(
      '${GameClock.say(h, m)}. Is that right?',
      const ['Yes', 'No'],
      (i) {
        if (i == 1) return _ask(h, m);
        clock.set(h, m);
        story.clockSet = true;
        say(['You set the clock to ${GameClock.say(h, m)}.', 'It ticks.']);
      },
    );
  });
}
