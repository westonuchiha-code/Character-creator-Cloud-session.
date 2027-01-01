export PATH=/opt/flutter/bin:$PATH; cd "/home/user/Character-creator-Cloud-session./apps/test_track"
run(){ for n in $@; do flutter test --no-pub -j 1 test/${n}_test.dart > /tmp/claude-0/s/529021773904/scratchpad/v_$n.log 2>&1; echo "$n: $(tail -1 /tmp/claude-0/s/529021773904/scratchpad/v_$n.log | cut -c1-140)"; grep -h "stuck [0-9]\|\[E\]\|Actual\|left: \[[a-z]" /tmp/claude-0/s/529021773904/scratchpad/v_$n.log | cut -c1-220 | grep -v "stuck 0$"; done; }
run world_drive world_real off_road stuck_on_tracks & 
run race_tracks world_tiles_drive & wait; echo DONE
