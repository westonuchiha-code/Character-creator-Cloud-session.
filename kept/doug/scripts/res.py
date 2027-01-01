import re
R='packages/room_kit/lib/src/'
def rd(p): return open(p).read()
def wr(p,s): open(p,'w').write(s)
pat=re.compile(r"<<<<<<< HEAD\n(.*?)=======\n(.*?)>>>>>>> origin/race-roads\n",re.S)
def ed(p,prs):
    s=rd(p)
    for a,b in prs:
        assert s.count(a)==1,(p,s.count(a),a[:80]); s=s.replace(a,b)
    wr(p,s)
# both sides
for p in [R+'streets.dart','apps/character_creator/lib/src/rooms/room_tabs.dart']:
    wr(p,pat.sub(lambda m:m[1]+m[2],rd(p)))
wr(R+'build.dart',pat.sub("        poleWiresType,\n        hillFaceType,\n        hillTopRough;\nimport 'solids.dart';\n",rd(R+'build.dart')))
# EXPORTS: by row key
def rows(m):
    A=dict((l.split('|')[1],l) for l in m[1].splitlines()); B=dict((l.split('|')[1],l) for l in m[2].splitlines())
    out=[]
    for k,l in B.items():
        if k in A and A[k]!=l: CON.append((k.strip(),A[k],l))
        out.append(l)
        if k.strip()=='`rails`' : out.append(next(v for q,v in A.items() if 'railGaps' in q))
    return '\n'.join(out)+'\n'
CON=[]
p='apps/character_creator/EXPORTS.md'; wr(p,pat.sub(rows,rd(p)))
import json; json.dump(CON,open('/tmp/claude-0/s/106461917821/scratchpad/con.json','w'))
# road_data
s=rd(R+'road_data.dart'); ms=list(pat.finditer(s)); assert len(ms)==3
new=["        'depth': round4(deckDepth(st)),\n        'parapet': parapetHigh(st),\n        'width': round4(widest),\n        if (st.viaduct != null) 'barrier': viaductBarrierWidth,\n",
 ms[1][1]+"}\n\n"+ms[1][2],
 ms[2][1].replace("      if (gaps.any((g) => s > g.from && s < g.to)) {\n","      // (And along a mountain road's drop.)\n      if (gaps.any((g) => s > g.from && s < g.to) ||\n          (!all && !hills!.rail(i, s, right: right))) {\n")]
