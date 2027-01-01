cd /tmp/claude-0/s/954265419635/scratchpad/copy/apps/character_creator
p() { n=$1; sh=$2; shift 2; /opt/flutter/bin/flutter test tool/zz_frames_test.dart --plain-name frames --dart-define=OUT=/tmp/claude-0/s/954265419635/scratchpad/hands/wandfix2/parts/${n}_copy.png --dart-define=SHOTS="$sh" --dart-define=YB=-90 "$@" 2>&1 | grep -E "png|rror"; }
p stance "Juno:axeWand:2.2:1.4:gearStance:5.4,Juno:axeWand:2.2:1.4:gearStance:9,Juno:axeWand:2.2:1.4:gearStance:12.5,Juno:axeWand:1.6:1.2:gearStance:12.5"
p rest "#1:axeWand:2.2:1.4:REST:0,#4:axeWand:2.2:1.4:REST:0,#7:axeWand:2.2:1.4:REST:0,#8:axeWand:2.2:1.4:REST:0,#9:axeWand:2.2:1.4:REST:0,#10:axeWand:2.2:1.4:REST:0,#10:clearBox:1:1:REST:0,#7:twinSlot:1.6:1:REST:0" --dart-define=CY=-14 --dart-define=CS=62
p lips "#1:axeWand:2.2:1.4:vapePuffStance:1,#4:axeWand:2.2:1.4:vapePuffStance:1,#7:axeWand:2.2:1.4:vapePuffStance:1,#8:axeWand:2.2:1.4:vapePuffStance:1,#10:axeWand:2.2:1.4:vapePuffStance:1,#10:axeWand:2.2:1.4:vapeCastBig:1.2,#8:carbonStick:1:1:vapeCastBig:1.2,#10:clearBox:1:1:vapePuffNod:0.7"
p wall "Juno:axeWand:1:1:defendMagic:0.05,Juno:axeWand:1:1:defendMagic:0.2,Juno:axeWand:1:1:defendMagic:0.35,Juno:axeWand:1:1:defendMagic:0.5,Juno:axeWand:1:1:defendMagic:0.8,Juno:axeWand:1:1:defendMagic:1.45,#10:carbonStick:1:1:REST:0,#10:carbonStick:1:1:vapePuffStance:1"
timeout 300 /opt/flutter/bin/flutter test test/zz_time_test.dart 2>&1 | grep -E "ms|rror"
echo fin
