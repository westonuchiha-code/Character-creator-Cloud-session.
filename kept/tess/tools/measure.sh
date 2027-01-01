cd "/home/user/Character-creator-Cloud-session./apps/creature_collector"; export PATH=$PATH:/opt/flutter/bin
cp /tmp/scratch/keep/zz_walkmem_test.dart /tmp/scratch/keep/zz_read_test.dart test/
: > /tmp/scratch/walk.log
for i in 1 2; do echo "RUN $i" >> /tmp/scratch/walk.log
for t in zz_read zz_walkmem; do flutter test --enable-impeller --enable-flutter-gpu test/${t}_test.dart > /tmp/scratch/measure.txt 2>&1 || tail -20 /tmp/scratch/measure.txt >> /tmp/scratch/walk.log; done; done
rm test/zz_walkmem_test.dart test/zz_read_test.dart; cp /tmp/scratch/walk.log /tmp/scratch/walk_$1.log; cat /tmp/scratch/walk_$1.log
