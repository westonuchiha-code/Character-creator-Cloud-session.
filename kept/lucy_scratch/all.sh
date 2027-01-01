export PATH=/opt/flutter/bin:$PATH; S=/tmp/claude-0/s/592422551017/scratchpad; R=/home/user/Character-creator-Cloud-session.
cd $R/packages/room_kit; flutter test --no-pub -j 3 > $S/f_rk.txt 2>&1
cd $R/apps/character_creator; flutter test --no-pub -j 3 $(ls test/room_*_test.dart test/every_option_room*_test.dart test/pack_room*_test.dart) > $S/f_app.txt 2>&1
cd $R/apps/test_track; flutter pub get --offline >/dev/null 2>&1; flutter test --no-pub > $S/f_tt.txt 2>&1
for f in rk app tt; do echo "== $f"; grep -h "All tests passed\|Some tests failed" $S/f_$f.txt | tail -1 | cut -c1-100; grep "\[E\]" $S/f_$f.txt | sed 's/.*test\///' | cut -c1-170; done
