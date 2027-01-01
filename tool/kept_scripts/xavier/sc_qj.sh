#!/bin/bash
# qj.sh runner-number: next-join's one run; one entry at a time, claimed; no new ones after 90 min.
export PATH=/opt/flutter/bin:$PATH
S=SCRATCH; T=$S/wt_join; O=$S/sc/j/out; C=$S/sc/j/claim; mkdir -p $O $C; T0=$(date +%s)
while IFS='|' read -r dir f; do
  n=$(echo "$dir/$f" | tr '/ *' '___' | sed 's/_test\.dart$//')
  [ -f $O/$n.done ] && continue
  [ $(( $(date +%s) - T0 )) -gt 5400 ] && { echo "time to stop"; break; }
  mkdir $C/$n 2>/dev/null || continue
  cd $T/$dir || continue
  if [ "$f" = gpu ]; then REQUIRE_GPU=1 flutter test -j 1 --enable-impeller --enable-flutter-gpu test/gpu_*_test.dart
  elif grep -q "sdk: flutter" pubspec.yaml; then flutter test -j 1 $f
  else dart test -j 1 $f; fi > $O/$n.log 2>&1 < /dev/null
  echo "$? $(date -u +%T)" > $O/$n.done
done < $S/sc/j/list.txt
echo finished
