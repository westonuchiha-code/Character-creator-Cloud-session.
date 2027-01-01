import sys; sys.path.insert(0,'/tmp/claude-0/s/657987531631/scratchpad')
from ed import F
f=F('lib/src/moves/moves_falls.dart'); one=f.one
one(r"up: 0\.016, toes: 135","up: 0.07, toes: 135")
one(r"_kn\(-0\.11, 0\.46\)","_kn(-0.11, 0.5)",'fallKneesHands')
one(r"_kn\(0\.15, 0\.38\)","_kn(0.14, 0.35)",'fallBuckle'); one(r"_kn\(-0\.13, 0\.33\)","_kn(-0.14, 0.35)",'fallBuckle')
one(r"armR: Arm\(\(0\.5, -0\.85, 0\.2\), \(0\.1, -0\.6, 0\.8\)\)","armR: _prop",'fallBuckle')
one(r"\(62, 0, -10\)","(62, 0, 0)",'fallBuckle'); one(r"\(66, 0, -10\)","(66, 0, 0)",'fallBuckle')
one(r"x: 0\.06,","x: 0.02,",'fallBuckle'); one(r"spine: \(18, 0, -6\)","spine: (14, 0, 0)",'fallBuckle')
one(r"armL: Arm\(\(0\.2, -0\.3, 1\), \(-0\.15, -0\.6, 0\.8\)\),\s*armR: Arm\(\(0\.2, -0\.2, 1\), \(-0\.15, -0\.5, 0\.9\)\)","armL: Arm((0.25, 0.1, 1), (-0.05, 0.25, 1)), armR: Arm((0.25, 0.15, 1), (-0.05, 0.4, 1))",'fallCurlUp')
one(r"Foot\(0\.0[89],","Foot(0.12,",'fallCurlUp',3); one(r"Foot\(-0\.0[89],","Foot(-0.12,",'fallCurlUp',3)
one(r"Foot\(0\.(1|08),","Foot(0.13,",'fallTripReach',2,'flip: 66'); one(r"Foot\(-0\.1,","Foot(-0.13,",'fallTripReach',2,'flip: 66')
g=F('lib/src/moves/moves_manners.dart'); g.one(r"(  'fallKneesHands': [^\n]*\n)",r"\1  'fallBuckle': [(1.05, 0), (1.35, 1), (60, 1)],\n")
f.save(); g.save()
