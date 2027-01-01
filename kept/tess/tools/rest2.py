import re
def ed(p,rs):
    s=open(p).read()
    for a,b in rs:
        assert a in s,(p,a)
        s=s.replace(a,b,1)
    open(p,'w').write(s)
ed('test/wild_test.dart',[("import 'package:creature_collector/src/battle/types.dart';","import 'package:creature_collector/src/battle/moves.dart';")])
ed('lib/src/world/place.dart',[
("    this.waters,\n    this.extras,\n  );","    this.waters,\n    this.tall,\n    this.extras,\n  );"),
("    final outdoor = glb.extras['outdoor'] == true;","    final tall = <(double, double, double)>[];\n    final outdoor = glb.extras['outdoor'] == true;"),
("        final own = e['solids'];\n","""        if (object is String && object.startsWith('ntdGrass')) {
          final (x, _, z) = glb.positionOf(node);
          // (Its footprint is in half metres.)
          tall.add((x, z, ((e['footprint']! as List)[0]! as num) / 4));
        }
        final own = e['solids'];
"""),
("solids, things, spots, waters, glb.extras)","solids, things, spots, waters, tall, glb.extras)"),
("  /// Whether ground at ([x], [y], [z]) is under","""  /// The patches of tall grass: the middle of each, and how far it goes.
  final List<(double, double, double)> tall;

  bool inGrass(double x, double z) => tall.any(
    (g) => (x - g.$1).abs() <= g.$3 && (z - g.$2).abs() <= g.$3,
  );

  /// Where near ([x], [z]) there is room for a fight.
  (double, double) roomBy(double x, double z) {
    for (var far = 0.0; far < 7; far += 0.7) {
      for (var i = 0; i < (far == 0 ? 1 : 12); i++) {
        final a = i * math.pi / 6;
        final px = x + math.cos(a) * far, pz = z + math.sin(a) * far;
        final y = solids.floorBelow(px, pz, 3)?.y;
        if (y == null || deep(px, y, pz)) continue;
        final (ox, oz) = solids.pushOut(px, pz, 1.7, y + 0.3, y + 1.6);
        if ((ox - px).abs() + (oz - pz).abs() < 1e-6) return (px, pz);
      }
    }
    return (x, z);
  }

  /// Whether ground at ([x], [y], [z]) is under"""),
])
s=open('lib/src/scene/battle_view.dart').read()
def r(a,b):
    global s
    assert a in s,a
    s=s.replace(a,b,1)
r("""  BattleView._(this._monsters, this._effects, Node room, Place place, this._mid)
    : _solids = place.solids {
    scene.root
      ..add(room)
      ..add(_effects.root);
  }""","""  BattleView._(this._monsters, this._effects, this._own) {
    scene.root.add(_effects.root);
    at(_own);
  }

  /// Where the fight is: its own room, unless told otherwise.
  final Ground _own;
  Ground? _ground;
  void at(Ground? ground) {
    final g = ground ?? _own;
    if (identical(g, _ground)) return;
    if (_ground case final was?) scene.root.children.remove(was.room);
    scene.root.add(g.room);
    _ground = g;
    _mid = g.middle;
    _solids = g.solids;
    shots = BattleCamera(_solids);
    final air = g.air;
    scene
      ..sky = air?.sky ?? _dark
      ..skyHorizon = air?.skyHorizon
      ..fogColor = air?.fogColor ?? _dark
      ..ambient = air?.ambient ?? _plain.ambient
      ..sunColor = air?.sunColor ?? _plain.sunColor
      ..fogNear = air?.fogNear ?? 200
      ..fogFar = air?.fogFar ?? 400;
  }

  static const _dark = 0xFF07080A;
  static final _plain = Scene();""")
r("    final monsters = <String, MonsterView>{};\n    for (final k in kinds) {\n      final m = monsters[k] = await MonsterView.load(await file('$k.glb'));\n      m.root.add(shadowUnder(blots, m.size[0] * 1.6, m.size[2] * 1.3));\n    }\n",
"""    final monsters = <(Side, String), MonsterView>{};
    for (final k in kinds) {
      // (One for each side: two of a kind can meet.)
      final bytes = await file('$k.glb');
      for (final s in Side.values) {
        final m = monsters[(s, k)] = await MonsterView.load(bytes);
        m.root.add(shadowUnder(blots, m.size[0] * 1.6, m.size[2] * 1.3));
      }
    }
""")
r("""      await loadGltf(bytes, name: place),
      Place.read(place, bytes),
      spot,
    );""","""      Ground(
        await loadGltf(bytes, name: place),
        Place.read(place, bytes).solids,
        spot,
      ),
    );""")
