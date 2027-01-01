# usage: cars.sh <a|g> <dir> <run> files...
S=/tmp/claude-0/s/954265419635/scratchpad; m=$1; cd "$2/packages/car_kit"; run=$3; shift 3; mkdir -p $S/cars_$m
for f in "$@"; do o=$S/cars_$m/$f
[ -f $o.done ] && continue
[ -f $o.txt ] && mv $o.txt $o.old
MODE=$m FLOG=$o.txt /opt/flutter/bin/flutter test --no-pub --dart-define=RUN=$run test/${f}_test.dart > $o.log 2>&1; tr '\r' '\n' < $o.log | tail -1 > $o.done; echo "$f $(cat $o.done | cut -c1-60)"; done
