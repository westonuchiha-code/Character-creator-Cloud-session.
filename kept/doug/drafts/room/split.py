import subprocess,re,sys
R='/home/user/Character-creator-Cloud-session./.claude/worktrees/agent-af69c51f081de4006'
def git(*a,inp=None):
    r=subprocess.run(['git',*a],cwd=R,input=inp,capture_output=True,text=True)
    if r.returncode: print(r.stderr); sys.exit(1)
    return r.stdout
A='apps/character_creator/'
# group -> (message, [(file, old line numbers)], [test names])
G=[
('Room Creator: a thing bigger than the room can be picked up in Place (it threw; now it shows that it does not fit)',
 [('room_controller',[182])],['a thing bigger']),
('Room Creator: loading, undo and redo let go of a marked spot in hand and end a brush stroke, and the cursor stays in a smaller room',
 [('room_controller',[52,82,85,87,101])],['a load or an undo','a brush stroke']),
('Room Creator: every width of a track piece can be reached with a controller (right did nothing)',
 [('room_tabs',[1151,1155,1158])],["every track piece"]),
('Room Creator: a broken room file is told as one (it threw another error that nothing caught)',
 [('room_controller',[1104])],['a broken room file']),
('Room Creator: arched, rock and broken walls never take a thing off the wall unsaid; lamps, fences and closed roads that find no place say so',
 [('room_tabs',[421,427,435,1574,1598,1684])],['an arched ceiling','a street with no room']),
('Room Creator: the ready-made rooms are made in the background, and the pages ask for their names only when they list them (the picture stood still while the big ones were laid out)',
 [('room_controller',[9]),('room_buildings',[227]),('room_tabs',[11,36,45,3615]),('room_home',[641,729,731,1224,1235,1386,1390])],['the ready-made rooms']),
('Room Creator: Load opens on My rooms when there are some (it opened on Dungeons)',
 [('room_home',[1231])],['Load opens on']),
('Room Creator: saved pictures and the .png show the room alone, not the spots\' rings or the building\'s box',
 [('room_stage',[1227,1231,1256])],["the room\\'s picture"]),
('Room Creator: a save made while a loaded room is still being built gets that room\'s picture; a new name alone builds nothing',
 [('room_home',[1138,1165]),('room_stage',[369,372,410,551,557,561])],["a save\\'s picture"]),
('Room Creator: sculpting, moving spots and pointing end when what they work on is gone, or a walk starts (the buttons stayed taken)',
 [('room_home',[97,99,315,693])],['a mode ends']),
('Room Creator: a walk that ends in another of the building\'s rooms is not the save it began in (saving wrote over it)',
 [('room_home',[380,381,382]),('room_walk',[117,421])],['walking into another']),
('Room walk mode: a lamp switched off under a lighting look stays off',
 [('room_walk',[469,502])],['a lamp switched']),
('Room walk mode: leaving while it is being built lets go of what was made',
 [('room_walk',[165,170,252,258,737])],['walk mode left']),
('Room Creator: an item that cannot be shown in hand no longer stops every later one from showing',
 [('room_stage',[777])],[]),
]
diff=git('diff','-U0','--',A+'lib')
hunks={}
for f in re.split(r'(?m)^(?=diff --git)',diff)[1:]:
    name=re.search(r'rooms/(\w+)\.dart',f).group(1)
    parts=re.split(r'(?m)^(?=@@ )',f)
    hunks[name]=(parts[0],{int(re.match(r'@@ -(\d+)',h).group(1)):h for h in parts[1:]})
for n,(h,m) in hunks.items(): print(n,sorted(m))
test=open(R+'/'+A+'test/room_fixes_test.dart').read()
i0=test.index('void main() {'); 
end=re.search(r'(?m)^}\n',test[i0:]).start()+i0
body=test[i0:end]; tail=test[end:]
# blocks: (test ...); helper kept always
blocks=re.split(r'(?m)^(?=  (?:test|testWidgets)\()',body)
assigned={n:set() for n in hunks}
done=[]
applied={n:set() for n in hunks}
used=set()
want=[t for g in G for t in g[2]]
for msg,fs,ts in G:
    for n,ls in fs:
        for l in ls:
            if l in hunks[n][1]: 
                assert l not in used or True
                applied[n].add(l)
    done+=ts
    # index from HEAD of start commit with cumulative hunks
    for n in {n for n,_ in fs}:
        p=hunks[n][0]+''.join(hunks[n][1][l] for l in sorted(applied[n]))
        base=git('show',BASE+':'+A+'lib/src/rooms/'+n+'.dart') if (BASE:=globals().get('BASE') or git('rev-parse','HEAD').strip()) else ''
        open('/tmp/claude-0/s/106461917821/scratchpad/room/sp.dart','w').write(base)
        r=subprocess.run(['patch','-s','-o','/tmp/claude-0/s/106461917821/scratchpad/room/sp_out.dart','/tmp/claude-0/s/106461917821/scratchpad/room/sp.dart'],input=p,text=True,capture_output=True)
        assert r.returncode==0,(n,r.stdout,r.stderr)
        sha=git('hash-object','-w','/tmp/claude-0/s/106461917821/scratchpad/room/sp_out.dart').strip()
        git('update-index','--cacheinfo','100644,'+sha+','+A+'lib/src/rooms/'+n+'.dart')
    if any('ReadyRooms' in x for x in [msg]) or 'ready-made rooms are made' in msg: git('add',A+'lib/src/rooms/ready_rooms.dart')
    keep=''
    for b in blocks:
        m=re.match(r"  (?:test|testWidgets)\(\s*'(.*)",b)
        if m is None: keep+=b; continue
        t=m.group(1)
        hit=[w for w in want if t.startswith(w)]
        assert hit,t
        if hit[0] in done: keep+=b
        elif '\n  /// The Room Creator on' in b: keep+=b[b.index('\n  /// The Room Creator on')+1:]
    if ts:
        out=test[:i0]+keep.rstrip('\n')+'\n'+tail
        open('/tmp/claude-0/s/106461917821/scratchpad/room/sp_t.dart','w').write(out)
        sha=git('hash-object','-w','/tmp/claude-0/s/106461917821/scratchpad/room/sp_t.dart').strip()
        git('update-index','--add','--cacheinfo','100644,'+sha+','+A+'test/room_fixes_test.dart')
    git('commit','-q','-m',msg)
for n in hunks:
    miss=set(hunks[n][1])-applied[n]
    if miss: print('MISSED',n,miss)
print(git('log','--oneline','-15')); print(git('status','--short')); print(git('diff','--stat'))
