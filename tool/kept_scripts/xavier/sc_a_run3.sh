#!/bin/bash
# run.sh: all-together's run; entries claimed one at a time; only ones that fit in the two-hour round.
export PATH=/opt/flutter/bin:$PATH
S=SCRATCH; T=$S/wt_all; L=$S/sc/a; T0=$(date +%s)
one() { # log dir files shard
  cd $T/$2 || return 9
  local a="-j 1" e=/dev/null; [ -n "$4" ] && a="$a --total-shards 4 --shard-index $4"
  if [ "$3" = gpu ]; then REQUIRE_GPU=1 flutter test $a --enable-impeller --enable-flutter-gpu test/gpu_*_test.dart
  elif [ "$3" = tool/export_assets_test.dart ]; then flutter test $a --dart-define=JOBS=1 --dart-define=TEST_AREAS=true $3
  elif [ "$3" = test/export_test.dart ]; then flutter test $a --ignore-timeouts $3
  elif grep -q "sdk: flutter" pubspec.yaml; then flutter test $a $3
  else dart test $a $3; fi > $1 2>&1 < /dev/null &
  local p=$!
  while kill -0 $p 2>/dev/null; do
    grep -q "compiler exited unexpectedly" $1 && { pkill -TERM -P $p; kill $p; wait $p; return 77; }
    sleep 2
  done
  wait $p
}
while IFS='|' read -r dir f n k m <&3; do
  [ -f $L/out/$n.done ] && continue
  # (Never more than four at once, whoever started them.)
  exec 7>$L/gate.lock; flock 7
  while [ $(pgrep -fc 'flutter_tools.snapshot test') -ge 4 ]; do sleep 2; done
  # (Only what fits in the rest of the round, with a quarter to spare.)
  [ $(( $(date +%s) - T0 + m * 5 / 4 + 60 )) -gt 7000 ] && { exec 7>&-; continue; }
  mkdir $L/claim3/$n 2>/dev/null || { exec 7>&-; continue; }
  # (These folders' tests rewrite the assets they share: one run at a time.)
  case $dir in apps/test_track|apps/wizard_school) exec 8>$L/$(basename $dir).lock; flock 8;; esac
  (sleep 3) & exec 7>&-
  one $L/out/$n.log $dir "$f" "$k"; r=$?
  if [ $r = 77 ] || grep -q "Could not acquire the lock" $L/out/$n.log; then echo "again: $n"; one $L/out/$n.log $dir "$f" "$k"; r=$?; fi
  exec 8>&-
  echo "$r $(date -u +%T)" > $L/out/$n.done
done 3< $L/list3.txt
echo finished
