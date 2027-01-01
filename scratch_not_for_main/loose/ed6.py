import re
p='lib/src/building_build.dart'; s=open(p).read()
def r(a,b,n=1):
    global s
    assert s.count(a)==n,(a,s.count(a)); s=s.replace(a,b)
r("""  // out to its face ([proud]), up to its top [up].
  void footBand(
    _BMesh band,
    List<_DoorGap> gaps,
    double zf,
    double proud,
    double up,
  ) {
    concrete.addPast(band, gaps);""","""  // out to its face ([proud]), up to its top [up]. Into [to] (null: the
  // concrete); [sill]: it goes on under the doors, to the ground.
  void footBand(
    _BMesh band,
    List<_DoorGap> gaps,
    double zf,
    double proud,
    double up, {
    _BMesh? to,
    bool sill = true,
  }) {
    final m = (to ?? concrete)..addPast(band, gaps);""")
i=s.index("    final m = (to ?? concrete)..addPast"); j=s.index("  // How far in from the wall the floor is open",i)
b=s[i:j].replace("        concrete.face([","        m.face([").replace("      concrete.face([\n        V(g.x0, y, zf)","      if (!sill) continue;\n      m.face([\n        V(g.x0, y, zf)")
s=s[:i]+b+s[j:]
r("          trim.addPast(rail, [","          footBand(\n            rail,\n            [")
i=s.index("            if (f == 0 && za > zb + 1)"); j=s.index("]);",i)
s=s[:j]+"],\n            zf,\n            0.06,\n            0.14,\n            to: trim,\n            sill: false,\n          );"+s[j+3:]
open(p,'w').write(s)
p='test/door_floor_test.dart'; s=open(p).read()
r("own.form == BuildingForm.containers && !p.entrance && !open\n","own.form == BuildingForm.containers &&\n                      !p.entrance &&\n                      !o.key.startsWith('bay')\n") if "containers && !p.entrance && !open\n" in s else None
r("""/// The triangles under [root] near the ground""","""/// The lowest height, up to 0.3 m over [floor], at which something stands
/// in the way from ([ax], [az]) to ([bx], [bz]) (null: nothing does).
double? _wall(
  List<List<double>> tris,
  (double, double) from,
  (double, double) to,
  double floor,
) {
  final d = Vector3(to.$1 - from.$1, 0, to.$2 - from.$2);
  for (final h in const [0.03, 0.08, 0.13, 0.2, 0.28]) {
    final o = Vector3(from.$1, floor + h, from.$2);
    for (final t in tris) {
      final a = Vector3(t[0], t[1], t[2]);
      final e1 = Vector3(t[3], t[4], t[5]) - a;
      final e2 = Vector3(t[6], t[7], t[8]) - a;
      final q = d.cross(e2), det = e1.dot(q);
      if (det.abs() < 1e-9) continue;
      final s = o - a, u = s.dot(q) / det;
      if (u < 0 || u > 1) continue;
      final w = s.cross(e1), v = d.dot(w) / det;
      if (v < 0 || u + v > 1) continue;
      final k = e2.dot(w) / det;
      if (k >= 0 && k <= 1) return h;
    }
  }
  return null;
}

/// The triangles under [root] near the ground""")
r("""            var high = 0.0;
            for (final (x, z) in spots) {""","""            var high = 0.0;
            for (var k = 1; k < 8; k++) {
              final x = o.x + (k / 8 - 0.5) * o.width;
              (double, double) at(double z) {
                final (rx, _, rz) = buildingToRoom(d, own, base, x, 0, z);
                return (rx, rz);
              }

              final h = _wall(tris, at(o.z + 0.3), at(o.z - deep), base);
              if (h != null && h > high) high = h;
            }
            for (final (x, z) in spots) {""")
r("""    (
      'school, no tower',""","""    // (Deeper than wide: the ground round a dome's foot reaches furthest
    // out in front.)
    for (final form in [
      BuildingForm.dome,
      BuildingForm.halfDome,
      BuildingForm.cone,
    ])
      (
        'deep ${form.name}',
        BuildingType.house
            .make('b', 20, 20)
            .copyWith(form: form, width: 16, depth: 32),
      ),
    (
      'timbered',
      BuildingType.house.make('b', 20, 20).copyWith(timbered: true),
    ),
    (
      'school, no tower',""")
open(p,'w').write(s)
