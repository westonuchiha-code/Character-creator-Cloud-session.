cd /tmp/claude-0/s/657987531631/scratchpad/sl/apps/character_creator; export PATH=/opt/flutter/bin:$PATH
timeout 110 flutter test --no-pub --dart-define=RUN=a tool/zz_dbg_test.dart 2>&1 | grep -E "DBG|rror" | head -40 | cut -c1-420
