# outdir : all eight parts, four at a time, compiled once
cd "/home/user/Character-creator-Cloud-session./.claude/worktrees/more-hair/packages/character_kit"; mkdir -p $1; export OUT=$1
one() { /opt/flutter/bin/flutter test --no-pub test/hair_through_test.dart --name "$1: .*part $2" > $OUT/log_$1_$2.txt 2>&1; }
one Man "[12]" & one Man "[34]" & one Woman "[12]" & one Woman "[34]" & wait
cat $OUT/through_*.txt | sort > $OUT/all.txt; echo DONE
