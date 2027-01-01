bash /tmp/claude-0/s/954265419635/scratchpad/cmp.sh $1 1 | tr ';' '\n' | grep '>' | awk '{split($3,a,">");k=$2; sub(/ink/,"ink",$1); d[k]=d[k]" "$1"("$3")"} END{for(k in d)print k":"d[k]"\n"}'
