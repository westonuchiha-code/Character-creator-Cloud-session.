cd "/home/user/Character-creator-Cloud-session./apps/creature_collector"
export PATH=$PATH:/opt/flutter/bin
flutter test --enable-impeller --enable-flutter-gpu --concurrency=2 "$@" > /tmp/scratch/rt.txt 2>&1
grep -v "^ *$" /tmp/scratch/rt.txt | grep -E "Expected|Actual|\[E\]|passed|failed|bank|from |Error|_test.dart [0-9]" | tail -50 | cut -c1-260
