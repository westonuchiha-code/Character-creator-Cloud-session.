cd "/home/user/Character-creator-Cloud-session./apps/character_creator"
flutter test test/non_anime_keys_test.dart 2>&1 | grep "@@\|passed\|failed\|Actual" | cut -c1-300
flutter test tool/test_drive/non_anime_size_test.dart --dart-define=OUT=/tmp/scratch/after 2>&1 | grep "@@\|passed\|failed"
