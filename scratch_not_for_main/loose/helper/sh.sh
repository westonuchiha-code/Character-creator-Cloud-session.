#!/bin/bash
# sh.sh outdir moves rows frames cell crop [views] [extra]
H=/tmp/claude-0/s/657987531631/scratchpad/helper; export PATH=/opt/flutter/bin:$PATH
cd /home/user/Character-creator-Cloud-session./apps/character_creator
mkdir -p $H/$1; V=${7:-front,side,back}
flutter test tool/everyday_sheet_test.dart --dart-define=OUT=$H/$1 --dart-define=MOVES=$2 --dart-define=VIEWS=$V "--dart-define=ROWS=$3" --dart-define=FRAMES=$4 --dart-define=CELL=$5 "${@:8}" 2>&1 | grep -vE "^00:0[0-9] \+0" | tail -6
cd $H/$1
for m in ${2//,/ }; do L=(); for v in ${V//,/ }; do L+=(everyday_${m}_$v.png); done; python3 ../mont.py ../$1_$m.png $6 $5 "${L[@]}"; done
