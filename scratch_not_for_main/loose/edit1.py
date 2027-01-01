import re
p='lib/src/moves/moves_ground.dart'; s=open(p).read()
def r(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a); s=s.replace(a,b)
r("""import 'moves.dart';
""","""import 'package:engine3d/engine3d.dart' show Quaternion, Vector3, Matrix3;

import 'moves.dart';
""")
r("""    this.sole = const [
      (-0.075, -0.105), (0.21, -0.105), (0.275, -0.075), //
    ],
  });
""","""    this.sole = const [
      (-0.075, -0.105), (0.21, -0.105), (0.275, -0.075), //
    ],
    this.under = const [],
  });
""")
r("""  final List<(double, double)> sole;

  /// The figure""","""  final List<(double, double)> sole;

  /// All of the shoe near the floor (its arch is not on [sole]): what of
  /// it is over a step's edge can be left out.
  final List<(double, double)> under;

  /// The figure""")
r("""    required this.armOut,
  });

  /// Seconds two""","""    required this.armOut,
    this.bob = 0,
    this.kick = 0,
    this.sway = 2,
  });

  /// Seconds two""")
r("""  final double turn, armSwing, elbow, elbowSwing, armOut;

  /// Metres""","""  final double turn, armSwing, elbow, elbowSwing, armOut;

  /// Running (a moment with both feet off the ground in each step): how
  /// far the body falls and rises, and how far the heel is thrown up
  /// behind (metres on the base figure's legs).
  final double bob, kick;
  bool get runs => onFloor < 0.5;

  /// Degrees the body leans over the foot it stands on.
  final double sway;

  /// Metres""")
# sole
a=s.index("    final edge = ground.near + g.run - _land - 0.005;\n"); b=s.index("  }();\n  int get _ball")
s=s[:a]+"""    final edge = ground.near + g.run - _land - 0.005;
    if (edge >= l.sole[l.flatBall].$1) return l.sole;
    // (Of the shoe itself: a line across to its ball would put the edge
    // under an arch that does not touch it.)
    final on = [
      for (final p in l.under)
        if (p.$1 < edge) p,
    ];
    if (on.length > 2) return LegSize.soleOf(on);
    return [
      for (final p in l.sole)
        if (p.$1 < edge) p,
      (edge, -l.ankleY),
    ];
"""+s[b:]
r("  int get _ball => math.min(l.flatBall, _sole.length - 1);","""  late final int _ball = math.max(
    0,
    _sole.lastIndexWhere((p) => p.$2 < -l.ankleY + 0.004),
  );""")
# kick
r("        y: w.y + _over[i] + (_over[i + 1] - _over[i]) * (at - i),","""        y:
            w.y +
            _over[i] +
            (_over[i + 1] - _over[i]) * (at - i) +
            g.kick *
                l.scale *
                math.pow(math.sin(math.pi * math.pow(u, 0.6)), 2) *
                (1 - u),""")
# heights
r("""    for (var pass = 0; pass < 6; pass++) {
      h = [""","""    if (g.runs) {
      // (Running, the body goes on through the air between the steps: as
      // high as the standing legs let it, all the way round.)
      double bob(int i) =>
          -g.bob * l.scale * math.cos(4 * math.pi * (i / n - g.onFloor * 0.45));
      var line = double.infinity;
      for (var i = 0; i < n; i++) {
        line = math.min(line, h[i] - bob(i));
      }
      return [for (var i = 0; i < n; i++) line + bob(i)];
    }
    for (var pass = 0; pass < 6; pass++) {
      h = [""")
r("    final sway = 2.0 * math.sin(tau * (p - 0.05));","    final sway = g.sway * math.sin(tau * (p - 0.05));")

# new gaits
i=s.index("/// The foot bent up at the ankle at most")
j=s.rindex("};",0,i)
def G(id,**k):
    return "  '%s': GroundGait(\n%s  ),\n"%(id,"".join("    %s: %s,\n"%(a,b) for a,b in k.items()))
