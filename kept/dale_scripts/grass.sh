export PATH=/opt/flutter/bin:$PATH S=/tmp/claude-0/s/529021773904/scratchpad
cd /home/user/Character-creator-Cloud-session./apps/test_track
f(){ flutter test --no-pub --no-test-assets tool/drive_video_test.dart --enable-impeller --enable-flutter-gpu --dart-define=TRACK=switchback --dart-define=CAR=car_hotHatch --dart-define=AT=-44,280,90 $2 --dart-define=FPS=15 --dart-define=WIDTH=800 --dart-define=OUT=$S/$1.mp4 > $S/$1.log 2>&1
 ffmpeg -loglevel error -y -i $S/$1.mp4 -vf "fps=3,scale=400:-1,tile=5x4" -frames:v 1 $S/$1_c.png; echo "$1 $(tail -1 $S/$1.log)"; grep "^frame" $S/$1.log | tail -3; }
f grass_spin "--dart-define=SPIN=true --dart-define=SECONDS=6"
