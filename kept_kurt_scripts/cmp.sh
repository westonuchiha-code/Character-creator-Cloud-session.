S=/tmp/claude-0/s/954265419635/scratchpad
cmp1(){ paste $S/$1_old.txt $S/$1_$2.txt | awk -F'\t' -v v="$3" '{split("x wrong vanish flicker gaps",N," ");for(i=2;i<=5;i++){d=$(i+5)-$i;so[i]+=$i;sn[i]+=$(i+5);if(d>0){w[i]++;if(d>m[i]){m[i]=d;mc[i]=$1};l[i]=l[i]" "$1"("$i">"$(i+5)")"}else if(d==0)e[i]++;else b[i]++}} END{for(i=2;i<=5;i++){print N[i],so[i],"->",sn[i],"better",b[i]+0,"equal",e[i]+0,"worse",w[i]+0,"worst +"m[i]+0,mc[i]; if(v)print "    "l[i]}}'; }
echo "raw"; cmp1 o $1 $2; echo "same camera"; cmp1 f $1 $2
