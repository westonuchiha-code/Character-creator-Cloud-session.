export PATH=/opt/flutter/bin:$PATH S=/tmp/claude-0/s/529021773904/scratchpad
cd /home/user/Character-creator-Cloud-session./apps/test_track
run(){ timeout 1500 flutter test --no-pub --no-test-assets tool/drive_video_test.dart --enable-impeller --enable-flutter-gpu --dart-define=TRACK=$1 --dart-define=CAR=$2 --dart-define=FROM=$3 --dart-define=SECONDS=$4 --dart-define=FPS=15 --dart-define=WIDTH=800 --dart-define=OUT=$S/$1.mp4 > $S/$1.log 2>&1; }
run switchback car_hotHatch 400 18 & run ridge_run car_roadster 170 18 & wait
for t in switchback ridge_run; do grep "frame\|passed\|E]" $S/$t.log | tail -n 20; ffmpeg -loglevel error -y -i $S/$t.mp4 -vf "fps=1,scale=400:-1,tile=5x4" -frames:v 1 $S/${t}_c.png; done
