#!/bin/bash
# full.sh tree outdir list : runs each "name|dir|files" of the list not done yet, one after another.
export PATH=/opt/flutter/bin:$PATH
T=$1; O=$2; mkdir -p $O
while IFS='|' read -r name dir files; do
  [ -f $O/$name.done ] && continue
  cd $T/$dir || continue
  if [ "$files" = gpu ]; then
    REQUIRE_GPU=1 flutter test -j 1 --enable-impeller --enable-flutter-gpu test/gpu_*_test.dart > $O/$name.log 2>&1
  elif grep -q "sdk: flutter" pubspec.yaml; then flutter test -j 2 $files > $O/$name.log 2>&1
  else dart test -j 2 $files > $O/$name.log 2>&1; fi
  echo "$? $(date -u +%T)" > $O/$name.done
done < $3
echo finished $3
