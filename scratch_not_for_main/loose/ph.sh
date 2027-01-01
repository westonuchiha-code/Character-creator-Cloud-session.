cd /tmp/claude-0/s/657987531631/scratchpad/base/apps/character_creator; export PATH=/opt/flutter/bin:$PATH
OUT=/tmp/claude-0/s/657987531631/scratchpad/ph timeout 590 flutter test --no-pub --dart-define=RUN=a --enable-impeller --enable-flutter-gpu tool/zz_phone_sheet_test.dart 2>&1 | tail -${N:-12}
