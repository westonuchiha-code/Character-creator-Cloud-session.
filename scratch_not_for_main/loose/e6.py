import re,sys
sys.path.insert(0,'/tmp/claude-0/s/657987531631/scratchpad')
p='lib/src/moves/moves_planted.dart';s=open(p).read()
def r(a,b):
    global s
    assert s.count(a)==1,(a,s.count(a)); s=s.replace(a,b)
r("""/// as (out to its own side, up, ahead) of the chest.
class Arm {
  const Arm(this.upper, this.fore);
  final V3 upper, fore;
""","""/// as (out to its own side, up, ahead) of the chest. [turn]: the hand turned
/// about the fore arm (degrees), the thumb from the inside up.
class Arm {
  const Arm(this.upper, this.fore, {this.turn = 0});
  final V3 upper, fore;
  final double turn;
""")
r("one(b.lies, 40), one(b.air, 41),\n","one(b.lies, 40), one(b.air, 41),\n    b.armL?.turn ?? was![42], b.armR?.turn ?? was![43],\n")
r("    pose['lowerArmR'] = fr;\n","    pose['lowerArmR'] = fr;\n    if (handsTurn) {\n      pose['handL'] = (0, -f[42], 0);\n      pose['handR'] = (0, f[43], 0);\n    }\n")
m=re.search(r"\n  final keys = [^\n]*\n",s); assert m
s=s[:m.end()]+"  final handsTurn = v.any((p) => p[42] != 0 || p[43] != 0);\n"+s[m.end():]
open(p,'w').write(s)
from ed import F
f=F('lib/src/moves/moves_gestures.dart')
f.save()
p='lib/src/moves/moves_gestures.dart';s=open(p).read()
def sec(id,fn):
    global s
    i=s.index(f"'{id}',",s.index('final gestures')); j=s.find('plantedMove(',i); j=len(s) if j<0 else j
    b=fn(re.sub(r"Arm\(\s*(\([^)]*\)),\s*(\([^)]*\)),?\s*\)",r"Arm(\1, \2)",s[i:j])); s=s[:i]+b+s[j:]
def sub(*prs):
    def fn(b):
        for a,c in prs:
            assert a in b,(a,b[:60]); b=b.replace(a,c)
        return b
    return fn
sec('gestThumbsUp',sub(("(0.0, 1, 0.35))","(0.0, 1, 0.35), turn: 60)"),("(-0.05, 0.3, 1))","(-0.05, 0.15, 1), turn: 90)")))
sec('gestSalute',sub(("(-0.62, 0.8, 0.22))","(-0.81, 0.58, 0.07), turn: 30)"),("Arm((0.95, 0.12, 0.3)","Arm((0.95, 0.12, 0.29)")))
sec('gestPerfect',sub(("(0.05, 1, 0.3))","(0.05, 1, 0.3), turn: 80)"),("(0.05, 1, 0.45))","(0.05, 1, 0.45), turn: 80)")))
sec('gestShyFingers',sub(("Arm((0.55, -0.75, 0.45), (-0.62, 0.1, 0.72))","Arm((0.5, -0.81, 0.31), (-0.83, 0.05, 0.56))"),("Arm((0.62, -0.75, 0.4), (-0.4, 0.12, 0.85))","Arm((0.62, -0.78, 0.13), (-0.74, 0.06, 0.67))")))
sec('gestWatching',sub(("Arm((0.72, -0.2, 0.75), (-0.62, 0.85, -0.02))","Arm((0.44, -0.4, 0.8), (-0.68, 0.72, 0.14))")))
sec('gestShoulderRoll',sub(("Arm((0.15, -0.3, 1), (-0.85, 0.5, 0.05))","Arm((-0.46, -0.18, 0.87), (-0.82, 0.39, -0.42))")))
sec('gestPalmTap',sub(("Arm((0.42, -0.85, 0.35), (-0.45, 0.02, 0.9))","Arm((0.28, -0.84, 0.47), (-0.83, -0.01, 0.55), turn: 180)"),("Arm((0.5, -0.8, 0.35), (-0.45, 0.25, 0.85))","Arm((0.27, -0.75, 0.61), (-0.86, 0.22, 0.47))"),("Arm((0.55, -0.75, 0.35), (-0.25, 0.9, 0.55))","Arm((0.32, -0.68, 0.66), (-0.7, 0.64, 0.32))")))
sec('gestThroat',sub(("Arm((0.5, -0.05, 0.9), (-0.95, 0.3, -0.05))","Arm((0.15, -0.01, 0.99), (-0.97, 0.18, -0.18))"),("Arm((1, -0.05, 0.3), (-0.85, 0.2, 0.5))","Arm((0.81, 0, 0.59), (-0.98, 0.17, 0.13))")))
sec('gestFistChin',sub(("Arm((0.4, -0.75, 0.75), (-0.32, 1, 0.12))","Arm((0.1, -0.77, 0.63), (-0.73, 0.67, 0.13))")))
open(p,'w').write(s)
