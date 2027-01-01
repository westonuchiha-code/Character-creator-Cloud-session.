cd SCRATCH/sc/full; date -u
for d in "$@"; do for f in $d/*.log; do n=${f%.log}; echo "$n done=$(cat $n.done 2>/dev/null) | $(tr '\r' '\n' <$f | grep -E '^([0-9:]+ )?\+[0-9]' | tail -1 | cut -c1-90)"; tr '\r' '\n' <$f | grep '\[E\]' | sed 's/.*\/test\//    /' | sort -u | cut -c1-200; done; done
