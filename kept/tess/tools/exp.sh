export PATH=$PATH:/opt/flutter/bin
cd "/home/user/Character-creator-Cloud-session./apps/creature_collector/tool/export"
flutter test --no-pub test/export_test.dart --dart-define=ONLY=town_2 > /tmp/scratch/ex1.txt 2>&1 &
sleep 15
flutter test --no-pub test/export_test.dart --dart-define=ONLY=heal_inside,store_inside,ochre_house,plum_house,plum_bedroom > /tmp/scratch/ex2.txt 2>&1 &
sleep 15
flutter test --no-pub test/people_test.dart --dart-define=GLB=../../assets/exports --name '(town2_|heal_|shop_|ochre_|plum_).*glb' > /tmp/scratch/ex3.txt 2>&1 &
wait
tail -n 3 /tmp/scratch/ex1.txt /tmp/scratch/ex2.txt /tmp/scratch/ex3.txt | cut -c1-200
