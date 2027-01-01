n=$1; shift; p=$1; shift
cd $S/mt/packages/$p
flutter test --no-pub -j 1 -r expanded "$@" > $S/tl/$(printf %02d $n)_$p.log 2>&1
echo "$n $p exit $? $(date -u +%H:%M)" >> $S/tl/done.txt
