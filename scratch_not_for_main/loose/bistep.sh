cd /tmp/claude-0/s/657987531631/scratchpad/bis/apps/character_creator || exit 125
git show c61737aa:apps/character_creator/test/realistic_fold_test.dart > test/zz_fold_test.dart
flutter pub get --offline >/dev/null 2>&1
o=$(flutter test --no-pub --dart-define=RUN=a test/zz_fold_test.dart --plain-name 'Woman, striped tee' 2>&1); rm -f test/zz_fold_test.dart
git checkout -q -- . 
echo "$o" | grep -q "All tests passed" && exit 0
echo "$o" | grep -q "on the other arm" && { echo "$o" | grep Actual; exit 1; }
exit 125
