S=/tmp/claude-0/s/529021773904/scratchpad
for t in "$@"; do $S/f.sh test tool/world_build/export_test.dart --dart-define=TRACKS=$t --dart-define=TIMES=dusk,night > $S/exp_$t.log; tail -2 $S/exp_$t.log
python3 $S/zz_weight.py /home/user/Character-creator-Cloud-session./apps/test_track/assets/exports/$t/$t.world.json; done; date
