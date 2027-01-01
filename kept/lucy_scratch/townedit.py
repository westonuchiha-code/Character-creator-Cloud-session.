B='apps/creature_collector/tool/export/lib/'
p=B+'blocks.dart';s=open(p).read()
def one(a,b,k=1):
    global s
    assert s.count(a)==k,(s.count(a),a); s=s.replace(a,b)
one("out.withPick(p.number, c)","out.withPick(p.n, c)")
one("AreaBuilding _windows(","""/// Whether [p] is on the building's front, on the floor [low] to [high] m.
bool _front(BuildingPane p, double low, double high) =>
    p.out.z > 0.7 && p.at.y > low && p.at.y < high;

AreaBuilding _windows(""")
s=s.replace("/// [b] with its windows in [looks], [share] of them lit; [pick] gives\n/// some their own (null: as the rest).\n/// Whether","/// Whether")
one("AreaBuilding _windows(","/// [b] with its windows in [looks], [share] of them lit; [pick] gives\n/// some their own (null: as the rest).\nAreaBuilding _windows(")
L="WindowLook."
def wrap(start,end,args):
    """wrap building: expr of block `start` with _windows(expr, args)"""
    global s
    i=s.index(start); j=s.index("  building: ",i)+len("  building: "); k=s.index(end,j)
    s=s[:j]+"_windows("+s[j:k]+", "+args+")"+s[k:]
def wrapPart(start,nth,args):
    global s
    i=s.index(start)
    for _ in range(nth+1): i=s.index("part: _wing(",i)+1
    j=i-1+len("part: "); d=0;k=j
    while True:
        c=s[k]
        if c=='(':d+=1
        if c==')':
            d-=1
            if d==0:break
        k+=1
    k+=1
    s=s[:j]+"_windows("+s[j:k]+", "+args+")"+s[k:]
E=",\n  wide:"
# home
wrapPart("final homeBlock",0,"const [WindowLook.curtains], share: 1, cloth: 0xFFB08A6A")
wrap("final homeBlock",E,"const [WindowLook.curtains, WindowLook.glow, WindowLook.curtains, WindowLook.glass], share: 0.8, cloth: 0xFF9A6A50")
# rival: all dark but one boarded, lit window by the door
wrapPart("final rivalBlock",0,"const [WindowLook.curtains, WindowLook.dirty], share: 0, cloth: 0xFF5A4A58")
wrap("final rivalBlock",E,"""const [WindowLook.curtains, WindowLook.dirty], share: 0, cloth: 0xFF5A4A58,
    // (Dark, but for one by the door: boarded, a light behind.)
    pick: (p) => _front(p, 0, 2.9)
        ? WindowPick(
            look: p.at.x > 0 ? WindowLook.glow : null,
            lit: p.at.x > 0,
            boards: true,
          )
        : null""")
s=s.replace("        arches: true,\n        wings: [\n          BuildingWing(\n            side: WingSide.left,\n            along: 5,","        arches: true,\n        lit: true,\n        wings: [\n          BuildingWing(\n            side: WingSide.left,\n            along: 5,")
# lab
wrapPart("final labBlock",0,"const [WindowLook.blinds], share: 0.6, cloth: 0xFF8E9A94")
wrapPart("final labBlock",0,"const [WindowLook.blinds, WindowLook.dirty], share: 0.6, cloth: 0xFF8E9A94")
wrap("final labBlock",E,"const [WindowLook.blinds, WindowLook.glass, WindowLook.blinds], share: 0.7, cloth: 0xFF8E9A94")
# couple
wrap("final coupleBlock",E,"const [WindowLook.curtains, WindowLook.glow], share: 0.85, cloth: 0xFFCFC4A6")
# gamer
i=s.index("final gamerBlock"); s=s[:i]+s[i:].replace("        acUnits: true,\n","        acUnits: true,\n        lit: true,\n",1)
wrap("final gamerBlock",E,"""const [WindowLook.dirty, WindowLook.blinds], share: 0, cloth: 0xFF6A6470,
    // (One light on, upstairs at the front: up all night.)
    pick: (p) => _front(p, 2.9, 5.8) && p.at.x > 0
        ? const WindowPick(look: WindowLook.blinds, lit: true)
        : null""")
