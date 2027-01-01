S=/tmp/claude-0/s/954265419635/scratchpad
export Q=houseBrush/button/clear:3:low:14,houseBrush/googly/twine:2:high:9,flatBrush/button/twine:0:turn:14,flatBrush/button/banded:2:low:18,combBrush/sleepy/crimped:2:turn:13,mopStaff/googly/banded:4:high:4
TAG=new /opt/flutter/bin/flutter test test/zz_map_test.dart 2>&1 | grep -a "rror\|passed\|ailed"
python3 $S/mapd.py
