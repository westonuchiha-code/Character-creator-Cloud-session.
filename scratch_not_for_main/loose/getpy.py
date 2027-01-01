import json
f='/root/.claude/projects/-home-user-Character-creator-Cloud-session-/a7b3f89e-bee9-5d5a-86a3-5dbab5c77fb8.jsonl'
cmd=None
for l in open(f):
    if cmd is None and 'late final _near = ()' in l:
        for c in json.loads(l).get('message',{}).get('content',[]):
            if isinstance(c,dict) and c.get('type')=='tool_use' and 'late final _near = ()' in c['input'].get('command',''): cmd=c['input']['command']
a=cmd.index("python3 - <<'E'\n")+len("python3 - <<'E'\n"); b=cmd.index("\nE\n",a)
py=cmd[a:b]
q="          t.foot + l.kick * size;"
assert q in py
py=py.replace('r("'+q,'r("t.foot + l.kick * size;').replace('"          t.foot + l.kick * size + _over','"t.foot + l.kick * size + _over')
open('/tmp/claude-0/s/657987531631/scratchpad/clear.py','w').write(py)
