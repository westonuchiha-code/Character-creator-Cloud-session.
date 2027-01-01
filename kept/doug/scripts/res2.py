import re
pat=re.compile(r"<<<<<<< HEAD\n(.*?)=======\n(.*?)>>>>>>> origin/main\n",re.S)
rd=lambda p:open(p).read()
def wr(p,s): open(p,'w').write(s)
def rep(s,a,b):
    assert s.count(a)==1,(s.count(a),a[:90]); return s.replace(a,b)
p='CREATOR_PROBLEMS.md'; wr(p,pat.sub(lambda m:m[2]+m[1],rd(p)))
p='LOG.md'
def lg(m):
    mine=[l for l in m[1].splitlines() if '(rails that break' in l]; assert len(mine)==2
    return m[2]+'\n'.join(mine)+'\n'
wr(p,pat.sub(lg,rd(p)))
p='apps/character_creator/EXPORTS.md'; s=rd(p); ms=list(pat.finditer(s)); print(len(ms))
for m in ms: open('/tmp/claude-0/s/106461917821/scratchpad/ex_%d.txt'%ms.index(m),'w').write(m[1]+'\n'+m[2])
wr(p,pat.sub(lambda m:m[2],s))
p='packages/room_kit/WORLD_FORMAT.md'
wr(p,pat.sub("  nodes, and `file`: the wet weather file they are in) and, for what it holds,\n  `breakables`, `ramps`, `linings`, `waters`, `fenceRuns: {runs}`,\n  `closures: {closures}`, `railRuns: {runs}`, `poleWires`, `marks`.\n",rd(p)))
p='packages/room_kit/test/world_export_test.dart'; wr(p,pat.sub(lambda m:m[2],rd(p)))
p='packages/room_kit/lib/src/road_data.dart'; s=rd(p); ms=list(pat.finditer(s)); assert len(ms)==3
stretch=ms[1][1].split("/// One parapet of street")[0]
n0=ms[0][2]
n1=stretch+ms[1][2].replace("One wall, or more where it stops for a slip road\n/// running beside it ([deckOpen]).","One wall, or more where it stops for a slip road\n/// running beside it or a gap ([parapetStretches]).")
n2="""  final runs = [
    for (final (from, to) in parapetStretches(d, net, i, a, b, right: right))
      [
        from,
        for (var k = 1; k < n; k++)
          if (a + (b - a) * k / n case final s
              when s > from + 1e-6 && s < to - 1e-6)
            s,
        to,
      ],
  ];
"""+ms[2][2][ms[2][2].index("  return ["):]
for m,n in reversed(list(zip(ms,[n0,n1,n2]))): s=s[:m.start()]+n+s[m.end():]
wr(p,s)
p='packages/room_kit/lib/src/world_export.dart'; s=rd(p); ms=list(pat.finditer(s)); assert len(ms)==3
new=[ms[0][1]+ms[0][2], rep(ms[1][2],"              for (final e in _tileLists(names, at).entries) e.key: e.value,\n","              for (final e in _tileLists(names, at).entries) e.key: e.value,\n              'railRuns': ?_tileRails(parts, at),\n"), '']
for m,n in reversed(list(zip(ms,new))): s=s[:m.start()]+n+s[m.end():]
s=rep(s,"      if (p.name == 'fence_pieces' || p.name == 'closure_pieces')\n","      if (const {'fence_pieces', 'closure_pieces', 'rail_pieces'}\n          .contains(p.name))\n")
s=rep(s,"      'closures': {...c, 'pieces': pieces['closure'] ?? const {}},\n","      'closures': {...c, 'pieces': pieces['closure'] ?? const {}},\n    if (area.lists['railRuns'] case final Map r)\n      'railRuns': {...r, 'pieces': pieces['rail'] ?? const {}},\n")
s=rep(s,"      if (closures.isNotEmpty) 'closures': {'closures': closures},\n","      if (closures.isNotEmpty) 'closures': {'closures': closures},\n      // (Each run whole, without its sections: a tile's file has its own.)\n      'railRuns': ?railGameData(d, null),\n")
s=rep(s,"      (byTile[grid.tileAt(x, z)] ??= []).add(t);\n","      final tile = grid.tileAt(x, z);\n      if (only == null || tile == only) (byTile[tile] ??= []).add(t);\n")
s=rep(s,"            dx: p.position.x,\n            dz: p.position.z,\n          );\n    final out","            dx: p.position.x,\n            dz: p.position.z,\n            only: only,\n          );\n    final out")
wr(p,s)
