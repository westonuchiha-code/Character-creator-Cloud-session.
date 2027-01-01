import sys,re,collections
d=collections.OrderedDict()
for l in sorted(set(open(sys.argv[1],errors='ignore'))):
    m=re.match(r'([A-Z].*) · (.*) · (.*), (\w+) [\d.]+: ([\d.]+) mm \(leg ([\d.]+)\), sunk ([\d.]+)',l)
    if not m: continue
    s=float(m[7]); o=float(m[5])-float(m[6])
    if s>2 or o>1: d.setdefault((m[3],m[1],m[2]),[]).append(f'{m[4]} o{o:.1f} s{s}')
for k,v in sorted(d.items()): print(' '.join(k)[:75],'|',', '.join(v))