for m,n in reversed(list(zip(ms,new))): s=s[:m.start()]+n+s[m.end():]
wr(R+'road_data.dart',s)
ed(R+'road_data.dart',[
("          for (final (from, to) in st.openTo(right: right, from: a, to: b))\n","          for (final (from, to) in parapetStretches(\n            d,\n            net,\n            i,\n            a,\n            b,\n            right: right,\n          ))\n"),
("    'height': bridgeParapet,\n    'thickness': bridgeParapetWidth,\n    's'","    'height': parapetHigh(st),\n    'thickness': parapetWide(st),\n    's'"),
("          final o = right ? r - bridgeParapetWidth : bridgeParapetWidth - l;\n","          final o = right ? r - parapetWide(st) : parapetWide(st) - l;\n"),
("            streetSurfaceAt(d, net, i, s) + foot,\n","            streetSurfaceAt(d, net, i, s, o) + foot,\n"),
("/// One parapet of street [i]'s bridge from [a] to [b] as a game's wall:\n","""/// The stretches of street [i]'s bridge from [a] to [b] with a parapet on
/// its [right] (or left): not where its deck is open to a slip road
/// ([deckOpen], by the metre, as it is built) or its rails have a gap.
List<(double, double)> parapetStretches(
  RoomDesign d,
  StreetNet net,
  int i,
  double a,
  double b, {
  required bool right,
}) {
  final n = math.max(2, (b - a).ceil());
  final joins =
      net.slipOf(i) >= 0 ||
      [
        for (var q = 0; q < net.streets.length; q++) q,
      ].any((q) => net.slipOf(q) == i);
  if (!joins) return net.streets[i].openTo(right: right, from: a, to: b);
  final runs = joinRuns([
    for (var j = 0; j < n; j++)
      if (!deckOpen(d, net, i, a + (b - a) * (j + 0.5) / n, right: right))
        (a + (b - a) * j / n, a + (b - a) * (j + 1) / n),
  ]);
  return [
    for (final (from, to) in runs)
      ...net.streets[i].openTo(right: right, from: from, to: to),
  ];
}

/// One parapet of street [i]'s bridge from [a] to [b] as a game's wall:
"""),
])
ed(R+'rails.dart',[
("    for (final (lo, hi) in st.openTo(right: right, from: a, to: b)) {\n","    for (final (lo, hi) in parapetStretches(d, net, i, a, b, right: right)) {\n"),
("  final st = net.streets[i];\n  final out = <ParapetSection>[];\n","  final out = <ParapetSection>[];\n"),
("const railKinds = {'guardrail', 'parapet', 'concrete', 'fence'};","const railKinds = {'guardrail', 'parapet', 'viaduct', 'concrete', 'fence'};"),
])
# street_build
s=rd(R+'street_build.dart'); ms=list(pat.finditer(s)); assert len(ms)==2
t=ms[1][2]
i=t.index("          // (Where it starts again"); t=t[:i].replace("          const t = bridgeParapet;\n","")+"""          // (Where it starts again past an open stretch: the deck's end;
          // the parapet's is its section's.)
          for (final (s, q, way) in [(s0, j - 1, -1.0), (s1, j + 1, 1.0)]) {
            if (q < 0 || q >= n || !open(q, side > 0)) continue;
            concrete.quad(
              p(s, lo, -bridgeDeck),
              p(s, hi, -bridgeDeck),
              p(s, hi, base),
              p(s, lo, base),
              _bcFace,
              facing: Vector3(fx * way, 0, fz * way),
              uvOf: uvSide,
            );
          }
"""+ms[1][1]
s=s[:ms[0].start()]+ms[0][1]+ms[0][2]+s[ms[0].end():ms[1].start()]+t+s[ms[1].end():]
wr(R+'street_build.dart',s)
ed(R+'street_build.dart',[
("      for (final (g, section) in sections.indexed) {\n        final side","      // (A viaduct's barriers: viaduct_build.dart.)\n      for (final (g, section) in sections.indexed) {\n        if (st.viaduct != null) break;\n        final side"),
("""            final (x, z) = at(
              s,
              ((section.right ? r : l) - (outer ? 0 : bridgeParapetWidth)) *
                  side,
            );
            return Vector3(x, top(s) + h, z);
""","""            final o =
                ((section.right ? r : l) - (outer ? 0 : bridgeParapetWidth)) *
                side;
            final (x, z) = at(s, o);
            return Vector3(x, top(s) + net.tilt(k, s, o) + h, z);
"""),
("_viaduct(d, net, k, bi, a, b, concrete, parts, (s, right) {","_viaduct(d, net, k, bi, a, b, concrete, parts, sections, (s, right) {"),
])
ed(R+'viaduct_build.dart',[
("  List<RoomPart> parts,\n  bool Function(double s, bool right) open,","  List<RoomPart> parts,\n  List<ParapetSection> sections,\n  bool Function(double s, bool right) open,"),
("slip road's deck there.\n","slip road's deck there; [sections]: its barriers' own, each breaking by\n/// itself (rails.dart).\n"),
("""        strip(
          s0,
          s1,
          // (A little over""","""        // (The deck's edge: it stays when the barrier breaks, its top
        // under the barrier too.)
        strip(
          s0,
          s1,
          at(-0.04, base + 0.002),
          at(w, foot),
          _bcUnder,
          up,
          flat: true,
        );
        if (foot > 0.1) strip(s0, s1, at(w, foot), at(w, 0.1), _bcFace, out);
        strip(s0, s1, at(w, 0.1), at(w, -bridgeDeck), _bcBeam, out);
      }
      // (Its two ends.)
      for (final (s, way) in [(r0, -1.0), (r1, 1.0)]) {
        if (far(s)) continue;
        final (_, _, fx, fz) = net.frameAt(k, s);
        Vector3 q(double i, double y) {
          final (o, e) = at(i, y)(s);
          return p(s, o, e);
        }

        concrete.quad(
          q(0, -bridgeDeck),
          q(w, -bridgeDeck),
          q(w, base),
          q(0, base),
          _bcFace,
          facing: Vector3(fx * way, 0, fz * way),
          uvOf: uvSide,
        );
      }
    }
    // The barrier itself, section by section, each one's ends seen once
    // the one beside it has gone.
    for (final (g, section) in sections.indexed) {
      if (section.right != right) continue;
      concrete.tag = g * MeshTags.parts;
      final r0 = section.from, r1 = section.to;
      final m = math.max(1, ((r1 - r0) / step).ceil());
      for (var j = 0; j < m; j++) {
        final s0 = r0 + (r1 - r0) * j / m, s1 = r0 + (r1 - r0) * (j + 1) / m;
        if (far(s0)) continue;
        final (_, _, fx, fz) = net.frameAt(k, (s0 + s1) / 2);
        final out = Vector3(-fz * side, 0, fx * side);
        strip(
          s0,
          s1,
          // (A little over"""),
("        strip(s0, s1, at(w, base + h), at(w, 0.1), _bcFace, out);\n        strip(s0, s1, at(w, 0.1), at(w, -bridgeDeck), _bcBeam, out);\n      }\n      // (Its two ends.)\n      for (final (s, way) in [(r0, -1.0), (r1, 1.0)]) {\n        if (far(s)) continue;\n        final (_, _, fx, fz) = net.frameAt(k, s);\n        final f","        strip(s0, s1, at(w, base + h), at(w, foot), _bcFace, out);\n      }\n      for (final (s, way) in [(r0, -1.0), (r1, 1.0)]) {\n        if (far(s)) continue;\n        final (_, _, fx, fz) = net.frameAt(k, s);\n        final f"),
("""            _bcFace,
            facing: f,
            uvOf: uvSide,
          )
          ..quad(
            q(0, -bridgeDeck),
            q(w, -bridgeDeck),
            q(w, base),
            q(0, base),
            _bcFace,
            facing: f,
            uvOf: uvSide,
          );
      }
    }
  }
""","""            _bcFace,
            facing: f,
            uvOf: uvSide,
          );
      }
    }
    concrete.tag = -1;
  }
"""),
("  const h = viaductBarrier, w = viaductBarrierWidth;\n","  const h = viaductBarrier, w = viaductBarrierWidth;\n  // (Where the barrier's outside starts over the deck's edge.)\n  final foot = math.max(base, 0.1);\n"),
("    // (Set in: only its front stands proud.)\n","""    // (One in a barrier goes with its section.)
    final right = l.out.x * -fz + l.out.z * fx < 0;
    final g = l.under
        ? -1
        : sections.indexWhere(
            (q) => q.right == right && l.s >= q.from && l.s <= q.to,
          );
    for (final mesh in [boxes, lit, dark]) {
      mesh.tag = g < 0 ? -1 : g * MeshTags.parts;
      if (g >= 0) mesh.groups[g] = concrete.groups[g]!;
    }
    // (Set in: only its front stands proud.)
"""),
("        _i.addAll([a, c, b, a, e, c]);\n","        _i.addAll([a, c, b, a, e, c]);\n        _t.addAll([tag, tag]);\n"),
])
ed(R+'road_viaduct.dart',[("        // (None where it is open to a slip road.)\n","        // (None where its barrier has a gap or it is open to a slip road.)\n        final whole = st.openTo(right: right, from: s - 0.5, to: s + 0.5);\n        if (whole.length != 1 || whole.single != (s - 0.5, s + 0.5)) continue;\n")])
# rail_build
s=rd(R+'rail_build.dart')
a="        if (p.name.startsWith('street_bridge_')) 'parapet',\n"; assert s.count(a)==1
s=s.replace(a,"        if (p.extras['bridge'] case final String of)\n          d.streets.any(\n                (st) => st.viaduct != null && of.startsWith('${st.id}_'),\n              )\n              ? 'viaduct'\n              : 'parapet',\n")
s=s.replace("  final walls = styles.contains('parapet');\n","  final walls = styles.contains('parapet') || styles.contains('viaduct');\n")
i=s.index("        piece(\n          'parapet_broken',"); j=s.index("        for (final (n, size, mass) in const [",i)
blk=s[i:j]
body=blk[blk.index("            // (Broken off in steps"):blk.rindex("          },\n        ),")]
s=s[:i]+"""        if (styles.contains('parapet'))
          piece(
            'parapet_broken',
            'Bridge parapet, broken',
            'tex:np_concrete',
            length: l,
            (m) => _brokenWall(m, bridgeParapetWidth, bridgeParapet),
          ),
        if (styles.contains('viaduct'))
          piece(
            'viaduct_broken',
            'Viaduct barrier, broken',
            'tex:np_concrete',
            length: l,
            (m) => _brokenWall(m, viaductBarrierWidth, viaductBarrier),
          ),
"""+s[j:]
body=re.sub(r"^    ","",body,flags=re.M)
body=body.replace("_brokenBlock(m, x0, x1, z0, z1, -0.02, tops);","_brokenBlock(m, x0, x1, z0 * across, z1 * across, -0.02, [\n for (final t in tops) t * up,\n]);").replace("final across = way.cross(Vector3(0, 0, 1)).normalized();","final side = way.cross(Vector3(0, 0, 1)).normalized();").replace("            across,\n            way,\n            across.cross(way),","side, way, side.cross(way),").replace("Vector3(x, y, z) + way","Vector3(x, y * up, z * across) + way")
s+="""
/// What is left of a concrete wall along a bridge's edge, [wide] and
/// [high], one section long.
void _brokenWall(_TrackMesh m, double wide, double high) {
  const l = railSectionLength, w = -0.3;
  final across = wide / 0.3, up = high / 0.9;
"""+body+"}\n"
wr(R+'rail_build.dart',s)
# rail_export
ed(R+'rail_export.dart',[
("  if (kind == 'parapet') {\n    return {","  if (kind == 'parapet' || kind == 'viaduct') {\n    return {"),
("        'hide': ['section'],\n        'show': [show('parapet_broken', 'section')],","        'hide': ['section', if (kind == 'viaduct') 'lamps'],\n        'show': [show('${kind}_broken', 'section')],"),
("              bridgeParapetWidth,\n              bridgeParapet,\n","              parapetWide(net.streets[i]),\n              parapetHigh(net.streets[i]),\n"),
("    if (d.tracks.isNotEmpty) {\n      for (final l in trackLinesOf(d)) {\n        for","""    // (The rock face uphill of a mountain road.)
    if (hillLandOf(d) case final hills?) {
      final net = streetNetOf(d);
      for (final (k, r) in hills.runs.indexed) {
        if (!r.up) continue;
        for (final (n, span) in hillSpans(r).indexed) {
          along(
            hillNode(net, hills.runs, k, n),
            [for (final p in span) (p.x, p.y, p.z)],
            0.6,
            [for (final p in span) p.height].reduce(math.max),
          );
        }
      }
    }
    if (d.tracks.isNotEmpty) {
      for (final l in trackLinesOf(d)) {
        for"""),
("            list.add({'node': node, 'triangles': range(r)});","            list.add({\n              'kind': wallKind,\n              'node': node,\n              'triangles': range(r),\n              'lamps': ?lampsOf(node, g),\n            });"),
("    final railNode = 'street_rails_${st.id}';\n","""    final railNode = 'street_rails_${st.id}';
    final wallKind = st.viaduct == null ? 'parapet' : 'viaduct';
    // (The lamps set into a viaduct's barrier, their box and their faces.)
    List<Object?>? lampsOf(String concrete, int g) {
      final of = concrete.substring(0, concrete.length - '_concrete'.length);
      final out = [
        for (final n in ['${of}_lampboxes', '${of}_lamps', '${of}_lamps_off'])
          if (tags[n]?[g * MeshTags.parts] case final r?)
            {'node': n, 'triangles': range(r)},
      ];
      return out.isEmpty ? null : out;
    }

"""),
("0.3 + bridgeParapetWidth,","0.3 + parapetWide(st),"),
("          ...where(_parapetLine(d, net, i, p), right, bridgeParapetWidth, {","          ...where(_parapetLine(d, net, i, p), right, parapetWide(st), {"),
("          'node': node,\n          'triangles': range(r),\n          'prev': beside(right","          'node': node,\n          'triangles': range(r),\n          'lamps': ?lampsOf(node, g),\n          'prev': beside(right"),
("      kinds.add('parapet');\n","      kinds.add(wallKind);\n"),
("        'kind': 'parapet',\n        'along'","        'kind': wallKind,\n        'along'"),
("        'solid': {'height': bridgeParapet, 'thickness': bridgeParapetWidth},","        'solid': {'height': parapetHigh(st), 'thickness': parapetWide(st)},"),
("        final o = p.right ? r - bridgeParapetWidth : bridgeParapetWidth - l;","        final o = p.right ? r - parapetWide(st) : parapetWide(st) - l;"),
("streetSurfaceAt(d, net, i, s) + foot, z + fx * o);","streetSurfaceAt(d, net, i, s, o) + foot, z + fx * o);"),
("  final behind = runs.any(\n    (r) => (r['sections']! as List).any((s) => (s as Map)['parapet'] != null),\n  );\n","""  final behind = {
    for (final r in runs)
      for (final s in (r['sections']! as List).cast<Map>())
        for (final p in s['parapet'] as List? ?? const [])
          (p as Map)['kind'] as String,
  };
"""),
("[...kinds, if (behind) 'parapet'].toSet()","{...kinds, ...behind}"),
("              'parapet' => parapetStages,","              'parapet' || 'viaduct' => parapetStages,"),
])
