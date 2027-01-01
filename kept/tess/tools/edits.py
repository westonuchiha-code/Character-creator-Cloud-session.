import re
def ed(p,rs):
    s=open(p).read()
    for a,b in rs:
        assert s.count(a)==1,(p,a,s.count(a))
        s=s.replace(a,b)
    open(p,'w').write(s)
p='lib/src/game/battle_play.dart'; s=open(p).read()
s=re.sub(r"    if \(box case final b\?\) answer\(b, dt, w\);\n    if \(w\.back\)\s+view\.keepAsItIs\(\);\s*else if \(choosing\) \{","    if (w.back) view.keepAsItIs();\n    if (box case final b?) {\n      answer(b, dt, w);\n    } else if (choosing) {",s)
assert "answer(b, dt, w);\n    } else" in s
s=s.replace("return _then = () =>","_then = () =>"); assert "      _then = () => _askToForget(m, id);\n" in s
s=s.replace("      _then = () => _askToForget(m, id);\n","      _then = () => _askToForget(m, id);\n      return;\n")
open(p,'w').write(s)
ed('lib/src/scene/world_view.dart',[
("? inLab && world.partnerOn(","? inLab && i >= 0 && world.partnerOn("),
("      // At the gait that suits its hurry.\n","      f.behind = math.max(Follower.near, 0.8 + m.size[2] / 2);\n      // At the gait that suits its hurry.\n"),
])
ed('lib/src/world/people.dart',[("  /// Metres behind you.\n  static const behind = 1.15;","  /// Metres behind you: a long one further.\n  static const near = 1.15;\n  double behind = near;")])
ed('test/world_test.dart',[("...theEnd,","...wellRested, ...potionStored, ...backHome,")])
s=open('test/support/player.dart').read()
i=s.index("        var to = Spelling.finish;"); j=s.index("      case SetTo():",i)
s=s[:i]+"        _pressed = true;\n        return spell(b, now.name);\n"+s[j:]
s+="""
/// The next press towards [name] on the letters' sheet.
Asked spell(Spelling b, String name) {
  var to = Spelling.finish;
  if (b.name != name) {
    to = [
      for (var i = 0; i < Spelling.shift; i++)
        if (b.letter(i).toUpperCase() == name[b.name.length].toUpperCase()) i,
    ].first;
    if (b.letter(to) != name[b.name.length]) to = Spelling.shift;
  }
  if (b.chosen == to) return const Asked(use: true);
  final row = to >= Spelling.shift ? 3 : to ~/ Spelling.across;
  final at = b.chosen >= Spelling.shift ? 3 : b.chosen ~/ Spelling.across;
  if (row != at) return Asked(z: row > at ? 1 : -1);
  return Asked(x: to > b.chosen ? 1 : -1);
}
"""
open('test/support/player.dart','w').write(s)
ed('test/support/player.dart',[
("  Fighter(this.picks);\n","  Fighter(this.picks, {this.says = const [], this.names = 'Soot'});\n"),
("  int _at = 0;\n","  int _at = 0;\n\n  /// What it answers when one of these is offered (else the first), and\n  /// the name it gives.\n  final List<String> says;\n  final String names;\n  Box? _of;\n  double _read = 0;\n"),
("    if (_pressed || !b.choosing) {","""    if (b.box case final box? when !_pressed) {
      if (!identical(box, _of)) _read = 0;
      _of = box;
      if ((_read += dt) < (box is Spelling ? 0.15 : 1.2)) return const Asked();
      _pressed = true;
      switch (box) {
        case Spelling():
          _read = 0;
          return spell(box, names);
        case Choosing():
          final to = math.max(0, box.choices.indexWhere(says.contains));
          if (to == box.chosen) return const Asked(use: true);
          _read = 0.8;
          return Asked(z: to > box.chosen ? 1 : -1);
        default:
          return const Asked(use: true);
      }
    }
    if (_pressed || !b.choosing) {"""),
])
s=open('test/rival_test.dart').read()
i=s.index("        expect(said, containsAll(theEnd));"); j=s.index("        w.box = null;",i)
s=s[:i]+"""        // And on you go: out of the door, your own behind you.
        expect((w.place.id, w.story.won, w.fight), ('town', won, null));
        expect(w.people.where((p) => p.id == 'rival').single.place, '');
        final m = w.team.mine.single;
        expect((m.hp, m.level), (m.maxHp, won ? 6 : 5));
"""+s[j:]
s=re.sub(r"          Read\(\),\s*Pick\('Max'\),\s*Pick\('Dex'\),","          Read(),\n          Go(0, 4),\n          Rest(1),",s)
s=s.replace("whichever you have, and the end, \"\n    'and all over again',","whichever you have, and on you go\",").replace("won! ? rivalLost","won! ? rivalLost")
open('test/rival_test.dart','w').write(s)
s=open('test/growing_test.dart').read()
s=s.replace("b.turn(0)","b.turn(1, theirs: 1)")
s=re.sub(r"expect\(\(b\.wants, m\.moveIds\), \(isEmpty, (\[[^\]]*\])\)\);",r"expect(b.wants, isEmpty);\n    expect(m.moveIds, \1);",s)
s=re.sub(r"expect\(\(m\.maxHp - m\.hp, m\.moveIds\), \(5, knew\)\);","expect(m.maxHp - m.hp, 5);\n      expect(m.moveIds, knew);",s)
open('test/growing_test.dart','w').write(s)