r("  final Map<String, MonsterView> _monsters;","  final Map<(Side, String), MonsterView> _monsters;")
r("  final scene = Scene(sky: 0xFF07080A, fogNear","  final scene = Scene(sky: _dark, fogNear")
r("  final (double, double) _mid;\n  final Solids _solids;\n  late final shots = BattleCamera(_solids);","  late (double, double) _mid;\n  late Solids _solids;\n  late BattleCamera shots;")
r("_monsters[b.monster(s).kindId]!","_monsters[(s, b.monster(s).kindId)]!")
r("        case Missed() || NoUse() || Held():","""        case Fled():
          if (h.away) {
            _wait(
              0.25,
              start: () => _of[h.side]!.play('run', fade: 0.08),
            );
          }
          told(battle, h).forEach(tell);
        case Thrown():
          // (How the throw looks is still to be settled.)
          _wait(0.4 + 0.45 * h.shakes, start: () => _say('...'));
          if (h.kept) {
            _wait(
              0,
              start: () {
                final m = _of[h.side]!..letGo();
                scene.root.children.remove(m.root);
              },
            );
          }
          told(battle, h).forEach(tell);
        case Sent():
          final lines = told(battle, h);
          if (lines.length > 1) tell(lines.first);
          _wait(0, start: () => _send(h.side));
          tell(lines.last);
        case Missed() || NoUse() || Held() || Given():""")
r("  void _place() {","""  /// Whoever is in the fight now for [s] comes in place of the last.
  void _send(Side s) {
    final was = _of[s]!..letGo();
    scene.root.children.remove(was.root);
    final m = _of[s] = _monsters[(s, battle.monster(s).kindId)]!;
    _place();
    scene.root.add(m.root);
    Side.values.forEach(_home);
    m
      ..play('battleIdle', fade: 0)
      ..advance(0)
      ..cling(_effects);
    hp[s] = battle.monster(s).hp.toDouble();
    _status[s] = battle.monster(s).status;
    shots.begin(_body(Side.mine), _body(Side.theirs));
  }

  void _place() {""")
r("class BattleView {","""/// A place for a fight: what is seen, what is solid, the middle of it.
class Ground {
  Ground(this.room, this.solids, this.middle, {this.air, this.look});
  final Node room;
  final Solids solids;
  final (double, double) middle;

  /// The scene whose sky and mist it has (null: a dark room).
  final Scene? air;

  /// Called for each picture: leaves out what the camera cannot see.
  final void Function(Camera camera)? look;
}

class BattleView {""")
i=s.index("  void _look() {"); j=s.index("      ..fov = p.fov;",i)+len("      ..fov = p.fov;")
s=s[:j]+"\n    _ground?.look?.call(camera);"+s[j:]
open('lib/src/scene/battle_view.dart','w').write(s)
ed('lib/src/scene/world_view.dart',[
("    _seen();\n    _effects","    _seen(camera, [\n      Vector3(p.x, p.y + 1.6, p.z),\n      Vector3(p.x, p.y + 0.4, p.z),\n      Vector3(p.x - 3, p.y + 1, p.z),\n      Vector3(p.x + 3, p.y + 1, p.z),\n    ]);\n    _effects"),
("  void _seen() {","""  /// ([round]: what nothing may stand before. [clear]: where no tall grass
  /// is, nor between there and the camera.)
  void _seen(Camera camera, List<Vector3> round, {(double, double)? clear}) {"""),
("    final p = world.you;\n    final round = [\n      Vector3(p.x, p.y + 1.6, p.z),\n      Vector3(p.x, p.y + 0.4, p.z),\n      Vector3(p.x - 3, p.y + 1, p.z),\n      Vector3(p.x + 3, p.y + 1, p.z),\n    ];\n",""),
("          !(piece.stands &&\n","          !(clear != null && piece.grass && piece.by(clear) < _clearing) &&\n          !((piece.stands || clear != null && piece.grass) &&\n"),
("  /// Triangles drawn just now.","""  /// How far round a fight the grass is trodden down.
  static const _clearing = 4.6;

  /// Where you are, as the ground for a fight.
  Ground ground() {
    final p = world.you, place = _shown!;
    final (x, z) = place.roomBy(p.x, p.z);
    final y = place.solids.floorBelow(x, z, p.y + 1)?.y ?? p.y;
    return Ground(
      _rooms[place.id]!,
      place.solids,
      (x, z),
      air: scene,
      look: (camera) => _seen(camera, [
        for (final (dx, dz) in const [(0.0, 0.0), (0.9, 0.7), (-0.9, -0.7)])
          Vector3(x + dx, y + 0.3, z + dz),
      ], clear: (x, z)),
    );
  }

  /// Triangles drawn just now."""),
("import 'monster_view.dart';","import 'battle_view.dart' show Ground;\nimport 'monster_view.dart';"),
("      stands = node.name.startsWith(RegExp('building|obj|lining'));","      stands = node.name.startsWith(RegExp('building|obj|lining')),\n      grass = node.name.startsWith('obj_ntdGrass');\n\n  /// How far it is from there, on the ground.\n  double by((double, double) at) {\n    final dx = middle.x - at.$1, dz = middle.z - at.$2;\n    return math.sqrt(dx * dx + dz * dz);\n  }\n"),
("  final double reach;","  final bool grass;\n  final double reach;"),
])
