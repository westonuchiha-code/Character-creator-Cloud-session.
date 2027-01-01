S=/tmp/claude-0/s/592422551017/scratchpad; export PATH=/opt/flutter/bin:$PATH; cd "/home/user/Character-creator-Cloud-session./packages/room_kit"
for i in 0 1 2; do flutter test --no-pub --total-shards 3 --shard-index $i > $S/rk$i.log 2>&1 & done; wait
for i in 0 1 2; do echo "== $i"; tr '\r' '\n' < $S/rk$i.log | grep -a "\[E\]" | cut -c1-220; tr '\r' '\n' < $S/rk$i.log | grep -a "^[0-9:]* +" | tail -1 | cut -c1-120; done; date -u
