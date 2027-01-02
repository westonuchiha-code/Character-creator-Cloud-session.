/// The game as it is kept: everything read before anything is taken over, so
/// a save that cannot be read changes nothing. Pure Dart.
library;

import '../battle/journal.dart';
import '../battle/monsters.dart';
import '../battle/moves.dart';
import '../battle/team.dart';
import 'story.dart';

typedef Json = Map<String, Object?>;

/// Where someone stands.
typedef Stands = ({
  String place,
  double x,
  double y,
  double z,
  double facing, //
});

Json standing(String place, double x, double y, double z, double facing) => {
  'place': place, 'x': x, 'y': y, 'z': z, 'facing': facing, //
};

double _real(Object? v) {
  final d = (v! as num).toDouble();
  if (!d.isFinite) throw const FormatException('not a number');
  return d;
}

Stands standsOf(Object? v) {
  final m = v! as Map;
  return (
    place: m['place']! as String,
    x: _real(m['x']),
    y: _real(m['y']),
    z: _real(m['z']),
    facing: _real(m['facing']),
  );
}

Json keepStory(Story s) => {
  'clockSet': s.clockSet,
  'momCalled': s.momCalled,
  'you': s.you,
  'rival': s.rival,
  'offered': s.offered,
  'partner': s.partner,
  'rivals': s.rivals,
  'potionFound': s.potionFound,
  'won': s.won,
  'gifted': s.gifted,
  'parcel': s.parcel,
  'journal': s.journal,
  'map': s.map,
  'healedAt': s.healedAt,
};

Story storyOf(Object? v) {
  final m = v! as Map;
  for (final k in [m['partner'], m['rivals']]) {
    if (k != null && !kinds.containsKey(k)) throw FormatException('no $k');
  }
  return Story()
    ..clockSet = m['clockSet']! as bool
    ..momCalled = m['momCalled']! as bool
    ..you = m['you']! as String
    ..rival = m['rival']! as String
    ..offered = m['offered']! as bool
    ..partner = m['partner'] as String?
    ..rivals = m['rivals'] as String?
    ..potionFound = m['potionFound']! as bool
    ..won = m['won'] as bool?
    ..gifted = m['gifted'] == true
    ..parcel = m['parcel'] == true
    ..journal = m['journal'] == true
    ..map = m['map'] == true
    ..healedAt = m['healedAt'] as String?;
}

Json keepMonster(Monster m) => {
  'kind': m.kindId,
  'level': m.level,
  'born': m.born,
  'held': m.held,
  'fond': m.fond,
  'sleeps': m.sleeps,
  'called': m.called,
  'moves': [...m.moveIds],
  'left': [...m.left],
  'learnt': m.learnt,
  'trained': {
    for (final MapEntry(key: s, value: n) in m.trained.entries)
      s?.name ?? 'hp': n,
  },
  // (Worked out as it came to its level: not to be worked out anew.)
  'maxHp': m.maxHp,
  'attack': m.attack,
  'defence': m.defence,
  'speed': m.speed,
  'specialAttack': m.specialAttack,
  'specialDefence': m.specialDefence,
  'hp': m.hp,
  'status': m.status?.name,
};

