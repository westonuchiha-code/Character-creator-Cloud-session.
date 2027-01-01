cd $S/bis2 && git checkout -q --detach $1 && cd apps/character_creator && flutter pub get --offline >/dev/null 2>&1
git show c61737aa:./test/realistic_fold_test.dart > test/zz_fold_test.dart
o=$(flutter test --no-pub --dart-define=RUN=a test/zz_fold_test.dart --plain-name 'Woman, striped tee' 2>&1)
echo "$o" | grep -q "All tests passed" && echo good || { echo "$o" | grep -q "on the other arm" && echo bad || echo skip; }