new=""
new+="  // (a gentle slope: 10 degrees)\n"
new+=G('walkUpGentle',cycle=1.0,grade=0.176,speed=1.1,onFloor=0.58,reach=0.27,strike=-10,heelOff=44,high=0.99,clearance=0.03,lean=8,look=0,turn=5,armSwing=22,elbow=22,elbowSwing=10,armOut=6)
new+=G('walkDownGentle',cycle=0.95,grade=-0.176,speed=1.05,onFloor=0.57,reach=0.27,strike=-13,heelOff=28,high=0.98,clearance=0.03,lean=-2,look=4,turn=5,armSwing=16,elbow=20,elbowSwing=8,armOut=8)
new+="  // (shallow steps, as before a public building)\n"
new+=G('walkUpStairsLow',cycle=1.05,rise=0.15,run=0.3,onFloor=0.6,reach=0.24,strike=-2,heelOff=36,high=0.985,clearance=0.025,lean=8,look=5,turn=4,armSwing=18,elbow=24,elbowSwing=10,armOut=7)
new+=G('walkDownStairsLow',cycle=0.95,rise=-0.15,run=0.3,onFloor=0.59,reach=0.2,strike=14,heelOff=26,high=0.975,clearance=0.02,lean=0,look=11,turn=4,armSwing=13,elbow=22,elbowSwing=7,armOut=10)
new+="  // (running: on stairs each foot takes two steps)\n"
run=dict(elbow=82,elbowSwing=14,armOut=9,sway=1)
new+=G('runUpSlope',cycle=0.64,grade=0.4,speed=1.5,onFloor=0.36,reach=0.2,strike=8,heelOff=50,high=0.97,clearance=0.04,lean=20,look=-2,turn=8,armSwing=38,bob=0.02,kick=0.1,**run)
new+=G('runDownSlope',cycle=0.6,grade=-0.4,speed=1.6,onFloor=0.34,reach=0.24,strike=-8,heelOff=30,high=0.95,clearance=0.04,lean=0,look=8,turn=6,armSwing=26,bob=0.02,kick=0.1,**{**run,'armOut':15})
new+=G('runUpGentle',cycle=0.62,grade=0.176,speed=1.95,onFloor=0.32,reach=0.2,strike=0,heelOff=48,high=0.965,clearance=0.04,lean=15,look=0,turn=8,armSwing=37,bob=0.022,kick=0.15,**run)
new+=G('runDownGentle',cycle=0.61,grade=-0.176,speed=2.1,onFloor=0.31,reach=0.22,strike=-6,heelOff=38,high=0.955,clearance=0.04,lean=6,look=4,turn=7,armSwing=32,bob=0.022,kick=0.15,**{**run,'armOut':11})
new+=G('runUpStairs',cycle=0.72,rise=0.2,run=0.25,stepsEach=2,onFloor=0.42,reach=0.24,strike=4,heelOff=44,high=0.975,clearance=0.03,lean=19,look=6,turn=7,armSwing=36,bob=0.015,**run)
new+=G('runDownStairs',cycle=0.66,rise=-0.2,run=0.25,stepsEach=2,onFloor=0.38,reach=0.16,strike=20,heelOff=26,high=0.96,clearance=0.03,lean=3,look=14,turn=5,armSwing=22,bob=0.015,**{**run,'armOut':15})
new+=G('runUpStairsLow',cycle=0.68,rise=0.15,run=0.3,stepsEach=2,onFloor=0.38,reach=0.24,strike=2,heelOff=44,high=0.97,clearance=0.03,lean=16,look=5,turn=7,armSwing=36,bob=0.018,**run)
new+=G('runDownStairsLow',cycle=0.64,rise=-0.15,run=0.3,stepsEach=2,onFloor=0.36,reach=0.2,strike=14,heelOff=28,high=0.955,clearance=0.03,lean=4,look=11,turn=6,armSwing=25,bob=0.018,**{**run,'armOut':13})
s=s[:j]+new+s[j:]
open(p,'w').write(s)

p='lib/src/moves/moves.dart'; s=open(p).read()
r("""    size: c.hipsY / c.liftRef,
    sole: sole,
""","""    size: c.hipsY / c.liftRef,
    sole: sole,
    under: low,
""")
open(p,'w').write(s)
p='lib/src/moves/moves_remix.dart'; s=open(p).read()
r("""  'walkUpSlope': 'ground',
  'walkDownSlope': 'ground',
  'walkUpStairs': 'ground',
  'walkDownStairs': 'ground',
""","  ...groundRoots,\n")
open(p,'w').write(s)
