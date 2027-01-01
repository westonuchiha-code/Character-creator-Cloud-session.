S=/tmp/claude-0/s/529021773904/scratchpad
cd "/home/user/Character-creator-Cloud-session./apps/test_track"
p(){ o=$1; shift; timeout 1500 /opt/flutter/bin/flutter test --no-pub --concurrency=2 --reporter=expanded "$@" > $S/$o.log 2>&1; bash $S/f.sh $S/$o.log > $S/$o.sum; }
p full1 test/{drift,game,input,lap_timer,perf,sim,ui,widget}_test.dart &
p full2 test/{world_drive,world_read,world_files,world_plunge,world_tiles_drive,world_real}_test.dart &
wait
p full3 test/world_stream_test.dart test/race_tracks_test.dart
echo end > $S/fullend
