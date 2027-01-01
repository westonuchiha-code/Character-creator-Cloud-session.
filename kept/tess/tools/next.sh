export PATH=$PATH:/opt/flutter/bin
S=/tmp/scratch
cd /home/user/Character-creator-Cloud-session./apps/creature_collector
bash $S/play.sh full3 sideways poisonMushroom 16
cd $S/fresh/apps/creature_collector/tool/export
(time flutter test test/export_test.dart) > $S/f3.txt 2>&1
