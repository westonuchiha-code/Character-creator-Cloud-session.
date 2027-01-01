export PATH=/opt/flutter/bin:$PATH
cd /home/user/Character-creator-Cloud-session./apps/character_creator && flutter test --no-pub --dart-define=RUN=fit --dart-define=PART=base tool/move_fit_test.dart > /tmp/claude-0/s/657987531631/scratchpad/fit2.log 2>&1; echo exit $? >> /tmp/claude-0/s/657987531631/scratchpad/fit2.log
git diff lib/src/move_fit_base.dart > /tmp/claude-0/s/657987531631/scratchpad/fit2.diff
