w=$1; t=$2
cd $S/$w/packages/car_kit
flutter test --no-pub -j 1 -r expanded --timeout 900s test/$t.dart > $S/tl/cmp_${w}_$t.txt 2>&1
echo "$w $t exit $? $(date -u +%H:%M)" >> $S/tl/cmp_done.txt
