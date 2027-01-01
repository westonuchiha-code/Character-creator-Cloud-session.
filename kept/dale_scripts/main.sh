export PATH=/opt/flutter/bin:$PATH S=/tmp/claude-0/s/529021773904/scratchpad
cd /home/user/Character-creator-Cloud-session./apps/test_track
flutter test --no-pub --no-test-assets tool/drive_video_test.dart --enable-impeller --enable-flutter-gpu --dart-define=TRACK=west_pass --dart-define=CAR=car_hotHatch --dart-define=FROM=690 --dart-define=SECONDS=11 --dart-define=FPS=15 --dart-define=WIDTH=800 --dart-define=OUT=$S/drift_snake.mp4 > $S/snake.log 2>&1
grep "^frame" $S/snake.log; tail -1 $S/snake.log
ffmpeg -loglevel error -y -i $S/drift_snake.mp4 -vf "fps=2,scale=400:-1,tile=5x5" -frames:v 1 $S/snake_c.png; echo FILMED
for n in race_tracks stuck_on_tracks off_road; do flutter test --no-pub -j 1 test/${n}_test.dart > $S/m_$n.log 2>&1; grep "stuck [0-9]\|\[E\]\|Expected\|Actual\|tries" $S/m_$n.log | cut -c1-250; echo "$n: $(tail -1 $S/m_$n.log | cut -c1-120)"; done
