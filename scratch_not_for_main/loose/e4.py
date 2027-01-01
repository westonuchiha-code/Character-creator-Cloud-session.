import sys; sys.path.insert(0,'/tmp/claude-0/s/657987531631/scratchpad')
from ed import F
f=F('lib/src/moves/moves_falls.dart'); one=f.one
one(r"lift: -0\.3,","lift: -0.12,",'fallCurlUp')
one(r"Beat\(\s*1\.7,","Beat(1.7, lift: 0,",'fallCurlUp')
one(r"up: 0\.38,","up: 0.16,",'fallCurlUp')
f.save()
