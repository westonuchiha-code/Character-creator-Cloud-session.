import re
A='apps/character_creator/'
def blocks(p,choices):
    s=open(p).read(); it=iter(choices); n=0
    def f(m):
        nonlocal n; n+=1; c=next(it); o,t=m[1],m[2]
        return o if c=='o' else t if c=='t' else c(o,t) if callable(c) else c
    s=re.sub(r"<<<<<<< HEAD\n(.*?)=======\n(.*?)>>>>>>> origin/boss-junkyard\n",f,s,flags=re.S)
    assert next(it,None) is None and '<<<<<<<' not in s,(p,n); open(p,'w').write(s)
def sub(p,*prs):
    s=open(p).read()
    for a,b in prs:
        assert s.count(a)==1,(p,s.count(a),a); s=s.replace(a,b)
    open(p,'w').write(s)
# piece.dart: the same split into files, written twice: one kept.
blocks('packages/game_ui_kit/lib/src/piece.dart',['t','t'])
s=open('packages/game_ui_kit/lib/src/piece.dart').read()
i=s.index("/// The racing HUD's index: its styles, which piece"); j=s.index("/// The folders that got racing_hud.json"); s=s[:i]+s[j:]
s=s.replace("/// The racing HUD's index file (it goes with any of its pieces).","/// The racing HUD's index file (it goes with any of its pieces): its\n/// styles, which piece is which kind in each, and each style's layout.")
open('packages/game_ui_kit/lib/src/piece.dart','w').write(s)
g=A+'lib/src/game_pack/game_pack.dart'
blocks(g,['t','t','t','t',
"""  // (The effects picked, then those the packed clips name. The Game UI
  // is one step, however many themes and styles.)
  final fx = <String>{...effects};
  final uiSteps = uiThemes.isEmpty && uiStyles.isEmpty ? 0 : 1;
  int allSteps() =>
      order.length + equipSets.length + fx.length + places.length + uiSteps;
  var steps = allSteps();
""",
lambda o,t:t.replace("steps - places.length + i","steps - uiSteps - places.length + i").replace("  onProgress?.call(steps, steps);\n",""),
lambda o,t:t.replace("    final files = await buildUi(","    onProgress?.call(steps - uiSteps, steps);\n    final files = await buildUi(")])
sub(g,("  steps = order.length + equipSets.length + fx.length + ui.length;\n","  steps = allSteps();\n"),
 ("    if (gameUi.isNotEmpty) 'gameUi': gameUi,\n",""),
 ("  // The lighting set: in every pack.\n","  onProgress?.call(steps, steps);\n  // The lighting set: in every pack.\n"))
pg=A+'lib/src/game_pack/game_pack_page.dart'
blocks(pg,['t']*4+["            onPressed: busy || !anything ? null : make,\n"] if False else ['t','t','t','t'])
s=open(pg).read()
i=s.index("      // The game UI kit's sets (the Game UI screen's pieces)."); j=s.index("    ];\n  }\n\n  Widget _body",i); s=s[:i]+s[j:]
s=s.replace("""      for (final t in uiThemes)
        CheckboxListTile(
          key: ValueKey('pack ui ${t.id}'),""","""      // (All the themes, all the styles, at one tick each.)
      for (final (key, label, ids) in [
        (
          'rpg',
          'RPG menus and battle screens, every theme',
          [for (final t in uiThemes) uiThemeId(t.id)],
        ),
        (
          'racing',
          'Racing HUD, every style (about 25 MB)',
          [for (final h in racingStyles) uiStyleId(h.id)],
        ),
      ])
        CheckboxListTile(
          key: ValueKey('pack ui $key'),
          dense: true,
          value: picked.containsAll(ids),
          onChanged: busy ? null : (on) => _tick(ids, on!),
          secondary: const SizedBox.square(
            dimension: 40,
            child: Icon(Icons.done_all),
          ),
          title: Text(label),
        ),
      for (final t in uiThemes)
        CheckboxListTile(
          key: ValueKey('pack ui ${t.id}'),""",1)
s=s.replace("""  /// Writes the pack: each picked thing's files""","""  void _tick(List<String> ids, bool on) => setState(() {
    on ? picked.addAll(ids) : picked.removeAll(ids);
    _done = null;
  });

  /// Writes the pack: each picked thing's files""",1)
open(pg,'w').write(s)
sub(A+'tool/test_drive/race_pack_test.dart',("ui: const {PackUi.racing}","uiStyles: [for (final h in racingStyles) h.id]"))
sub(A+'tool/test_drive/race_play_test.dart',("Hud.load('$_dir/ui/racing', 'dash')","Hud.load('$_dir/ui', 'dash')"))
# docs
E_=A+'EXPORTS.md'
s=open(E_).read(); print(len(re.findall('<<<<<<< HEAD',s)))
def cam(o,t):
    v=t.split('\n')[0]+'\n'; return v+o
blocks(E_,[cam,'t','t','t',
lambda o,t:t[:t.rindex("Effects (every library effect")]+o])
sub(E_,("`ui/rpg/` (tick \"RPG menus and battle screens\" when making the pack; `pack.json`'s `gameUi`)","`ui/ui.json` first: it lists every piece (tick a theme, or \"RPG menus and battle screens\" for all of them, when making the pack; `pack.json`'s `ui`)"),
("`ui/racing/racing_hud.json` first, then a style's `layout` (tick \"Racing HUD\" when making the pack; `pack.json`'s `gameUi`)","`ui/racing_hud.json` first, then a style's `layout` (tick a style, or \"Racing HUD, every style\", when making the pack; `pack.json`'s `ui`)"),
("so dialogue needs a font of the game's own |","so dialogue needs a real font: **Fonts** (tick \"Our fonts\" when making the pack), or the game's own |"))
M=A+'MANUAL.md'
blocks(M,[lambda o,t:t.replace("    their descriptions","   their descriptions")])
sub(M,("the energy attacks' pieces) and **Portraits of each character packed** (a face\n","the energy attacks' pieces; the smoke and\n   summons a packed character's own moves use always come with it, and the\n   tyre smoke, sparks, boosts, fires and wrecks with a car) and **Portraits of each character packed** (a face\n"),
("style at a time because all ten together are 25 MB.\n","style at a time because all ten together are 25 MB; **RPG menus and\n   battle screens, every theme** and **Racing HUD, every style** tick the\n   lot at once.\n"))
s=open(M).read(); i=s.index("   At the end of the lists, **Game UI**: **RPG menus"); j=s.index("2. Name the pack.",i); s=s[:i]+s[j:]; open(M,'w').write(s)
