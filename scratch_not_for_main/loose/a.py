import sys;sys.path.insert(0,sys.argv[1]);from jump import *
D=sys.argv[2]
names=['Small small','Small','Small big','Large small','Large','Large big','Mini small','Mini','Mini big','tall','short','Real m','Real f']
tot=0
for n in range(13):
    d=load(D,n); 
    for id,(f,h,row,tr) in d.items():
        for part,nm in((3,'hand'),):
            for j in handjumps(row,f,1,part): print(names[n],id,nm,j);tot+=1
print(tot)
