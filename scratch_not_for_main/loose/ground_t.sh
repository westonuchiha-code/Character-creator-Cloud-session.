cd /tmp/claude-0/s/657987531631/scratchpad/try/apps/character_creator; export PATH=/opt/flutter/bin:$PATH
OUT=/tmp/claude-0/s/657987531631/scratchpad/st timeout 590 flutter test --no-pub --dart-define=RUN=a --enable-impeller --enable-flutter-gpu tool/zz_ground_test.dart 2>&1 | grep -E "^->|^you |^her |rror|\[E\]|passed|failed" | head -${N:-20}
