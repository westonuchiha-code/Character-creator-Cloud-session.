cd /home/user/Character-creator-Cloud-session./apps/character_creator; export PATH=/opt/flutter/bin:$PATH
O=$1; mkdir -p $O; rm -f $O/*
for g in 0,1,2,3 4,5,6,7 8,9,12 10,11; do flutter test test/zz_census_test.dart --dart-define=OUT=$O --dart-define=BASES=$g > $O/log_$g.log 2>&1 & sleep 5; done; wait
tail -qn1 $O/log*.log; date -u
