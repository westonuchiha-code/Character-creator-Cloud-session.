# name screen partner to
S=/tmp/scratch
flutter test --enable-impeller --enable-flutter-gpu tool/playthrough_test.dart --dart-define=OUT=$S/$1 --dart-define=SCREEN=$2 --dart-define=PARTNER=$3 --dart-define=TO=$4 > $S/$1.txt 2>&1
