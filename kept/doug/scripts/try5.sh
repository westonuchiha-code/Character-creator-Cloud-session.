cd "/home/user/Character-creator-Cloud-session./packages/room_kit"; . /tmp/claude-0/s/106461917821/scratchpad/env.sh
while read -r w to; do echo "== $w $to"; WORTH=$w TO=$to timeout 300 flutter test --no-pub tool/scrap_heaps_test.dart 2>&1 | grep "after\|\[E\]\|rror"; timeout 100 flutter test --no-pub build/probe/heap_test.dart 2>&1 | grep "^H obj:spHeap"; done; echo END
