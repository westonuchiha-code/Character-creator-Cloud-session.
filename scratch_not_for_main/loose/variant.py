import sys
p='lib/src/moves/moves.dart'; t=open(p).read()
t=t.replace("(armsSpaced(m.id) ||","((armsSpaced(m.id) && !(const bool.fromEnvironment('NOSP') && m.id == 'ledgeClimbUp')) ||",1)
t=t.replace("  dbgStage?.call('before', c, clip);\n  if (c.rig == 'human') {","  dbgStage?.call('before', c, clip);\n  if (c.rig == 'human' && !(const bool.fromEnvironment('NOST') && m.id == 'ledgeClimbUp')) {",1)
open(p,'w').write(t)
