import mido,sys
N='C C# D D# E F F# G G# A A# B'.split()
for f in sys.argv[1:]:
    m=mido.MidiFile(f); q=m.ticks_per_beat; print('==',f,round(m.length),'s')
    for i,t in enumerate(m.tracks):
        at=0; on={}; out=[]
        for x in t:
            at+=x.time
            if x.type in('set_tempo','time_signature','key_signature'): print('  ',x)
            if x.type=='note_on' and x.velocity: on[x.note]=at
            elif x.type in('note_on','note_off') and x.note in on:
                s=on.pop(x.note); out.append((s,x.note,at-s))
        out.sort()
        if out: print('  track',i,t.name,len(out),' '.join(f'{s/q:g}:{N[n%12]}{n//12-1}/{d/q:.2g}' for s,n,d in out[:90]))
