cd "/home/user/Character-creator-Cloud-session./packages/room_kit"; export PATH=/opt/flutter/bin:$PATH
for n in "no spot twice" "on bumpy land"; do (timeout 280 flutter test --no-pub test/shadow_test.dart --plain-name "$n" 2>&1 | tr '\r' '\n' | grep -a "\[E\]\|Expected\|Actual\|rror\|passed\|failed" | cut -c1-200 | head -12)& done; wait
