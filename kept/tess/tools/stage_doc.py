# stage_doc.py file  < python list of (old,new): stages only these edits on top of HEAD's version
import sys,subprocess,ast
f=sys.argv[1]; R="/home/user/Character-creator-Cloud-session."
h=subprocess.run(['git','show','HEAD:'+f],cwd=R,capture_output=True,check=True).stdout.decode()
w=open(R+'/'+f).read()
for a,b in ast.literal_eval(sys.stdin.read()):
    assert h.count(a)==1,('HEAD',h.count(a),a[:60]); h=h.replace(a,b)
    if w.count(a)==1 and b not in w: w=w.replace(a,b)
    else: assert b in w,('tree',a[:60])
open(R+'/'+f,'w').write(w)
o=subprocess.run(['git','hash-object','-w','--stdin'],cwd=R,input=h.encode(),capture_output=True,check=True).stdout.decode().strip()
subprocess.run(['git','update-index','--cacheinfo','100644,'+o+','+f],cwd=R,check=True)
