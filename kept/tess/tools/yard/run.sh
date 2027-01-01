export PATH=$PATH:/opt/flutter/bin
R=/home/user/Character-creator-Cloud-session.; O=/tmp/scratch/yard
(cd $R/packages/room_kit; flutter test -j 3 --reporter expanded > $O/kit.log 2>&1) &
(cd $R/apps/character_creator; flutter test -j 1 --reporter expanded $(ls test/*room*_test.dart) > $O/app.log 2>&1) &
wait; echo done
