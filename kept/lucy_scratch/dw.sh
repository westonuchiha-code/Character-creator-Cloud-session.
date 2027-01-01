#!/bin/bash
# dw.sh [ONLY=id | SCENE=edge | SCENE=grass]: pictures in dw/
cd /home/user/dark-woods/packages/room_kit; export PATH=/opt/flutter/bin:$PATH
flutter test --no-pub --enable-impeller --enable-flutter-gpu tool/dark_woods_sheet_test.dart --dart-define=OUT=/tmp/claude-0/s/592422551017/scratchpad/dw ${1:+--dart-define=$1} 2>&1 | grep -v "^$" | tail -25
