cd "/home/user/Character-creator-Cloud-session./apps/character_creator"; export PATH=$PATH:/opt/flutter/bin
for i in $@; do s=$(date +%s); r=$(flutter test test/cloth_moves_test.dart --total-shards 12 --shard-index $i 2>&1 | tr '\r' '\n' | grep "\[E\]\|All tests\|Some tests\|Actual" | cut -c1-250 | sort -u | tr '\n' '|'); echo "$(($(date +%s)-s))s cloth $i $r" >> /tmp/scratch/m/cloth.txt; done
echo DONE $1 >> /tmp/scratch/m/cloth.txt
