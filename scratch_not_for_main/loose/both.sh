# both.sh OUTa anime-ids OUTr id:who,.. : both kinds of character side by side in time
S=/tmp/claude-0/s/657987531631/scratchpad; export PATH=/opt/flutter/bin:$PATH
cd /home/user/Character-creator-Cloud-session./apps/character_creator
IFS=' ' read -ra R <<< "$4"
mkdir -p $3
(for x in "${R[@]}"; do flutter test test/zz_real_test.dart --enable-impeller --enable-flutter-gpu --dart-define=OUT=$3 --dart-define=EVERY=${EVERY:-1} --dart-define=ONLY=$x 2>&1 | grep -E "rror|failed|Exception" | head -5 | cut -c1-300; done) &
[ -n "$2" ] && $S/sgo.sh $1 $2 | grep -E "rror|failed|^none"
wait
