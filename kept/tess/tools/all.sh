cd "/home/user/Character-creator-Cloud-session./apps/creature_collector"
export PATH=$PATH:/opt/flutter/bin
S=/tmp/scratch; k=$1; i=0; f=""
for t in test/*_test.dart; do [ $((i%3)) = $k ] && f="$f $t"; i=$((i+1)); done
flutter test --enable-impeller --enable-flutter-gpu --concurrency=1 $f > $S/part$k.txt 2>&1
grep -E "Expected|Actual|\[E\]|passed|failed|rror:" $S/part$k.txt | cut -c1-220 | tail -12
