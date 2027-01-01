/tmp/claude-0/s/529021773904/scratchpad/ft.sh tool/feel_test.dart --plain-name walls | python3 -c "
import re,sys
for l in sys.stdin:
    m=re.findall(r'(\d+) at (\d+): leaves\s+(\S+) nose\s+(\S+)',l)
    if m: print(l[:12],' '.join(f'{a}@{b}:{float(c):.0f}/{float(d):.0f}' for a,b,c,d in m))"
