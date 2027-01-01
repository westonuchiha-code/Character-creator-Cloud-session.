def ed(p,rs):
    s=open(p).read()
    for a,b in rs:
        assert a in s,(p,a)
        s=s.replace(a,b,1)
    open(p,'w').write(s)
s=open('lib/src/world/world.dart').read()
def r(a,b):
    global s
    assert a in s,a
    s=s.replace(a,b,1)
r("  final story = Story();","  var story = Story();")
r("    _stand('home_bedroom', 'start_0');\n    final lab","    _arrange();\n  }\n\n  /// Everything as it is at the very start.\n  void _arrange() {\n    story = Story();\n    follower = rivalsOwn = null;\n    people.clear();\n    _stand('home_bedroom', 'start_0');\n    final lab")
r("  Follower? follower;\n","""  Follower? follower;

  /// Your rival's behind them.
  Follower? rivalsOwn;

  /// The fight that is on: your monster and theirs (null: none). Whoever
  /// shows it says how it ended with [fought].
  (String, String)? fight;

  void fought({required bool won}) {
    story.won = won;
    fight = null;
    _dark = false;
    black = 1;
  }

  Leader get _lead => (x: you.x, y: you.y, z: you.z, speed: you.speed);

  /// What the others say, with the names picked.
  String named(String t) => t
      .replaceAll('{you}', story.you)
      .replaceAll('{rival}', story.rival)
      .replaceAll('{mine}', kinds[story.partner]?.name ?? '')
      .replaceAll('{theirs}', kinds[story.rivals]?.name ?? '');
""")
r("p.replaceAll('{you}', story.you).replaceAll('{rival}', story.rival)","named(p)")
r("    follower?.advance(dt, you);\n    if (_edge()) return;","    follower?.advance(dt, _lead);\n    if (_edge() || _challenge()) return;")
r("    if (_acts.isNotEmpty) {\n      you.speed = 0;\n","""    if (_acts.isNotEmpty) {
      you.speed = 0;
      follower?.advance(dt, _lead);
      final r = _who('rival');
      rivalsOwn?.advance(dt, (x: r.x, y: r.y, z: r.z, speed: r.speed));
""")
r("    _do(() => story.rivals = his);\n","    _do(() {\n      story.rivals = his;\n      rivalsOwn = Follower(his, to.x, to.y, to.z, 0);\n    });\n")
r("  /// Walks you towards","""  /// On your way out of the lab with your partner: your rival's fight, and
  /// the end.
  bool _challenge() {
    if (place.id != 'lab_inside' || story.rivals == null) return false;
    if (story.won != null || you.z < 2.1 || you.x.abs() > 1.6) return false;
    final r = _who('rival'), lab = place;
    final x = you.x, z = you.z;
    you.speed = 0;
    _do(() => _watched = r);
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
    _do(() => fight = (story.partner!, story.rivals!));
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
    var waited = 0.0;
    _acts.add((dt) => (waited += dt) > 0.8);
    _darken(1.2);
    _say(theEnd);
    _do(() {
      _arrange();
      begin();
    });
    return true;
  }

  void _darken(double seconds) {
    _do(() => _dark = true);
    _acts.add((dt) => (black = math.min(1, black + dt / seconds)) == 1);
  }

  /// Walks you towards""")
