export PATH=$PATH:/opt/flutter/bin
cd /home/user/Character-creator-Cloud-session./apps/test_track
flutter "$@" 2>&1 | grep -v "Woah\|We strongly\|^  /$\|📎\|^$"
