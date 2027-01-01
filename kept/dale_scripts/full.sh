export PATH=/opt/flutter/bin:$PATH; cd "/home/user/Character-creator-Cloud-session./apps/test_track"
run(){ for n in $@; do flutter test --no-pub -j 1 test/${n}_test.dart > /tmp/claude-0/s/529021773904/scratchpad/f_$n.log 2>&1; echo "$n: $(tail -1 /tmp/claude-0/s/529021773904/scratchpad/f_$n.log | cut -c1-130)"; done; }
run race_tracks wall_corner rock_faces rails sim drift street_drift game lap_timer input car_lamps package_source &
run stuck_on_tracks off_road world_stream world_real world_drive world_tiles_drive world_read world_files world_plunge & wait
run widget ui perf
echo DONE
