# st2.sh <out> <from> <every> [defs]: sheet of frames
o=$1; a=$2; e=$3; shift 3; mkdir -p $o; : > $o/film.rgba
SCALE=0.2 bash /tmp/scratch/creature_film.sh $o "$@"
ffmpeg -y -loglevel error -f rawvideo -pix_fmt rgba -s 744x648 -r 20 -i $o/film.rgba -vf "select='gte(n,$a)*not(mod(n-$a,$e))',scale=500:-1,tile=4x3" -frames:v 1 $o/sheet.png
