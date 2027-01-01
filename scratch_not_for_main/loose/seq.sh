export PATH=/opt/flutter/bin:$PATH
S=/tmp/claude-0/s/657987531631/scratchpad
cd "$1"; shift
for t in "$@"; do
 a=$(df --output=avail -m /tmp | tail -1); [ $a -lt 650 ] && { echo "STOP disk $a"; exit 1; }
 o=$S/ph/$(basename $t .dart).out
 flutter test --no-pub --dart-define=RUN=a $t > $o 2>&1; echo "$t exit $? | $(grep -E '^[0-9:]+ \+' $o | tail -1 | cut -c1-140)"
done
