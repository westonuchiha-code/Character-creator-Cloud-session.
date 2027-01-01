#!/bin/bash
# ft.sh tree test out [defs]
S=/tmp/claude-0/s/954265419635/scratchpad; cd -P $S/$1/apps/character_creator; t=$2; o=$3; shift 3
/opt/flutter/bin/flutter test $t "$@" > $S/w3/$o.raw 2>&1
tail -1 $S/w3/$o.raw | cut -c1-200
