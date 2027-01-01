cd /tmp/claude-0/s/657987531631/scratchpad/cw/apps/character_creator; export PATH=/opt/flutter/bin:$PATH
timeout ${T:-100} flutter test --no-pub --dart-define=RUN=a test/crawl_moves_test.dart --name "$1" 2>&1 | tr '\r' '\n' | grep -E "slides.*mm|passed|failed|^ +'crawl|^ +'knee|rror" | sed 's/slides//' | cut -c1-230
