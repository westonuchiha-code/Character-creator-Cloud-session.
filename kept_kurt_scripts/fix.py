p='lib/src/facet/hand_set.dart'; s=open(p).read()
def r(a,b):
    global s
    assert a in s,a
    s=s.replace(a,b)
r("      at(58, path * 1.08, hw * 0.56),\n      at(150, path * 1.0, hw * 0.7),","      at(58, path * 1.34, hw * 0.56),\n      at(150, path * 1.3, hw * 0.7),")
r("""    final face = at + up * (pinchGap / 2 + r * end);
    _nub(Vector3(-th * 0.7, -0.2 * len, hw * 0.44), face, r, end, up);
""","""    // (the edge of its end nearest the tip comes to the gap's far side)
    final root = Vector3(-th * 0.7, -0.2 * len, hw * 0.44);
    final along = (at - root).normalized();
    final out = (up - along * up.dot(along)).normalized();
    final face = at + up * (pinchGap / 2) + out * (r * end);
    _nub(root, face, r, end, up);
""")
open(p,'w').write(s)
