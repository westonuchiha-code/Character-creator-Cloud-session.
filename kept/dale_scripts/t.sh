cd "/home/user/Character-creator-Cloud-session./apps/test_track"; export PATH=/opt/flutter/bin:$PATH
o=$1; shift; timeout 580 flutter test --no-pub --concurrency=2 --reporter=expanded "$@" > /tmp/claude-0/s/529021773904/scratchpad/$o.log 2>&1; bash /tmp/claude-0/s/529021773904/scratchpad/f.sh /tmp/claude-0/s/529021773904/scratchpad/$o.log
