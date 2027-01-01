import json,struct,glob,sys,numpy as np
D={5126:'<f4',5123:'<u2',5125:'<u4',5121:'u1'};N={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
def qm(q):
    x,y,z,w=q; return np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])
def main(f):
    b=open(f,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); B=b[28+n:]
    def acc(i):
        a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]; o=v.get('byteOffset',0)+a.get('byteOffset',0); c=N[a['type']]; dt=np.dtype(D[a['componentType']]); st=v.get('byteStride')
        if st and st!=dt.itemsize*c: r=np.stack([np.frombuffer(B,dt,c,o+k*st) for k in range(a['count'])])
        else: r=np.frombuffer(B,dt,a['count']*c,o).reshape(-1,c)
        r=r.astype(float) 
        if a.get('normalized'): r/= {'<u2':65535,'u1':255}[D[a['componentType']]]
        return r
    nodes=j['nodes']; par={c:i for i,x in enumerate(nodes) for c in x.get('children',[])}
    name=[x.get('name') for x in nodes]; ix={k:i for i,k in enumerate(name)}; X=j['extras']; loose=X['game']['loosePieces']
    skn=[i for i,x in enumerate(nodes) if 'skin' in x][0]; sk=j['skins'][nodes[skn]['skin']]; ibm=acc(sk['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1)
    P=[];J=[]
    for p in j['meshes'][nodes[skn]['mesh']]['primitives']:
        a=p['attributes']; idx=np.unique(acc(p['indices']).astype(int)); w=acc(a['WEIGHTS_0'])[idx]; assert (abs(w[:,0]-1)<1e-3).all(); P.append(acc(a['POSITION'])[idx]); J.append(acc(a['JOINTS_0'])[idx][:,0].astype(int))
    P=np.concatenate(P);J=np.concatenate(J);P4=np.c_[P,np.ones(len(P))]
    order=[];seen=set()
    def add(i):
        if i in seen:return
        if i in par:add(par[i])
        seen.add(i);order.append(i)
    for i in range(len(nodes)):add(i)
    A={a['name']:a for a in j['animations']}
    C={k:[(c['target']['node'],c['target']['path'],acc(a['samplers'][c['sampler']]['input'])[:,0],acc(a['samplers'][c['sampler']]['output']),a['samplers'][c['sampler']].get('interpolation','LINEAR')) for c in a['channels']] for k,a in A.items()}
    def pose(clip,t):
        over={}
        for nd,path,T,V,ip in C[clip]:
            k=min(max(np.searchsorted(T,t,side='right')-1,0),len(T)-1); v=V[k]
            if k+1<len(T) and t>T[k]:
                u=(t-T[k])/(T[k+1]-T[k]); q=V[k+1]
                if path=='rotation' and v@q<0:q=-q
                v=v*(1-u)+q*u
                if path=='rotation':v=v/np.linalg.norm(v)
            over[nd,path]=v
        W={}
        for i in order:
            x=nodes[i];M=np.eye(4)
            R=qm(over.get((i,'rotation'),x.get('rotation',[0,0,0,1])));s=over.get((i,'scale'),x.get('scale',[1,1,1]));M[:3,:3]=R*np.array(s);M[:3,3]=over.get((i,'translation'),x.get('translation',[0,0,0]))
            W[i]=W[par[i]]@M if i in par else M
        jm=np.stack([W[q]@ibm[k] for k,q in enumerate(sk['joints'])]); return np.einsum('nij,nj->ni',jm[J],P4)[:,:3],W
    jn=[name[q] for q in sk['joints']]; who={n:np.where(J==k)[0] for k,n in enumerate(jn)}
    print('=====',f.split('/')[-1],'channels paths',sorted({c[1] for k in C for c in C[k]}),{c[4] for k in C for c in C[k]})
    ext={}
    for clip in A:
        d=X['clips'][clip]['duration']; fr=[k/30 for k in range(int(round(d*30))+1)]; lo=[];prev=None;mj=(0,);feet=[];pr=[]
        for t in fr:
            v,W=pose(clip,t); lo.append((v[:,1].min(),t)); feet.append([v[who[q]][:,1].min() if len(who[q]) else 9 for q in('foot_L','foot_R','fist_L','fist_R')])
            if prev is not None:
                m=np.linalg.norm(v-prev,axis=1); q=m.argmax(); pr.append(m[q])
                if m[q]>mj[0]:mj=(m[q],t,jn[J[q]])
            else: first=v
            prev=v
        ext[clip]=(first,prev); f_=np.array(feet)
        gap=np.linalg.norm(first-prev,axis=1).max()
        print(f"{clip:12} d {d} lowest {min(lo)[0]*100:6.1f}cm@{min(lo)[1]:.2f}  highest-low {max(lo)[0]*100:6.1f}cm@{max(lo)[1]:.2f} | feetL/R max off floor {f_[:,0].max()*100:.0f}/{f_[:,1].max()*100:.0f}cm | biggest step/frame {mj[0]:.2f}m@{mj[1]:.2f} {mj[2]} | first-last {gap*100:.1f}cm")
    print('-- joins (max corner jump, m)')
    bi=ext['battleIdle'][0]
    for a,b_ in [(k,'battleIdle') for k in A if k not in('battleIdle','ko')]+[('battleIdle',k) for k in A if k!='battleIdle']+[(k,'ko') for k in('hit','knockback','staggered','phase2','idleWeak','attack','guard')]+[('stagger','staggered'),('staggered','staggerUp'),('entrance','battleIdle'),('phase2','idle')]:
        m=np.linalg.norm(ext[a][1]-ext[b_][0],axis=1);
        if m.max()>.005:print(f"   {a}->{b_}: {m.max():.2f} {jn[J[m.argmax()]]}",end=';')
    print()
    # ko end
    e=ext['ko'][1]; d=X['clips']['ko']['duration']; h=[(e[who[p]][:,1].min(),e[who[p]][:,1].max(),p) for p in loose if len(who[p])]
    print('ko end: loose',len(h),'empty',[p for p in loose if not len(who[p])],'lowest',min(h)[0],'hanging >5cm',[(p,round(a,2)) for a,b,p in h if a>.05],'tallest top',[(p,round(b,2)) for a,b,p in sorted(h,key=lambda x:-x[1])[:4]])
    fr=e[[i for i in range(len(J)) if not jn[J[i]].startswith('p_')]]; print('frame at end y',fr[:,1].min(),fr[:,1].max(),'spread x',e[:,0].min(),e[:,0].max(),'z',e[:,2].min(),e[:,2].max())
    prv=pose('ko',d-.1)[0]; print('moved in last 0.1 s',np.linalg.norm(e-prv,axis=1).max(),'past the end',np.linalg.norm(e-pose('ko',d+3)[0],axis=1).max())
    def under(root):
        out=[root]
        for i in out: out+=nodes[i].get('children',[])
        return set(name[i] for i in out)
    grp={k:np.concatenate([who[n] for n in under(ix[k]) if n in who]) for k in('foot_L','foot_R','fist_L','fist_R')}
    for clip in('battleIdle','attack','attackSwipe','attackBite','hit','castMagic','stagger','staggered','ko'):
        d=X['clips'][clip]['duration']; q=[pose(clip,k/30)[0] for k in range(int(round(d*30))+1)]
        print('  ',clip,{k:'off floor max %.0fcm, slides %.0fcm'%(max(v[g][:,1].min() for v in q)*100,max(np.linalg.norm((v[g]-q[0][g]).mean(0)[[0,2]]) for v in q)*100) for k,g in grp.items()})
    # walk: planted feet against rootSpeed
    sp=X['clips']['walk']['rootSpeed'];d=X['clips']['walk']['duration'];n_=int(round(d*30)); q=[pose('walk',k/30)[0] for k in range(n_+1)]
    for k,g in grp.items():
        sl=[]
        for a,b_ in zip(q,q[1:]):
            if a[g][:,1].min()<.03 and b_[g][:,1].min()<.03: sl.append(((b_[g]-a[g]).mean(0)[2]*30+sp))
        print('   walk',k,'planted frames',len(sl),'/',n_,'slip m/s mean %.2f max %.2f'%(np.mean(sl) if sl else 9,np.max(np.abs(sl)) if sl else 9))
    e=ext['ko'][1]
    print('   standing at end:',sorted([(round(e[who[n]][:,1].max(),2),n) for n in who if len(who[n])],reverse=True)[:8])
    for k,g in grp.items():
        ys=np.array([v[g][:,1].min() for v in q]); low=ys<ys.min()+.03
        sl=[((b_[g]-a[g]).mean(0)[2]*30) for a,b_,l,m in zip(q,q[1:],low,low[1:]) if l and m]
        print('   WALK',k,'lowest %.1fcm'%(ys.min()*100),'down',low.sum(),'speed over ground (rootSpeed %.3f): %.2f..%.2f mean %.2f'%(sp,min(sl)+sp,max(sl)+sp,np.mean(sl)+sp))
    for n in('p_wrist_band_L','p_wrist_band_R','p_shoulder_tyre_L'):
        v=e[who[n]]; print('   ',n,'end size',(v.max(0)-v.min(0)).round(2),'min',v.min(0).round(2))
    h1=ext['hit'][1];k0=ext['ko'][0];m=np.linalg.norm(h1-k0,axis=1);print('   hit->ko by joint',sorted([(round(m[who[n]].max(),2),n) for n in who if len(who[n])],reverse=True)[:6]); 
    for a in('attack','attackSwipe','attackBite','hit','castMagic'): print('   start of',a,'vs ko start %.3f'%np.linalg.norm(ext[a][0]-k0,axis=1).max(),'vs hit start %.3f'%np.linalg.norm(ext[a][0]-ext['hit'][0],axis=1).max())
    for clip in A:
        dd=X['clips'][clip]['duration'];Q=[pose(clip,k/30)[0] for k in range(int(round(dd*30)))]
        print('   LOW',clip,{k:'%.1f..%.1f cm'%(min(v[g][:,1].min() for v in Q)*100,max(v[g][:,1].min() for v in Q)*100) for k,g in grp.items() if 'fist' in k})
    # phase2 pieces
    e=ext['phase2'][1]; ph=X['game']['phase2Pieces']; h=[(e[who[p]][:,1].min(),p) for p in ph if len(who[p])]; print('phase2 pieces',len(ph),'end low',min(h),max(h))
for f in sorted(glob.glob('/tmp/scratch/apeout/Ape/monsters/*.glb')):
    if len(sys.argv)<2 or sys.argv[1] in f: main(f)
