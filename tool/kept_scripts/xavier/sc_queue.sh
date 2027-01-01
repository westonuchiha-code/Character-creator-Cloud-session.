#!/bin/bash
# queue.sh tree outdir list...: one file at a time; files claimed so several can share; stops taking new ones after 100 min.
export PATH=/opt/flutter/bin:$PATH
T=$1; O=$2; C=$3; shift 3; mkdir -p $O $C; T0=$(date +%s)
cat "$@" | while IFS='|' read -r dir f; do
  n=$(echo "$dir/$f" | tr '/' '_' | sed 's/_test\.dart$//')
  [ -f $O/$n.done ] && continue
  [ $(( $(date +%s) - T0 )) -gt 5400 ] && { echo "time to stop"; break; }
  mkdir $C/$n 2>/dev/null || continue
  cd $T/$dir && flutter test -j 1 $f > $O/$n.log 2>&1 < /dev/null
  echo "$? $(date -u +%T)" > $O/$n.done
done
echo finished
