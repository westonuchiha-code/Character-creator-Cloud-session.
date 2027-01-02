#!/bin/bash
# one worker: takes the next piece off list.txt until LIMIT seconds are up
S=/tmp/claude-0/s/458543304456/scratchpad; R=$S/together; export PATH=/opt/flutter/bin:$PATH
end=$((SECONDS+${1:-1600}))
while [ $SECONDS -lt $end ]; do
  p=$(flock $S/full/lock bash -c "head -1 $S/full/list.txt; sed -i 1d $S/full/list.txt"); [ -z "$p" ] && break
  d=${p%%|*}; t=${p##*|}; n=$(echo "$d/$t" | tr '/' '_'); x=""; [ $d = packages/engine3d -o $d = apps/creature_collector ] && x="--enable-impeller --enable-flutter-gpu"
  echo "$p" > $S/full/now.$$; s=$SECONDS
  (cd $R/$d; timeout 2400 flutter test --no-pub $x --dart-define=RUN=w$$ $t) > $S/full/out/$n.txt 2>&1; c=$?
  echo "$c $((SECONDS-s))s $p" >> $S/full/done.txt; rm -f $S/full/now.$$
done
