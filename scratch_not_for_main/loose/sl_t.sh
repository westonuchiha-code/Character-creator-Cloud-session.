cd /tmp/claude-0/s/657987531631/scratchpad/sl/apps/character_creator; export PATH=/opt/flutter/bin:$PATH
export TALL=${TALL:-2.1} Y=${Y:-0.88} PITCH=${PITCH:--0.1} VIEW=${VIEW:-58}
OUT=/tmp/claude-0/s/657987531631/scratchpad/st timeout 1500 flutter test --no-pub --dart-define=RUN=a --enable-impeller --enable-flutter-gpu tool/zz_go_test.dart 2>&1 | grep -E "^->|^you |^her |rror|\[E\]|passed|failed|dart:|DBG" | head -60
