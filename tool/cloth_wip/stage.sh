#!/bin/bash
# stage.sh <outdir> <outfits> <bodies> <moves> [views]
S=/tmp/claude-0/s/458543304456/scratchpad
mkdir -p $S/cloth3/$1
cd $S/cloth3wt/apps/character_creator
timeout 3000 /opt/flutter/bin/flutter test tool/cloth_sheet_test.dart --timeout none --dart-define=OUT=$S/cloth3/$1 --dart-define=OUTFITS=$2 --dart-define=BODIES=$3 --dart-define=MOVES=$4 --dart-define=ZOOM=1.3 --dart-define=STAGE=1 --dart-define=VIEWS=${5:--1.57,-0.6,0.6} > $S/cloth3/$1/sheet.log 2>&1
tail -2 $S/cloth3/$1/sheet.log
