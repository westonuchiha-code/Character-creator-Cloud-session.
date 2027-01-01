p='lib/src/moves/hand_place.dart'; s=open('/tmp/claude-0/s/954265419635/scratchpad/w3/hp10.dart').read()
def r(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a[:90]); s=s.replace(a,b)
r("""  bool touches(_VapeHold h) => all.any((w) {
""","""  // (the key it touched at last is looked at first)
  bool touches(_VapeHold h) {
    final at = all.indexWhere((w) => touching(w, h));
    if (at > 0) all.insert(0, all.removeAt(at));
    return at >= 0;
  }
""")
i=s.index("  // (the key it touched at last is looked at first)"); 
j=s.index("    final a = aim(w, h);",i); k=s.index("  });\n",j)
body=s[j:k]
s=s[:i]+"  bool touching(Map<String, Matrix4> w, _VapeHold h) {\n"+body+"  }\n\n"+s[i:j]+s[k+len("  });\n"):]
r("    samples = all;\n    least = total(best);\n","    samples = [...all];\n    worstFirst();\n    least = total(best);\n")
r("""  final first = _best(coarse, 36);
""","""  // (the poses the best way is hardest in first: another is told worse from
  // the fewest of them)
  void worstFirst() {
    final by = {for (final s in samples) s: cost(s, best)};
    samples.sort((a, b) => by[b]!.compareTo(by[a]!));
  }

  final first = _best(coarse, 36);
""")
r("""  // (a hold clear at every key is not left for one that is not)
""","""  worstFirst();
  least = total(best);
  // (a hold clear at every key is not left for one that is not)
""")
# worstFirst uses best -> move after best decl
s=s.replace("""  // (the poses the best way is hardest in first: another is told worse from
  // the fewest of them)
  void worstFirst() {
    final by = {for (final s in samples) s: cost(s, best)};
    samples.sort((a, b) => by[b]!.compareTo(by[a]!));
  }

  final first = _best(coarse, 36);
  var best = first.first.$2;
""","""  final first = _best(coarse, 36);
  var best = first.first.$2;
  // (the poses the best way is hardest in first: another is told worse from
  // the fewest of them)
  void worstFirst() {
    final by = Map<Map<String, Matrix4>, double>.identity();
    for (final s in samples) {
      by[s] = cost(s, best);
    }
    samples.sort((a, b) => by[b]!.compareTo(by[a]!));
  }

""")
open(p,'w').write(s)
