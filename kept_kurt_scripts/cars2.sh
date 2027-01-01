# usage: cars2.sh <run> files... (body_parts_flush@bodies)
S=/tmp/claude-0/s/954265419635/scratchpad; cd "/home/user/Character-creator-Cloud-session./.claude/worktrees/realistic-objects/packages/car_kit"; run=$1; shift; mkdir -p $S/cars_z
for g in "$@"; do f=${g%@*}; b=; [ "$f" != "$g" ] && b=${g#*@}; o=$S/cars_z/$f${b:+_${b%%,*}}
[ -f $o.done ] && continue; [ -f $o.txt ] && mv $o.txt $o.old
FLOG=$o.txt /opt/flutter/bin/flutter test --no-pub --dart-define=RUN=$run --dart-define=BODIES=$b test/${f}_test.dart > $o.log 2>&1; tr '\r' '\n' < $o.log | tail -1 > $o.done; echo "$(basename $o) $(cut -c1-60 $o.done)"; done
