export PATH=/opt/flutter/bin:$PATH
cd /tmp/claude-0/s/657987531631/scratchpad/base/apps/character_creator
flutter test --no-pub --dart-define=RUN=zz test/stack_moves_test.dart test/everyday_moves_test.dart test/clip_smooth_test.dart test/catalogue_test.dart test/moves_picker_test.dart test/move_fit_export_test.dart test/placed_hands_test.dart > /tmp/claude-0/s/657987531631/scratchpad/cs4.log 2>&1; echo "exit $?" >> /tmp/claude-0/s/657987531631/scratchpad/cs4.log
