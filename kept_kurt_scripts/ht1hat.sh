# out hat-substring : one hat, both bodies, all hair
cd "/home/user/Character-creator-Cloud-session./.claude/worktrees/more-hair/packages/character_kit"; mkdir -p $1
sed "s/        if (i % parts != part) continue;/        if (part != 0 || !'$2'.split(',').contains(hat.id)) continue;/" test/hair_through_test.dart > test/zz_one_test.dart
OUT=$1 /opt/flutter/bin/flutter test --no-pub test/zz_one_test.dart --name "part 1" > $1/log 2>&1; rm test/zz_one_test.dart; tail -1 $1/log; cat $1/through_*
