#!/bin/bash
# onetest.sh <tree> <package> <file> : one log and one .code per test file
S=SCRATCH
L=$S/tlogs/$1/$2; mkdir -p $L; n=$(basename $3 .dart)
[ -f $L/$n.code ] && exit 0
cd $S/$1/packages/$2 || exit 1
t0=$(date +%s); flutter test --no-pub --timeout 30m -r expanded test/$3 > $L/$n.log 2>&1; c=$?
echo "$c $(( $(date +%s)-t0 ))" > $L/$n.code
