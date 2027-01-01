rm -f /tmp/claude-0/s/106461917821/scratchpad/t_new.txt /tmp/claude-0/s/106461917821/scratchpad/t_old.txt
OUT=/tmp/claude-0/s/106461917821/scratchpad/t_new.txt timeout 400 flutter test --no-pub --enable-impeller --enable-flutter-gpu build/probe/time_test.dart > /tmp/claude-0/s/106461917821/scratchpad/t1.log 2>&1
cd /tmp/claude-0/s/106461917821/scratchpad/main/packages/room_kit; OUT=/tmp/claude-0/s/106461917821/scratchpad/t_old.txt timeout 400 flutter test --no-pub --enable-impeller --enable-flutter-gpu build/probe/time_test.dart > /tmp/claude-0/s/106461917821/scratchpad/t2.log 2>&1
echo DONE >> /tmp/claude-0/s/106461917821/scratchpad/t_old.txt
