cd "/home/user/Character-creator-Cloud-session./apps/creature_collector"; export PATH=$PATH:/opt/flutter/bin
flutter test --enable-impeller --enable-flutter-gpu --dart-define=ERRAND=true --dart-define=EVERY=3 --dart-define=OUT=/tmp/scratch/look12 tool/playthrough_test.dart > /tmp/scratch/play12.txt 2>&1
grep close /tmp/scratch/play12.txt; tail -2 /tmp/scratch/play12.txt
rm -f /tmp/scratch/out?.txt
for k in 0 1 2; do bash /tmp/scratch/all.sh $k > /tmp/scratch/out$k.txt & done; wait; cat /tmp/scratch/out?.txt; echo FINISHED
