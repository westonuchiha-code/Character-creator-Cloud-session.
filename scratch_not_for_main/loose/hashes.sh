export PATH=/opt/flutter/bin:$PATH S=/tmp/claude-0/s/657987531631/scratchpad R=/home/user/Character-creator-Cloud-session.
cd $S/base && git checkout -q --detach 37926af5 && cd packages/room_kit && flutter pub get >/dev/null 2>&1
HOUT=$S/hb.txt flutter test --no-pub --dart-define=RUN=h tool/zz_hash_test.dart 2>&1 | tail -1
cp $S/zz_hash_test.dart $R/packages/room_kit/tool/; cd $R/packages/room_kit
HOUT=$S/hn.txt flutter test --no-pub --dart-define=RUN=h2 tool/zz_hash_test.dart 2>&1 | tail -1; rm tool/zz_hash_test.dart; diff $S/hb.txt $S/hn.txt
