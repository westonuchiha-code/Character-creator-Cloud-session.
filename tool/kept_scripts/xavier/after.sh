export PATH=/opt/flutter/bin:$PATH
O=TASKS/bg8o39uak.output
while ! grep -q "^sock" $O; do sleep 5; done; cat $O
cd "/home/user/Character-creator-Cloud-session./apps/character_creator"
timeout 2400 flutter test --reporter json test/game_pack_test.dart > SCRATCH/half/gp2.json 2>/dev/null; echo "game_pack $?"
timeout 3000 flutter test test/move_fit_export_test.dart test/feet_floor_test.dart test/energy_clear_test.dart > SCRATCH/half/fit2.log 2>&1; echo "fit $?"; tr '\r' '\n' < SCRATCH/half/fit2.log | tail -1
date -u
