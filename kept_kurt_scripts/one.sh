# waits until none of my own test processes runs
while pgrep -f "flutter_tools.snapshot test .*(zz_|test/)" -a | grep -v grep | while read p r; do readlink /proc/$p/cwd; done | grep -q "a9be801d33ae4da99\|old3"; do sleep 5; done
