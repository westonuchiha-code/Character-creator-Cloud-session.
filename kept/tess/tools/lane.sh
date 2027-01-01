# lane.sh <label> ; reads lines "dir|args" from n/<label>.in
S=/tmp/scratch; L=$1
while IFS='|' read -r d f n; do cd "/home/user/Character-creator-Cloud-session./$d"; s=$(date +%s)
if [ -n "$n" ]; then flutter test $f --ignore-timeouts --plain-name "$n" </dev/null >$S/n/$L.tmp 2>&1; else flutter test $f --ignore-timeouts </dev/null >$S/n/$L.tmp 2>&1; fi; c=$?
tr '\r' '\n' <$S/n/$L.tmp >>$S/n/$L.log
echo "exit $c $(($(date +%s)-s))s $f $n :: $(tr '\r' '\n' <$S/n/$L.tmp | grep "\[E\]\|All tests\|Some tests\|Actual\|  lowerLeg\|rror:" | cut -c1-220 | sort -u | tr '\n' '|')" >>$S/n/$L.txt; done <$S/n/$L.in; echo DONE >>$S/n/$L.txt
