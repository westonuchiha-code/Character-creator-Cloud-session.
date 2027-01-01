#!/bin/bash
f=$1; n=$(basename $f .dart); L=SCRATCH/half
timeout 2700 flutter test -j1 $f > $L/$n.log 2>&1; c=$?
echo "$c $n $(tr '\r' '\n' < $L/$n.log | grep -E '^[0-9:]+ \+' | tail -1 | grep -oE '\+[0-9]+( ~[0-9]+)?( -[0-9]+)?' | head -1)" >> $L/results.txt
