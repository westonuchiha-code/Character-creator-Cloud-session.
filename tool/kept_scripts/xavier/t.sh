#!/bin/bash
export PATH=/opt/flutter/bin:$PATH
cd "/home/user/Character-creator-Cloud-session./apps/character_creator"
time timeout 3000 flutter test "$@" 2>&1 | grep -v "available)\|ALSA\|miniaudio\|root\|superuser\|📎\|^  /$\|dependencies\|packages\|pub outdated"
