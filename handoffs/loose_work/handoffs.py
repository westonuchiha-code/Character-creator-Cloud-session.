import json,re,glob
names={'RHLrHWi':0}
ids={'session_01TQrqJiSA8DUT29UxjLrHWi':'Willa','session_01TQrqJmcurnUjEJPHDV8uR9':'Chloe','session_01TQrqJn6R5fiKANaB8MnqVR':'Walter','session_01TQrqJm1oznC8LdwkqD5mHw':'Doug','session_01TQrqJiNdHqksdxxNcZJ7NF':'Tess','session_01TQrqJmqKjNiFN5PrBecd6M':'Eddie','session_01TQrqJjCLT5HpSFz9ZQ5kY3':'Iris','session_01TQrqJkyXpG3yjSpjrKVMAy':'Gunner','session_01TQrqJk3Vug3Y8dNJx21mSw':'Penny','session_01TQrqJkfTNreUEd1ejgqs35':'Xavier','session_01TQrqJmH4mgYhsHQDkhugZw':'Lucy','session_01TQrqJiRMWGj9ZYonJjZ76n':'Carl','session_01TQrqJiTT1TZAHR1vpFv2cy':'Marco','session_01TQrqJmmiChW6V7j3DrJahN':'Kurt','session_01TQrqJkLZaiDsEeAu8Fs9wZ':'Rex','session_01TQrqJn7fVjWMJakJZwZkyF':'Dale','session_01TQrqJkApwqzQbiAmoz756F':'Sonny'}
use={};best={}
for l in open('/root/.claude/projects/-home-user-Character-creator-Cloud-session-/0f03c236-1a23-59dc-88db-67b202230338.jsonl'):
    try:j=json.loads(l)
    except: continue
    c=(j.get('message') or {}).get('content')
    if not isinstance(c,list): continue
    for b in c:
        if b.get('type')=='tool_use' and b['name'].endswith('list_events'): use[b['id']]=b['input'].get('session_id')
        if b.get('type')=='tool_result' and b.get('tool_use_id') in use:
            t=b['content'] if isinstance(b['content'],str) else ''.join(x.get('text','') for x in b['content'])
            m=re.search(r'\{"ccr".*\}',t,re.S)
            if not m: continue
            try:d=json.loads(m.group(0))
            except: continue
            for e in d['ccr'].get('data',[]):
                ts=e['created_at']
                if ts<'2027-01-01T23:45': continue
                txt=[]
                if 'assistant' in e: txt=[x['text'] for x in e['assistant']['internal_anthropic_catchall']['message']['content'] if x.get('type')=='text']
                if 'result' in e: txt=[e['result']['internal_anthropic_catchall'].get('result','')]
                for x in txt:
                    n=ids.get(use[b['tool_use_id']])
                    if 'HANDOFF' in x and len(x)>900 and len(x)>len(best.get(n,'')): best[n]=x
for n,x in sorted(best.items()):
    open(f'handoffs/{n}.md','w').write(x); print(n,len(x))
