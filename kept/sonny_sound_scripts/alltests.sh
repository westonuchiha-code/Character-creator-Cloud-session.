#!/bin/bash
S=SCRATCH
for p in character_kit room_kit; do
  ls $S/wt_spatter/packages/$p/test | grep _test.dart | xargs -P3 -I{} $S/onetest.sh wt_spatter $p {}
done
echo finished
