cd /tmp/claude-0/s/657987531631/scratchpad/go/apps/character_creator; export PATH=/opt/flutter/bin:$PATH
export TALL=${TALL:-1.35} Y=${Y:-0.36} PITCH=${PITCH:--0.22} VIEW=${VIEW:-58}
OUT=/tmp/claude-0/s/657987531631/scratchpad/st timeout 590 flutter test --no-pub --dart-define=RUN=a --enable-impeller --enable-flutter-gpu tool/zz_crawl_test.dart 2>&1 | grep -E "^->|^you |^her |rror|\[E\]|passed|failed|dart:|DBG" | head -60
