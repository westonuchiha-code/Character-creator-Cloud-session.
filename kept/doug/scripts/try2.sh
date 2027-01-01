cd "/home/user/Character-creator-Cloud-session./packages/room_kit"; . /tmp/claude-0/s/106461917821/scratchpad/env.sh
for w in 100 300 800; do echo "== $w"; WORTH=$w TO=0.0015 timeout 100 flutter test --no-pub tool/scrap_heaps_test.dart 2>&1 | grep "worth\|welded\|\[E\]\|rror"; timeout 100 flutter test --no-pub build/probe/heap_test.dart 2>&1 | grep "^H obj:spHeap"; done; echo END
