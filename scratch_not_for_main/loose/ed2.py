p='lib/src/shadow_build.dart'; s=open(p).read()
def r(a,b):
    global s
    assert s.count(a)==1,(a,s.count(a)); s=s.replace(a,b)
r("  final (x0, z0, x1, z1) = buildingRect(d, b);\n  if (x1 - x0 < 0.5 || z1 - z0 < 0.5) return null;\n","")
a=s.index("  final ax0 = x0 + inset"); e=s.index("  return RoomPart(",a)
print(s[a-300:a]); print(s[e:e+500])
body=s[a:e]
body=body.replace("  Vector3 same(Vector3 w) => w;\n","")
body='\n'.join('  '+l if l else l for l in body.rstrip().split('\n'))
s=s[:a]+"""  Vector3 same(Vector3 w) => w;
  // (Where its walls stand: set back from its lot's front by a porch or a
  // clock tower, those stand out from them.)
  for (final (x0, z0, x1, z1) in _buildingFeet(d, b)) {
    if (x1 - x0 < 0.5 || z1 - z0 < 0.5) continue;
"""+body+"\n  }\n"+s[e:]
i=s.index("RoomPart? _buildingShadow(")
i=s.rindex("\n\n",0,i)+2
s=s[:i]+"""/// The ground [b]'s walls stand on, as rectangles in room space: its
/// footprint; with a porch or a clock tower, its body, set back, and each
/// of those out to where it stands.
List<(double, double, double, double)> _buildingFeet(
  RoomDesign d,
  AreaBuilding b,
) {
  final p = BuildingPlan(b);
  if (p.deck || p.setBack == 0) return [buildingRect(d, b)];
  (double, double, double, double) rect(
    double x0,
    double z0,
    double x1,
    double z1,
  ) {
    final (ax, _, az) = buildingToRoom(d, b, 0, x0, 0, z0);
    final (cx, _, cz) = buildingToRoom(d, b, 0, x1, 0, z1);
    return (
      math.min(ax, cx),
      math.min(az, cz),
      math.max(ax, cx),
      math.max(az, cz),
    );
  }

  final back = -p.dz / 2;
  return [
    rect(-p.w / 2, back, p.w / 2, p.front),
    if (p.clockTower)
      rect(p.tower.$1, back, p.tower.$2, p.front + BuildingPlan.towerOut),
    if (p.porch) rect(p.porchSide.$1, back, p.porchSide.$2, p.dz / 2),
  ];
}

"""+s[i:]
open(p,'w').write(s)
p='lib/src/building_build.dart'; s=open(p).read()
r("  // (Turned in, away from the porch: the","  _closeSeams([frame, glass]);\n  _closeSeams([frame, lit]);\n  // (Turned in, away from the porch: the")
r("    for (final (name, turn, long, half, z) in [\n      ('hour', hours, 0.55, 0.05, 0.0),\n      ('minute', minutes, 0.86, 0.035, 0.015),","    for (final (name, turn, long, tail, half, z) in [\n      ('hour', hours, 0.55, 0.12, 0.05, 0.0),\n      ('minute', minutes, 0.86, 0.17, 0.035, 0.015),")
s=s.replace("Vector3(-half, -0.12, 0)","Vector3(-half, -tail, 0)").replace("Vector3(half, -0.12, 0)","Vector3(half, -tail, 0)")
open(p,'w').write(s)
