S=/tmp/claude-0/s/529021773904/scratchpad
for t in west_pass east_pass; do
  until grep -q "frame 255" $S/$t.log 2>/dev/null; do sleep 2; done; sleep 45
  p=$(pgrep -f "flutter_tester.*" | head -1); if pgrep -f "TRACK=$t" >/dev/null; then echo "$t hung, stopped"; for q in $(pgrep -f "drive_video_test.dart.*TRACK=$t"); do kill $q; done; fi
done
