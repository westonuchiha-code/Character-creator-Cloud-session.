#!/bin/bash
# rt.sh <log> <args...>
export PATH=/opt/flutter/bin:$PATH
cd "/home/user/Character-creator-Cloud-session./apps/character_creator"
L=SCRATCH/$1; shift
(time timeout 1700 flutter test "$@") 2>&1 | grep --line-buffered -v "available)\|ALSA\|miniaudio" > $L
