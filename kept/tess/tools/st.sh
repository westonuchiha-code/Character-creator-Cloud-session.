o=$1; shift; mkdir -p $o; : > $o/film.rgba; SCALE=0.3 bash /tmp/scratch/creature_film.sh $o "$@"
n=$(( $(stat -c %s $o/film.rgba) / (744*648*4) )); ffmpeg -y -loglevel error -f rawvideo -pix_fmt rgba -s 744x648 -r 20 -i $o/film.rgba -vf "select='not(mod(n-5,$((n/8))))',scale=600:-1,tile=4x2" -frames:v 1 $o/sheet.png
