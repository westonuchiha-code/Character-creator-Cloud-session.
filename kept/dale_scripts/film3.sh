export PATH=/opt/flutter/bin:$PATH S=/tmp/claude-0/s/529021773904/scratchpad
V=/home/user/Character-creator-Cloud-session./review/world/video
cd /home/user/Character-creator-Cloud-session./apps/test_track
run(){ timeout 1200 flutter test --no-pub --no-test-assets tool/drive_video_test.dart --enable-impeller --enable-flutter-gpu --dart-define=TRACK=$1 --dart-define=CAR=$2 --dart-define=FROM=$3 --dart-define=SECONDS=18 --dart-define=FPS=15 --dart-define=WIDTH=800 --dart-define=OUT=$S/$1.mp4 > $S/$1.log 2>&1
 ffmpeg -loglevel error -y -i $S/$1.mp4 -vf "fps=1,scale=400:-1,tile=5x4" -frames:v 1 $S/$1_c.png
 ffmpeg -loglevel error -y -i $S/$1.mp4 -vf "fps=12,scale=520:-1:flags=lanczos,split[a][b];[a]palettegen=max_colors=128[p];[b][p]paletteuse=dither=bayer:bayer_scale=4" $V/$1.gif; cp $S/$1.mp4 $V/; echo $1; grep "frame\|rror" $S/$1.log | tail -4; }
run rally car_hotHatch 1000; run west_pass car_retroCoupe 700; run east_pass car_roadster 1050
