S=/tmp/claude-0/s/954265419635/scratchpad; cd $S/copy/apps/character_creator
timeout 550 /opt/flutter/bin/flutter test test/zz_meas_test.dart "${@:2}" 2>&1 | grep -E "^M|rror" > $S/$1.txt; bash $S/sum.sh $S/$1.txt; grep rror $S/$1.txt | head
