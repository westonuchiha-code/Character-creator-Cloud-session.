export PATH=/opt/flutter/bin:$PATH S=/tmp/claude-0/s/657987531631/scratchpad R=/home/user/Character-creator-Cloud-session.
cp $S/zz_hash_test.dart $S/base/packages/room_kit/tool/; cp $S/zz_hash_test.dart $R/packages/room_kit/tool/
(cd $S/base/packages/room_kit; HOUT=$S/hb.txt flutter test --no-pub --dart-define=RUN=h tool/zz_hash_test.dart 2>&1 | tail -1) &
(cd $R/packages/room_kit; HOUT=$S/hn.txt flutter test --no-pub --dart-define=RUN=h2 tool/zz_hash_test.dart 2>&1 | tail -1); wait
rm $S/base/packages/room_kit/tool/zz_hash_test.dart $R/packages/room_kit/tool/zz_hash_test.dart
wc -l $S/hb.txt; diff $S/hb.txt $S/hn.txt && echo SAME; date -u
