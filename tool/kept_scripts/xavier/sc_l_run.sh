#!/bin/bash
# run.sh: lighter-meshes' full run; entries claimed one at a time; no new ones after 100 min.
export PATH=/opt/flutter/bin:$PATH
S=SCRATCH; T=$S/wt_light; L=$S/sc/l; T0=$(date +%s)
one() { # log dir files shard
  cd $T/$2 || return 9
  local a="-j 1" e=/dev/null; [ -n "$4" ] && a="$a --total-shards 4 --shard-index $4"
  if [ "$3" = gpu ]; then REQUIRE_GPU=1 flutter test $a --enable-impeller --enable-flutter-gpu test/gpu_*_test.dart
  elif grep -q "sdk: flutter" pubspec.yaml; then flutter test $a $3
  else dart test $a $3; fi > $1 2>&1 < /dev/null &
  local p=$!
  while kill -0 $p 2>/dev/null; do
    grep -q "compiler exited unexpectedly" $1 && { pkill -TERM -P $p; kill $p; wait $p; return 77; }
    sleep 2
  done
  wait $p
}
while IFS='|' read -r dir f n k <&3; do
  [ -f $L/out/$n.done ] && continue
  [ $(( $(date +%s) - T0 )) -gt 6000 ] && { echo "time to stop"; exit; }
  mkdir $L/claim/$n 2>/dev/null || continue
  # (These folders' tests rewrite the assets they share: one run at a time.)
  case $dir in apps/test_track|apps/wizard_school) exec 8>$L/$(basename $dir).lock; flock 8;; esac
  one $L/out/$n.log $dir "$f" "$k"; r=$?
  if [ $r = 77 ] || grep -q "Could not acquire the lock" $L/out/$n.log; then echo "again: $n"; one $L/out/$n.log $dir "$f" "$k"; r=$?; fi
  exec 8>&-
  echo "$r $(date -u +%T)" > $L/out/$n.done
done 3< $L/list.txt
echo finished
