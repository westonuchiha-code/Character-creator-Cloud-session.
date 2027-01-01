from PIL import Image
o='/home/user/Character-creator-Cloud-session./review/sea/'
a=[Image.open(o+f'sea_{n}.png') for n in('cliffs','lake','small')]
W=max(i.width for i in a);im=Image.new('RGB',(W,sum(i.height for i in a)));y=0
for i in a: im.paste(i,(0,y)); y+=i.height
im.save(o+'t.png')