# store
wrap("final storeBlock",E,"""const [WindowLook.curtains, WindowLook.blinds], share: 0.5, cloth: 0xFF8A5048,
    // (The shop's own glass all lit.)
    pick: (p) => p.at.y < 3
        ? const WindowPick(look: WindowLook.glow, lit: true)
        : null""")
open(p,'w').write(s)

p=B+'town.dart';s=open(p).read()
one("            id: 'woods${i + 1}',\n","            id: 'woods${i + 1}',\n            kind: LiningKind.pines,\n")
i=s.index("  // Reeds round the lake"); j=s.index("  // The edge of the woods:")
s=s[:i]+"""  // Cattails and reeds round the lake, in stretches, with gaps to see the
  // water through; none in front of the benches and the jetty.
  for (var i = 0; i < 44; i++) {
    final a = i / 44 * 2 * math.pi;
    final x = lakeX + math.cos(a) * (lakeWide / 2 - 0.3);
    final z = lakeZ + math.sin(a) * (lakeLong / 2 - 0.3);
    if (z < 20 && x > 17 && x < 35) continue;
    if (i % 11 > 7) continue;
    put(
      i % 3 == 1 ? 'ntdReedClump' : 'ntdCattails',
      x,
      z,
      dry: -0.9,
      spread: 0.6,
      off: 0.6,
    );
  }

"""+s[j:]
one("  // The edge of the woods: young pines and cypresses, thick and uneven,\n  // before the tall ones.","  // The edge of the woods: pines standing out before the wall of them,\n  // uneven, a dead tree here and there.")
one("      for (var s = 1.0; s < len; s += 2.6) {","      for (var s = 1.0; s < len; s += 3.6) {")
one("          rnd.nextInt(5) == 0 ? 'ntTreeCypress' : 'ntTreePine',","""          switch (rnd.nextInt(12)) {
            0 => 'ntdDeadClaw',
            1 => 'ntdDeadForked',
            2 => 'ntdDeadLean',
            3 || 4 => 'ntdPineLean',
            < 9 => 'ntdPineTall',
            _ => 'ntdPineBroad',
          },""")
i=s.index("  // The tall grass, right up to the track"); j=s.index("  // Plain daylight under the fog")
s=s[:i]+"""  // The tall grass, in patches side by side from the track's edges out
  // into the trees: knee high along it, then waist high, then over your
  // head.
  for (final s in townLayout) {
    if (s.block.grass case (final south, final north)) {
      final track = s.ways.first;
      const patch = 4.0;
      for (
        var z = s.z + south - patch / 2;
        z > s.z + north;
        z -= patch
      ) {
        for (final side in const [-1, 1]) {
          // (Out from the track until the whole patch is clear of it.)
          var x = track.line.first.$1;
          for (var i = 0; i < 80; i++) {
            final on = [
              for (final e in const [-1.9, 0.0, 1.9])
                track.outside(x - side * patch / 2, z + e),
            ].reduce(math.min);
            final past = side * (x - _trackAt(track, z)) > patch / 2;
            if (past && on > -0.2) break;
            x += side * 0.5;
          }
          for (var k = 0; k < 6; k++) {
            final px = x + side * patch * k;
            if (_inTown(px, z) < 1.5) break;
            final kind = k == 0
                ? (rnd.nextInt(3) == 0 ? 'ntdGrassDeep' : 'ntdGrassKnee')
                : k == 1
                ? 'ntdGrassDeep'
                : 'ntdGrassHead';
            put(rnd.nextBool() ? kind : '${kind}2', px, z, off: -99);
          }
        }
      }
    }
  }

"""+s[j:]
one("/// The first town, its lamps and some","""/// Where across the plan [way] is at [z].
double _trackAt(TownWay way, double z) {
  for (var i = 0; i + 1 < way.line.length; i++) {
    final (ax, az) = way.line[i];
    final (bx, bz) = way.line[i + 1];
    if ((z - az) * (z - bz) <= 0 && az != bz) {
      return ax + (bx - ax) * (z - az) / (bz - az);
    }
  }
  return way.line.last.$1;
}

/// The first town, its lamps and some""")
# grass before the edge trees
i=s.index("  // The edge of the woods: pines"); j=s.index("  // The tall grass, in patches"); k=s.index("  // Plain daylight")
s=s[:i]+s[j:k]+s[i:j]+s[k:]
open(p,'w').write(s)