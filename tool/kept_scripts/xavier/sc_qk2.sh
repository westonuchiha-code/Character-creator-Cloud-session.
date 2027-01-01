#!/bin/bash
# qk.sh "outname:list"...: like qj.sh, over lists in turn; a file whose compiler died is stopped and tried once more.
export PATH=/opt/flutter/bin:$PATH
S=SCRATCH; T=$S/wt_join; T0=$(date +%s)
one() { # log dir f
  cd $T/$2 || return 9
  if [ "$3" = gpu ]; then REQUIRE_GPU=1 setsid flutter test -j 1 --enable-impeller --enable-flutter-gpu test/gpu_*_test.dart > $1 2>&1 < /dev/null &
  elif grep -q "sdk: flutter" pubspec.yaml; then setsid flutter test -j 1 $3 > $1 2>&1 < /dev/null &
  else setsid dart test -j 1 $3 > $1 2>&1 < /dev/null & fi
  local p=$!
  while kill -0 $p 2>/dev/null; do
    if grep -q "compiler exited unexpectedly" $1; then kill -TERM -- -$p; sleep 2; kill -KILL -- -$p 2>/dev/null; wait $p; return 77; fi
    sleep 2
  done
  wait $p
}
for a in "$@"; do
  O=$S/sc/j/${a%%:*}; C=$O.claim; [ ${a%%:*} = out ] && C=$S/sc/j/claim; mkdir -p $O $C
  while IFS='|' read -r dir f <&3; do
    n=$(echo "$dir/$f" | tr '/ *' '___' | sed 's/_test\.dart$//')
    [ -f $O/$n.done ] && continue
    [ $(( $(date +%s) - T0 )) -gt 5400 ] && { echo "time to stop"; exit; }
    mkdir $C/$n 2>/dev/null || continue
    one $O/$n.log $dir "$f"; r=$?
    grep -q "Could not acquire the lock" $O/$n.log && { echo "lock wait: $n"; one $O/$n.log $dir "$f"; r=$?; }
    [ $r = 77 ] && { echo "compiler died: $n"; one $O/$n.log $dir "$f"; r=$?; }
    echo "$r $(date -u +%T)" > $O/$n.done
  done 3< $S/sc/j/${a#*:}
done
echo finished