open('lib/src/world/world.dart','w').write(s)
ed('lib/src/scene/world_view.dart',[
("      final m = _monsters[k]!, f = world.follower;\n      final yours = f?.kind == k;\n      final here = yours ? !f!.hidden : _shown!.id == 'lab_inside';\n",
"""      final m = _monsters[k]!, his = world.rivalsOwn;
      final f = world.follower?.kind == k
          ? world.follower
          : (his?.kind == k ? his : null);
      final inLab = _shown!.id == 'lab_inside';
      // (The one your rival left with is gone.)
      final here = f == null
          ? inLab && world.story.rivals != k
          : (f == his ? inLab : !f.hidden);
"""),
("      if (!yours) {","      if (f == null) {"),("      if (f!.speed","      if (f.speed")])
ed('lib/src/game/battle_play.dart',[
("  BattlePlay(this.view, Battle battle, {required List<String> opening}) {","  BattlePlay(\n    this.view,\n    Battle battle, {\n    required List<String> opening,\n    this.closing,\n  }) {"),
("  final BattleView view;","  final BattleView view;\n\n  /// What is said when it is over.\n  final List<String> Function(bool won)? closing;\n  bool _closed = false;"),
("  bool get done => !view.busy && battle.over;","  bool get done => !view.busy && battle.over && _closed;"),
("    view.advance(dt);\n  }","    view.advance(dt);\n    if (battle.over && !view.busy && !_closed) {\n      _closed = true;\n      for (final l in closing?.call(battle.won == Side.mine) ?? const []) {\n        view.tell(l, 2);\n      }\n    }\n  }"),
])
ed('lib/src/game/session.dart',[
("  Session(this.view);\n  final WorldView view;","  Session(this.view, [this.arena]);\n  final WorldView view;\n\n  /// Where the fights are shown.\n  final BattleView? arena;"),
("  double get black => battle?.black ?? world.black;","  double get black =>\n      battle == null ? world.black : math.max(battle!.black, _gone);\n\n  /// How dark it is again after the fight.\n  double _gone = 0;"),
("    view.aspect = size.width / size.height;\n    battle?.view.frame(view.aspect, boxes());","    view.aspect = size.width / size.height;\n    _boxes = boxes;\n    battle?.view.frame(view.aspect, boxes());"),
("  double time = 0;\n","""  List<Part> Function() _boxes = () => const [];

  void _fight(String mine, String theirs) {
    final a = arena!..frame(view.aspect, _boxes());
    _gone = 0;
    battle = BattlePlay(
      a,
      Battle(Monster(mine, 5), Monster(theirs, 5)),
      opening: [for (final l in rivalSendsOut) world.named(l), world.named(youSendOut)],
      closing: (won) => [for (final l in won ? youWon : youLost) world.named(l)],
    );
  }

  double time = 0;
"""),
("      b.advance(dt, wish, sideways: right ? 1 : (left ? -1 : 0));\n      return;","""      b.advance(dt, wish, sideways: right ? 1 : (left ? -1 : 0));
      if (world.fight != null && b.done && (_gone += dt / 0.5) >= 1) {
        world.fought(won: b.battle.won == Side.mine);
        battle = null;
      }
      return;"""),
("    world.advance(dt, wish);\n","    world.advance(dt, wish);\n    if (world.fight case (final mine, final theirs)?) _fight(mine, theirs);\n"),
("import '../scene/battle_camera.dart' show Part;","import '../battle/battle.dart';\nimport '../battle/monsters.dart';\nimport '../scene/battle_camera.dart' show Part;\nimport '../scene/battle_view.dart';"),
("import '../world/world.dart';","import '../world/story.dart';\nimport '../world/world.dart';")])
ed('lib/src/game/play_page.dart',[
("      final view = await WorldView.load(widget.file);","      final view = await WorldView.load(widget.file);\n      final arena = await BattleView.load(widget.file, partners);"),
("Session(view)","Session(view, arena)"),
("    s.advance(dt, asked);","    final before = s.battle;\n    s.advance(dt, asked);\n    // (Another scene to draw.)\n    if (!identical(before, s.battle)) setState(() {});"),
("import '../scene/world_view.dart';","import '../battle/monsters.dart' show partners;\nimport '../scene/battle_view.dart';\nimport '../scene/world_view.dart';")])
ed('tool/film_test.dart',[
("    final s = Session(view);","    final s = Session(\n      view,\n      scene.startsWith('rival')\n          ? await BattleView.load(exported, partners)\n          : null,\n    );"),
("  // Picking a partner, and out with it.","""  // On the way out your rival's fight, and the end.
  for (final k in partners)
    'rival-$k': () => [
      Go(0, 1.6),
      Go(0, 3),
      Read(),
      Rest(1000),
    ],
  // Picking a partner, and out with it.""")])