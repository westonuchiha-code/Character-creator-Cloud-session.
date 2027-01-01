cd "/home/user/Character-creator-Cloud-session./apps/test_track"
while ! grep -qE "passed|failed" /tmp/claude-0/s/529021773904/scratchpad/a2.log; do sleep 2; done
rm test/zz_all_test.dart
for t in stuck_on_tracks game off_road race_tracks world_stream widget package_source; do flutter test -j 1 test/${t}_test.dart > /tmp/claude-0/s/529021773904/scratchpad/t_$t.log 2>&1; echo "$t: $(tail -1 /tmp/claude-0/s/529021773904/scratchpad/t_$t.log | cut -c1-120)"; done
