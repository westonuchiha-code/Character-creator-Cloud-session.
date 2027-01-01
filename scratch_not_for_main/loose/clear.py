p='lib/src/moves/moves_crawl.dart'; s=open(p).read()
def r(a,b,n=1):
    global s
    assert a in s,a; s=s.replace(a,b,n)
# regions into a shared helper
i=s.index("    // (which corners are round what)"); j=s.index("    for (var pass = 0; pass < 4; pass++) {",i)
s=s[:i]+s[j:]
r("  /// How thick it is where it touches in crawl [id].","""  /// The corners of its skins by what of it they are: round a knee, a foot
  /// (with the shin down to it), a hand (with the wrist), an elbow, the
  /// belly. (the skin, the corner)
  late final _near = () {
    final near = <String, List<(int, int)>>{};
    final knee = at['lowerLegL']!.y, elbow = at['lowerArmL']!.y;
    for (final (s, n) in skins.indexed) {
      final skin = n.skin!, bind = skin.bindPositions;
      final count = n.mesh!.vertexCount;
      final per = skin.jointIndices.length ~/ count;
      for (var v = 0; v < count; v++) {
        var best = 0;
        for (var k = 1; k < per; k++) {
          if (skin.weights[v * per + k] > skin.weights[v * per + best]) {
            best = k;
          }
        }
        final j = boneAt(skin, v * per + best).name;
        final y = bind[v * 3 + 1], side = j.endsWith('L') ? 'L' : 'R';
        final part = switch (j) {
          'upperLegL' || 'upperLegR' || 'lowerLegL' || 'lowerLegR' =>
            (y - knee).abs() < 0.1 * size
                ? 'knee$side'
                : y < knee
                ? 'shin$side'
                : null,
          'footL' || 'footR' => 'foot$side',
          'handL' || 'handR' => 'hand$side',
          'lowerArmL' || 'lowerArmR' =>
            y > elbow - 0.5 * fore ? 'fore$side' : 'wrist$side',
          'hips' || 'spine' || 'chest' => 'belly',
          _ => null,
        };
        if (part != null) (near[part] ??= []).add((s, v));
      }
    }
    return near;
  }();

  /// The lowest of each part of it as it is posed now.
  double Function(String part) _lows() {
    final nodes = <Node, Matrix4>{};
    for (final child in c.root.children) {
      child.visit(Matrix4.identity(), (n, m) => nodes[n] = m.clone());
    }
    for (final n in skins) {
      n.skin!.update(n.mesh!, nodes[n]!, nodes);
    }
    return (part) {
      var low = double.infinity;
      for (final (s, v) in _near[part] ?? const <(int, int)>[]) {
        low = math.min(low, skins[s].mesh!.positions[v * 3 + 1]);
      }
      return low;
    };
  }

  /// How much higher each hand, foot, knee and elbow goes than it is keyed,
  /// a part of the loop at a time, so that none dips into the floor on its
  /// way ([_steps] of them).
  static const _steps = 24;
  final _clears = <String, Map<String, List<double>>>{};

  void _clear(String id, _Thick t) {
    final by = _clears[id] = {
      for (final part in const ['hand', 'foot', 'knee', 'elbow'])
        for (final s in const ['L', 'R']) '$part$s': List.filled(_steps, 0.0),
    };
    double ring(List<double> v, int i) => v[(i % _steps + _steps) % _steps];
    for (var pass = 0; pass < 3; pass++) {
      final need = {
        for (final k in by.keys) k: List.filled(_steps, 0.0),
      };
      for (var i = 0; i < _steps; i++) {
        pose(id, i / _steps, t);
        final low = _lows();
        for (final s in const ['L', 'R']) {
          void see(String part, List<String> of) {
            final y = of.map(low).reduce(math.min);
            if (y < 0) need['$part$s']![i] = -y;
          }

          see('hand', ['hand$s', 'wrist$s']);
          see('foot', ['foot$s', 'shin$s']);
          see('knee', ['knee$s']);
          see('elbow', ['fore$s']);
        }
      }
      for (final e in by.entries) {
        final v = need[e.key]!;
        if (v.reduce(math.max) < 0.001) continue;
        // (as much as it needs, eased in and out over its neighbours)
        final most = [
          for (var i = 0; i < _steps; i++)
            [ring(v, i - 1), v[i], ring(v, i + 1)].reduce(math.max),
        ];
        by[e.key] = [
          for (var i = 0; i < _steps; i++)
            e.value[i] +
                (ring(most, i - 1) + 2 * most[i] + ring(most, i + 1)) / 4,
        ];
      }
    }
  }

  /// How much higher [part] goes [p] of the loop on.
  double _over(String id, String part, double p) {
    final v = _clears[id]?[part];
    if (v == null) return 0;
    final x = p % 1.0 * _steps, i = x.floor(), f = x - i;
    return v[i % _steps] * (1 - f) + v[(i + 1) % _steps] * f;
  }

  /// How thick it is where it touches in crawl [id].""")
i=s.index("        final nodes = <Node, Matrix4>{};\n        for (final child in c.root.children) {\n          child"); j=s.index("        for (final (side, leg, arm) in [",i)
s=s[:i]+"""        final lowest = _lows();
        void see(String as, String part) =>
            low[as] = math.min(low[as] ?? double.infinity, lowest(part));

"""+s[j:]
r("          if (arm.kind == _Arm.palm) see('palm', 'hand$side');","          if (arm.kind == _Arm.palm) see('palm', 'hand$side');")
r("    return t;\n  }();","    _clear(id, t);\n    return t;\n  }();")
r("          t.knee + e.value.y * size,\n","          t.knee + e.value.y * size + _over(id, 'knee${e.key}', p),\n")
r("a.y - t.knee - l.y * size)","a.y - t.knee - l.y * size - _over(id, 'knee$s', p))")
r("t.foot + l.kick * size;","t.foot + l.kick * size + _over(id, 'foot$s', p);")
r("        (a.kind == _Arm.elbow ? t.elbow : t.palm) + a.y * size,","""        (a.kind == _Arm.elbow
                ? t.elbow + _over(id, 'elbow$s', p)
                : t.palm + _over(id, 'hand$s', p)) +
            a.y * size,""")
r("        final wrist = t.elbow + 0.05 * size * r.up;","        final wrist = t.elbow + 0.05 * size * r.up + _over(id, 'hand$s', p);")
open(p,'w').write(s)
p='test/crawl_moves_test.dart'; s=open(p).read()
r("              q[node.name] = Quaternion.fromRotation(w.getRotation());","              q[node.name] = node.rotation.clone()..normalize();")
r("if (!name.startsWith('Mini'))","if (!name.startsWith('Mini') && !name.startsWith('Extreme'))")
r("      if (!name.startsWith('Mini') &&","      // (the smallest and the far ends of the sliders are for people who\n      // do a few simple things: EXPORTS.md, `fitMarkers.body`)\n      if (!name.startsWith('Mini') &&")
r("            if (node.skin == null) return;","            // (long hair hangs down past a low face: it is not the body)\n            if (node.skin == null || node.name.contains('hair')) return;")
r("p[k + 1] < 0.006","p[k + 1] < 0.012")
r("under > 0.02)","under > 0.012)")
open(p,'w').write(s)