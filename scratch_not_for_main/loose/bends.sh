cd $1; flutter test --no-pub --dart-define=RUN=a test/realistic_bends_test.dart 2>&1 | tr '\r' '\n' | grep -E "MEASURE|\[E\]|rror|Actual|Expected|All tests|  a hand|weight|jumps" | cut -c1-200
