export PATH=/opt/flutter/bin:$PATH
cd /tmp/claude-0/s/657987531631/scratchpad/base/apps/character_creator
flutter test --no-pub --dart-define=RUN=st test/everyday_moves_test.dart test/held_props_test.dart test/prop_size_test.dart test/moves_picker_test.dart test/planted_moves_test.dart test/export_standard_test.dart > ../../../cs1.log 2>&1
