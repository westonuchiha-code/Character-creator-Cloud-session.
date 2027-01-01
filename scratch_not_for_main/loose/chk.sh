# chk.sh ids : tests + low points + pictures of the falls named, side by side
S=/tmp/claude-0/s/657987531631/scratchpad; cd /home/user/Character-creator-Cloud-session./apps/character_creator
dart analyze lib/src/moves test/planted_moves_test.dart 2>&1 | grep -E "error|warning" && exit 1
(flutter test test/planted_moves_test.dart > $S/t_planted.log 2>&1; tail -1 $S/t_planted.log | cut -c1-120; python3 $S/sum.py) &
(flutter test test/zz_low_test.dart 2>&1 | grep -E "^(Juno|Kei) fall|rror" | cut -c1-190) &
EVERY=2 $S/sgo.sh $S/f2 $1 | grep -v "null fit null arm null"; python3 $S/look.py $S/f2 $1; wait
