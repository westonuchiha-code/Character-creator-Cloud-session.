from PIL import Image
import glob
S='/tmp/claude-0/s/657987531631/scratchpad'
L=sorted(glob.glob(S+'/mg2/*.gif')); print(len(L)); n=(len(L)+2)//3
o=Image.new('RGB',(3*640,n*160))
for i,f in enumerate(L):
    g=Image.open(f)
    for k in range(2):
        g.seek(int(g.n_frames*(.35+.35*k))); o.paste(g.convert('RGB').resize((320,160)),(i%3*640+k*320,i//3*160))
    print(i,f.split('/')[-1],g.n_frames,end='; ')
o.save(S+'/mg2.png')
