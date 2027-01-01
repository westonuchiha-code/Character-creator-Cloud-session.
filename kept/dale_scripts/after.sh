export PATH=/opt/flutter/bin:$PATH
cd "/home/user/Character-creator-Cloud-session./apps/test_track"
O=/tmp/claude-0/-home-user-Character-creator-Cloud-session-/1c01a1b5-becd-5ec7-b8db-7369454e8b8b/tasks/bwg95lx6y.output
while [ $(wc -l < $O) -lt 7 ]; do sleep 2; done
tail -n +4 $O | cut -c1-140
for t in game stuck_on_tracks; do flutter test -j 1 test/${t}_test.dart > /tmp/claude-0/s/529021773904/scratchpad/t_$t.log 2>&1; echo "$t: $(tail -1 /tmp/claude-0/s/529021773904/scratchpad/t_$t.log | cut -c1-120)"; done
flutter test --no-pub --no-test-assets tool/drive_video_test.dart --enable-impeller --enable-flutter-gpu --dart-define=TRACK=rally --dart-define=CAR=car_kei4x4 --dart-define=FROM=1000 --dart-define=SECONDS=18 --dart-define=FPS=15 --dart-define=WIDTH=800 --dart-define=OUT=/tmp/claude-0/s/529021773904/scratchpad/rally4x4.mp4 > /tmp/claude-0/s/529021773904/scratchpad/film.log 2>&1
tail -1 /tmp/claude-0/s/529021773904/scratchpad/film.log
V=/home/user/Character-creator-Cloud-session./review/world/video
ffmpeg -loglevel error -y -i /tmp/claude-0/s/529021773904/scratchpad/rally4x4.mp4 -vf "fps=1,scale=400:-1,tile=5x4" -frames:v 1 /tmp/claude-0/s/529021773904/scratchpad/rally4x4_c.png
ffmpeg -loglevel error -y -i /tmp/claude-0/s/529021773904/scratchpad/rally4x4.mp4 -vf "fps=12,scale=520:-1:flags=lanczos,split[a][b];[a]palettegen=max_colors=128[p];[b][p]paletteuse=dither=bayer:bayer_scale=4" $V/rally_kei4x4.gif
cp /tmp/claude-0/s/529021773904/scratchpad/rally4x4.mp4 $V/rally_kei4x4.mp4; ls -la $V | grep 4x4
