S=/tmp/claude-0/s/954265419635/scratchpad; R=$S/mainwt
for L in 0.04 0.002; do
 (cd $R/packages/room_kit; FLOG=$S/fl_room_$L.txt LEAST=$L /opt/flutter/bin/flutter test --no-pub test/flush_test.dart > $S/fl_room_$L.log 2>&1) &
done; wait
for L in 0.04 0.002; do
 (cd $R/packages/character_kit; FLOG=$S/fl_weapon_$L.txt LEAST=$L /opt/flutter/bin/flutter test --no-pub test/weapon_flush_test.dart > $S/fl_weapon_$L.log 2>&1; cd ../ride_kit; FLOG=$S/fl_ride_$L.txt LEAST=$L /opt/flutter/bin/flutter test --no-pub test/flush_test.dart > $S/fl_ride_$L.log 2>&1) &
done; wait
for f in $S/fl_*.log; do echo "$f $(tr '\r' '\n' < $f | tail -1 | cut -c1-60)"; grep "Actual\|per10k\|/10k" $f | head -5; done
