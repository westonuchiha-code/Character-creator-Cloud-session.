cd /tmp/claude-0/s/657987531631/scratchpad/base/apps/character_creator; export PATH=/opt/flutter/bin:$PATH
OUT=/tmp/claude-0/s/657987531631/scratchpad/sch ONLY=$1 timeout 580 flutter test --no-pub --enable-impeller --enable-flutter-gpu --dart-define=RUN=a tool/school_building_sheet_test.dart 2>&1 | tail -40
