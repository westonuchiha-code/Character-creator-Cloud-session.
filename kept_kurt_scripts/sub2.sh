export ONLY='houseBrush/googly/(crimped|clear|banded)|(house|comb|striper)Brush/sleepy/(clear|crimped)|combBrush/googly/clear'
S=/tmp/claude-0/s/954265419635/scratchpad; L=$1; shift; bash $S/run3.sh $* | grep -v "^   \[\]\|vanish\|gaps" > $S/$L.log 2>&1
