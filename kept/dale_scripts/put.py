import sys,os,shutil
t=sys.argv[1];a='/tmp/claude-0/s/529021773904/scratchpad/tiled/'+t;b='/home/user/Character-creator-Cloud-session./apps/test_track/assets/exports/'+t
for d,_,fs in os.walk(b):
    for f in fs:
        if not f.endswith('.md'): os.remove(os.path.join(d,f))
n=0
for d,_,fs in os.walk(a):
    r=os.path.relpath(d,a)
    if r.split('/')[0]=='work': continue
    os.makedirs(os.path.join(b,r),exist_ok=True)
    for f in fs: shutil.copy(os.path.join(d,f),os.path.join(b,r,f)); n+=os.path.getsize(os.path.join(d,f))
print(t,'%.0f MB without work/'%(n/1048576))
