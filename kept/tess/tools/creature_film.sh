# creature_film.sh <out> [NAME=value ...]: export of nothing, films and makes a gif
out=$1; shift; W=744; H=648; d=()
for a in "$@"; do d+=(--dart-define=$a); case $a in W=*) W=${a#W=};; H=*) H=${a#H=};; esac; done
flutter test --enable-impeller --enable-flutter-gpu tool/film_test.dart --dart-define=OUT=$out "${d[@]}" 2>&1 | grep -E "done|triangles|Error|error|stuck|Bad|All tests|not a sub|lib/src"
[ -s $out/film.rgba ] && ffmpeg -y -loglevel error -f rawvideo -pix_fmt rgba -s ${W}x$H -r 20 -i $out/film.rgba -vf "fps=10,scale=iw*${SCALE:-0.8}:-1:flags=lanczos,split[a][b];[a]palettegen=max_colors=160[p];[b][p]paletteuse=dither=bayer:bayer_scale=4" $out/film.gif; ls -la $out/film.gif | cut -c20-60
