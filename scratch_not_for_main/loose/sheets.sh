S=/tmp/claude-0/s/657987531631/scratchpad
g(){ WHO=$1 MOVES=$2 N=$3 FPS=$4 VIEW=$5 TALL=${6:-2.1} STILL=$7 PITCH=-0.08 TAG=_loop bash $S/go_t.sh | grep "^->\|rror"; }
g you shortRapSway 32 8 0 2.15 1
g her shortReachCross 40 7.143 0 2.5 1
g juno shortLowSwing 32 8 15 2.3 1
g you shortShuffle 40 8.333 10 2.3 1
g juno gestPalmsUp 20 7.407 10 2.1 1
g kei skipAlong 16 16 55 2.1
g you walkStroll 32 8.205 30
g her walkJaunty 12 12.5 45
g volt walkTough 12 10.345 25 2.2
g you walkStooped 16 12.5 50
g her walkElegant 16 12.308 25
g her walkCatwalk 12 11.111 10
g kei walkPockets 16 13.333 35
g you walkTalk 40 8.621 30
g you walkHelmet 12 10.714 20
g kei walkArmsOut 20 9.091 20 2.3
g juno runFlail 8 12.903 40
g volt shortCreep 36 6.429 62 2.2 1
PAIR=her WHO=you MOVES=walkHandLeft N=32 FPS=8.602 VIEW=12 TALL=2.3 PITCH=-0.08 TAG=_loop bash $S/go_t.sh | grep "^->\|rror"
WHO=her MOVES=chairLounge N=40 FPS=5.714 VIEW=18 TALL=1.6 Y=0.65 PITCH=-0.15 TAG=_loop bash $S/seat_t.sh | grep "^->\|rror"
WHO=you MOVES=standHandsFront N=36 FPS=4 VIEW=15 TALL=2.1 Y=0.9 PITCH=-0.05 TAG=_loop bash $S/seat_t.sh | grep "^->\|rror"
WHO=you MOVES=standWaitFace N=36 FPS=5.143 VIEW=15 TALL=2.1 Y=0.9 PITCH=-0.05 TAG=_loop bash $S/seat_t.sh | grep "^->\|rror"
