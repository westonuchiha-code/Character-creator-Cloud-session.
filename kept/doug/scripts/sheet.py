import sys,glob
from PIL import Image
S='/tmp/claude-0/s/106461917821/scratchpad/walk/'
pre,cols,scale,a,b=sys.argv[1],int(sys.argv[2]),float(sys.argv[3]),int(sys.argv[4]),int(sys.argv[5])
fs=sorted(glob.glob(S+pre+'_[0-9]*.png'))[a:b]
im=[Image.open(f).convert('RGB') for f in fs]; w,h=[int(x*scale) for x in im[0].size]
o=Image.new('RGB',(cols*w,((len(im)+cols-1)//cols)*h))
for i,m in enumerate(im): o.paste(m.resize((w,h),Image.LANCZOS),(i%cols*w,i//cols*h))
o.save(S+'sheet_%s_%d.png'%(pre,a)); print(o.size,len(fs))
