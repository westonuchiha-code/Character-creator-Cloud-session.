#!/bin/bash
# flutter test with the noise taken out
cd /home/user/Character-creator-Cloud-session./apps/test_track
/opt/flutter/bin/flutter test "$@" 2>&1 | grep -v "available)$\|Got dependencies\|Try \`flutter\|Resolving dep\|Downloading pack\|Woah\|strongly recommend\|📎\|^  /$\|newer versions incompatible\|: loading /"
