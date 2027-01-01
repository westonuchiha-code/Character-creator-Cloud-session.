import re
c=open('/tmp/scratch/apecheck.py').read()
c=c.replace("    # phase2 pieces","""    for n in jn:
        if re.search('knuckle|foot|fist|wrist',n): print('PAR',n,'<-',name[par[ix[n]]],len(who[n]),'idle low %.1f'%(ext['idle'][0][who[n]][:,1].min()*100 if len(who[n]) else -99), 'ko end low %.1f'%(ext['ko'][1][who[n]][:,1].min()*100 if len(who[n]) else -99))
    kn={s_:np.concatenate([who[n] for n in jn if n.startswith('p_knuckle_'+s_)]) for s_ in 'LR'}
    for clip in('idle','battleIdle','walk','attack','hit'):
        dd=X['clips'][clip]['duration'];Q=[pose(clip,k/30)[0] for k in range(int(round(dd*30))+1)]
        print('KN',clip,{k:'%.1f..%.1f'%(min(v[g][:,1].min() for v in Q)*100,max(v[g][:,1].min() for v in Q)*100) for k,g in kn.items()})
        if clip=='walk':
            for k,g in {**kn,'footL':grp['foot_L']}.items():
                sl=[(b_[g]-a[g]).mean(0)[2]*30+sp for a,b_ in zip(Q,Q[1:]) if a[g][:,1].min()<.03 and b_[g][:,1].min()<.03]; print('KNWALK',k,len(sl),'ground speed',np.round([min(sl),np.mean(sl),max(sl)],2) if sl else None)
    # phase2 pieces""",1).replace("import json","import re,json",1)
open('/tmp/scratch/par.py2','w').write(c)
