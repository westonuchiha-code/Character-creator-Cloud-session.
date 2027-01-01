B=/tmp/claude-0/s/954265419635/scratchpad
cd "/home/user/Character-creator-Cloud-session./.claude/worktrees/more-hair/packages/character_kit"; F="/opt/flutter/bin/flutter test --no-pub"
mkdir -p $B/ht10; bash $B/ht.sh $B/ht10 > $B/ht10.log 2>&1
($F test/realistic_hair_test.dart > $B/v1.log 2>&1) &
($F test/hair_over_clothes_test.dart test/realistic_beard_test.dart test/hair_pieces_test.dart test/earrings_under_hair_test.dart > $B/v2.log 2>&1) &
($F $(ls test/realistic_*_test.dart test/skin_marks_test.dart | grep -v "realistic_hair_test\|beard_test") > $B/v3.log 2>&1) &
wait
