S=/tmp/claude-0/s/657987531631/scratchpad; G=$S/new/party
EVERY=1 bash $S/both.sh $S/h1 dramaNails,dramaHairFlick,dramaHairToss,dramaPresent,partyStomp,partyCheer,partyHeadHands,partyCrawl $S/h2 "benchLaugh:man,dramaPhone:tee dramaWhat:woman,partyWide:woman partySharp:tee,partyStageSing:man dramaComeHere:woman"
python3 $S/wgif.py $S/h1 $G 02_biting_nails:dramaNails 06_hair_flick:dramaHairFlick 09_grand_entrance:dramaPresent 10_party_stomp:partyStomp 11_party_cheer:partyCheer 13_hands_by_head:partyHeadHands &
python3 $S/wgifw.py $S/h1 $G 07_hair_toss:dramaHairToss 15_crawl_hair_whip:partyCrawl &
python3 $S/wgif.py $S/h2 $G 01_sofa_laugh:benchLaugh 04_shouting_at_phone:dramaPhone 03_what:dramaWhat 14_wide_dance:partyWide 12_sharp_arms:partySharp 05_stage_singing:partyStageSing 08_come_here:dramaComeHere & wait
python3 - <<'P'
from PIL import Image
import glob
G='/tmp/claude-0/s/657987531631/scratchpad/new/party/'
L=sorted(glob.glob(G+'*.gif')); o=Image.new('RGB',(12*160,8*200))
for i,f in enumerate(L):
    g=Image.open(f)
    for k in range(3):
        g.seek(int(g.n_frames*(k+.5)/3)); a=g.convert('RGB'); a=a.resize((320,200) if a.size[1]==400 else (320,160))
        o.paste(a,((i%2)*960+k*320,(i//2)*200))
o.save(G+'../chk.png')
P
