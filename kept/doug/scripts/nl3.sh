S=/tmp/claude-0/s/106461917821/scratchpad; . $S/env.sh; cd $S/rm/packages/car_kit
F=$(ls test/*_test.dart | xargs -n1 basename | sort | comm -23 - $S/ran.txt | grep -v -e tyres_test -e lamp_halo_test | sed 's#^#test/#')
flutter test --no-pub -j 2 test/lamp_beam_test.dart test/layers_test.dart $F 2>&1
echo done
