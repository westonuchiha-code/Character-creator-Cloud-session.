H=/tmp/claude-0/s/657987531631/scratchpad/helper
# h.sh out move rows view times
export PATH=/opt/flutter/bin:$PATH; cd /home/user/Character-creator-Cloud-session./apps/character_creator; mkdir -p $H/$1
flutter test tool/everyday_sheet_test.dart --dart-define=OUT=$H/$1 --dart-define=MOVES=$2 --dart-define=VIEWS=$4 "--dart-define=ROWS=$3" --dart-define=TIMES=$5 --dart-define=CELL=420 --dart-define=ZOOM=0,0.75,-0.12,1.0 2>&1 | tail -1
