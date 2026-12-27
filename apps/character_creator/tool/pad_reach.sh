#!/bin/bash
# The controller test (test_pad/pad_reach_test.dart) in parts, since the
# whole takes about an hour in one go. Each part has its own log, and the
# parts add up to every test in the file.
#
#   tool/pad_reach.sh [parts, default 8] [at once, default 2] [log folder]
#
# Fails if any part fails or did not finish. One part alone:
#   flutter test test_pad/pad_reach_test.dart --total-shards 8 --shard-index 3
cd "$(dirname "$0")/.." || exit 1
parts=${1:-8} atonce=${2:-2} out=${3:-build/pad_reach}
mkdir -p "$out"
rm -f "$out"/part*.txt "$out"/part*.exit
run() {
  flutter test --no-pub test_pad/pad_reach_test.dart \
    --total-shards "$parts" --shard-index "$1" > "$out/part$1.txt" 2>&1
  echo $? > "$out/part$1.exit"
}
for ((i = 0; i < parts; i++)); do
  while (($(jobs -rp | wc -l) >= atonce)); do sleep 1; done
  run "$i" &
  sleep 5 # (so two do not build the test at the same moment)
done
wait
bad=0 passed=0
for ((i = 0; i < parts; i++)); do
  n=$(tr '\r' '\n' < "$out/part$i.txt" | grep -ao '+[0-9]*' | tail -1)
  code=$(cat "$out/part$i.exit" 2> /dev/null || echo none)
  echo "part $i: ${n:-+0} passed, exit $code"
  passed=$((passed + ${n:-0}))
  [ "$code" = 0 ] || bad=1
done
echo "$passed passed in $parts parts"
exit $bad
