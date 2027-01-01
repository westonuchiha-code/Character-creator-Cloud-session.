import glob,re
from PIL import Image,ImageDraw,ImageFont
S='/tmp/scratch/'
fs=sorted(glob.glob(S+'apefilm/*.png'),key=lambda f:int(re.match(r'.*/(\d+)_',f)[1]))
N={'walk':'WALKS IN','battleIdle':'READY','attack':'SLAM','attackSwipe':'SWIPE','attackBite':'BITE','castMagic':'ROAR','hit':'HIT','ko':'FALLS APART'}
f=ImageFont.load_default(20)
import os; os.makedirs(S+'apeg',exist_ok=True)
for i,p in enumerate(fs):
    im=Image.open(p).convert('RGB'); d=ImageDraw.Draw(im); t=N[re.match(r'.*/\d+_(\w+)\.png',p)[1]]
    d.text((13,331),t,font=f,fill=(0,0,0)); d.text((12,330),t,font=f,fill=(255,255,255)); im.save(S+'apeg/%04d.png'%i)
