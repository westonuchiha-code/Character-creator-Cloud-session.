# ex.sh base wand only defs
cd /tmp/claude-0/s/954265419635/scratchpad/ex/apps/character_creator; timeout 500 /opt/flutter/bin/flutter test test/zz_meas_test.dart --dart-define=BASES=$1 --dart-define=WAND=$2 --dart-define=ONLY=$3 $4 $5 $6 2>&1 | grep -E "^M|^DB|rror" | grep -v REST
