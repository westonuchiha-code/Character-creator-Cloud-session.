for t in switchback ridge_run; do
  for k in 1 2; do
    /tmp/claude-0/s/529021773904/scratchpad/f.sh test tool/world_build/export_test.dart --dart-define=TRACKS=$t > /tmp/claude-0/s/529021773904/scratchpad/exp_$t.log
    grep -q "All tests passed" /tmp/claude-0/s/529021773904/scratchpad/exp_$t.log && break
    tail -5 /tmp/claude-0/s/529021773904/scratchpad/exp_$t.log; break
  done
  tail -2 /tmp/claude-0/s/529021773904/scratchpad/exp_$t.log; date
done
