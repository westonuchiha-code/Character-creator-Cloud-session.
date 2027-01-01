s=open('test/pits_test.dart').read()
a=s.index("typedef _Tri = "); b=s.index("void main() {\n")
h=s[a:b]
s=s[:a]+s[b:]
s=s.replace("import 'package:room_kit/room_kit.dart';\n","import 'package:room_kit/room_kit.dart';\n\nimport 'seen_solid.dart';\n",1)
for o,n in (('_seenIsSolid','seenIsSolid'),('_drawn(','drawnRoom('),('_hit(','rayHit(')):
    s=s.replace(o,n); h=h.replace(o,n)
h=h.replace('_Tri','RoomTri')
def rep(a,b):
    global h
    assert h.count(a)==1,(h.count(a),a); h=h.replace(a,b)
rep("""    if (n.name.startsWith('obj_')) return;
""","""    if (n.name.startsWith('obj_')) return;
    // (Nor mouldings, rails and light cast on it: no game stops at them.)
    if (n.name.contains('_trim') || n.name.contains('_cast')) return;
""")
rep("""      return a > w.at - 0.1 && a < w.at + w.width + 0.1 && p.y < w.top + 0.1;
""","""      // (A tall window's surround stands out round it.)
      final m = w.styleInfo?.tall == null ? 0.1 : 0.4;
      return a > w.at - m &&
          a < w.at + w.width + m &&
          p.y < openingHole(d, w.id)!.top + math.max(0.1, m / 2);
""")
open('test/seen_solid.dart','w').write("""// In a room's exported file: is what a game is told is solid
// ([roomSolids]) what is seen, no wall nobody sees and no hole anyone
// could see out through? [seenIsSolid] sends rays through its air.
import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

"""+h.rstrip()+"\n")
open('test/pits_test.dart','w').write(s)
