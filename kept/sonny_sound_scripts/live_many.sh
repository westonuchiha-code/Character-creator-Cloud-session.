# plays runs of quick chords with each cushion and counts dropouts
S=SCRATCH; cd $S/live
export XDG_RUNTIME_DIR=$S/live/rt HOME=$S/live/home DISPLAY=:77
Xvfb :77 -screen 0 1280x800x24 >xvfb.log 2>&1 & X=$!
pulseaudio -n --exit-idle-time=-1 --load="module-null-sink sink_name=out rate=48000" --load="module-native-protocol-unix" >pulse.log 2>&1 & P=$!
openbox >ob.log 2>&1 & O=$!
sleep 2
for c in "$@"; do
 ./b$c/modern_synth >app$c.log 2>&1 & A=$!
 sleep 5; w=$(xdotool search --name "Modern Synth" | tail -1); xdotool windowactivate --sync $w
 xdotool mousemove 1023 587 click 1; sleep 1
 parec -d out.monitor --format=s16le --rate=48000 --channels=2 > c$c.raw & R=$!
 xdotool keydown h; sleep 1
 for n in 1 2 3 4 5 6 7 8; do for k in a d g k; do xdotool keydown $k; sleep .1; done; sleep .8; for k in a d g k; do xdotool keyup $k; done; sleep .2; done
 xdotool keyup h; kill $R $A; sleep 1
 python3 - $c <<'PY'
import array,sys
a=array.array('h',open(f'c{sys.argv[1]}.raw','rb').read()); L=a[0::2];R=a[1::2]
st=next((i for i in range(len(L)) if abs(L[i])>300),None)
if st is None: print(sys.argv[1],'silent'); sys.exit()
n=[i for i in range(st+2000,len(L)-2) if L[i]==0 and R[i]==0 and max(abs(L[i+1]),abs(R[i+1]))>150]
print('cushion',sys.argv[1],'seconds',round((len(L)-st)/48000,1),'dropouts',len(n))
PY
done
kill $P $O $X
