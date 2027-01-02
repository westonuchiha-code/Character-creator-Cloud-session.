#!/bin/bash
# run.sh JOB [WORKERS]: one job's pieces of pieces.txt (job|dir|what|name|part|seconds),
# one test file a run, longest first; a failure doesn't stop the rest.
J=$1; W=${2:-3}; R=$(cd "$(dirname "$0")/../.." && pwd); O=$R/split_logs; mkdir -p $O/taken
grep "^$J|" $R/tool/split/pieces.txt > $O/pieces; cd $R
cut -d'|' -f2 $O/pieces | sort -u | while read -r d; do (cd $d && flutter pub get > $O/pub.log 2>&1) || { echo "PUB GET FAILED $d"; tail -5 $O/pub.log; }; done
run() { # dir what part
  cd $R/$1 || return 9
  local a="-j 1 --timeout 3x"; [ -n "$3" ] && a="$a --total-shards 4 --shard-index $3"
  local g="--enable-impeller --enable-flutter-gpu --dart-define=REQUIRE_GPU=true"
  case $2 in
    export) (cd tool/export && flutter pub get && flutter test --ignore-timeouts test/export_test.dart);;
    gpu) flutter test --no-pub $a $g test/gpu_*_test.dart;;
    gpuall) flutter test --no-pub $a --enable-impeller --enable-flutter-gpu;;
    *) if grep -q "sdk: flutter" pubspec.yaml; then flutter test --no-pub $a $2; else dart test $a $2; fi;;
  esac
}
worker() {
  while IFS='|' read -r _ d f n k _ <&3; do
    mkdir $O/taken/$n 2>/dev/null || continue
    s=$(date +%s); (run $d "$f" "$k") > $O/$n.log 2>&1 < /dev/null; r=$?
    if [ $r != 0 ] && grep -qE "Could not acquire the lock|compiler exited unexpectedly" $O/$n.log; then (run $d "$f" "$k") > $O/$n.log 2>&1 < /dev/null; r=$?; fi
    echo "RESULT $r $(( $(date +%s) - s )) $n" | tee -a $O/results.txt
  done 3< $O/pieces
}
for w in $(seq $W); do worker & sleep 10; done; wait
echo "=== SUMMARY job $J"; sort $O/results.txt
while read -r _ r _ n; do [ "$r" = 0 ] && continue; echo "=== FAILED $n"; tr '\r' '\n' < $O/$n.log | grep -A12 "\[E\]" | cut -c1-300 | head -150; done < $O/results.txt
cut -d'|' -f4 $O/pieces | while read -r n; do grep -q " $n$" $O/results.txt || echo "NOT RUN $n"; done
grep -qE "^RESULT [1-9]" $O/results.txt && exit 1; exit 0
