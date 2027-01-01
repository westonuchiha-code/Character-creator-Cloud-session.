# part.sh <dir> <name> files... : one result line per file
cd "$1"; n=$2; shift 2; export PATH=$PATH:/opt/flutter/bin
for f in "$@"; do s=$(date +%s); r=$(flutter test $f 2>&1 | tr '\r' '\n' | grep "\[E\]\|All tests\|Some tests\|Actual\|@@.*most\|rror:" | cut -c1-220 | sort -u | tr '\n' '|'); echo "$(( $(date +%s)-s ))s $f $r"; done >> $S/m/$n.txt 2>&1; echo DONE >> $S/m/$n.txt
