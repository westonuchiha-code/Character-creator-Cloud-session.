S=SCRATCH/sc; cd $S/full; date -u
run=$(ps aux | grep "[f]lutter_tools.snapshot test" | grep -o "test/[a-z_0-9]*_test.dart"); echo running $run
for q in "q_creator.txt one claim" "q_car.txt one claim" "q_re2.txt again claim_again"; do set -- $q; n0=0; while IFS='|' read -r a f; do n=$(echo "$a/$f"|tr '/' '_'|sed 's/_test\.dart$//'); [ -f $2/$n.done ] || { n0=$((n0+1)); c=; [ -d $3/$n ] && { c=claimed; echo "$run" | grep -qx "$f" || c="CUT"; }; echo "  $n $c"; }; done < $1; echo "$1 left $n0"; done
grep -Lx "0 .*" one/*.done again/*.done
for l in $(ls -t one/*.log again/*.log | grep -v "test_cloth_moves\|every_option_character"); do tr '\r' '\n' <$l | grep "\[E\]" | cut -c1-250 | sed "s|^|$l |"; done
