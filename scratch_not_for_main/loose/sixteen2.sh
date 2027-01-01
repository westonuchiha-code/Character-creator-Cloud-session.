S=/tmp/claude-0/s/657987531631/scratchpad
c(){ WHO=$1 MOVES=$2 N=16 FPS=$(python3 -c "print(1000/$3)") TAG=_16 bash $S/crawl_g.sh | grep "^->\|rror\|\[E\]"; }
z(){ WHO=$1 MOVES=$2 N=16 FPS=$(python3 -c "print(1000/$3)") TAG=_16 bash $S/sleep_t.sh | grep "^->\|rror\|\[E\]"; }
X=-0.12 Z=-0.62 VIEW=-12 TALL=1.15 Y=0.6 PITCH=-0.7 z her bedTurnHead 500
X=-0.12 Z=-0.62 VIEW=-5 TALL=1.15 Y=0.68 PITCH=-0.5 z volt bedSnore 400
VIEW=18 TALL=1.5 Y=0.62 PITCH=-0.35 z juno sofaCurlUp 426
