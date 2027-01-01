S=/tmp/claude-0/s/954265419635/scratchpad; bash $S/one.sh
export ONLY='glassQuill/button/crimped|inkBrush/button/crimped|inkBrush/sleepy/banded|giantBrush/button/clear|combBrush/(googly|button)/clear|houseBrush/button/crimped|mopStaff/button/(crimped|clear)|striperBrush/sleepy/twine|striperBrush/button/crimped|flatBrush/button/twine'
B=SET=2,LR=0.6,CG=1.3,A=40,C=40,D=60,V=880,DI=0
bash $S/run3.sh t1:$B,CUT=2,NF=10,B=80 t2:$B,CUT=2,NF=30,B=80 t3:$B,CUT=2,NF=10,B=160 t4:$B,CUT=0,NF=10,B=160 > $S/t.log 2>&1
