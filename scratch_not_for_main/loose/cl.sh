S=/tmp/claude-0/s/657987531631/scratchpad; export PATH=/opt/flutter/bin:$PATH; cd $S/sl/apps/character_creator; : > $S/ph/cloth.done
go(){ flutter test --no-pub --dart-define=RUN=a --dart-define=REPORT=true --dart-define=BASES=$1 test/cloth_moves_test.dart > $S/ph/cloth_$1.out 2>&1; echo "$1 $?" >> $S/ph/cloth.done; }
mv $S/ph/cloth_*.out $S/ph/mt/ 2>/dev/null; go 1,4 &
sleep 75; (go 0,3; go 6,7,8) &
sleep 75; go 2,5 &
wait; cat $S/ph/cloth.done; grep -hE "bones off|TimeoutEx" $S/ph/cloth_*.out | cut -c1-260
