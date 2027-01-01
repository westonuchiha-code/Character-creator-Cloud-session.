. /tmp/claude-0/s/106461917821/scratchpad/env.sh
cd "/home/user/Character-creator-Cloud-session./packages/car_kit"; dart format tool/scrap*.dart >/dev/null
timeout 110 flutter test --no-pub tool/scrap_heaps_test.dart 2>&1 | grep -A8 "HEAP \|rror\|\[E\]" | head -20
cd ../room_kit; PIC=$1 timeout 100 flutter test --no-pub --enable-impeller --enable-flutter-gpu build/probe/heaplook_test.dart 2>&1 | grep -A5 "^L\|rror\|\[E\]"

ONLY=spHeapBig,spHeap timeout 110 flutter test --no-pub build/probe/heap_test.dart 2>&1 | grep "^H" &
wait
