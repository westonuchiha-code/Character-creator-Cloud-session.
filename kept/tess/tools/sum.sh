grep -E "(spike|snap) [0-9]+ at" $1 | awk '{k=$1" "$2" "$3; n[k]++; if($4>m[k])m[k]=$4; t[k]=$6} END{for(k in n) print k, "x"n[k], "max "m[k], "at "t[k]}' | sort
grep -E "error|Error|\[E\]" $1 | head
