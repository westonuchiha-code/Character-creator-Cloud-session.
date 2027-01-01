OUT=/tmp/claude-0/s/106461917821/scratchpad/same_new timeout 300 flutter test --no-pub build/probe/same_test.dart > /tmp/claude-0/s/106461917821/scratchpad/s1.log 2>&1
cd /tmp/claude-0/s/106461917821/scratchpad/main/packages/room_kit; OUT=/tmp/claude-0/s/106461917821/scratchpad/same_old timeout 500 flutter test --no-pub build/probe/same_test.dart > /tmp/claude-0/s/106461917821/scratchpad/s2.log 2>&1
echo DONE > /tmp/claude-0/s/106461917821/scratchpad/same_done
