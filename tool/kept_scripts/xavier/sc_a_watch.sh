#!/bin/bash
# watch.sh: ends as soon as a piece fails in a way main doesn't, or when no runner is left.
cd SCRATCH/sc/a
while sleep 60; do python3 cmp.py > cmp.txt; grep -qE "NEW|DIFFER|no \[E\]" cmp.txt && break; ps -eo args | grep -q "sc/a/run3\.s[h]" || break; done; ./look.sh | head -2; cat cmp.txt