Monster monsterOf(Object? v) {
  final m = v! as Map;
  final known = (m['moves']! as List).cast<String>();
  final left = (m['left']! as List).cast<int>();
  if (!kinds.containsKey(m['kind']) ||
      known.isEmpty ||
      known.length > Monster.movesMost ||
      left.length != known.length ||
      !known.every(moves.containsKey)) {
    throw const FormatException('no such monster');
  }
  final it = Monster(
    m['kind']! as String,
    m['level']! as int,
    knows: known,
    // (Before there were four of them, one number stood for all.)
    born: m['born'] as int? ?? (m['spark']! as int) * 0x1111,
    held: items.containsKey(m['held']) ? m['held'] as String : null,
  );
  final trained = m['trained']! as Map;
  for (final s in [...it.trained.keys]) {
    it.trained[s] =
        (trained[s?.name ?? 'hp'] ?? trained['special'] ?? 0) as int;
  }
  for (final (i, n) in left.indexed) {
    it.left[i] = n;
  }
  final status = m['status'] as String?;
  return it
    ..called = m['called'] as String?
    ..learnt = m['learnt']! as int
    ..maxHp = m['maxHp']! as int
    ..attack = m['attack']! as int
    ..defence = m['defence']! as int
    ..speed = m['speed']! as int
    ..specialAttack = (m['specialAttack'] ?? it.specialAttack) as int
    ..specialDefence = (m['specialDefence'] ?? it.specialDefence) as int
    ..fond = (m['fond'] ?? it.fond) as int
    ..sleeps = (m['sleeps'] ?? 0) as int
    ..hp = m['hp']! as int
    ..status = status == null ? null : Status.values.byName(status);
}

Json keepJournal(Journal j) => {
  'seen': [...j.seen],
  'caught': [...j.caught],
};

Journal journalOf(Object? v) {
  final m = v! as Map, j = Journal();
  List<String> all(String k) => (m[k]! as List).cast<String>().toList();
  j.seen.addAll(all('seen'));
  j.caught.addAll(all('caught'));
  if (!j.seen.every(kinds.containsKey) || !j.seen.containsAll(j.caught)) {
    throw const FormatException('no such monster');
  }
  return j;
}

Json keepTeam(Team t) => {
  'mine': [for (final m in t.mine) keepMonster(m)],
  'storage': [for (final m in t.storage) keepMonster(m)],
  'money': t.money,
  'spray': t.spray,
  // (In the order it lies in the bag.)
  'bag': [
    for (final MapEntry(key: k, value: n) in t.bag.entries) [k, n],
  ],
};

Team teamOf(Object? v) {
  final m = v! as Map;
  final t = Team()
    ..money = m['money']! as int
    ..spray = _real(m['spray'] ?? 0);
  t.mine.addAll((m['mine']! as List).map(monsterOf));
  t.storage.addAll((m['storage']! as List).map(monsterOf));
  if (t.mine.length > Team.most) throw const FormatException('too many');
  for (final e in m['bag']! as List) {
    final [Object? k, Object? n] = e as List;
    if (!items.containsKey(k)) throw FormatException('no $k');
    t.bag[k! as String] = n! as int;
  }
  return t;
}

/// All of a save, read.
class Saved {
  Saved._(
    this.game,
    this.played,
    this.ahead,
    this.story,
    this.team,
    this.journal,
    this.you,
    this.people,
    this.rivalsOwn,
  );

  /// Bigger once an older game could not read it.
  static const version = 1;

  /// Throws if anything is not as it should be. [places]: those there are.
  factory Saved.of(Object? v, Iterable<String> places) {
    final m = v! as Map;
    if (m['version'] != version) throw const FormatException('version');
    final you = standsOf(m['at']);
    if (!places.contains(you.place)) throw const FormatException('place');
    final his = m['rivalsOwn'];
    final story = storyOf(m['story']), team = teamOf(m['team']);
    if (story.healedAt case final at? when !places.contains(at)) {
      throw const FormatException('place');
    }
    if ((story.partner != null) != team.mine.isNotEmpty) {
      throw const FormatException('partner');
    }
    return Saved._(
      m['game']! as int,
      _real(m['played']),
      Duration(microseconds: m['clockAhead']! as int),
      story,
      team,
      journalOf(m['journal']),
      you,
      {
        for (final MapEntry(key: k, value: p) in (m['people']! as Map).entries)
          k as String: (standsOf(p), (p as Map)['beaten'] == true),
      },
      his == null ? null : standsOf(his),
    );
  }

  /// Which game it is of: each new one has its own number.
  final int game;

  /// Seconds.
  final double played;
  final Duration ahead;
  final Story story;
  final Team team;
  final Journal journal;
  final Stands you;
  final Map<String, (Stands, bool beaten)> people;
  final Stands? rivalsOwn;
}
