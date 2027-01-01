p='lib/src/moves/hand_place.dart'; s=open('/tmp/claude-0/s/954265419635/scratchpad/w3/hp20.dart').read()
def r(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a[:90]); s=s.replace(a,b)
r("length < 0.3) continue","length < 0.2) continue")
r("""        went[i] = went[i + 1] = true;
""","""        went[i] = went[i + 1] = true;
        // (over an edge of the figure, clear on one side and deep in it on
        // the other: a little further off does it)
        if (keepArm) deep = math.min(deep, 0.004 * fig);
""")
open(p,'w').write(s)
