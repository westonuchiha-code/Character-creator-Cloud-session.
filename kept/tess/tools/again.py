import json,sys
mark,skip=sys.argv[1],sys.argv[2]
cmd=None
for l in open('/tmp/scratch/log.jsonl'):
    if mark not in l: continue
    for c in json.loads(l).get('message',{}).get('content',[]):
        if isinstance(c,dict) and c.get('type')=='tool_use' and mark in c['input'].get('command','') and cmd is None: cmd=c['input']['command']
b=cmd[cmd.index("python3 - <<'E'\n")+16:]; b=b[:b.index("\nE\n")]
print('\n'.join(l for l in b.split('\n') if not l.startswith(skip)))
