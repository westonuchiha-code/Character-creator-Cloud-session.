import sys; sys.path.insert(0,'/tmp/claude-0/s/657987531631/scratchpad')
from ed import F
f=F('lib/src/moves/moves_falls.dart'); one=f.one
one(r"\s*lies: 0\.[26],","",'fallCurlUp',2)
one(r"_kn\((-?)0\.14, 0\.35\)",r"_kn(\g<1>0.09, 0.35)",'fallBuckle',2)
t=F('test/planted_moves_test.dart')
t.one(r"\{'skin:body', 'skin:hem'\}","{'skin:body', 'skin:hem', 'skin:head', 'skin:skull'}")
f.save(); t.save()
