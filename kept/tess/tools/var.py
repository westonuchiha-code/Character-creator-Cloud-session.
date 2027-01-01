import sys
S='/tmp/scratch'
s=open(S+'/edit/wc_a.dart').read()
v=sys.argv[1]
def r(a,b):
    global s
    assert s.count(a)==1,a; s=s.replace(a,b)
if 'b' in v: # both places
    r("final open = math.min(_open(from, lift), _clearOfLeaves(from, lift));","""final open = math.min(
          math.min(_open(from, lift), _open(_mid, lift)),
          _clearOfLeaves(from, lift),
        );""")
if 'n' in v: # no wide look
    a=s.index("      if (math.max(left, right) <= now) {"); b=s.index("      if (math.max(left, right) > now) {"); s=s[:a]+s[b:]
if 's' in v: r("0.9 + 4.5 *","0.9 + 2.5 *")
open('lib/src/scene/walk_camera.dart','w').write(s)
